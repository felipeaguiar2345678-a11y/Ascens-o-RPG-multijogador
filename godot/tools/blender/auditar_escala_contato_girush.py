"""Audita escala espacial, malhas skinned e trajetoria dos pes do Girush.

Nao altera o GLB. As unidades sao reportadas em coordenadas importadas; a
conversao para metros so e inferida quando uma medida externa e fornecida.
"""
import argparse
import json
import math
import re
import sys
from pathlib import Path

import bpy
from mathutils import Vector

EXPECTED_ACTIONS = ("stand_free", "run", "run_armed")
FOOT_PATTERN = re.compile(r"(foot|ankle|toe|pata|pe)", re.IGNORECASE)


def parse_args():
    raw = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", required=True)
    parser.add_argument("--output", required=True)
    return parser.parse_args(raw)


def vec(v):
    return [round(float(x), 7) for x in v]


def distance(a, b):
    return (Vector(a) - Vector(b)).length


def assign_action(armature, action):
    if armature.animation_data is None:
        armature.animation_data_create()
    armature.animation_data.action = action
    slots = getattr(action, "slots", None)
    if slots is not None and len(slots):
        armature.animation_data.action_slot = slots[0]


def bounds_for_meshes(meshes):
    points = []
    for obj in meshes:
        for corner in obj.bound_box:
            points.append(obj.matrix_world @ Vector(corner))
    if not points:
        return None
    mins = [min(p[i] for p in points) for i in range(3)]
    maxs = [max(p[i] for p in points) for i in range(3)]
    return {"min": vec(mins), "max": vec(maxs), "size": vec([maxs[i]-mins[i] for i in range(3)]),
            "height_axis_z": round(maxs[2]-mins[2], 7)}


def inspect_action(scene, armature, action, feet):
    assign_action(armature, action)
    start, end = action.frame_range
    first, last = int(math.floor(start)), int(math.ceil(end))
    samples = []
    for frame in range(first, last + 1):
        scene.frame_set(frame)
        bpy.context.view_layer.update()
        root = armature.pose.bones.get("Sacrum")
        root_pos = armature.matrix_world @ root.matrix.translation if root else Vector((0,0,0))
        foot_data = {}
        for name in feet:
            bone = armature.pose.bones[name]
            pos = armature.matrix_world @ bone.matrix.translation
            foot_data[name] = {"armature_world": vec(pos), "relative_to_sacrum": vec(pos-root_pos)}
        samples.append({"frame": frame, "sacrum_world": vec(root_pos), "feet": foot_data})
    metrics = {}
    for name in feet:
        points = [Vector(s["feet"][name]["armature_world"]) for s in samples]
        rel = [Vector(s["feet"][name]["relative_to_sacrum"]) for s in samples]
        metrics[name] = {
            "world_min": vec([min(p[i] for p in points) for i in range(3)]),
            "world_max": vec([max(p[i] for p in points) for i in range(3)]),
            "world_range": vec([max(p[i] for p in points)-min(p[i] for p in points) for i in range(3)]),
            "root_relative_range": vec([max(p[i] for p in rel)-min(p[i] for p in rel) for i in range(3)]),
        }
    return {"name": action.name, "frame_count": len(samples), "foot_metrics": metrics, "samples": samples}


def main():
    args = parse_args()
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    bpy.ops.import_scene.gltf(filepath=str(Path(args.input).resolve()))
    armatures = [o for o in bpy.context.scene.objects if o.type == "ARMATURE"]
    if len(armatures) != 1:
        raise RuntimeError(f"Esperado um armature; encontrados {len(armatures)}")
    arm = armatures[0]
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH" and o.find_armature() == arm]
    feet = sorted(b.name for b in arm.pose.bones if FOOT_PATTERN.search(b.name))
    foot_bone_details = {}
    for name in feet:
        bone = arm.data.bones[name]
        chain = []
        parent = bone.parent
        while parent is not None:
            chain.append(parent.name)
            parent = parent.parent
        foot_bone_details[name] = {
            "parent": bone.parent.name if bone.parent else None,
            "connected": bool(bone.use_connect),
            "rest_head": vec(arm.matrix_world @ bone.head_local),
            "rest_tail": vec(arm.matrix_world @ bone.tail_local),
            "rest_length": round(float(bone.length), 7),
            "ancestors_nearest_first": chain,
        }
    bbox = bounds_for_meshes(meshes)
    rest_heads = [arm.matrix_world @ b.head_local for b in arm.data.bones]
    rest_tails = [arm.matrix_world @ b.tail_local for b in arm.data.bones]
    bone_points = rest_heads + rest_tails
    skeleton_bounds = None
    if bone_points:
        mins = [min(p[i] for p in bone_points) for i in range(3)]
        maxs = [max(p[i] for p in bone_points) for i in range(3)]
        skeleton_bounds = {"min": vec(mins), "max": vec(maxs), "size": vec([maxs[i]-mins[i] for i in range(3)])}
    scene = bpy.context.scene
    actions = []
    missing = []
    for expected in EXPECTED_ACTIONS:
        action = next((a for a in bpy.data.actions if a.name == expected), None)
        if action is None:
            missing.append(expected)
        else:
            actions.append(inspect_action(scene, arm, action, feet))
    report = {
        "blender_version": bpy.app.version_string,
        "source": str(Path(args.input)),
        "scene_units": {"system": scene.unit_settings.system, "length_unit": scene.unit_settings.length_unit,
                        "scale_length": float(scene.unit_settings.scale_length)},
        "armature": arm.name,
        "armature_world_matrix": [[round(float(arm.matrix_world[r][c]),7) for c in range(4)] for r in range(4)],
        "bone_count": len(arm.data.bones),
        "skinned_mesh_count": len(meshes),
        "skinned_mesh_bounds_armature_world": bbox,
        "skeleton_rest_bounds_armature_world": skeleton_bounds,
        "candidate_foot_bones_by_name": feet,
        "candidate_foot_bone_details": foot_bone_details,
        "actions": actions,
        "missing_actions": missing,
        "interpretation": "Bounds and foot trajectories are raw imported coordinates. Bone-name matches are candidates only; contact requires ground-plane calibration and visual review.",
        "passed": not missing and bbox is not None and len(actions) == len(EXPECTED_ACTIONS),
    }
    out = Path(args.output).resolve()
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(report, ensure_ascii=False, indent=2)+"\n", encoding="utf-8")
    print("GIRUSH_SCALE_CONTACT_AUDIT=" + json.dumps({"passed":report["passed"], "mesh_bounds":bbox,
          "skeleton_bounds":skeleton_bounds, "feet":feet,
          "actions":[{"name":a["name"],"frames":a["frame_count"]} for a in actions]}, ensure_ascii=False))
    if not report["passed"]:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
