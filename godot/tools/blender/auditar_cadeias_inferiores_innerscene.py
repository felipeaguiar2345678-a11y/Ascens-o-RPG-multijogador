"""Auditoria de resposta de deformacao das cadeias inferiores Innerscene.

Aplica poses controladas nas bases masculina e feminina, mede resposta das
malhas e integridade numerica. Nao altera nem salva os GLBs. Nao avalia
qualidade artistica; os resultados orientam a revisao visual e o retarget.
"""
import argparse
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Quaternion, Vector

SIDES = ("L", "R")
REQUIRED = [
    f"{part}.{side}"
    for side in SIDES
    for part in ("upperleg01", "upperleg02", "lowerleg01", "lowerleg02", "foot")
]
CHAINS = {
    "quadril_coxa": ("upperleg01", "upperleg02"),
    "joelho_perna": ("lowerleg01", "lowerleg02"),
    "tornozelo_pe": ("foot",),
}
ANGLES = (20.0, 45.0, 60.0)


def args():
    raw = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--male", required=True)
    p.add_argument("--female", required=True)
    p.add_argument("--output", required=True)
    return p.parse_args(raw)


def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for collection in (bpy.data.meshes, bpy.data.armatures, bpy.data.materials, bpy.data.actions):
        for item in list(collection):
            if item.users == 0:
                collection.remove(item)


def meshes_snapshot(meshes):
    depsgraph = bpy.context.evaluated_depsgraph_get()
    depsgraph.update()
    points = []
    for obj in meshes:
        evaluated = obj.evaluated_get(depsgraph)
        mesh = evaluated.to_mesh()
        try:
            matrix = evaluated.matrix_world
            points.extend(matrix @ v.co for v in mesh.vertices)
        finally:
            evaluated.to_mesh_clear()
    return points


def bounds(points):
    if not points:
        return None
    return {
        "min": [round(min(p[i] for p in points), 7) for i in range(3)],
        "max": [round(max(p[i] for p in points), 7) for i in range(3)],
        "size": [round(max(p[i] for p in points)-min(p[i] for p in points), 7) for i in range(3)],
    }


def reset_pose(arm):
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = Quaternion()
        pb.location = Vector((0, 0, 0))
        pb.scale = Vector((1, 1, 1))
    bpy.context.view_layer.update()


def apply_flex(arm, names, angle, axis_index=0):
    axis = Vector((1, 0, 0)) if axis_index == 0 else Vector((0, 1, 0)) if axis_index == 1 else Vector((0, 0, 1))
    # Fractions sum to one so the complete chain receives the requested bend.
    weights = [0.65, 0.35] if len(names) == 2 else [1.0]
    for name, weight in zip(names, weights):
        arm.pose.bones[name].rotation_quaternion = Quaternion(axis, math.radians(angle * weight))
    bpy.context.view_layer.update()


def evaluate_pose(label, arm, meshes, baseline):
    posed = meshes_snapshot(meshes)
    if len(posed) != len(baseline):
        raise RuntimeError(f"{label}: quantidade de vertices alterada")
    distances = [(a-b).length for a, b in zip(posed, baseline)]
    moved = sum(d > 1e-6 for d in distances)
    finite = all(math.isfinite(c) for p in posed for c in p)
    max_disp = max(distances, default=0.0)
    mean_disp = sum(distances) / len(distances) if distances else 0.0
    return {
        "pose": label,
        "vertices_total": len(posed),
        "vertices_moved": moved,
        "moved_fraction": round(moved / len(posed), 7) if posed else 0.0,
        "max_vertex_displacement": round(max_disp, 7),
        "mean_vertex_displacement": round(mean_disp, 7),
        "posed_mesh_bounds": bounds(posed),
        "finite_coordinates": finite,
    }


def inspect(label, path):
    clear_scene()
    bpy.ops.import_scene.gltf(filepath=str(Path(path).resolve()))
    arms = [o for o in bpy.context.scene.objects if o.type == "ARMATURE"]
    if len(arms) != 1:
        raise RuntimeError(f"{label}: esperado 1 armature; encontrados {len(arms)}")
    arm = arms[0]
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH" and any(m.type == "ARMATURE" and m.object == arm for m in o.modifiers)]
    if not meshes:
        raise RuntimeError(f"{label}: nenhuma malha skinned")
    missing = [n for n in REQUIRED if arm.data.bones.get(n) is None]
    if missing:
        raise RuntimeError(f"{label}: ossos ausentes: {missing}")

    reset_pose(arm)
    baseline = meshes_snapshot(meshes)
    if not baseline:
        raise RuntimeError(f"{label}: malha sem vertices")
    base_bounds = bounds(baseline)
    tests = []
    failures = []

    for side in SIDES:
        for chain_name, parts in CHAINS.items():
            names = [f"{part}.{side}" for part in parts]
            for angle in ANGLES:
                for axis_index, axis_name in enumerate(("local_x", "local_y", "local_z")):
                    reset_pose(arm)
                    apply_flex(arm, names, angle, axis_index)
                    rec = evaluate_pose(f"{side}/{chain_name}/{angle}deg/{axis_name}", arm, meshes, baseline)
                    rec.update({"side": side, "chain": chain_name, "angle_degrees": angle, "axis": axis_name, "bones": names})
                    tests.append(rec)
                    if not rec["finite_coordinates"] or rec["vertices_moved"] == 0:
                        failures.append(rec["pose"])

        # Poses combinadas para verificar a propagacao da cadeia inteira.
        for pose_name, groups, angle in (
            ("flexao_joelho_com_quadril", (("upperleg01", "upperleg02"), ("lowerleg01", "lowerleg02")), 45.0),
            ("agachamento_parcial", (("upperleg01", "upperleg02"), ("lowerleg01", "lowerleg02"), ("foot",)), 35.0),
        ):
            reset_pose(arm)
            all_names = []
            for group in groups:
                names = [f"{part}.{side}" for part in group]
                all_names.extend(names)
                apply_flex(arm, names, angle, 0)
            rec = evaluate_pose(f"{side}/{pose_name}", arm, meshes, baseline)
            rec.update({"side": side, "chain": pose_name, "angle_degrees": angle, "bones": all_names})
            tests.append(rec)
            if not rec["finite_coordinates"] or rec["vertices_moved"] == 0:
                failures.append(rec["pose"])

    reset_pose(arm)
    rest_lengths = {name: round(float(arm.data.bones[name].length), 7) for name in REQUIRED}
    return {
        "label": label,
        "file": str(path),
        "armature": arm.name,
        "bone_count": len(arm.data.bones),
        "skinned_mesh_count": len(meshes),
        "vertices": len(baseline),
        "rest_mesh_bounds": base_bounds,
        "required_bones": REQUIRED,
        "rest_bone_lengths": rest_lengths,
        "tests": tests,
        "failures": failures,
        "scope": "controlled_lower_limb_skin_response_and_numeric_integrity; visual_anatomy_and_ground_contact_require_review",
    }


def main():
    a = args()
    rigs = [inspect("innerscene_masculina", a.male), inspect("innerscene_feminina", a.female)]
    report = {
        "blender_version": bpy.app.version_string,
        "purpose": "lower_limb_chain_pose_response_audit",
        "rigs": rigs,
        "passed": all(not r["failures"] for r in rigs),
        "interpretation": "Pass means all required bones exist and controlled chain poses produce finite, nonzero skin response. It does not certify anatomical quality, correct flexion axis, ground contact, or final retarget mapping.",
    }
    out = Path(a.output).resolve()
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print("LOWER_LIMB_CHAIN_AUDIT=" + json.dumps({
        "passed": report["passed"],
        "rigs": [{"label": r["label"], "tests": len(r["tests"]), "failures": r["failures"], "vertices": r["vertices"]} for r in rigs],
    }, ensure_ascii=False))
    if not report["passed"]:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
