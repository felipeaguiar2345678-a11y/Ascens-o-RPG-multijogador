"""Inventário anatômico espacial das cinco cadeias digitais Girush/Innerscene.
Somente leitura: extrai hierarquia, marcos e comprimentos em repouso; não aprova
identidade de dedos nem altera os GLBs.
"""
import argparse, json, sys
from pathlib import Path
import bpy
from mathutils import Vector

DIGITS = {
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

def args():
    raw = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    p=argparse.ArgumentParser()
    p.add_argument("--source",required=True); p.add_argument("--male",required=True)
    p.add_argument("--female",required=True); p.add_argument("--output",required=True)
    return p.parse_args(raw)

def clear():
    bpy.ops.object.select_all(action="SELECT"); bpy.ops.object.delete(use_global=False)
    for collection in (bpy.data.meshes,bpy.data.armatures,bpy.data.materials,bpy.data.actions):
        for item in list(collection):
            if item.users==0: collection.remove(item)

def v3(v): return [round(float(x),7) for x in v]

def inspect(label,path,kind):
    clear()
    bpy.ops.import_scene.gltf(filepath=str(Path(path).resolve()))
    arms=[o for o in bpy.context.scene.objects if o.type=="ARMATURE"]
    if len(arms)!=1: raise RuntimeError(f"{label}: armatures={len(arms)}")
    arm=arms[0]; bones=arm.data.bones
    sides={}
    missing=[]
    for side,groups in DIGITS[kind].items():
        wrist_name=("hand001."+side) if kind=="girush" else ("wrist."+side)
        wrist=bones.get(wrist_name)
        if wrist is None: missing.append(wrist_name)
        sides[side]={"wrist":None if wrist is None else {
            "bone":wrist_name,"parent":wrist.parent.name if wrist.parent else None,
            "head_world":v3(arm.matrix_world @ wrist.head_local),
            "tail_world":v3(arm.matrix_world @ wrist.tail_local),
            "length":round(float(wrist.length),7)
        },"digits":{}}
        for label_digit,names in groups.items():
            entries=[]
            for name in names:
                b=bones.get(name)
                if b is None:
                    missing.append(name); continue
                head=arm.matrix_world @ b.head_local
                tail=arm.matrix_world @ b.tail_local
                entries.append({
                    "bone":name,"parent":b.parent.name if b.parent else None,
                    "connected":bool(b.use_connect),"length":round(float(b.length),7),
                    "head_world":v3(head),"tail_world":v3(tail),
                    "direction_world":v3((tail-head).normalized()) if (tail-head).length>1e-8 else [0,0,0]
                })
            sides[side]["digits"][label_digit]=entries
    return {"label":label,"kind":kind,"file":str(path),"bone_count":len(bones),
            "sides":sides,"missing_bones":sorted(set(missing))}

def main():
    a=args()
    rigs=[
        inspect("girush_source",a.source,"girush"),
        inspect("innerscene_masculina",a.male,"innerscene"),
        inspect("innerscene_feminina",a.female,"innerscene")
    ]
    report={
        "purpose":"hand_digit_rest_pose_spatial_inventory",
        "blender_version":bpy.app.version_string,
        "rigs":rigs,
        "passed":all(not r["missing_bones"] for r in rigs),
        "interpretation":"Rest-pose inventory only. Candidate digit identities must be resolved from world-space positions, controlled digit flexion and mesh deformation. Girush has three-bone branches while Innerscene includes metacarpals on four digits; do not force one-to-one bone mapping."
    }
    out=Path(a.output).resolve(); out.parent.mkdir(parents=True,exist_ok=True)
    out.write_text(json.dumps(report,ensure_ascii=False,indent=2)+"\n",encoding="utf-8")
    print("HAND_DIGIT_SPATIAL_AUDIT="+json.dumps({
        "passed":report["passed"],
        "rigs":[{"label":r["label"],"bones":r["bone_count"],"missing":r["missing_bones"],
                 "digit_chains":sum(len(x["digits"]) for x in r["sides"].values())} for r in rigs]
    },ensure_ascii=False))
    if not report["passed"]: raise SystemExit(1)

if __name__=="__main__": main()
