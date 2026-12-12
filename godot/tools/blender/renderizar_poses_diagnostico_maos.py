"""Gera pranchas visuais comparativas de flexao digital sem aprovar eixos automaticamente."""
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
 return p.parse_args(sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else [])
def reset(arm):
 for pb in arm.pose.bones:
  pb.rotation_mode="QUATERNION"; pb.rotation_quaternion=Quaternion((1,0,0,0)); pb.location=Vector((0,0,0))
 bpy.context.view_layer.update()
def world_point(arm,p): return arm.matrix_world @ p
def configure_camera(arm, kind, side, output):
 branches=CHAINS[kind][side]
 names=[n for chain in branches.values() for n in chain]
 bones=[arm.data.bones[n] for n in names if n in arm.data.bones]
 if not bones: raise RuntimeError("No hand bones for "+kind+"/"+side)
 points=[world_point(arm,p) for b in bones for p in (b.head_local,b.tail_local)]
 center=sum(points,Vector((0.0,0.0,0.0)))/len(points)
 wrist_name=("hand001." if kind=="girush" else "wrist.")+side
 wrist=arm.data.bones.get(wrist_name)
 wrist_pos=world_point(arm,wrist.head_local) if wrist else center
 finger_roots=[]
 for chain in branches.values():
  b=arm.data.bones.get(chain[0])
  if b: finger_roots.append(world_point(arm,b.head_local))
 spread=(finger_roots[0]-finger_roots[-1]) if len(finger_roots)>1 else Vector((1,0,0))
 along=(sum(finger_roots,Vector((0.0,0.0,0.0)))/len(finger_roots)-wrist_pos) if finger_roots else Vector((0,1,0))
 normal=along.cross(spread)
 if normal.length<1e-6: normal=Vector((0,-1,0))
 normal.normalize()
 # Camera direction chosen from the hand plane normal; image is an inspection view, not a rig-space axis assumption.
 camera_data=bpy.data.cameras.new("HandAuditCamera"); camera=bpy.data.objects.new("HandAuditCamera",camera_data); bpy.context.collection.objects.link(camera)
 camera.location=center+normal*0.55
 camera.rotation_euler=(center-camera.location).to_track_quat("-Z","Y").to_euler()
 camera_data.type="ORTHO"; camera_data.ortho_scale=0.24 if kind=="girush" else 0.30
 camera_data.lens=50; camera_data.clip_start=0.001; camera_data.clip_end=10
 bpy.context.scene.camera=camera
 return camera
def setup_render(out):
 scene=bpy.context.scene
 scene.render.engine="BLENDER_WORKBENCH"
 scene.render.resolution_x=640; scene.render.resolution_y=640; scene.render.resolution_percentage=100
 scene.display.shading.light="STUDIO"; scene.display.shading.studio_light="paint.sl"
 scene.display.shading.color_type="MATERIAL"; scene.display.shading.show_shadows=True
 scene.display.shading.show_cavity=True; scene.display.shading.cavity_type="BOTH"
 scene.display.shading.show_specular_highlight=True
 scene.render.image_settings.file_format="PNG"; scene.render.film_transparent=False
 scene.world.color=(0.035,0.035,0.035)
 scene.render.filepath=str(out)
def render_rig(label,path,kind,outdir):
 bpy.ops.object.select_all(action="SELECT"); bpy.ops.object.delete(use_global=False)
 bpy.ops.import_scene.gltf(filepath=str(Path(path).resolve()))
 arms=[o for o in bpy.context.scene.objects if o.type=="ARMATURE"]
 if len(arms)!=1: raise RuntimeError(label+": expected one armature, got "+str(len(arms)))
 arm=arms[0]
 meshes=[o for o in bpy.context.scene.objects if o.type=="MESH" and any(m.type=="ARMATURE" and m.object==arm for m in o.modifiers)]
 if not meshes: raise RuntimeError(label+": no skinned meshes")
 outdir.mkdir(parents=True,exist_ok=True); setup_render(outdir/"unused.png")
 produced=[]
 for side in ("L","R"):
  camera=configure_camera(arm,kind,side,outdir)
  # Baseline open hand, followed by isolated branch poses in both directions on both candidate axes.
  cases=[("open_rest",None,None,0)]
  for branch in CHAINS[kind][side]:
   for axis in ("X","Z"):
    for sign in (-1,1): cases.append((branch+"_"+axis+("_plus" if sign>0 else "_minus"),branch,axis,sign*25))
  for case,branch,axis,angle in cases:
   reset(arm)
   if branch:
    for bone_name in CHAINS[kind][side][branch]:
     pb=arm.pose.bones.get(bone_name)
     if pb:
      pb.rotation_mode="QUATERNION"
      vec=Vector((1,0,0)) if axis=="X" else Vector((0,0,1))
      pb.rotation_quaternion=Quaternion(vec,math.radians(angle))
   bpy.context.view_layer.update()
   safe=case.replace("+","plus").replace("-","minus")
   path_out=outdir/(label+"_"+side+"_"+safe+".png")
   bpy.context.scene.render.filepath=str(path_out)
   bpy.ops.render.render(write_still=True)
   produced.append(str(path_out))
  bpy.data.objects.remove(camera,do_unlink=True)
 reset(arm)
 return {"rig":label,"images":len(produced),"files":produced}
def main():
 a=parse()
 results=[
  render_rig("girush_source",a.source,"girush",Path(a.output)/"girush"),
  render_rig("innerscene_masculina",a.male,"innerscene",Path(a.output)/"masculina"),
  render_rig("innerscene_feminina",a.female,"innerscene",Path(a.output)/"feminina")]
 summary={"purpose":"visual_hand_flexion_candidates","blender":bpy.app.version_string,"rotation_degrees":25,"views":["camera aligned to estimated palm plane"],"axes":["local_x","local_z"],"signs":[-1,1],"results":results,"total_images":sum(x["images"] for x in results),"approval":"none; images are diagnostic candidates requiring human visual review"}
 Path(a.output,"manifest.json").write_text(json.dumps(summary,ensure_ascii=False,indent=2)+"\n")
 print("HAND_VISUAL_AUDIT="+json.dumps({"total_images":summary["total_images"],"approval":"pending_visual_review"}))
if __name__=="__main__": main()
