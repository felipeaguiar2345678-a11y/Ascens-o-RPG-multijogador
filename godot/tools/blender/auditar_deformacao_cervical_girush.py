"""Audita deformação real da malha em pescoço e cabeça Innerscene.
Somente leitura: importa os GLBs, aplica rotações locais controladas e mede vértices.
Não altera nem reexporta os assets originais.
"""
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Quaternion, Vector


def parse_args():
    raw = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    import argparse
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


def snapshot(meshes):
    depsgraph = bpy.context.evaluated_depsgraph_get()
    depsgraph.update()
    points = []
    for obj in meshes:
        evaluated = obj.evaluated_get(depsgraph)
        mesh = evaluated.to_mesh()
        try:
            points.extend(evaluated.matrix_world @ vertex.co for vertex in mesh.vertices)
        finally:
            evaluated.to_mesh_clear()
    return points


def inspect(label, path):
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

    bones = ["neck01", "neck02", "neck03", "head"]
    missing = [name for name in bones if armature.data.bones.get(name) is None]
    if missing:
        raise RuntimeError(f"{label}: ossos cervicais ausentes: {missing}")

    baseline = snapshot(meshes)
    if not baseline:
        raise RuntimeError(f"{label}: snapshot vazio")
    tests = []
    failures = []
    axes = {
        "local_x": Vector((1, 0, 0)),
        "local_y": Vector((0, 1, 0)),
        "local_z": Vector((0, 0, 1)),
    }

    for bone_name in bones:
        bone = armature.pose.bones[bone_name]
        for axis_name, axis in axes.items():
            for pose_bone in armature.pose.bones:
                pose_bone.rotation_mode = "QUATERNION"
                pose_bone.rotation_quaternion = Quaternion()
                pose_bone.location = Vector((0, 0, 0))
            angle = 20.0 if bone_name == "head" else 15.0
            bone.rotation_quaternion = Quaternion(axis, math.radians(angle))
            bpy.context.view_layer.update()
            posed = snapshot(meshes)
            if len(posed) != len(baseline):
                raise RuntimeError(f"{label}/{bone_name}: contagem de vértices mudou")
            distances = [(a - b).length for a, b in zip(posed, baseline)]
            moved = sum(distance > 1e-6 for distance in distances)
            max_displacement = max(distances, default=0.0)
            finite = all(math.isfinite(float(v)) for point in posed for v in point)
            record = {
                "bone": bone_name,
                "axis": axis_name,
                "angle_degrees": angle,
                "vertices_total": len(posed),
                "vertices_moved": moved,
                "max_displacement": round(float(max_displacement), 8),
                "finite_coordinates": finite,
            }
            tests.append(record)
            if not finite:
                failures.append(f"{bone_name}/{axis_name}: coordenadas não finitas")
            if moved == 0:
                failures.append(f"{bone_name}/{axis_name}: nenhum vértice deformado")

        for pose_bone in armature.pose.bones:
            pose_bone.rotation_quaternion = Quaternion()
            pose_bone.location = Vector((0, 0, 0))
        bpy.context.view_layer.update()

    return {
        "label": label,
        "file": str(path),
        "bone_count": len(armature.data.bones),
        "skinned_mesh_count": len(meshes),
        "vertices_baseline": len(baseline),
        "tests": tests,
        "failures": failures,
        "scope": "resposta real do skinning a rotações cervicais isoladas; não aprova anatomia visual, volume ou runtime Godot",
    }


def main():
    args = parse_args()
    rigs = [
        inspect("innerscene_masculina", args.male),
        inspect("innerscene_feminina", args.female),
    ]
    report = {
        "purpose": "cervical_head_skin_deformation_response",
        "blender_version": bpy.app.version_string,
        "rigs": rigs,
        "passed": all(not rig["failures"] for rig in rigs),
        "total_tests": sum(len(rig["tests"]) for rig in rigs),
    }
    output = Path(args.output).resolve()
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print("CERVICAL_SKIN_RESPONSE=" + json.dumps({
        "passed": report["passed"],
        "total_tests": report["total_tests"],
        "rigs": [{
            "label": rig["label"],
            "tests": len(rig["tests"]),
            "failures": rig["failures"],
        } for rig in rigs],
    }, ensure_ascii=False))
    if not report["passed"] or report["total_tests"] != 24:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
