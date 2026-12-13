"""Renderiza poses candidatas compondo flexao e oposicao do polegar.
Nao altera GLBs nem declara anatomia aprovada; eixo/sinal sao candidatos mensurados.
"""
import argparse
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector, Quaternion

CHAINS = {
    "girush": {
        "L": {
            "thumb_candidate": ["hand002.L", "hand003.L", "hand004.L"],
            "index": ["hand005.L", "hand007.L", "hand008.L"],
            "middle": ["hand009.L", "hand010.L", "hand011.L"],
            "ring": ["hand012.L", "hand013.L", "hand014.L"],
            "little": ["hand015.L", "hand016.L", "hand017.L"],
        },
        "R": {
            "thumb_candidate": ["hand002.R", "hand003.R", "hand004.R"],
            "index": ["hand005.R", "hand007.R", "hand008.R"],
            "middle": ["hand009.R", "hand010.R", "hand011.R"],
            "ring": ["hand012.R", "hand013.R", "hand014.R"],
            "little": ["hand015.R", "hand016.R", "hand017.R"],
        },
    },
    "innerscene": {
        "L": {
            "thumb_candidate": ["finger1-1.L", "finger1-2.L", "finger1-3.L"],
            "index": ["metacarpal1.L", "finger2-1.L", "finger2-2.L", "finger2-3.L"],
            "middle": ["metacarpal2.L", "finger3-1.L", "finger3-2.L", "finger3-3.L"],
            "ring": ["metacarpal3.L", "finger4-1.L", "finger4-2.L", "finger4-3.L"],
            "little": ["metacarpal4.L", "finger5-1.L", "finger5-2.L", "finger5-3.L"],
        },
        "R": {
            "thumb_candidate": ["finger1-1.R", "finger1-2.R", "finger1-3.R"],
            "index": ["metacarpal1.R", "finger2-1.R", "finger2-2.R", "finger2-3.R"],
            "middle": ["metacarpal2.R", "finger3-1.R", "finger3-2.R", "finger3-3.R"],
            "ring": ["metacarpal3.R", "finger4-1.R", "finger4-2.R", "finger4-3.R"],
            "little": ["metacarpal4.R", "finger5-1.R", "finger5-2.R", "finger5-3.R"],
        },
    },
}

POSES = {
    "relaxed_curl_candidate": {
        "thumb_candidate": [10, 15, 10],
        "index": [12, 18, 14, 10],
        "middle": [12, 18, 14, 10],
        "ring": [12, 18, 14, 10],
        "little": [12, 18, 14, 10],
    },
    "fist_candidate": {
        "thumb_candidate": [25, 38, 28],
        "index": [12, 38, 52, 38],
        "middle": [12, 40, 55, 40],
        "ring": [12, 40, 55, 40],
        "little": [12, 36, 50, 36],
    },
    "pinch_candidate": {
        "thumb_candidate": [28, 42, 32],
        "index": [10, 32, 42, 30],
        "middle": [4, 8, 8, 6],
        "ring": [4, 8, 8, 6],
        "little": [4, 8, 8, 6],
    },
    "sword_grip_candidate": {
        "thumb_candidate": [25, 38, 28],
        "index": [12, 30, 42, 32],
        "middle": [12, 36, 48, 36],
        "ring": [12, 36, 48, 36],
        "little": [12, 32, 44, 32],
    },
}


def parse_args():
    p = argparse.ArgumentParser()
    for key in ("source", "male", "female", "candidates", "opposition", "output"):
        p.add_argument("--" + key, required=True)
    return p.parse_args(sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else [])


def reset_pose(arm):
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = Quaternion()
        pb.location = Vector((0, 0, 0))
    bpy.context.view_layer.update()


def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)


def configure_camera(arm, kind, side):
    # Enquadrar pela geometria efetivamente skinnada, nao por arm.matrix_world:
    # alguns GLBs importam armature e mesh com escalas de objeto diferentes.
    branches = CHAINS[kind][side]
    wrist_name = ("hand001." if kind == "girush" else "wrist.") + side
    branch_points = {name: [] for name in branches}
    wrist_points = []
    wanted = {bone for chain in branches.values() for bone in chain}
    for obj in bpy.context.scene.objects:
        if obj.type != "MESH":
            continue
        group_names = {group.index: group.name for group in obj.vertex_groups}
        for vertex in obj.data.vertices:
            world = obj.matrix_world @ vertex.co
            for assignment in vertex.groups:
                if assignment.weight <= 0.02:
                    continue
                group_name = group_names.get(assignment.group)
                if group_name in wanted:
                    for branch, chain in branches.items():
                        if group_name in chain:
                            branch_points[branch].append(world.copy())
                            break
                elif group_name == wrist_name:
                    wrist_points.append(world.copy())
    all_points = [point for points in branch_points.values() for point in points]
    if not all_points:
        raise RuntimeError(kind + "/" + side + ": nenhuma geometria ponderada das cadeias foi encontrada")
    center = sum(all_points, Vector((0.0, 0.0, 0.0))) / len(all_points)
    centroids = {
        branch: sum(points, Vector((0.0, 0.0, 0.0))) / len(points)
        for branch, points in branch_points.items() if points
    }
    if len(centroids) < 5:
        raise RuntimeError(kind + "/" + side + ": faltam grupos de vertices para enquadrar os cinco dedos")
    wrist_pos = sum(wrist_points, Vector((0.0, 0.0, 0.0))) / len(wrist_points) if wrist_points else center
    spread = centroids["thumb_candidate"] - centroids["little"]
    finger_center = sum(list(centroids.values()), Vector((0.0, 0.0, 0.0))) / len(centroids)
    along = finger_center - wrist_pos
    normal = along.cross(spread)
    if normal.length < 1e-7:
        raise RuntimeError(kind + "/" + side + ": nao foi possivel determinar o plano da palma")
    normal.normalize()

    # A normal do produto vetorial tem dois sentidos possiveis. Escolher o
    # lado oposto ao antebraco evita posicionar a camera atras do tronco,
    # ocultando a mao em rigs cujos eixos locais espelham esquerda/direita.
    armature_bone = arm.data.bones.get(wrist_name)
    if armature_bone is None:
        raise RuntimeError(kind + "/" + side + ": osso do pulso ausente " + wrist_name)
    parent = armature_bone.parent
    if parent is not None:
        wrist_world = arm.matrix_world @ armature_bone.head_local
        elbow_world = arm.matrix_world @ parent.head_local
        forearm_direction = wrist_world - elbow_world
        if forearm_direction.length > 1e-7 and normal.dot(forearm_direction) < 0:
            normal.negate()

    mins = Vector((min(p[i] for p in all_points) for i in range(3)))
    maxs = Vector((max(p[i] for p in all_points) for i in range(3)))
    extent = max((maxs - mins).length, 0.08)
    data = bpy.data.cameras.new("HandPoseCandidateCamera")
    camera = bpy.data.objects.new("HandPoseCandidateCamera", data)
    bpy.context.collection.objects.link(camera)
    # Vista obliqua (~35 graus em relacao a normal da palma): uma camera
    # frontal pode ocultar a flexao que ocorre no plano da palma e produzir
    # falsos pares de imagens identicas mesmo quando a malha se move.
    view_direction = (normal * 0.82 + along.normalized() * 0.57).normalized()
    camera.location = center + view_direction * (extent * 2.5)
    camera.rotation_euler = (center - camera.location).to_track_quat("-Z", "Y").to_euler()
    data.type = "ORTHO"
    # Enquadramento mais proximo: a escala usa a extensao da mao skinnada,
    # evitando desperdiçar o quadro com espaco vazio ao redor dos dedos.
    data.ortho_scale = extent * 1.35
    data.lens = 50
    data.clip_start = max(0.0001, extent * 0.001)
    data.clip_end = extent * 8.0
    bpy.context.scene.camera = camera
    return camera, center, spread.normalized(), normal.normalized(), along.normalized()


def validate_render_pixels(path, label):
    image = bpy.data.images.load(str(path), check_existing=False)
    try:
        pixels = image.pixels[:]
        if len(pixels) < 16:
            raise RuntimeError(label + ": PNG sem pixels")
        background = pixels[:3]
        visible = 0
        total = len(pixels) // 4
        for offset in range(4, len(pixels), 4):
            if max(abs(pixels[offset + channel] - background[channel]) for channel in range(3)) > 0.025:
                visible += 1
        if visible < max(100, int(total * 0.001)):
            raise RuntimeError(label + ": render sem geometria visivel (" + str(visible) + "/" + str(total) + ")")
    finally:
        bpy.data.images.remove(image)




def evaluated_mesh_positions(meshes):
    depsgraph = bpy.context.evaluated_depsgraph_get()
    depsgraph.update()
    positions = []
    for obj in meshes:
        evaluated = obj.evaluated_get(depsgraph)
        mesh = evaluated.to_mesh()
        try:
            positions.extend(evaluated.matrix_world @ vertex.co for vertex in mesh.vertices)
        finally:
            evaluated.to_mesh_clear()
    return positions


def measure_geometry_change(baseline, current):
    if len(baseline) != len(current):
        raise RuntimeError("Quantidade de vertices mudou entre poses")
    distances = [(after - before).length for before, after in zip(baseline, current)]
    moved = sum(distance > 1e-7 for distance in distances)
    return {"vertex_count": len(distances), "moved_vertices": moved, "moved_fraction": round(moved / max(1, len(distances)), 6), "max_displacement": round(max(distances, default=0.0), 9), "mean_displacement": round(sum(distances) / max(1, len(distances)), 9)}



def render_evaluated_mesh_snapshot(meshes, output):
    """Renderiza snapshots da malha ja deformada pelo depsgraph.

    O Workbench pode produzir falsos renders repetidos em alguns rigs quando
    a malha continua ligada ao Armature modifier durante a renderizacao.
    O snapshot congela a geometria avaliada da pose atual, sem alterar o GLB.
    """
    depsgraph = bpy.context.evaluated_depsgraph_get()
    depsgraph.update()
    snapshots = []
    original_visibility = [(obj, obj.hide_render) for obj in meshes]
    try:
        for index, source in enumerate(meshes):
            evaluated = source.evaluated_get(depsgraph)
            evaluated_mesh = evaluated.to_mesh()
            try:
                frozen_mesh = evaluated_mesh.copy()
                frozen_transform = evaluated.matrix_world.copy()
            finally:
                evaluated.to_mesh_clear()
            snapshot = bpy.data.objects.new("PoseSnapshot_" + str(index), frozen_mesh)
            bpy.context.collection.objects.link(snapshot)
            snapshot.matrix_world = frozen_transform
            for material in source.data.materials:
                snapshot.data.materials.append(material)
            snapshots.append(snapshot)
        for source, _ in original_visibility:
            source.hide_render = True
        bpy.context.view_layer.update()
        bpy.context.scene.render.filepath = str(output)
        bpy.ops.render.render(write_still=True)
    finally:
        for source, was_hidden in original_visibility:
            source.hide_render = was_hidden
        for snapshot in snapshots:
            mesh_data = snapshot.data
            bpy.data.objects.remove(snapshot, do_unlink=True)
            if mesh_data.users == 0:
                bpy.data.meshes.remove(mesh_data)
        bpy.context.view_layer.update()


def capture_pose_rotations(arm, kind, side):
    """Registra a rotacao realmente aplicada em cada osso digital da pose."""
    result = {}
    for branch, names in CHAINS[kind][side].items():
        result[branch] = {}
        for name in names:
            bone = arm.pose.bones.get(name)
            if bone is None:
                raise RuntimeError("Osso ausente ao registrar pose: " + name)
            q = bone.rotation_quaternion
            result[branch][name] = {
                "quaternion_wxyz": [round(float(q.w), 8), round(float(q.x), 8), round(float(q.y), 8), round(float(q.z), 8)],
                "rotation_mode": bone.rotation_mode,
            }
    return result

def compare_pose_renders(paths, label):
    """Compara todos os pares e reporta duplicatas sem interromper os demais renders."""
    images = []
    try:
        for path in paths:
            images.append(bpy.data.images.load(str(path), check_existing=False))
        if len(images) < 2:
            raise RuntimeError(label + ": menos de duas poses para comparar")
        comparisons = []
        duplicates = []
        for index_a in range(len(images)):
            for index_b in range(index_a + 1, len(images)):
                pixels_a = images[index_a].pixels[:]
                pixels_b = images[index_b].pixels[:]
                if len(pixels_a) != len(pixels_b):
                    raise RuntimeError(label + ": resolucoes divergentes entre poses")
                changed = 0
                total_delta = 0.0
                for offset in range(0, len(pixels_a), 4):
                    delta = max(abs(pixels_b[offset + channel] - pixels_a[offset + channel]) for channel in range(3))
                    total_delta += sum(abs(pixels_b[offset + channel] - pixels_a[offset + channel]) for channel in range(3)) / 3.0
                    if delta > 0.015:
                        changed += 1
                mean_delta = total_delta / max(1, len(pixels_a) // 4)
                item = {"image_a": Path(paths[index_a]).name, "image_b": Path(paths[index_b]).name, "changed_pixels": changed, "mean_rgb_delta": round(mean_delta, 7)}
                comparisons.append(item)
                if changed < 50 or mean_delta < 0.0005:
                    duplicates.append(item)
        return {"comparisons": comparisons, "duplicates": duplicates}
    finally:
        for image in images:
            bpy.data.images.remove(image)



def setup_render():
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.render.resolution_x = 720
    scene.render.resolution_y = 720
    scene.render.resolution_percentage = 100
    scene.display.shading.light = "STUDIO"
    scene.display.shading.studio_light = "paint.sl"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_shadows = True
    scene.display.shading.show_cavity = True
    scene.display.shading.cavity_type = "BOTH"
    scene.render.image_settings.file_format = "PNG"
    scene.render.film_transparent = False
    scene.world.color = (0.035, 0.035, 0.035)


def apply_pose(arm, kind, side, pose_name, candidate_rig, opposition_rig=None):
    """Compoe flexao e oposicao na raiz do polegar; candidata, nao pose aprovada.

    Ordem local explicita: q_total = q_op @ q_flex (flexao primeiro).
    """
    reset_pose(arm)
    branches = CHAINS[kind][side]
    candidate_side = candidate_rig["sides"][side]
    for branch, names in branches.items():
        candidate_branch = {"thumb_candidate": "thumb", "index": "a", "middle": "b", "ring": "c", "little": "d"}[branch]
        measurements = {entry["bone"]: entry for entry in candidate_side[candidate_branch]}
        angles = POSES[pose_name][branch]
        for index, name in enumerate(names):
            pb = arm.pose.bones.get(name)
            candidate = measurements.get(name)
            if pb is None or candidate is None:
                raise RuntimeError("Candidato ausente: " + name)
            best = candidate["best_toward_palm"]
            axis_name = best["axis"]
            axis = {"local_x": Vector((1, 0, 0)), "local_z": Vector((0, 0, 1))}.get(axis_name)
            if axis is None:
                raise RuntimeError("Eixo nao suportado: " + str(axis_name))
            angle = angles[min(index, len(angles) - 1)] * best["sign"]
            pb.rotation_mode = "QUATERNION"
            flexion_q = Quaternion(axis, math.radians(angle))
            if branch == "thumb_candidate" and index == 0 and opposition_rig is not None:
                opposition = opposition_rig["sides"][side]["best_toward_index"]
                opposition_axis = {
                    "local_x": Vector((1, 0, 0)),
                    "local_y": Vector((0, 1, 0)),
                    "local_z": Vector((0, 0, 1)),
                }.get(opposition["axis"])
                if opposition_axis is None or opposition["sign"] not in (-1, 1):
                    raise RuntimeError("Candidato de oposicao invalido: " + str(opposition))
                opposition_q = Quaternion(opposition_axis, math.radians(opposition["degrees"] * opposition["sign"]))
                pb.rotation_quaternion = opposition_q @ flexion_q
            else:
                pb.rotation_quaternion = flexion_q
    bpy.context.view_layer.update()


def main():
    args = parse_args()
    candidates = json.loads(Path(args.candidates).read_text(encoding="utf-8"))
    if candidates.get("purpose") != "palm_directed_flexion_candidate_audit" or not candidates.get("completed"):
        raise RuntimeError("Relatorio de candidatos incompleto ou com finalidade incorreta")
    by_label = {rig["label"]: rig for rig in candidates["rigs"]}
    opposition_data = json.loads(Path(args.opposition).read_text(encoding="utf-8"))
    if opposition_data.get("purpose") != "thumb_opposition_axis_candidate_audit" or not opposition_data.get("completed"):
        raise RuntimeError("Relatorio de oposicao ausente ou incompleto")
    opposition_by_label = {rig["label"]: rig for rig in opposition_data["rigs"]}
    expected_labels = {"girush_source", "innerscene_masculina", "innerscene_feminina"}
    if set(opposition_by_label) != expected_labels:
        raise RuntimeError("Conjunto de rigs do relatorio de oposicao incorreto")
    for label, rig in opposition_by_label.items():
        if set(rig.get("sides", {})) != {"L", "R"}:
            raise RuntimeError(label + ": lados de oposicao incompletos")
        for side in ("L", "R"):
            best = rig["sides"][side].get("best_toward_index", {})
            if best.get("axis") not in ("local_x", "local_y", "local_z") or best.get("sign") not in (-1, 1) or best.get("degrees") not in (10, 20, 30):
                raise RuntimeError(label + "/" + side + ": candidato de oposicao invalido")
    if set(by_label) != expected_labels:
        raise RuntimeError("Conjunto de rigs do relatorio nao corresponde aos tres modelos")
    for label, rig in by_label.items():
        for side in ("L", "R"):
            if side not in rig.get("sides", {}):
                raise RuntimeError(label + ": lado ausente " + side)
            for key in ("thumb", "a", "b", "c", "d"):
                entries = rig["sides"][side].get(key, [])
                if not entries or any(not item.get("best_toward_palm") for item in entries):
                    raise RuntimeError(label + ": candidatos incompletos em " + side + "/" + key)
                if any(item["best_toward_palm"].get("axis") not in ("local_x", "local_z") or item["best_toward_palm"].get("sign") not in (-1, 1) for item in entries):
                    raise RuntimeError(label + ": eixo/sinal invalido em " + side + "/" + key)
    sources = [
        ("girush_source", args.source, "girush"),
        ("innerscene_masculina", args.male, "innerscene"),
        ("innerscene_feminina", args.female, "innerscene"),
    ]
    results = []
    root = Path(args.output)
    setup_render()
    for label, source, kind in sources:
        clear_scene()
        bpy.ops.import_scene.gltf(filepath=str(Path(source).resolve()))
        arms = [o for o in bpy.context.scene.objects if o.type == "ARMATURE"]
        if len(arms) != 1:
            raise RuntimeError(label + ": armature count=" + str(len(arms)))
        arm = arms[0]
        meshes = [o for o in bpy.context.scene.objects if o.type == "MESH" and any(m.type == "ARMATURE" and m.object == arm for m in o.modifiers)]
        if not meshes:
            raise RuntimeError(label + ": no skinned mesh")
        rig_results = []
        side_comparisons = {}
        side_geometry = {}
        for side in ("L", "R"):
            reset_pose(arm)
            baseline_geometry = evaluated_mesh_positions(meshes)
            camera, camera_center, spread, palm_normal, hand_axis = configure_camera(arm, kind, side)
            base_direction = (camera.location - camera_center).normalized()
            view_distance = (camera.location - camera_center).length
            view_directions = {
                "palm_oblique": base_direction,
                # A vista dorsal vem do lado oposto da palma e ligeiramente
                # do lado do punho, para evitar alinhar a camera ao eixo de flexao.
                "dorsal_oblique": (-palm_normal * 0.82 - hand_axis * 0.57).normalized(),
                # A lateral prioriza o eixo radial/ulnar; reduz o componente
                # longitudinal que ocultava a curvatura dos dedos no rig Girush.
                "lateral": (spread * 0.92 + palm_normal * 0.25 + hand_axis * 0.12).normalized(),
            }
            side_paths_by_view = {name: [] for name in view_directions}
            pose_geometry = []
            for pose_name in POSES:
                apply_pose(arm, kind, side, pose_name, by_label[label], opposition_by_label[label])
                bpy.context.view_layer.update()
                pose_geometry.append({
                    "pose": pose_name,
                    **measure_geometry_change(baseline_geometry, evaluated_mesh_positions(meshes)),
                    "applied_bone_rotations": capture_pose_rotations(arm, kind, side),
                })
                folder = root / label
                folder.mkdir(parents=True, exist_ok=True)
                for view_name, direction in view_directions.items():
                    camera.location = camera_center + direction * view_distance
                    camera.rotation_euler = (camera_center - camera.location).to_track_quat("-Z", "Y").to_euler()
                    bpy.context.scene.camera = camera
                    output = folder / (side + "_" + pose_name + "_" + view_name + ".png")
                    # Cada pose e congelada e renderizada em tres vistas
                    # independentes: face palmar obliqua, dorsal e lateral.
                    render_evaluated_mesh_snapshot(meshes, output)
                    validate_render_pixels(output, label + "/" + side + "/" + pose_name + "/" + view_name)
                    rig_results.append(str(output))
                    side_paths_by_view[view_name].append(output)
            side_comparisons[side] = {
                view_name: compare_pose_renders(paths, label + "/" + side + "/" + view_name)
                for view_name, paths in side_paths_by_view.items()
            }
            side_geometry[side] = pose_geometry
            bpy.data.objects.remove(camera, do_unlink=True)
        results.append({"rig": label, "images": len(rig_results), "files": rig_results, "visual_differences": side_comparisons, "geometry_differences": side_geometry})
    manifest = {
        "purpose": "integrated_hand_pose_candidate_visual_review",
        "poses": list(POSES),
        "rotation_composition": "thumb_root: opposition_quaternion @ flexion_quaternion; local-space candidate composition",
        "opposition_candidates": {
            rig["label"]: {side: rig["sides"][side]["best_toward_index"] for side in ("L", "R")}
            for rig in opposition_data["rigs"]
        },
        "views": ["palm_oblique", "dorsal_oblique", "lateral"],
        "total_images": sum(item["images"] for item in results),
        "images_per_hand_side": 12,
        "views_per_pose": 3,
        "results": results,
        "duplicate_pairs": [],
        "approval": "none; candidate axis/sign and pose angles require human visual review; sword handle contact and anatomical correctness are not certified",
    }
    (root / "manifest_poses_completas.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    duplicates = [
        {"rig": item["rig"], "side": side, "view": view_name, **comparison}
        for item in results
        for side, views in item["visual_differences"].items()
        for view_name, view_data in views.items()
        for comparison in view_data["duplicates"]
    ]
    manifest["duplicate_pairs"] = duplicates
    (root / "manifest_poses_completas.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\\n", encoding="utf-8")
    print("INTEGRATED_HAND_POSES=" + json.dumps({"total_images": manifest["total_images"], "duplicate_pairs": len(duplicates), "duplicate_policy": "reported_not_approved", "approval": "pending_human_visual_review"}))
    if duplicates:
        print("WARNING: pares de vistas sem diferenca projetada; revisar camera/projecao: " + json.dumps(duplicates, ensure_ascii=False))


if __name__ == "__main__":
    main()
