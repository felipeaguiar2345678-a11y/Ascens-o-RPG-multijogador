"""Audita contato geometrico de poses de mao com cabo cilindrico de referencia.
O cabo e temporario, nao e asset de jogo; os GLBs de origem nao sao modificados.
As metricas sao proximidade da superficie skinnada ao cilindro, nao simulacao fisica.
"""
import argparse
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector, Quaternion

HERE = Path(__file__).resolve().parent
if str(HERE) not in sys.path:
    sys.path.insert(0, str(HERE))
import renderizar_poses_completas_maos_candidatas as pose_tool

SOURCES = [
    ("girush_source", "girush"),
    ("innerscene_masculina", "innerscene"),
    ("innerscene_feminina", "innerscene"),
]
DIGIT_KEYS = {
    "thumb_candidate": "thumb",
    "index": "a",
    "middle": "b",
    "ring": "c",
    "little": "d",
}


def parse_args():
    parser = argparse.ArgumentParser()
    for key in ("source", "male", "female", "candidates", "opposition", "output"):
        parser.add_argument("--" + key, required=True)
    return parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])


def skinned_meshes(arm):
    meshes = [
        obj for obj in bpy.context.scene.objects
        if obj.type == "MESH" and any(
            modifier.type == "ARMATURE" and modifier.object == arm
            for modifier in obj.modifiers
        )
    ]
    if not meshes:
        raise RuntimeError("Malha skinnada ausente")
    return meshes


def digit_points(meshes, side, kind):
    groups = pose_tool.CHAINS[kind][side]
    wanted = {name: digit for digit, chain in groups.items() for name in chain}
    points = {digit: [] for digit in groups}
    depsgraph = bpy.context.evaluated_depsgraph_get()
    depsgraph.update()
    for obj in meshes:
        evaluated = obj.evaluated_get(depsgraph)
        mesh = evaluated.to_mesh()
        try:
            if len(mesh.vertices) != len(obj.data.vertices):
                raise RuntimeError(obj.name + ": topologia skinnada mudou")
            group_names = {group.index: group.name for group in obj.vertex_groups}
            for vertex in mesh.vertices:
                digit_weights = {}
                for assignment in obj.data.vertices[vertex.index].groups:
                    group_name = group_names.get(assignment.group)
                    digit = wanted.get(group_name)
                    if digit and assignment.weight > 0.02:
                        digit_weights[digit] = max(digit_weights.get(digit, 0.0), assignment.weight)
                world = evaluated.matrix_world @ vertex.co
                for digit, weight in digit_weights.items():
                    points[digit].append((world.copy(), weight))
        finally:
            evaluated.to_mesh_clear()
    if any(not values for values in points.values()):
        missing = [digit for digit, values in points.items() if not values]
        raise RuntimeError("Grupos digitais sem vertices skinnados: " + str(missing))
    return points


def make_handle(arm, kind, side, digit_data, meshes):
    # Eixo do cabo segue o eixo longitudinal antebraco -> dedos.
    wrist_name = ("hand001." if kind == "girush" else "wrist.") + side
    wrist_bone = arm.data.bones.get(wrist_name)
    if wrist_bone is None:
        raise RuntimeError("Osso do pulso ausente: " + wrist_name)
    wrist = arm.matrix_world @ wrist_bone.head_local
    all_points = [point for values in digit_data.values() for point, _ in values]
    finger_centers = []
    for digit in ("index", "middle", "ring", "little"):
        values = digit_data[digit]
        total = sum(weight for _, weight in values)
        finger_centers.append(sum((point * weight for point, weight in values), Vector((0.0, 0.0, 0.0))) / max(total, 1e-9))
    finger_center = sum(finger_centers, Vector((0.0, 0.0, 0.0))) / len(finger_centers)
    axis = finger_center - wrist
    if axis.length < 1e-6:
        raise RuntimeError("Eixo longitudinal da palma degenerado")
    axis.normalize()

    # Estima a base da palma pelas cadeias proximais/metacarpais de todos os
    # dedos, em vez de usar o centro da malha do dedo medio. Isso evita que
    # uma pose fechada desloque artificialmente o cabo para dentro dos dedos.
    proximal_names = {
        CHAINS_NAME: pose_tool.CHAINS[kind][side][CHAINS_NAME][0]
        for CHAINS_NAME in ("index", "middle", "ring", "little")
    }
    proximal_acc = {name: Vector((0.0, 0.0, 0.0)) for name in proximal_names.values()}
    proximal_weight = {name: 0.0 for name in proximal_names.values()}
    depsgraph = bpy.context.evaluated_depsgraph_get()
    depsgraph.update()
    for obj in meshes:
        evaluated = obj.evaluated_get(depsgraph)
        evaluated_mesh = evaluated.to_mesh()
        try:
            group_names = {group.index: group.name for group in obj.vertex_groups}
            for vertex in evaluated_mesh.vertices:
                world = evaluated.matrix_world @ vertex.co
                for assignment in obj.data.vertices[vertex.index].groups:
                    name = group_names.get(assignment.group)
                    if name in proximal_acc and assignment.weight > 0.02:
                        proximal_acc[name] += world * assignment.weight
                        proximal_weight[name] += assignment.weight
        finally:
            evaluated.to_mesh_clear()
    proximal_centers = [
        proximal_acc[name] / proximal_weight[name]
        for name in proximal_acc if proximal_weight[name] > 1e-8
    ]
    if len(proximal_centers) < 3:
        raise RuntimeError("Bases metacarpais/proximais insuficientes para localizar a palma")
    proximal_center = sum(proximal_centers, Vector((0.0, 0.0, 0.0))) / len(proximal_centers)
    palm_center = wrist.lerp(proximal_center, 0.58)
    hand_length = max((point - wrist).length for point in all_points)
    radius = hand_length * 0.105
    length = hand_length * 1.8
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=48, radius=radius, depth=length,
        location=palm_center,
    )
    handle = bpy.context.object
    handle.name = "TEMPORARY_REFERENCE_HANDLE"
    handle.rotation_mode = "QUATERNION"
    handle.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(axis)
    handle["temporary_reference_only"] = True
    return handle, palm_center, axis, radius, hand_length, length


def measure_contact(digit_data, center, axis, radius, hand_length, handle_length):
    # Distancia assinada a um cilindro FINITO, incluindo as duas tampas.
    # Para pontos internos, a profundidade negativa e a menor distancia ate
    # a superficie lateral ou uma das tampas.
    results = {}
    tolerance = hand_length * 0.035
    half_length = handle_length * 0.5
    for digit, values in digit_data.items():
        gaps = []
        weights = []
        for point, weight in values:
            offset = point - center
            axial = offset.dot(axis)
            radial_distance = (offset - axis * axial).length
            radial_excess = radial_distance - radius
            axial_excess = abs(axial) - half_length
            if radial_excess <= 0.0 and axial_excess <= 0.0:
                signed_gap = -min(-radial_excess, -axial_excess)
            else:
                signed_gap = math.hypot(max(0.0, radial_excess), max(0.0, axial_excess))
            gaps.append(signed_gap)
            weights.append(weight)
        ordered = sorted(gaps)
        weighted_near = sum(w for gap, w in zip(gaps, weights) if abs(gap) <= tolerance)
        total_weight = sum(weights)
        results[digit] = {
            "vertex_count": len(gaps),
            "min_surface_gap": round(min(gaps), 7),
            "p10_surface_gap": round(ordered[max(0, int((len(ordered)-1)*0.10))], 7),
            "median_surface_gap": round(ordered[len(ordered)//2], 7),
            "max_surface_gap": round(max(gaps), 7),
            "near_contact_fraction_weighted": round(weighted_near / max(total_weight, 1e-9), 6),
            "inside_finite_cylinder_fraction_weighted": round(
                sum(weight for gap, weight in zip(gaps, weights) if gap < 0) / max(total_weight, 1e-9), 6
            ),
            # Alias legado mantido para o validador do workflow e consumidores
            # existentes; ambos os campos representam a mesma métrica finita.
            "inside_cylinder_fraction_weighted": round(
                sum(weight for gap, weight in zip(gaps, weights) if gap < 0) / max(total_weight, 1e-9), 6
            ),
            "tolerance": round(tolerance, 7),
        }
    return results


def add_handle_material(handle):
    material = bpy.data.materials.new("Temporary grip audit neutral")
    material.diffuse_color = (0.24, 0.27, 0.31, 1.0)
    handle.data.materials.append(material)


def render_snapshot(meshes, handle, output):
    depsgraph = bpy.context.evaluated_depsgraph_get()
    depsgraph.update()
    snapshots = []
    original_visibility = [(obj, obj.hide_render) for obj in meshes]
    handle_hidden = handle.hide_render
    try:
        for index, source in enumerate(meshes):
            evaluated = source.evaluated_get(depsgraph)
            mesh = evaluated.to_mesh()
            try:
                frozen = mesh.copy()
                transform = evaluated.matrix_world.copy()
            finally:
                evaluated.to_mesh_clear()
            snapshot = bpy.data.objects.new("GripAuditHand_" + str(index), frozen)
            bpy.context.collection.objects.link(snapshot)
            snapshot.matrix_world = transform
            for material in source.data.materials:
                snapshot.data.materials.append(material)
            snapshots.append(snapshot)
        for source, _ in original_visibility:
            source.hide_render = True
        handle.hide_render = False
        bpy.context.view_layer.update()
        bpy.context.scene.render.filepath = str(output)
        bpy.ops.render.render(write_still=True)
    finally:
        for source, was_hidden in original_visibility:
            source.hide_render = was_hidden
        handle.hide_render = handle_hidden
        for snapshot in snapshots:
            mesh_data = snapshot.data
            bpy.data.objects.remove(snapshot, do_unlink=True)
            if mesh_data.users == 0:
                bpy.data.meshes.remove(mesh_data)
        bpy.context.view_layer.update()


def main():
    args = parse_args()
    candidates = json.loads(Path(args.candidates).read_text(encoding="utf-8"))
    opposition = json.loads(Path(args.opposition).read_text(encoding="utf-8"))
    if candidates.get("purpose") != "palm_directed_flexion_candidate_audit" or not candidates.get("completed"):
        raise RuntimeError("Relatorio de candidatos incompleto")
    if opposition.get("purpose") != "thumb_opposition_axis_candidate_audit" or not opposition.get("completed"):
        raise RuntimeError("Relatorio de oposicao incompleto")
    by_label = {item["label"]: item for item in candidates["rigs"]}
    opposition_by_label = {item["label"]: item for item in opposition["rigs"]}
    if set(opposition_by_label) != set(by_label):
        raise RuntimeError("Rigs divergentes entre flexao e oposicao")
    if set(by_label) != {item[0] for item in SOURCES}:
        raise RuntimeError("Os tres rigs esperados nao estao presentes")
    source_paths = {
        "girush_source": args.source,
        "innerscene_masculina": args.male,
        "innerscene_feminina": args.female,
    }
    root = Path(args.output)
    root.mkdir(parents=True, exist_ok=True)
    pose_tool.setup_render()
    all_results = []
    for label, kind in SOURCES:
        bpy.ops.object.select_all(action="SELECT")
        bpy.ops.object.delete(use_global=False)
        bpy.ops.import_scene.gltf(filepath=str(Path(source_paths[label]).resolve()))
        armatures = [obj for obj in bpy.context.scene.objects if obj.type == "ARMATURE"]
        if len(armatures) != 1:
            raise RuntimeError(label + ": armature unica nao encontrada")
        arm = armatures[0]
        meshes = skinned_meshes(arm)
        rig_results = []
        for side in ("L", "R"):
            side_results = []
            # A camera e calculada sobre a mao e permanece proxima para revelar contato.
            pose_tool.reset_pose(arm)
            camera, camera_center, _spread, _palm_normal, _hand_axis = pose_tool.configure_camera(arm, kind, side)
            camera.data.ortho_scale *= 0.92
            # O cabo e calibrado uma unica vez na mao em repouso. Todas as
            # poses deste lado sao comparadas contra a MESMA transformacao,
            # evitando que o proprio teste reposicione o alvo para favorecer
            # cada candidata.
            pose_tool.reset_pose(arm)
            rest_digit_data = digit_points(meshes, side, kind)
            handle, center, axis, radius, hand_length, handle_length = make_handle(
                arm, kind, side, rest_digit_data, meshes
            )
            add_handle_material(handle)
            fixed_handle = {
                "axis_world": [round(float(v), 7) for v in axis],
                "center_world": [round(float(v), 7) for v in center],
                "radius": round(radius, 7),
                "length": round(handle_length, 7),
                "calibration_pose": "rest_pose",
            }
            for pose_name in pose_tool.POSES:
                pose_tool.apply_pose(arm, kind, side, pose_name, by_label[label], opposition_by_label[label])
                bpy.context.view_layer.update()
                digit_data = digit_points(meshes, side, kind)
                metrics = measure_contact(digit_data, center, axis, radius, hand_length, handle_length)
                folder = root / label
                folder.mkdir(parents=True, exist_ok=True)
                output = folder / (side + "_" + pose_name + "_handle.png")
                render_snapshot(meshes, handle, output)
                side_results.append({
                    "pose": pose_name,
                    "handle": fixed_handle,
                    "hand_length_rest": round(hand_length, 7),
                    "contact_tolerance": round(hand_length * 0.035, 7),
                    "digits": metrics,
                    "render": str(output),
                    "interpretation": "All poses are measured against one fixed finite cylinder calibrated from the rest pose; negative gap indicates vertices inside the cylinder, not a certified physical collision or anatomically correct grasp."
                })
            bpy.data.objects.remove(handle, do_unlink=True)
            rig_results.append({"side": side, "poses": side_results})
            bpy.data.objects.remove(camera, do_unlink=True)
        all_results.append({"rig": label, "sides": rig_results})
    report = {
        "purpose": "temporary_cylinder_hand_grip_contact_audit",
        "rig_count": len(all_results),
        "pose_count": sum(len(side["poses"]) for rig in all_results for side in rig["sides"]),
        "handle_model": "temporary finite 48-sided cylinder with end caps, calibrated once from the rest pose for each rig and side; axis aligned to wrist-to-finger direction, radius 10.5% of rest-pose hand length; center estimated from wrist and proximal/metacarpal finger-chain centroids",
        "metric_definition": "Per-digit weighted signed distance to the same fixed finite capped cylinder across all poses for a given rig and side, including end caps; near-contact threshold is 3.5% of rest-pose hand length. This is a geometric screening metric, not a watertight collision test.",
        "handle_calibration": "rest_pose_once_per_rig_and_side; never recomputed from posed finger positions",
        "rotation_composition": "thumb_root: opposition_quaternion @ flexion_quaternion; same composed pose as renderer",
        "results": all_results,
        "approval": "none; reference handle placement and contact require visual review; no anatomy or final weapon is approved"
    }
    (root / "manifest_contato_empunhadura.json").write_text(
        json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    pngs = list(root.glob("*/*.png"))
    if len(pngs) != 24 or any(path.stat().st_size == 0 for path in pngs):
        raise RuntimeError("Esperados 24 renders validos com cabo; encontrados " + str(len(pngs)))
    print("GRIP_CONTACT_AUDIT_OK rigs=3 poses=24")


if __name__ == "__main__":
    main()
