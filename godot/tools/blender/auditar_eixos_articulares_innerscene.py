"""Audita referenciais locais e marcos articulares dos rigs Girush/Innerscene.

Nao altera nem salva os GLBs. Extrai eixos locais, vetores de ossos,
parentagem e marcos de repouso para orientar calibracao; nao escolhe
automaticamente eixo de flexao nem certifica anatomia visual.
"""
import argparse, json, math, sys
from pathlib import Path
import bpy
from mathutils import Vector

CHAINS = {
    "L": {
        "hip": ["Femur.L", "upperleg01.L", "upperleg02.L"],
        "knee": ["Tibia.L", "Tibia.L.001", "lowerleg01.L", "lowerleg02.L"],
        "ankle_foot": ["Foot.L", "Foot.L.001", "foot.L"],
    },
    "R": {
        "hip": ["Femur.R", "upperleg01.R", "upperleg02.R"],
        "knee": ["Tibia.R", "Tibia.R.001", "lowerleg01.R", "lowerleg02.R"],
        "ankle_foot": ["Foot.R", "Foot.R.001", "foot.R"],
    },
}
def cli():
    raw=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    p=argparse.ArgumentParser()
    p.add_argument("--source",required=True); p.add_argument("--male",required=True)
    p.add_argument("--female",required=True); p.add_argument("--output",required=True)
    return p.parse_args(raw)
def clear():
    bpy.ops.object.select_all(action="SELECT"); bpy.ops.object.delete(use_global=False)
    for col in (bpy.data.meshes,bpy.data.armatures,bpy.data.materials,bpy.data.actions):
        for x in list(col):
            if x.users==0: col.remove(x)
def vec(v): return [round(float(x),7) for x in v]
def inspect(label,path):
    clear(); bpy.ops.import_scene.gltf(filepath=str(Path(path).resolve()))
    arms=[o for o in bpy.context.scene.objects if o.type=="ARMATURE"]
    if len(arms)!=1: raise RuntimeError(f"{label}: armatures={len(arms)}")
    arm=arms[0]; bones=arm.data.bones
    rows={}
    for side,groups in CHAINS.items():
        rows[side]={}
        for group,names in groups.items():
            entries=[]
            for name in names:
                b=bones.get(name)
                if not b: continue
                m=b.matrix_local.to_3x3()
                head=arm.matrix_world @ b.head_local
                tail=arm.matrix_world @ b.tail_local
                entries.append({
                    "bone":name,"parent":b.parent.name if b.parent else None,
                    "connected":bool(b.use_connect),"length":round(float(b.length),7),
                    "head_world":vec(head),"tail_world":vec(tail),
                    "bone_direction_world":vec((tail-head).normalized()) if (tail-head).length>1e-8 else [0,0,0],
                    "local_axes_world":{"x":vec((arm.matrix_world.to_3x3() @ m.col[0]).normalized()),
                                        "y":vec((arm.matrix_world.to_3x3() @ m.col[1]).normalized()),
                                        "z":vec((arm.matrix_world.to_3x3() @ m.col[2]).normalized())},
                    "matrix_local_determinant":round(float(m.determinant()),7)
                })
            rows[side][group]=entries
    missing=[]
    if label=="girush_source":
        expected=["Femur.L","Femur.R","Tibia.L","Tibia.R","Tibia.L.001","Tibia.R.001","Foot.L","Foot.R","Foot.L.001","Foot.R.001"]
    else:
        expected=["upperleg01.L","upperleg01.R","upperleg02.L","upperleg02.R","lowerleg01.L","lowerleg01.R","lowerleg02.L","lowerleg02.R","foot.L","foot.R"]
    missing=[n for n in expected if not bones.get(n)]
    return {"label":label,"file":str(path),"bone_count":len(bones),"armature_world_matrix": [vec(row) for row in arm.matrix_world],
            "chains":rows,"missing_expected_bones":missing}
def main():
    a=cli()
    rigs=[inspect("girush_source",a.source),inspect("innerscene_masculina",a.male),inspect("innerscene_feminina",a.female)]
    report={"purpose":"local_axis_and_joint_landmark_inventory","blender_version":bpy.app.version_string,"rigs":rigs,
      "passed":all(not r["missing_expected_bones"] for r in rigs),
      "interpretation":"Inventory only: local axes are recorded as world-space directions from each rest matrix. This does not identify anatomical flexion axes or validate deformation/contact. Compare parent-child joint landmarks and confirm with controlled visual poses before retarget mapping."}
    out=Path(a.output).resolve(); out.parent.mkdir(parents=True,exist_ok=True)
    out.write_text(json.dumps(report,ensure_ascii=False,indent=2)+"\n",encoding="utf-8")
    print("ANATOMICAL_AXIS_AUDIT="+json.dumps({"passed":report["passed"],"rigs":[{"label":r["label"],"bones":r["bone_count"],"missing":r["missing_expected_bones"]} for r in rigs]}))
    if not report["passed"]: raise SystemExit(1)
if __name__=="__main__": main()
