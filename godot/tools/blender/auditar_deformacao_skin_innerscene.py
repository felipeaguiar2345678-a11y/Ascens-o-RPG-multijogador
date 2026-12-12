"""Audita resposta real do skinning a poses controladas; não altera GLBs."""
import argparse
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Quaternion, Vector


def parse_args():
    raw = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser()
    parser.add_argument("--male", required=True)
    parser.add_argument("--female", required=True)
    parser.add_argument("--output", required=True)
    return parser.parse_args(raw)


def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for collection in (bpy.data.meshes, bpy.data.armatures, bpy.data.materials, bpy.data.actions):
        for item in list(collection):
            if item.users == 0:
                collection.remove(item)


def world_vertices(mesh_objects, depsgraph):
    points = []
    for obj in mesh_objects:
        evaluated = obj.evaluated_get(depsgraph)
        mesh = evaluated.to_mesh()
        try:
            matrix = evaluated.matrix_world
            points.extend(matrix @ vertex.co for vertex in mesh.vertices)
        finally:
            evaluated.to_mesh_clear()
    return points


def snapshot(mesh_objects):
    depsgraph = bpy.context.evaluated_depsgraph_get()
    depsgraph.update()
    return world_vertices(mesh_objects, depsgraph)


def inspect(label, path):
    clear_scene()
    bpy.ops.import_scene.gltf(filepath=str(Path(path).resolve()))
    armatures = [obj for obj in bpy.context.scene.objects if obj.type == "ARMATURE"]
    if len(armatures) != 1:
        raise RuntimeError(f"{label}: esperado 1 armature; encontrados {len(armatures)}")
    armature = armatures[0]
    meshes = [
        obj for obj in bpy.context.scene.objects
        if obj.type == "MESH"
        and any(mod.type == "ARMATURE" and mod.object == armature for mod in obj.modifiers)
    ]
    if not meshes:
        raise RuntimeError(f"{label}: nenhuma malha ligada ao armature")

    baseline = snapshot(meshes)
    if not baseline:
        raise RuntimeError(f"{label}: malhas sem vértices avaliáveis")

    # Articulações de referência; só são testadas se existirem no rig importado.
    candidates = [
        "clavicle.L", "upperarm01.L", "lowerarm01.L",
        "spine03", "upperleg01.L", "lowerleg01.L",
        "foot.L", "head", "finger1-1.L"
    ]
    required = ["upperarm01.L", "lowerarm01.L", "upperleg01.L", "lowerleg01.L", "spine03", "head"]
    missing = [name for name in required if armature.data.bones.get(name) is None]
    if missing:
        raise RuntimeError(f"{label}: ossos obrigatórios ausentes: {missing}")

    tests = []
    failures = []
    for bone_name in candidates:
        bone = armature.pose.bones.get(bone_name)
        if bone is None:
            continue
        for axis_name, axis in (
            ("local_x", Vector((1, 0, 0))),
            ("local_y", Vector((0, 1, 0))),
            ("local_z", Vector((0, 0, 1))),
        ):
            for pose_bone in armature.pose.bones:
                pose_bone.rotation_mode = "QUATERNION"
                pose_bone.rotation_quaternion = Quaternion()
            bone.rotation_quaternion = Quaternion(axis, math.radians(25.0))
            bpy.context.view_layer.update()
            posed = snapshot(meshes)
            if len(posed) != len(baseline):
                raise RuntimeError(f"{label}/{bone_name}: quantidade de vértices mudou durante avaliação")
            distances = [(a - b).length for a, b in zip(posed, baseline)]
            moved = sum(distance > 1e-6 for distance in distances)
            max_displacement = max(distances, default=0.0)
            finite = all(math.isfinite(value) for point in posed for value in point)
            record = {
                "bone": bone_name,
                "axis": axis_name,
                "angle_degrees": 25,
                "vertices_total": len(posed),
                "vertices_moved": moved,
                "max_displacement": round(max_displacement, 7),
                "finite_coordinates": finite,
            }
            tests.append(record)
            if not finite:
                failures.append(f"{bone_name}/{axis_name}: coordenadas não finitas")
            if moved == 0:
                failures.append(f"{bone_name}/{axis_name}: nenhum vértice respondeu à rotação")
        for pose_bone in armature.pose.bones:
            pose_bone.rotation_quaternion = Quaternion()
    return {
        "label": label,
        "file": str(path),
        "armature": armature.name,
        "bone_count": len(armature.data.bones),
        "skinned_mesh_count": len(meshes),
        "baseline_vertex_count": len(baseline),
        "tested_bones": sorted({test["bone"] for test in tests}),
        "tests": tests,
        "failures": failures,
        "scope": "controlled_single_joint_skin_response_not_anatomical_quality_or_runtime_godot_validation",
    }


def main():
    args = parse_args()
    rigs = [
        inspect("innerscene_masculina", args.male),
        inspect("innerscene_feminina", args.female),
    ]
    report = {
        "blender_version": bpy.app.version_string,
        "purpose": "controlled_skin_deformation_response_audit",
        "rigs": rigs,
        "passed": all(not rig["failures"] for rig in rigs),
    }
    output = Path(args.output).resolve()
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print("SKIN_DEFORMATION_RESPONSE=" + json.dumps({
        "passed": report["passed"],
        "rigs": [{
            "label": rig["label"],
            "tested_bones": rig["tested_bones"],
            "tests": len(rig["tests"]),
            "failures": rig["failures"],
        } for rig in rigs],
    }, ensure_ascii=False))
    if not report["passed"]:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
