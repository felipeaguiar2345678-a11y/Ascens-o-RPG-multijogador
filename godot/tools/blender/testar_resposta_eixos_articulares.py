"""Controlled skinning response for local X/Y/Z joint rotations.
Reports displacement in imported Blender scene units; does not select anatomical flexion axes.
"""
import argparse, json, math, sys
from pathlib import Path
import bpy
from mathutils import Quaternion, Vector

RIGS = {
 "girush_source": {
  "L":{"hip":["Femur.L"],"knee":["Tibia.L","Tibia.L.001"],"ankle_foot":["Foot.L","Foot.L.001"]},
  "R":{"hip":["Femur.R"],"knee":["Tibia.R","Tibia.R.001"],"ankle_foot":["Foot.R","Foot.R.001"]}},
 "innerscene_masculina": {
  "L":{"hip":["upperleg01.L","upperleg02.L"],"knee":["lowerleg01.L","lowerleg02.L"],"ankle_foot":["foot.L"]},
  "R":{"hip":["upperleg01.R","upperleg02.R"],"knee":["lowerleg01.R","lowerleg02.R"],"ankle_foot":["foot.R"]}},
 "innerscene_feminina": {
  "L":{"hip":["upperleg01.L","upperleg02.L"],"knee":["lowerleg01.L","lowerleg02.L"],"ankle_foot":["foot.L"]},
  "R":{"hip":["upperleg01.R","upperleg02.R"],"knee":["lowerleg01.R","lowerleg02.R"],"ankle_foot":["foot.R"]}}
}
AXES={"local_x":Vector((1,0,0)),"local_y":Vector((0,1,0)),"local_z":Vector((0,0,1))}

def cli():
 raw=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
 p=argparse.ArgumentParser()
 p.add_argument("--source",required=True); p.add_argument("--male",required=True)
 p.add_argument("--female",required=True); p.add_argument("--output",required=True)
 p.add_argument("--angle-deg",type=float,default=25.0)
 return p.parse_args(raw)

def clear_scene():
 bpy.ops.object.select_all(action="SELECT"); bpy.ops.object.delete(use_global=False)
 for col in (bpy.data.meshes,bpy.data.armatures,bpy.data.materials,bpy.data.actions):
  for x in list(col):
   if x.users==0: col.remove(x)

def get_meshes(arm):
 meshes=[o for o in bpy.context.scene.objects if o.type=="MESH" and
         any(m.type=="ARMATURE" and m.object==arm for m in o.modifiers)]
 if not meshes: raise RuntimeError("No skinned meshes linked to armature")
 return meshes

def evaluated_vertices(meshes):
 deps=bpy.context.evaluated_depsgraph_get(); coords=[]
 for obj in meshes:
  ev=obj.evaluated_get(deps); mesh=ev.to_mesh(); matrix=ev.matrix_world
  coords.extend([matrix @ v.co for v in mesh.vertices])
  ev.to_mesh_clear()
 return coords

def measure(before,after):
 if len(before)!=len(after): raise RuntimeError("Vertex count changed")
 moved=[]; maxd=0.0; total=0.0; finite=True
 for a,b in zip(before,after):
  dist=(b-a).length
  if dist>1e-7: moved.append(dist)
  maxd=max(maxd,dist); total+=dist
  finite=finite and all(math.isfinite(float(c)) for c in b)
 return {"vertex_count":len(before),"moved_vertices":len(moved),
  "moved_fraction":round(len(moved)/max(1,len(before)),6),
  "max_displacement_scene_units":round(maxd,7),
  "mean_displacement_all_vertices_scene_units":round(total/max(1,len(before)),7),
  "finite_coordinates":finite}

def reset_pose(arm):
 for pb in arm.pose.bones:
  pb.location=(0,0,0); pb.rotation_mode="QUATERNION"
  pb.rotation_quaternion=(1,0,0,0); pb.scale=(1,1,1)
 bpy.context.view_layer.update()

def inspect(label,path,angle):
 clear_scene(); bpy.ops.import_scene.gltf(filepath=str(Path(path).resolve()))
 arms=[o for o in bpy.context.scene.objects if o.type=="ARMATURE"]
 if len(arms)!=1: raise RuntimeError(f"{label}: armatures={len(arms)}")
 arm=arms[0]; meshes=get_meshes(arm); reset_pose(arm)
 baseline=evaluated_vertices(meshes); rows=[]; missing=[]
 for side,groups in RIGS[label].items():
  for chain,names in groups.items():
   for name in names:
    if arm.pose.bones.get(name) is None:
     missing.append(name); continue
    for axis_name,axis in AXES.items():
     reset_pose(arm); pb=arm.pose.bones[name]
     pb.rotation_mode="QUATERNION"
     pb.rotation_quaternion=Quaternion(axis,math.radians(angle))
     bpy.context.view_layer.update()
     rows.append({"side":side,"chain":chain,"bone":name,"test_axis":axis_name,
      "angle_deg":angle,"response":measure(baseline,evaluated_vertices(meshes))})
 reset_pose(arm)
 return {"label":label,"bone_count":len(arm.data.bones),"skinned_mesh_count":len(meshes),
  "vertex_count":len(baseline),"missing_bones":sorted(set(missing)),"tests":rows}

def main():
 a=cli()
 rigs=[inspect("girush_source",a.source,a.angle_deg),
       inspect("innerscene_masculina",a.male,a.angle_deg),
       inspect("innerscene_feminina",a.female,a.angle_deg)]
 tests=[t for r in rigs for t in r["tests"]]
 passed=all(not r["missing_bones"] for r in rigs) and bool(tests) and all(t["response"]["finite_coordinates"] for t in tests)
 report={"purpose":"controlled_joint_skinning_axis_response","blender_version":bpy.app.version_string,
  "angle_deg":a.angle_deg,"rigs":rigs,"passed":passed,
  "interpretation":"Structural response only: measures displacement in imported Blender scene units for isolated local X/Y/Z rotations. Source and target GLBs use different effective scales, so these values must not be compared as meters. Does not identify anatomical flexion axis, prove natural deformation, ground contact, volume preservation, or runtime retarget quality."}
 out=Path(a.output).resolve(); out.parent.mkdir(parents=True,exist_ok=True)
 out.write_text(json.dumps(report,ensure_ascii=False,indent=2)+"\n",encoding="utf-8")
 print("JOINT_SKINNING_AXIS_TEST="+json.dumps({"passed":passed,
  "rigs":[{"label":r["label"],"bones":r["bone_count"],"meshes":r["skinned_mesh_count"],
  "vertices":r["vertex_count"],"missing":r["missing_bones"],"tests":len(r["tests"])} for r in rigs]}))
 if not passed: raise SystemExit(1)

if __name__=="__main__": main()
