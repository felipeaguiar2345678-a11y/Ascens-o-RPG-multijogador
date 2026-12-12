"""Auditoria isolada de resposta do skinning em cada osso digital."""
import argparse, json, math, sys
from pathlib import Path
import bpy
from mathutils import Quaternion, Vector

CHAINS = {
 "girush": {
  "L":{"polegar":["hand002.L","hand003.L","hand004.L"],"a":["hand005.L","hand007.L","hand008.L"],"b":["hand009.L","hand010.L","hand011.L"],"c":["hand012.L","hand013.L","hand014.L"],"d":["hand015.L","hand016.L","hand017.L"]},
  "R":{"polegar":["hand002.R","hand003.R","hand004.R"],"a":["hand005.R","hand007.R","hand008.R"],"b":["hand009.R","hand010.R","hand011.R"],"c":["hand012.R","hand013.R","hand014.R"],"d":["hand015.R","hand016.R","hand017.R"]}},
 "innerscene": {
  "L":{"polegar":["finger1-1.L","finger1-2.L","finger1-3.L"],"a":["metacarpal1.L","finger2-1.L","finger2-2.L","finger2-3.L"],"b":["metacarpal2.L","finger3-1.L","finger3-2.L","finger3-3.L"],"c":["metacarpal3.L","finger4-1.L","finger4-2.L","finger4-3.L"],"d":["metacarpal4.L","finger5-1.L","finger5-2.L","finger5-3.L"]},
  "R":{"polegar":["finger1-1.R","finger1-2.R","finger1-3.R"],"a":["metacarpal1.R","finger2-1.R","finger2-2.R","finger2-3.R"],"b":["metacarpal2.R","finger3-1.R","finger3-2.R","finger3-3.R"],"c":["metacarpal3.R","finger4-1.R","finger4-2.R","finger4-3.R"],"d":["metacarpal4.R","finger5-1.R","finger5-2.R","finger5-3.R"]}}
}
AXES={"local_x":Vector((1,0,0)),"local_y":Vector((0,1,0)),"local_z":Vector((0,0,1))}
def args():
 p=argparse.ArgumentParser()
 for x in ("source","male","female","output"): p.add_argument("--"+x,required=True)
 raw=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
 return p.parse_args(raw)
def clear():
 bpy.ops.object.select_all(action="SELECT"); bpy.ops.object.delete(use_global=False)
 for c in (bpy.data.meshes,bpy.data.armatures,bpy.data.materials,bpy.data.actions):
  for x in list(c):
   if x.users==0:c.remove(x)
def reset(arm):
 for b in arm.pose.bones:
  b.rotation_mode="QUATERNION"; b.rotation_quaternion=Quaternion(); b.location=Vector((0,0,0))
 bpy.context.view_layer.update()
def snap(meshes):
 dg=bpy.context.evaluated_depsgraph_get(); dg.update(); out=[]
 for obj in meshes:
  ev=obj.evaluated_get(dg); me=ev.to_mesh()
  try: out.extend(ev.matrix_world @ v.co for v in me.vertices)
  finally: ev.to_mesh_clear()
 return out
def audit(label,path,kind,scale):
 clear(); bpy.ops.import_scene.gltf(filepath=str(Path(path).resolve()))
 arms=[o for o in bpy.context.scene.objects if o.type=="ARMATURE"]
 if len(arms)!=1: raise RuntimeError(f"{label}: armatures={len(arms)}")
 arm=arms[0]; meshes=[o for o in bpy.context.scene.objects if o.type=="MESH" and any(m.type=="ARMATURE" and m.object==arm for m in o.modifiers)]
 if not meshes: raise RuntimeError(label+": no skinned meshes")
 reset(arm); base=snap(meshes); sides={}; missing=[]; nonfinite=[]; gaps=[]; tests=0
 for side,branches in CHAINS[kind].items():
  sides[side]={}
  for branch,names in branches.items():
   sides[side][branch]=[]
   for idx,name in enumerate(names):
    bone=arm.data.bones.get(name)
    if bone is None: missing.append(name); continue
    samples=[]
    for axis_name,axis in AXES.items():
     reset(arm); pb=arm.pose.bones[name]; pb.rotation_mode="QUATERNION"; pb.rotation_quaternion=Quaternion(axis,math.radians(15))
     bpy.context.view_layer.update(); posed=snap(meshes)
     if len(posed)!=len(base): raise RuntimeError(f"{label}/{name}: vertex count changed")
     ds=[(a-b).length for a,b in zip(posed,base)]
     moved=sum(d>1e-6 for d in ds); mx=max(ds,default=0.0)
     finite=all(math.isfinite(float(v)) for p in posed for v in p)
     if not finite: nonfinite.append(name+"/"+axis_name)
     samples.append({"axis":axis_name,"angle_degrees":15,"vertices_moved":moved,"max_displacement_m":round(mx*scale,8),"finite":finite}); tests+=1
    responsive=[x for x in samples if x["vertices_moved"]>0]
    if not responsive:gaps.append(name)
    best=max(samples,key=lambda x:x["vertices_moved"])
    sides[side][branch].append({"bone":name,"segment_index":idx,"parent":bone.parent.name if bone.parent else None,"rest_length_m":round(bone.length*scale,7),"responsive_axes":[x["axis"] for x in responsive],"strongest_response_axis":best["axis"],"axes":samples})
 reset(arm)
 return {"label":label,"bone_count":len(arm.data.bones),"skinned_meshes":len(meshes),"vertices":len(base),"tests":tests,"missing_bones":missing,"non_finite":nonfinite,"deformation_gaps":gaps,"sides":sides}
def main():
 a=args(); rigs=[audit("girush_source",a.source,"girush",.01),audit("innerscene_masculina",a.male,"innerscene",1),audit("innerscene_feminina",a.female,"innerscene",1)]
 total=sum(r["tests"] for r in rigs); missing=sum(len(r["missing_bones"]) for r in rigs); nf=sum(len(r["non_finite"]) for r in rigs); gaps=sum(len(r["deformation_gaps"]) for r in rigs)
 report={"purpose":"isolated_digit_joint_skin_response","blender":bpy.app.version_string,"angle_degrees":15,"axes":list(AXES),"rigs":rigs,"total_tests":total,"audit_completed":total==318 and missing==0 and nf==0,"summary":{"missing_bones":missing,"non_finite_tests":nf,"bones_without_any_axis_response":gaps},"interpretation":"Each digital bone rotated alone in local X/Y/Z with reset between tests. Strongest response axis is a mesh displacement measurement, not an anatomical conclusion. Gaps are reported for review. This does not approve finger identity, anatomy, volume, collisions, grip or visual quality."}
 out=Path(a.output); out.parent.mkdir(parents=True,exist_ok=True); out.write_text(json.dumps(report,ensure_ascii=False,indent=2)+"\n",encoding="utf-8")
 print("HAND_JOINT_ISOLATED_AUDIT="+json.dumps({"audit_completed":report["audit_completed"],"total_tests":total,"summary":report["summary"],"rigs":[{"label":r["label"],"tests":r["tests"],"missing":r["missing_bones"],"gaps":r["deformation_gaps"]} for r in rigs]},ensure_ascii=False))
 if not report["audit_completed"]: raise SystemExit(1)
if __name__=="__main__":main()
