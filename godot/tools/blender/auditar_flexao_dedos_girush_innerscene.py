"""Audita flexão controlada e resposta de skinning das cinco cadeias digitais.
Não altera GLBs. Identidade anatômica permanece candidata até revisão espacial/visual.
"""
import argparse
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Quaternion, Vector

CHAINS = {
    "girush": {
        "L": {
            "thumb_candidate": ["hand002.L", "hand003.L", "hand004.L"],
            "digit_a": ["hand005.L", "hand007.L", "hand008.L"],
            "digit_b": ["hand009.L", "hand010.L", "hand011.L"],
            "digit_c": ["hand012.L", "hand013.L", "hand014.L"],
            "digit_d": ["hand015.L", "hand016.L", "hand017.L"],
        },
        "R": {
            "thumb_candidate": ["hand002.R", "hand003.R", "hand004.R"],
            "digit_a": ["hand005.R", "hand007.R", "hand008.R"],
            "digit_b": ["hand009.R", "hand010.R", "hand011.R"],
            "digit_c": ["hand012.R", "hand013.R", "hand014.R"],
            "digit_d": ["hand015.R", "hand016.R", "hand017.R"],
        },
    },
    "innerscene": {
        "L": {
            "thumb_candidate": ["finger1-1.L", "finger1-2.L", "finger1-3.L"],
            "digit_a": ["metacarpal1.L", "finger2-1.L", "finger2-2.L", "finger2-3.L"],
            "digit_b": ["metacarpal2.L", "finger3-1.L", "finger3-2.L", "finger3-3.L"],
            "digit_c": ["metacarpal3.L", "finger4-1.L", "finger4-2.L", "finger4-3.L"],
            "digit_d": ["metacarpal4.L", "finger5-1.L", "finger5-2.L", "finger5-3.L"],
        },
        "R": {
            "thumb_candidate": ["finger1-1.R", "finger1-2.R", "finger1-3.R"],
            "digit_a": ["metacarpal1.R", "finger2-1.R", "finger2-2.R", "finger2-3.R"],
            "digit_b": ["metacarpal2.R", "finger3-1.R", "finger3-2.R", "finger3-3.R"],
            "digit_c": ["metacarpal3.R", "finger4-1.R", "finger4-2.R", "finger4-3.R"],
            "digit_d": ["metacarpal4.R", "finger5-1.R", "finger5-2.R", "finger5-3.R"],
        },
    },
}


def parse_args():
    raw = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", required=True)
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


def snapshot(meshes):
    depsgraph = bpy.context.evaluated_depsgraph_get()
    depsgraph.update()
    result = []
    for obj in meshes:
        evaluated = obj.evaluated_get(depsgraph)
        mesh = evaluated.to_mesh()
        try:
            result.extend(evaluated.matrix_world @ vertex.co for vertex in mesh.vertices)
        finally:
            evaluated.to_mesh_clear()
    return result


def reset_pose(armature):
    for bone in armature.pose.bones:
        bone.rotation_mode = "QUATERNION"
        bone.rotation_quaternion = Quaternion()
        bone.location = Vector((0, 0, 0))
    bpy.context.view_layer.update()


def inspect(label, path, kind, scale_to_m):
    clear_scene()
    bpy.ops.import_scene.gltf(filepath=str(Path(path).resolve()))
    armatures = [obj for obj in bpy.context.scene.objects if obj.type == "ARMATURE"]
    if len(armatures) != 1:
        raise RuntimeError(f"{label}: esperado um armature, encontrados {len(armatures)}")
    armature = armatures[0]
    meshes = [
        obj for obj in bpy.context.scene.objects
        if obj.type == "MESH"
        and any(mod.type == "ARMATURE" and mod.object == armature for mod in obj.modifiers)
    ]
    if not meshes:
        raise RuntimeError(f"{label}: nenhuma malha skinned encontrada")
    baseline = snapshot(meshes)
    if not baseline:
        raise RuntimeError(f"{label}: snapshot vazio")

    axes = {
        "local_x": Vector((1, 0, 0)),
        "local_y": Vector((0, 1, 0)),
        "local_z": Vector((0, 0, 1)),
    }
    report_sides = {}
    failures = []
    total_tests = 0

    for side, chains in CHAINS[kind].items():
        report_sides[side] = {}
        for branch, names in chains.items():
            missing = [name for name in names if armature.data.bones.get(name) is None]
            if missing:
                failures.append(f"{side}/{branch}: ossos ausentes {missing}")
                continue
            root = armature.data.bones[names[0]].head_local.copy()
            tip = armature.data.bones[names[-1]].tail_local.copy()
            length = sum(float(armature.data.bones[name].length) for name in names)
            tests = []
            for axis_name, axis in axes.items():
                reset_pose(armature)
                for name in names:
                    armature.pose.bones[name].rotation_quaternion = Quaternion(axis, math.radians(20.0))
                bpy.context.view_layer.update()
                posed = snapshot(meshes)
                if len(posed) != len(baseline):
                    raise RuntimeError(f"{label}/{side}/{branch}: contagem de vértices mudou")
                distances = [(a - b).length for a, b in zip(posed, baseline)]
                moved = sum(distance > 1e-6 for distance in distances)
                maximum = max(distances, default=0.0)
                finite = all(math.isfinite(float(value)) for point in posed for value in point)
                total_tests += 1
                tests.append({
                    "axis": axis_name,
                    "angle_degrees": 20,
                    "vertices_moved": moved,
                    "max_displacement": round(float(maximum), 8),
                    "finite_coordinates": finite,
                })
                if not finite:
                    failures.append(f"{side}/{branch}/{axis_name}: coordenadas não finitas")
            if not any(test["vertices_moved"] > 0 for test in tests):
                failures.append(f"{side}/{branch}: nenhuma flexão deformou a malha")
            report_sides[side][branch] = {
                "bones": names,
                "segments": len(names),
                "rest_root_m": [round(float(v) * scale_to_m, 7) for v in root],
                "rest_tip_m": [round(float(v) * scale_to_m, 7) for v in tip],
                "chain_length_m": round(length * scale_to_m, 7),
                "flexion_tests": tests,
            }
            reset_pose(armature)

    return {
        "label": label,
        "kind": kind,
        "bone_count": len(armature.data.bones),
        "skinned_mesh_count": len(meshes),
        "vertices_baseline": len(baseline),
        "sides": report_sides,
        "tests": total_tests,
        "failures": failures,
    }


def main():
    args = parse_args()
    rigs = [
        inspect("girush_source", args.source, "girush", 0.01),
        inspect("innerscene_masculina", args.male, "innerscene", 1.0),
        inspect("innerscene_feminina", args.female, "innerscene", 1.0),
    ]
    report = {
        "purpose": "controlled_digit_chain_flexion_and_skin_response",
        "blender_version": bpy.app.version_string,
        "rigs": rigs,
        "total_tests": sum(rig["tests"] for rig in rigs),
        "passed": all(not rig["failures"] for rig in rigs),
        "interpretation": "Confirma resposta da malha à flexão conjunta de cada ramo. Comprimentos e posições de repouso são registrados em metros. Não determina por si só o eixo anatômico correto nem aprova mapeamento final entre rigs.",
        "candidate_semantics": {
            "thumb_candidate": "polegar, ainda sujeito à inspeção visual",
            "digit_a": "candidato ao indicador / finger2",
            "digit_b": "candidato ao médio / finger3",
            "digit_c": "candidato ao anelar / finger4",
            "digit_d": "candidato ao mínimo / finger5",
            "status": "candidatos espaciais, não mapeamento aprovado",
        },
    }
    output = Path(args.output).resolve()
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print("HAND_FLEXION_RESPONSE=" + json.dumps({
        "passed": report["passed"],
        "total_tests": report["total_tests"],
        "rigs": [{
            "label": rig["label"],
            "tests": rig["tests"],
            "failures": rig["failures"],
        } for rig in rigs],
    }, ensure_ascii=False))
    if not report["passed"] or report["total_tests"] != 90:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
