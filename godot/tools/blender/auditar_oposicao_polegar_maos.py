"""Auditoria exploratoria de oposicao do polegar; nao altera os GLBs."""
import argparse,json,math,sys
from pathlib import Path
import bpy
from mathutils import Quaternion,Vector
RIGS=[("girush_source","girush","hand002."),("innerscene_masculina","innerscene","finger1-1."),("innerscene_feminina","innerscene","finger1-1.")]
AXES={"local_x":Vector((1,0,0)),"local_y":Vector((0,1,0)),"local_z":Vector((0,0,1))}
DEGREES=(10,20,30)
def parse():
 p=argparse.ArgumentParser()
 for k in ("source","male","female","output"):p.add_argument("--"+k,required=True)
 return p.parse_args(sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else [])
def clear():
 bpy.ops.object.select_all(action="SELECT");bpy.ops.object.delete(use_global=False)
def reset(arm):
 for b in arm.pose.bones:
  b.rotation_mode="QUATERNION";b.rotation_quaternion=Quaternion((1,0,0,0));b.location=Vector((0,0,0))
 bpy.context.view_layer.update()
def meshes_for(arm):
 m=[o for o in bpy.context.scene.objects if o.type=="MESH" and any(x.type=="ARMATURE" and x.object==arm for x in o.modifiers)]
 if not m:raise RuntimeError("malha skinnada ausente")
 return m
def positions(meshes):
 dg=bpy.context.evaluated_depsgraph_get();dg.update();out=[]
 for obj in meshes:
  ev=obj.evaluated_get(dg);me=ev.to_mesh()
  try:out.append([ev.matrix_world@v.co for v in me.vertices])
  finally:ev.to_mesh_clear()
 return out
def weighted_delta(meshes,before,bone_name):
 dg=bpy.context.evaluated_depsgraph_get();dg.update();acc=Vector((0,0,0));total=0.;moved=0
 for obj,base in zip(meshes,before):
  groups={g.index:g.name for g in obj.vertex_groups};weights=[]
  for v in obj.data.vertices:
   weights.append(next((a.weight for a in v.groups if groups.get(a.group)==bone_name),0.))
  ev=obj.evaluated_get(dg);me=ev.to_mesh()
  try:
   for i,w in enumerate(weights):
    if w<=.02:continue
    delta=(ev.matrix_world@me.vertices[i].co)-base[i];acc+=delta*w;total+=w
    if delta.length>1e-7:moved+=1
  finally:ev.to_mesh_clear()
 return (acc/total if total else Vector((0,0,0))),total,moved
def run(label,path,kind,prefix,scale):
 clear();bpy.ops.import_scene.gltf(filepath=str(Path(path).resolve()))
 arms=[o for o in bpy.context.scene.objects if o.type=="ARMATURE"]
 if len(arms)!=1:raise RuntimeError(label+": armature unica ausente")
 arm=arms[0];meshes=meshes_for(arm);sides={}
 for side in ("L","R"):
  thumb_name=prefix+side;index_name=("hand005." if kind=="girush" else "metacarpal1.")+side
  thumb=arm.data.bones.get(thumb_name);index=arm.data.bones.get(index_name)
  if thumb is None or index is None:raise RuntimeError(label+": raiz do polegar/indicador ausente")
  target=(arm.matrix_world.to_3x3()@(index.head_local-thumb.head_local)).normalized()
  candidates=[];rest=thumb.matrix_local.to_3x3()
  for axis_name,axis in AXES.items():
   for sign in (-1,1):
    for deg in DEGREES:
     reset(arm);before=positions(meshes);pb=arm.pose.bones[thumb_name]
     pb.rotation_mode="QUATERNION";pb.rotation_quaternion=Quaternion(axis,math.radians(sign*deg));bpy.context.view_layer.update()
     delta,total,moved=weighted_delta(meshes,before,thumb_name)
     candidates.append({"axis":axis_name,"sign":sign,"degrees":deg,"weighted_delta_toward_index_m":round(delta.dot(target)*scale,9),"weighted_delta_length_m":round(delta.length*scale,9),"weighted_vertices":round(total,3),"vertices_moved":moved,"axis_rest_space":[round(float(v),5) for v in (rest@axis).normalized()]})
  candidates.sort(key=lambda x:x["weighted_delta_toward_index_m"],reverse=True)
  sides[side]={"thumb_root":thumb_name,"thumb_parent":thumb.parent.name if thumb.parent else None,"index_reference":index_name,"best_toward_index":candidates[0],"all_candidates":candidates}
 reset(arm)
 return {"label":label,"sides":sides}
def main():
 a=parse();paths={"girush_source":a.source,"innerscene_masculina":a.male,"innerscene_feminina":a.female};rigs=[]
 for label,kind,prefix in RIGS:rigs.append(run(label,paths[label],kind,prefix,.01 if kind=="girush" else 1.))
 report={"purpose":"thumb_opposition_axis_candidate_audit","completed":len(rigs)==3,"rig_count":len(rigs),"sides_per_rig":2,"axes":list(AXES),"degrees":list(DEGREES),"rigs":rigs,"interpretation":"Candidatos de rotacao da raiz do polegar ordenados pelo deslocamento ponderado da malha em direcao a base do indicador. Triagem direcional; exige render e contato da mao inteira. Nenhum GLB ou pose de producao e alterado."}
 out=Path(a.output);out.parent.mkdir(parents=True,exist_ok=True);out.write_text(json.dumps(report,indent=2,ensure_ascii=False)+"\n")
 print("THUMB_OPPOSITION_AUDIT_OK rigs=3 sides=6 candidates=108")
if __name__=="__main__":main()
