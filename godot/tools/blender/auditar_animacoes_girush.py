"""Inventaria a movimentação real das ações Girush sem alterar o GLB.

O relatório compara cada osso com o primeiro quadro de cada ação e não
presume que nomes de ossos equivalentes sejam retarget anatômico validado.
"""
import argparse
import json
import math
import sys
from pathlib import Path

import bpy


EXPECTED_ACTIONS = ("stand_free", "run", "run_armed")

# Filtra ruido numerico do importador GLB/Blender: 0,1 grau, 0,1 mm e 0,01% de escala.
ROTATION_EPSILON_DEGREES = 0.1
LOCATION_EPSILON = 1e-4
SCALE_EPSILON = 1e-4


def arguments():
    raw = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", required=True)
    parser.add_argument("--output", required=True)
    return parser.parse_args(raw)


def reset_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)


def vec_distance(a, b):
    return math.sqrt(sum((float(x) - float(y)) ** 2 for x, y in zip(a, b)))


def quat_angle(a, b):
    dot = abs(sum(float(x) * float(y) for x, y in zip(a, b)))
    dot = min(1.0, max(-1.0, dot))
    return 2.0 * math.acos(dot)


def sample_pose(armature):
    bpy.context.view_layer.update()
    result = {}
    for bone in armature.pose.bones:
        # matrix_basis representa os canais locais independentemente de a ação
        # ter sido importada em quaternion, Euler ou eixo-ângulo.
        location, rotation, scale = bone.matrix_basis.decompose()
        result[bone.name] = {
            "rotation": tuple(rotation),
            "location": tuple(location),
            "scale": tuple(scale),
            "rotation_mode": bone.rotation_mode,
        }
    return result


def assign_action(armature, action):
    if armature.animation_data is None:
        armature.animation_data_create()
    armature.animation_data.action = action
    slots = getattr(action, "slots", None)
    if slots is not None and len(slots):
        armature.animation_data.action_slot = slots[0]


def inspect_action(scene, armature, action):
    assign_action(armature, action)
    start, end = action.frame_range
    first = int(math.floor(start))
    last = int(math.ceil(end))
    if last < first:
        raise RuntimeError(f"Ação {action.name}: intervalo de quadros inválido {action.frame_range}")

    scene.frame_set(first)
    reference = sample_pose(armature)
    per_bone = {}
    frame_samples = []
    root_name = "Sacrum" if armature.pose.bones.get("Sacrum") else None
    root_track = []
    root_reference_armature = None
    for frame in range(first, last + 1):
        scene.frame_set(frame)
        current = sample_pose(armature)
        if root_name:
            root_pose = armature.pose.bones[root_name]
            root_local = current[root_name]["location"]
            root_armature = tuple(root_pose.matrix.translation)
            if root_reference_armature is None:
                root_reference_armature = root_armature
            root_track.append({
                "frame": frame,
                "local_delta_from_first": [
                    round(float(root_local[axis] - reference[root_name]["location"][axis]), 7)
                    for axis in range(3)
                ],
                "armature_space_delta_from_first": [
                    round(float(root_armature[axis] - root_reference_armature[axis]), 7)
                    for axis in range(3)
                ],
            })
        frame_changed = 0
        for name, pose in current.items():
            base = reference[name]
            angle = quat_angle(pose["rotation"], base["rotation"])
            location_delta = vec_distance(pose["location"], base["location"])
            scale_delta = vec_distance(pose["scale"], base["scale"])
            metric = per_bone.setdefault(name, {
                "rotation_mode": pose["rotation_mode"],
                "max_rotation_degrees": 0.0,
                "max_location_delta": 0.0,
                "max_location_delta_vector": [0.0, 0.0, 0.0],
                "max_scale_delta": 0.0,
                "frames_changed": 0,
            })
            metric["max_rotation_degrees"] = max(metric["max_rotation_degrees"], math.degrees(angle))
            if location_delta > metric["max_location_delta"]:
                metric["max_location_delta"] = location_delta
                metric["max_location_delta_vector"] = [
                    round(float(pose["location"][axis] - base["location"][axis]), 7)
                    for axis in range(3)
                ]
            metric["max_scale_delta"] = max(metric["max_scale_delta"], scale_delta)
            if (math.degrees(angle) >= ROTATION_EPSILON_DEGREES
                    or location_delta >= LOCATION_EPSILON
                    or scale_delta >= SCALE_EPSILON):
                metric["frames_changed"] += 1
                frame_changed += 1
        frame_samples.append({"frame": frame, "bones_changed": frame_changed})

    animated = []
    for name, metric in per_bone.items():
        if metric["frames_changed"]:
            animated.append({
                "bone": name,
                **{key: round(value, 7) if isinstance(value, float) else value
                   for key, value in metric.items()},
            })
    animated.sort(key=lambda item: item["bone"])
    root_motion = None
    if root_track:
        local_points = [item["local_delta_from_first"] for item in root_track]
        armature_points = [item["armature_space_delta_from_first"] for item in root_track]
        def track_metrics(points):
            distances = [
                math.sqrt(sum((points[index][axis] - points[index - 1][axis]) ** 2
                              for axis in range(3)))
                for index in range(1, len(points))
            ]
            magnitudes = [
                math.sqrt(sum(value * value for value in point))
                for point in points
            ]
            return {
                "net_delta": points[-1],
                "path_length": round(sum(distances), 7),
                "max_distance_from_start": round(max(magnitudes, default=0.0), 7),
                "axis_min": [round(min(point[axis] for point in points), 7) for axis in range(3)],
                "axis_max": [round(max(point[axis] for point in points), 7) for axis in range(3)],
            }
        root_bone = armature.data.bones[root_name]
        root_parent = root_bone.parent
        root_motion = {
            "bone": root_name,
            "hierarchy": {
                "parent": root_parent.name if root_parent else None,
                "rest_head_armature": [round(float(v), 7) for v in root_bone.head_local],
                "rest_tail_armature": [round(float(v), 7) for v in root_bone.tail_local],
                "rest_length": round(float(root_bone.length), 7),
                "use_local_location": bool(armature.pose.bones[root_name].bone.use_local_location),
                "inherit_scale": str(armature.pose.bones[root_name].bone.inherit_scale),
            },
            "coordinate_note": "local channel and armature-space pose translation; see source_scene_units and armature_transform in report metadata",
            "local_channel": track_metrics(local_points),
            "armature_space": track_metrics(armature_points),
            "samples": root_track,
        }
    return {
        "name": action.name,
        "frame_start": first,
        "frame_end": last,
        "frame_count": last - first + 1,
        "animated_bone_count": len(animated),
        "raw_bone_count_with_numeric_changes": len(per_bone),
        "noise_thresholds": {
            "rotation_degrees": ROTATION_EPSILON_DEGREES,
            "location_blender_units": LOCATION_EPSILON,
            "scale_delta": SCALE_EPSILON,
        },
        "animated_bones": animated,
        "root_motion": root_motion,
        "frame_samples": frame_samples,
    }


def main():
    args = arguments()
    reset_scene()
    bpy.ops.import_scene.gltf(filepath=str(Path(args.input).resolve()))
    armatures = [obj for obj in bpy.context.scene.objects if obj.type == "ARMATURE"]
    if len(armatures) != 1:
        raise RuntimeError(f"Esperado um armature Girush; encontrados {len(armatures)}")
    armature = armatures[0]
    scene = bpy.context.scene
    all_actions = list(bpy.data.actions)
    reports = []
    missing = []
    for expected in EXPECTED_ACTIONS:
        action = next((item for item in all_actions if item.name == expected), None)
        if action is None:
            missing.append(expected)
            continue
        reports.append(inspect_action(scene, armature, action))

    scene = bpy.context.scene
    report = {
        "blender_version": bpy.app.version_string,
        "source": str(args.input),
        "armature": armature.name,
        "bone_count": len(armature.data.bones),
        "source_scene_units": {
            "unit_system": scene.unit_settings.system,
            "length_unit": scene.unit_settings.length_unit,
            "scale_length": float(scene.unit_settings.scale_length),
            "fps": scene.render.fps,
            "fps_base": scene.render.fps_base,
            "effective_fps": float(scene.render.fps) / float(scene.render.fps_base),
        },
        "armature_transform": {
            "world_matrix": [[round(float(armature.matrix_world[row][column]), 7) for column in range(4)] for row in range(4)],
            "world_scale": [round(float(v), 7) for v in armature.matrix_world.to_scale()],
            "world_location": [round(float(v), 7) for v in armature.matrix_world.translation],
        },
        "action_inventory": [
            {"name": action.name, "frame_start": float(action.frame_range[0]),
             "frame_end": float(action.frame_range[1])}
            for action in all_actions
        ],
        "required_actions": list(EXPECTED_ACTIONS),
        "missing_required_actions": missing,
        "actions": reports,
        "passed": not missing and len(reports) == len(EXPECTED_ACTIONS)
                  and all(item["animated_bone_count"] > 0 for item in reports),
        "scope": "source_action_channel_motion_inventory_with_numeric_noise_filter_only_not_target_retarget_validation",
    }
    output = Path(args.output).resolve()
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print("GIRUSH_ACTION_AUDIT=" + json.dumps({
        "passed": report["passed"],
        "missing": missing,
        "actions": [{
            "name": item["name"],
            "frames": item["frame_count"],
            "animated_bones": item["animated_bone_count"],
        } for item in reports],
    }, ensure_ascii=False))
    if not report["passed"]:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
