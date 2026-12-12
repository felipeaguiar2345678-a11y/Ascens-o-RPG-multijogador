"""Extrai rest-pose e hierarquia dos rigs GLB sem modificar os assets."""
import argparse
import json
from pathlib import Path
import bpy

def parse_args():
    raw = __import__("sys").argv
    raw = raw[raw.index("--") + 1:] if "--" in raw else []
    p = argparse.ArgumentParser()
    p.add_argument("--source", required=True)
    p.add_argument("--male", required=True)
    p.add_argument("--female", required=True)
    p.add_argument("--output", required=True)
    return p.parse_args(raw)

def clean_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for datablocks in (bpy.data.meshes, bpy.data.armatures, bpy.data.materials, bpy.data.actions):
        for datablock in list(datablocks):
            if datablock.users == 0:
                datablocks.remove(datablock)

def inspect(label, path):
    clean_scene()
    bpy.ops.import_scene.gltf(filepath=str(Path(path).resolve()))
    armatures = [o for o in bpy.context.scene.objects if o.type == "ARMATURE"]
    if len(armatures) != 1:
        raise RuntimeError(f"{label}: esperado 1 armature, encontrado {len(armatures)}")
    arm = armatures[0]
    bones = []
    for bone in arm.data.bones:
        bones.append({
            "name": bone.name,
            "parent": bone.parent.name if bone.parent else None,
            "deform": bool(bone.use_deform),
            "head_local": [round(float(v), 6) for v in bone.head_local],
            "tail_local": [round(float(v), 6) for v in bone.tail_local],
            "length": round(float(bone.length), 6),
            "matrix_local": [[round(float(v), 7) for v in row] for row in bone.matrix_local],
        })
    meshes = []
    for obj in bpy.context.scene.objects:
        if obj.type != "MESH":
            continue
        arm_mods = [m.object.name for m in obj.modifiers if m.type == "ARMATURE" and m.object]
        meshes.append({
            "name": obj.name,
            "vertices": len(obj.data.vertices),
            "armature_modifiers": arm_mods,
            "vertex_groups": [g.name for g in obj.vertex_groups],
        })
    return {
        "label": label, "file": str(path), "armature": arm.name,
        "armature_world_matrix": [[round(float(v), 7) for v in row] for row in arm.matrix_world],
        "bone_count": len(bones), "bones": bones, "meshes": meshes,
        "actions": [{"name": a.name, "frame_range": [float(a.frame_range[0]), float(a.frame_range[1])]} for a in bpy.data.actions],
    }

def main():
    a = parse_args()
    result = {
        "blender_version": bpy.app.version_string,
        "coordinate_note": "head_local, tail_local and matrix_local are in armature-local rest pose; world matrix is reported separately.",
        "rigs": [
            inspect("girush_source", a.source),
            inspect("innerscene_masculina", a.male),
            inspect("innerscene_feminina", a.female),
        ],
    }
    out = Path(a.output).resolve()
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(result, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print("REST_POSE_AUDIT=" + json.dumps({
        "blender": result["blender_version"],
        "rigs": [{"label": r["label"], "bones": r["bone_count"], "meshes": len(r["meshes"])} for r in result["rigs"]],
    }))

if __name__ == "__main__":
    main()
