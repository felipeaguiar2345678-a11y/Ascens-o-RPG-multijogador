"""Inventario anatomico espacial das cadeias superiores Girush/Innerscene.
Somente leitura: importa GLBs e reporta hierarquia, comprimentos e offsets de articulacao.
Nao atribui equivalencias anatomicas nem modifica/salva os assets.
"""
import argparse
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

SOURCE = {
    "clavicula": ["Clavicle.L", "Clavicle.R"],
    "braco": ["Humerus.L", "HumerusRoll.L", "Humerus.R", "HumerusRoll.R"],
    "antebraco": ["LowerArm.L", "LowerArm.L.001", "LowerArm.R", "LowerArm.R.001"],
}
TARGET = {
    "clavicula": ["clavicle.L", "clavicle.R"],
    "braco": ["upperarm01.L", "upperarm02.L", "upperarm01.R", "upperarm02.R"],
    "antebraco": ["lowerarm01.L", "lowerarm02.L", "lowerarm01.R", "lowerarm02.R"],
}
SCALE = {"girush": 0.01, "innerscene_masculina": 1.0, "innerscene_feminina": 1.0}

def arguments():
    raw = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--source", required=True)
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

def vec(v, scale):
    return [round(float(x) * scale, 7) for x in v]

def inspect(label, path):
    clear_scene()
    bpy.ops.import_scene.gltf(filepath=str(Path(path).resolve()))
    arms = [o for o in bpy.context.scene.objects if o.type == "ARMATURE"]
    if len(arms) != 1:
        raise RuntimeError(f"{label}: esperado 1 armature, encontrados {len(arms)}")
    arm = arms[0]
    scale = SCALE[label]
    groups = SOURCE if label == "girush" else TARGET
    bones = arm.data.bones
    missing = [n for names in groups.values() for n in names if bones.get(n) is None]
    if missing:
        raise RuntimeError(f"{label}: ossos ausentes: {missing}")
    result = {"label": label, "file": str(path), "bone_count": len(bones), "chains": {}, "shoulder_joints": {}}
    for group, names in groups.items():
        records = []
        for name in names:
            bone = bones[name]
            parent = bone.parent
            gap = (bone.head_local - parent.tail_local).length * scale if parent else None
            records.append({
                "name": name,
                "parent": parent.name if parent else None,
                "connected": bool(bone.use_connect),
                "length_m": round(float(bone.length) * scale, 7),
                "head_m": vec(bone.head_local, scale),
                "tail_m": vec(bone.tail_local, scale),
                "parent_tail_to_head_gap_m": round(float(gap), 7) if gap is not None else None,
            })
        result["chains"][group] = records
    side_suffixes = ("L", "R")
    for side in side_suffixes:
        clav = ("Clavicle." if label == "girush" else "clavicle.") + side
        hum = ("Humerus." if label == "girush" else "upperarm01.") + side
        cb, hb = bones[clav], bones[hum]
        result["shoulder_joints"][side] = {
            "clavicle_tail_m": vec(cb.tail_local, scale),
            "humerus_head_m": vec(hb.head_local, scale),
            "gap_m": round(float((cb.tail_local - hb.head_local).length) * scale, 7),
            "same_parent": cb.parent == hb.parent,
            "humerus_parent": hb.parent.name if hb.parent else None,
        }
    return result

def main():
    a = arguments()
    rigs = [
        inspect("girush", a.source),
        inspect("innerscene_masculina", a.male),
        inspect("innerscene_feminina", a.female),
    ]
    report = {
        "passed": True,
        "scope": "read_only_upper_limb_hierarchy_rest_lengths_joint_offsets; no_semantic_mapping_approval",
        "units": "all lengths and coordinates normalized to meters; Girush armature coordinates multiplied by 0.01",
        "rigs": rigs,
        "decision": "Do not finalize HumerusRoll or LowerArm.001 mapping until segment roles and posed skin deformation are separately validated."
    }
    out = Path(a.output)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(report, indent=2), encoding="utf-8")
    print("UPPER_LIMB_SPATIAL_AUDIT: PASS (3 rigs inventoried; mapping not auto-approved)")
    for rig in rigs:
        print(rig["label"], "bones=", rig["bone_count"])
        for group, records in rig["chains"].items():
            print(" ", group, [(x["name"], x["parent"], x["length_m"], x["parent_tail_to_head_gap_m"]) for x in records])

if __name__ == "__main__":
    main()
