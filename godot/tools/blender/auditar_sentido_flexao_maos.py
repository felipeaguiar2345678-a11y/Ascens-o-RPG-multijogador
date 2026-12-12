"""Auditoria de sentido de flexao: mede se a deformacao ponderada por osso aponta para a palma."""
import argparse,json,math,sys
from pathlib import Path
import bpy
from mathutils import Quaternion,Vector

CHAINS={
 "girush":{"L":{"thumb":["hand002.L","hand003.L","hand004.L"],"a":["hand005.L","hand007.L","hand008.L"],"b":["hand009.L","hand010.L","hand011.L"],"c":["hand012.L","hand013.L","hand014.L"],"d":["hand015.L","hand016.L","hand017.L"]},"R":{"thumb":["hand002.R","hand003.R","hand004.R"],"a":["hand005.R","hand007.R","hand008.R"],"b":["hand009.R","hand010.R","hand011.R"],"c":["hand012.R","hand013.R","hand014.R"],"d":["hand015.R","hand016.R","hand017.R"]}},
 "innerscene":{"L":{"thumb":["finger1-1.L","finger1-2.L","finger1-3.L"],"a":["metacarpal1.L","finger2-1.L","finger2-2.L","finger2-3.L"],"b":["metacarpal2.L","finger3-1.L","finger3-2.L","finger3-3.L"],"c":["metacarpal3.L","finger4-1.L","finger4-2.L","finger4-3.L"],"d":["metacarpal4.L","finger5-1.L","finger5-2.L","finger5-3.L"]},"R":{"thumb":["finger1-1.R","finger1-2.R","finger1-3.R"],"a":["metacarpal1.R","finger2-1.R","finger2-2.R","finger2-3.R"],"b":["metacarpal2.R","finger3-1.R","finger3-2.R","finger3-3.R"],"c":["metacarpal3.R","finger4-1.R","finger4-2.R","finger4-3.R"],"d":["metacarpal4.R","finger5-1.R","finger5-2.R","finger5-3.R"]}}}
AXES={"local_x":Vector((1,0,0)),"local_z":Vector((0,0,1))}
def parse():
 p=argparse.ArgumentParser()
 for k in ("source","male","female","output"):p.add_argument("--"+k,required=True)
 return p.parse_args(sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else [])
def clear():
 bpy.ops.object.select_all(action="SELECT");bpy.ops.object.delete(use_global=False)
def reset(arm):
 for p in arm.pose.bones:p.rotation_mode="QUATERNION";p.rotation_quaternion=Quaternion((1.0,0.0,0.0,0.0));p.location=Vector((0.0,0.0,0.0))
 bpy.context.view_layer.update()
def palm_center(arm,kind,side):
 names=CHAINS[kind][side]
 roots=[]
 for branch,bones in names.items():
  root=arm.data.bones.get(bones[0])
  if root: roots.append(root.head_local.copy())
 wrist=arm.data.bones.get(("hand001." if kind=="girush" else "wrist.")+side)
 if wrist: roots.append(wrist.head_local.copy())
 return sum(roots,Vector((0.0,0.0,0.0)))/max(1,len(roots))
def get_mesh_data(meshes,arm):
 data=[]
 for obj in meshes:
  groups={g.index:g.name for g in obj.vertex_groups}
  base=[obj.matrix_world @ v.co for v in obj.data.vertices]
  weights={}
  for v in obj.data.vertices:
   for g in v.groups:
    name=groups.get(g.group)
    if name:weights.setdefault(name,[]).append((v.index,float(g.weight)))
  data.append((obj,base,weights))
 return data
def weighted_delta(meshdata,bone_name):
 dg=bpy.context.evaluated_depsgraph_get();dg.update()
 accum=Vector();total=0.0; moved=0
 for obj,base,weights in meshdata:
  entries=weights.get(bone_name,[])
  if not entries:continue
  ev=obj.evaluated_get(dg);me=ev.to_mesh()
  try:
   for idx,w in entries:
    delta=(ev.matrix_world @ me.vertices[idx].co)-base[idx]
    accum+=delta*w;total+=w
    if delta.length>1e-7:moved+=1
  finally:ev.to_mesh_clear()
 return (accum/total if total else Vector()),total,moved
def run(label,path,kind,scale):
 clear();bpy.ops.import_scene.gltf(filepath=str(Path(path).resolve()))
 arms=[o for o in bpy.context.scene.objects if o.type=="ARMATURE"]
 if len(arms)!=1:raise RuntimeError(label+": armature count "+str(len(arms)))
 arm=arms[0];meshes=[o for o in bpy.context.scene.objects if o.type=="MESH" and any(m.type=="ARMATURE" and m.object==arm for m in o.modifiers)]
 if not meshes:raise RuntimeError(label+": no skinned mesh")
 md=get_mesh_data(meshes,arm);out={};missing=[];cases=0
 for side,branches in CHAINS[kind].items():
  center=palm_center(arm,kind,side);out[side]={}
  for branch,names in branches.items():
   out[side][branch]=[]
   for name in names:
    bone=arm.data.bones.get(name)
    if not bone:missing.append(name);continue
    # Vector from joint toward palm, projected onto plane perpendicular to bone.
    to_palm=center-bone.head_local
    longitudinal=(bone.tail_local-bone.head_local).normalized()
    palm_vec=to_palm-longitudinal*to_palm.dot(longitudinal)
    if palm_vec.length<1e-8:palm_vec=to_palm
    if palm_vec.length>1e-8:palm_vec.normalize()
    pb=arm.pose.bones[name];base_matrix=bone.matrix_local.to_3x3()
    axes=[]
    for axis_name,axis_local in AXES.items():
     for sign in (-1,1):
      reset(arm);pb=arm.pose.bones[name];pb.rotation_mode="QUATERNION"
      pb.rotation_quaternion=Quaternion(axis_local,math.radians(15*sign))
      bpy.context.view_layer.update()
      delta,total,moved=weighted_delta(md,name)
      score=delta.dot(palm_vec) if palm_vec.length else 0.0
      # Local axis expressed in armature rest space, for interpretation.
      axis_rest=(base_matrix @ axis_local).normalized()
      axes.append({"axis":axis_name,"sign":sign,"weighted_delta_toward_palm_m":round(score*scale,9),"weighted_delta_length_m":round(delta.length*scale,9),"weighted_vertices":round(total,3),"vertices_moved":moved,"axis_rest_space":[round(v,5) for v in axis_rest]})
      cases+=1
    best=max(axes,key=lambda x:x["weighted_delta_toward_palm_m"])
    out[side][branch].append({"bone":name,"parent":bone.parent.name if bone.parent else None,"rest_head":[round(v*scale,6) for v in bone.head_local],"rest_tail":[round(v*scale,6) for v in bone.tail_local],"palm_direction_armature":[round(v,6) for v in palm_vec],"best_toward_palm":best,"all_candidates":axes})
 reset(arm)
 return {"label":label,"kind":kind,"bones":sum(len(v) for s in out.values() for v in s.values()),"cases":cases,"missing":missing,"sides":out}
def main():
 a=parse();rigs=[run("girush_source",a.source,"girush",.01),run("innerscene_masculina",a.male,"innerscene",1),run("innerscene_feminina",a.female,"innerscene",1)]
 n=sum(x["cases"] for x in rigs);missing=sum(len(x["missing"]) for x in rigs)
 report={"purpose":"palm_directed_flexion_candidate_audit","blender":bpy.app.version_string,"rotation_degrees":15,"axes":["local_x","local_z"],"signs":[-1,1],"total_cases":n,"missing_bones":missing,"completed":n==424 and missing==0,"rigs":rigs,"interpretation":"Scores are weighted vertex displacement projected toward an estimated palm direction. Positive score is a flexion-direction candidate only; local rest orientation, geometry and rendered poses must still be reviewed. It is not final anatomical approval."}
 p=Path(a.output);p.parent.mkdir(parents=True,exist_ok=True);p.write_text(json.dumps(report,indent=2,ensure_ascii=False)+"\n")
 print("PALM_FLEXION_AUDIT="+json.dumps({"completed":report["completed"],"cases":n,"missing":missing},ensure_ascii=False))
 if not report["completed"]:raise SystemExit(1)
if __name__=="__main__":main()
