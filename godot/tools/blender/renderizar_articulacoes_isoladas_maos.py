"""Renderiza cada junta digital isoladamente em vistas palmar, lateral e obliqua."""
import argparse, json, math, sys
from pathlib import Path
import bpy
from mathutils import Vector, Quaternion

CHAINS = {
 "girush": {
  "L":{"thumb":["hand002.L","hand003.L","hand004.L"],"index":["hand005.L","hand007.L","hand008.L"],"middle":["hand009.L","hand010.L","hand011.L"],"ring":["hand012.L","hand013.L","hand014.L"],"little":["hand015.L","hand016.L","hand017.L"]},
  "R":{"thumb":["hand002.R","hand003.R","hand004.R"],"index":["hand005.R","hand007.R","hand008.R"],"middle":["hand009.R","hand010.R","hand011.R"],"ring":["hand012.R","hand013.R","hand014.R"],"little":["hand015.R","hand016.R","hand017.R"]}},
 "innerscene": {
  "L":{"thumb":["finger1-1.L","finger1-2.L","finger1-3.L"],"index":["metacarpal1.L","finger2-1.L","finger2-2.L","finger2-3.L"],"middle":["metacarpal2.L","finger3-1.L","finger3-2.L","finger3-3.L"],"ring":["metacarpal3.L","finger4-1.L","finger4-2.L","finger4-3.L"],"little":["metacarpal4.L","finger5-1.L","finger5-2.L","finger5-3.L"]},
  "R":{"thumb":["finger1-1.R","finger1-2.R","finger1-3.R"],"index":["metacarpal1.R","finger2-1.R","finger2-2.R","finger2-3.R"],"middle":["metacarpal2.R","finger3-1.R","finger3-2.R","finger3-3.R"],"ring":["metacarpal3.R","finger4-1.R","finger4-2.R","finger4-3.R"],"little":["metacarpal4.R","finger5-1.R","finger5-2.R","finger5-3.R"]}}
}

def parse():
 p=argparse.ArgumentParser()
 for k in ("source","male","female","output"): p.add_argument("--"+k,required=True)
 p.add_argument("--rig", choices=("all","girush_source","innerscene_masculina","innerscene_feminina"), default="all")
 return p.parse_args(sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else [])

def clear():
 bpy.ops.object.select_all(action="SELECT"); bpy.ops.object.delete(use_global=False)

def reset(arm):
 for pb in arm.pose.bones:
  pb.rotation_mode="QUATERNION"; pb.rotation_quaternion=Quaternion((1,0,0,0)); pb.location=Vector((0,0,0))
 bpy.context.view_layer.update()

def setup():
 s=bpy.context.scene; s.render.engine="BLENDER_WORKBENCH"
 s.render.resolution_x=640; s.render.resolution_y=640; s.render.resolution_percentage=100
 s.display.shading.light="STUDIO"; s.display.shading.studio_light="paint.sl"
 s.display.shading.color_type="MATERIAL"; s.display.shading.show_shadows=True
 s.display.shading.show_cavity=True; s.display.shading.cavity_type="BOTH"
 s.display.shading.show_specular_highlight=True
 s.render.image_settings.file_format="PNG"; s.render.film_transparent=False
 s.world.color=(0.035,0.035,0.035)

def hand_surface_points(arm,meshes,side,kind):
 branches=CHAINS[kind][side]
 bone_names={n for chain in branches.values() for n in chain}
 bone_names.add(("hand001." if kind=="girush" else "wrist.")+side)
 points=[]
 for obj in meshes:
  selected={g.index for g in obj.vertex_groups if g.name in bone_names}
  if not selected: continue
  for vertex in obj.data.vertices:
   if any(g.group in selected and g.weight>0.015 for g in vertex.groups):
    points.append(obj.matrix_world @ vertex.co)
 if len(points)<20:
  raise RuntimeError(f"{kind}/{side}: only {len(points)} hand-weighted surface vertices; cannot frame review camera")
 return points

def camera_for(arm,kind,side,view,surface_points):
 branches=CHAINS[kind][side]; names=[n for c in branches.values() for n in c]
 bones=[arm.data.bones[n] for n in names if n in arm.data.bones]
 pts=[arm.matrix_world @ p for b in bones for p in (b.head_local,b.tail_local)]
 wrist=arm.data.bones.get(("hand001." if kind=="girush" else "wrist.")+side)
 wrist_pos=arm.matrix_world @ wrist.head_local if wrist else sum(pts,Vector((0,0,0)))/len(pts)
 roots=[arm.matrix_world @ arm.data.bones[c[0]].head_local for c in branches.values() if arm.data.bones.get(c[0])]
 spread=(roots[0]-roots[-1]).normalized()
 along=(sum(roots,Vector((0,0,0)))/len(roots)-wrist_pos).normalized()
 normal=along.cross(spread).normalized()
 direction=normal if view=="palmar_candidate" else spread if view=="lateral_candidate" else (normal+spread).normalized()
 mins=Vector((min(p[i] for p in surface_points) for i in range(3)))
 maxs=Vector((max(p[i] for p in surface_points) for i in range(3)))
 center=(mins+maxs)*0.5
 extent=max(maxs[i]-mins[i] for i in range(3))
 if extent<=1e-5: raise RuntimeError(f"{kind}/{side}: invalid hand surface bounds")
 data=bpy.data.cameras.new("JointAuditCamera"); cam=bpy.data.objects.new("JointAuditCamera",data); bpy.context.collection.objects.link(cam)
 cam.location=center+direction*max(extent*2.0,0.5)
 cam.rotation_euler=(center-cam.location).to_track_quat("-Z","Y").to_euler()
 data.type="ORTHO"; data.ortho_scale=max(extent*1.30,0.08)
 data.clip_start=0.001; data.clip_end=100
 bpy.context.scene.camera=cam
 return cam

def evaluated_vertices(meshes):
 dg=bpy.context.evaluated_depsgraph_get(); dg.update(); points=[]
 for obj in meshes:
  ev=obj.evaluated_get(dg); me=ev.to_mesh()
  try: points.extend(ev.matrix_world @ v.co for v in me.vertices)
  finally: ev.to_mesh_clear()
 return points

def compare_rendered_pose_changes(path_a,path_b,context,moved_a,moved_b):
 a=bpy.data.images.load(str(path_a), check_existing=False)
 b=bpy.data.images.load(str(path_b), check_existing=False)
 try:
  same_size=a.size[:] == b.size[:]
  if not same_size:
   return {"context":context,"same_dimensions":False,"changed_channels":None,"max_channel_delta":None,"moved_vertices_minus":moved_a,"moved_vertices_plus":moved_b,"passed":False,"error":"image dimensions differ"}
  pa=list(a.pixels); pb=list(b.pixels)
  delta=max((abs(x-y) for x,y in zip(pa,pb)),default=0.0)
  changed=sum(1 for x,y in zip(pa,pb) if abs(x-y)>1e-4)
  passed=changed>0 or (moved_a==0 and moved_b==0)
  return {"context":context,"same_dimensions":True,"changed_channels":changed,"max_channel_delta":delta,"moved_vertices_minus":moved_a,"moved_vertices_plus":moved_b,"passed":passed,"error":None if passed else "mesh deformation exists but opposite rotations produced pixel-identical renders"}
 finally:
  bpy.data.images.remove(a); bpy.data.images.remove(b)

def render_rig(label,path,kind,out):
 clear(); bpy.ops.import_scene.gltf(filepath=str(Path(path).resolve()))
 arms=[o for o in bpy.context.scene.objects if o.type=="ARMATURE"]
 if len(arms)!=1: raise RuntimeError(label+": armatures="+str(len(arms)))
 arm=arms[0]
 meshes=[o for o in bpy.context.scene.objects if o.type=="MESH" and any(m.type=="ARMATURE" and m.object==arm for m in o.modifiers)]
 if not meshes: raise RuntimeError(label+": no skinned meshes")
 arm.hide_render=False; arm.hide_viewport=False
 for obj in meshes:
  obj.hide_render=False; obj.hide_viewport=False
  for mod in obj.modifiers:
   if mod.type=="ARMATURE" and mod.object==arm:
    mod.show_render=True; mod.show_viewport=True
 root=out/label; root.mkdir(parents=True,exist_ok=True); setup()
 manifest=[]; rendered=0; rendered_files={}; pose_movement={}; bone_axis_response={}; visual_checks=[]; validation_errors=[]
 surface_points={side:hand_surface_points(arm,meshes,side,kind) for side in CHAINS[kind]}
 for side,branches in CHAINS[kind].items():
  for finger,bones in branches.items():
   for index,bone in enumerate(bones):
    if arm.data.bones.get(bone) is None: raise RuntimeError("Missing bone: "+bone)
    for axis in ("X","Z"):
     vec=Vector((1,0,0)) if axis=="X" else Vector((0,0,1))
     for sign in (-1,1):
      reset(arm)
      baseline=evaluated_vertices(meshes)
      pb=arm.pose.bones[bone]; pb.rotation_mode="QUATERNION"
      pb.rotation_quaternion=Quaternion(vec,math.radians(sign*20))
      bpy.context.view_layer.update()
      posed=evaluated_vertices(meshes)
      if len(baseline)!=len(posed): raise RuntimeError(label+"/"+bone+": evaluated vertex count changed")
      moved=sum((a-b).length>1e-7 for a,b in zip(posed,baseline))
      pose_movement[(side,finger,index,bone,axis,sign)]=moved
      bone_axis_response.setdefault((side,finger,index,bone),0)
      if moved>0: bone_axis_response[(side,finger,index,bone)]+=1
      # Renderizar uma copia da malha ja avaliada pelo depsgraph. Em alguns GLBs,
      # especialmente no Girush, o Workbench nao refletiu de forma confiavel a
      # pose do Armature Modifier ao renderizar o objeto original.
      dg=bpy.context.evaluated_depsgraph_get(); dg.update()
      baked=[]
      originals_visibility=[(obj,obj.hide_render) for obj in meshes]
      try:
       for obj in meshes:
        ev=obj.evaluated_get(dg)
        baked_mesh=bpy.data.meshes.new_from_object(ev,preserve_all_data_layers=True,depsgraph=dg)
        baked_obj=bpy.data.objects.new(obj.name+"_POSE_BAKED",baked_mesh)
        bpy.context.collection.objects.link(baked_obj)
        baked_obj.matrix_world=obj.matrix_world.copy()
        baked_obj.color=obj.color[:]
        baked.append(baked_obj)
        obj.hide_render=True
       for view in ("palmar_candidate","lateral_candidate","oblique_candidate"):
        cam=camera_for(arm,kind,side,view,surface_points[side])
        filename=f"{side}_{finger}_joint{index+1}_{bone}_{axis}_{'plus' if sign>0 else 'minus'}_{view}.png"
        bpy.context.scene.render.filepath=str(root/filename)
        bpy.ops.render.render(write_still=True); rendered+=1
        rendered_files[(side,finger,index,bone,axis,sign,view)]=root/filename
        manifest.append({"side":side,"digit_candidate":finger,"joint_index":index+1,"bone":bone,"axis":axis,"angle_degrees":sign*20,"view":view,"file":filename,"approval":"pending_visual_review"})
        bpy.data.objects.remove(cam,do_unlink=True)
      finally:
       for obj,was_hidden in originals_visibility: obj.hide_render=was_hidden
       for obj in baked:
        mesh_data=obj.data
        bpy.data.objects.remove(obj,do_unlink=True)
        if mesh_data.users==0: bpy.data.meshes.remove(mesh_data)
 for side,branches in CHAINS[kind].items():
  for finger,bones in branches.items():
   for index,bone in enumerate(bones):
    for axis in ("X","Z"):
     for view in ("palmar_candidate","lateral_candidate","oblique_candidate"):
      minus=rendered_files[(side,finger,index,bone,axis,-1,view)]
      plus=rendered_files[(side,finger,index,bone,axis,1,view)]
      result=compare_rendered_pose_changes(minus,plus,f"{label}/{side}/{finger}/{bone}/{axis}/{view}",pose_movement[(side,finger,index,bone,axis,-1)],pose_movement[(side,finger,index,bone,axis,1)])
      visual_checks.append(result)
      if not result["passed"]: validation_errors.append(result["context"]+": "+result["error"])
 for key,response_count in bone_axis_response.items():
  side,finger,index,bone=key
  if response_count==0:
   validation_errors.append(f"{label}/{side}/{finger}/joint{index+1}/{bone}: no tested local X/Z axis produced geometric skin deformation")
 reset(arm)
 return {"rig":label,"images":rendered,"poses":len(manifest),"manifest":manifest,"bone_axis_response":[{"side":k[0],"digit_candidate":k[1],"joint_index":k[2]+1,"bone":k[3],"responsive_axis_sign_tests":v} for k,v in bone_axis_response.items()],"visual_checks":visual_checks,"validation_errors":validation_errors}

def main():
 a=parse(); out=Path(a.output); out.mkdir(parents=True,exist_ok=True)
 available={"girush_source":(a.source,"girush"),"innerscene_masculina":(a.male,"innerscene"),"innerscene_feminina":(a.female,"innerscene")}
 selected=available if a.rig=="all" else {a.rig:available[a.rig]}
 rigs=[render_rig(label,path,kind,out) for label,(path,kind) in selected.items()]
 total=sum(x["images"] for x in rigs)
 errors=[e for rig in rigs for e in rig["validation_errors"]]
 summary={"purpose":"isolated_single_joint_hand_pose_review","blender":bpy.app.version_string,"rotation_degrees":20,"views":["palmar_candidate","lateral_candidate","oblique_candidate"],"axes":["local_x","local_z"],"signs":[-1,1],"rigs":[{"rig":x["rig"],"images":x["images"],"poses":x["poses"],"visual_checks_passed":sum(1 for c in x["visual_checks"] if c["passed"]),"visual_checks_failed":sum(1 for c in x["visual_checks"] if not c["passed"]),"bones_without_geometric_response":sum(1 for b in x["bone_axis_response"] if b["responsive_axis_sign_tests"]==0)} for x in rigs],"total_images":total,"validation_errors":len(errors),"approval":"none; individual joint candidates require human visual review"}
 (out/"manifest.json").write_text(json.dumps({"summary":summary,"rigs":rigs,"validation_errors":errors},ensure_ascii=False,indent=2)+"\n",encoding="utf-8")
 print("ISOLATED_HAND_JOINT_RENDER="+json.dumps(summary,ensure_ascii=False))
 if errors:
  raise RuntimeError(f"{len(errors)} validation error(s); complete manifest and rendered images preserved")
if __name__=="__main__": main()
