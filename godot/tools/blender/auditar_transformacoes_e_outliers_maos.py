import argparse
import importlib.util
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

def args():
    p=argparse.ArgumentParser()
    for key in ("source","male","female","candidates","opposition","output"):
        p.add_argument("--"+key, required=True)
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    return p.parse_args(argv)

def matrix_info(matrix):
    return {
        "translation":[round(float(v),8) for v in matrix.to_translation()],
        "scale":[round(float(v),8) for v in matrix.to_scale()],
        "determinant":round(float(matrix.to_3x3().determinant()),10),
    }

def evaluated_vertices(objects):
    deps=bpy.context.evaluated_depsgraph_get()
    deps.update()
    out={}
    for obj in objects:
        ev=obj.evaluated_get(deps)
        mesh=ev.to_mesh()
        try:
            out[obj.name]=[ev.matrix_world @ v.co for v in mesh.vertices]
        finally:
            ev.to_mesh_clear()
    return out

def bone_info(arm, kind, side, chains):
    result={}
    for branch,names in chains.items():
        result[branch]=[]
        for name in names:
            bone=arm.data.bones.get(name)
            if bone:
                result[branch].append({
                    "name":name,
                    "head":[round(float(v),8) for v in (arm.matrix_world @ bone.head_local)],
                    "tail":[round(float(v),8) for v in (arm.matrix_world @ bone.tail_local)],
                    "length":round(float(bone.length),8),
                    "parent":bone.parent.name if bone.parent else None,
                    "matrix_local_translation":[round(float(v),8) for v in bone.matrix_local.to_translation()],
                })
    return result

def main():
    a=args()
    renderer_path=Path(__file__).with_name("renderizar_poses_completas_maos_candidatas.py")
    spec=importlib.util.spec_from_file_location("hand_pose_renderer",renderer_path)
    renderer=importlib.util.module_from_spec(spec)
    spec.loader.exec_module(renderer)
    candidates=json.loads(Path(a.candidates).read_text())
    opposition=json.loads(Path(a.opposition).read_text())
    by_label={r["label"]:r for r in candidates["rigs"]}
    opp_by_label={r["label"]:r for r in opposition["rigs"]}
    sources=[
        ("girush_source",a.source,"girush"),
        ("innerscene_masculina",a.male,"innerscene"),
        ("innerscene_feminina",a.female,"innerscene"),
    ]
    report={"purpose":"hand_rig_transform_and_displacement_outlier_audit","completed":False,"rigs":[],"interpretation":"World-space per-vertex displacement is diagnostic only; inspect transforms, rest bone extents, weight assignments and per-mesh outliers before changing source assets."}
    for label,source,kind in sources:
        bpy.ops.object.select_all(action="SELECT")
        bpy.ops.object.delete(use_global=False)
        bpy.ops.import_scene.gltf(filepath=str(Path(source).resolve()))
        arms=[o for o in bpy.context.scene.objects if o.type=="ARMATURE"]
        if len(arms)!=1:
            raise RuntimeError(label+": expected one armature")
        arm=arms[0]
        meshes=[o for o in bpy.context.scene.objects if o.type=="MESH" and any(m.type=="ARMATURE" and m.object==arm for m in o.modifiers)]
        rig={"label":label,"source":source,"armature":arm.name,"armature_matrix":matrix_info(arm.matrix_world),"meshes":[],"sides":{}}
        for obj in meshes:
            rig["meshes"].append({
                "name":obj.name,"vertex_count":len(obj.data.vertices),
                "object_matrix":matrix_info(obj.matrix_world),
                "armature_modifiers":[{"name":m.name,"object":m.object.name if m.object else None,"show_viewport":m.show_viewport,"show_render":m.show_render} for m in obj.modifiers if m.type=="ARMATURE"],
                "vertex_group_count":len(obj.vertex_groups),
                "bounds_local":{"min":[round(float(min(v.co[i] for v in obj.data.vertices)),8) for i in range(3)],"max":[round(float(max(v.co[i] for v in obj.data.vertices)),8) for i in range(3)]} if obj.data.vertices else None
            })
        for side in ("L","R"):
            renderer.reset_pose(arm)
            base=evaluated_vertices(meshes)
            side_data={"rest_bones":bone_info(arm,kind,side,renderer.CHAINS[kind][side]),"poses":[]}
            for pose in renderer.POSES:
                renderer.apply_pose(arm,kind,side,pose,by_label[label],opp_by_label[label])
                current=evaluated_vertices(meshes)
                outliers=[]
                per_mesh={}
                for obj in meshes:
                    before=base[obj.name]
                    after=current[obj.name]
                    if len(before)!=len(after):
                        raise RuntimeError(label+"/"+obj.name+": vertex count changed")
                    distances=[(after[i]-before[i]).length for i in range(len(before))]
                    per_mesh[obj.name]={
                        "max_displacement":round(float(max(distances,default=0)),8),
                        "mean_displacement":round(float(sum(distances)/max(1,len(distances))),8),
                        "moved_vertices":sum(d>1e-7 for d in distances),
                    }
                    top=sorted(range(len(distances)),key=lambda i:distances[i],reverse=True)[:12]
                    group_names={g.index:g.name for g in obj.vertex_groups}
                    for index in top:
                        if distances[index] <= 1e-7: continue
                        vertex=obj.data.vertices[index]
                        assignments=[]
                        for assignment in vertex.groups:
                            weight=float(assignment.weight)
                            if weight>0.0001:
                                assignments.append({"group":group_names.get(assignment.group,str(assignment.group)),"weight":round(weight,6)})
                        outliers.append({
                            "mesh":obj.name,"vertex":index,"displacement":round(float(distances[index]),8),
                            "before_world":[round(float(v),8) for v in before[index]],
                            "after_world":[round(float(v),8) for v in after[index]],
                            "rest_local":[round(float(v),8) for v in vertex.co],
                            "groups":assignments
                        })
                outliers.sort(key=lambda x:x["displacement"],reverse=True)
                side_data["poses"].append({"pose":pose,"per_mesh":per_mesh,"top_outliers":outliers[:20]})
            rig["sides"][side]=side_data
        report["rigs"].append(rig)
    report["completed"]=True
    Path(a.output).parent.mkdir(parents=True,exist_ok=True)
    Path(a.output).write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding="utf-8")
    print("HAND_RIG_TRANSFORM_OUTLIER_AUDIT_OK")

if __name__=="__main__":
    main()
