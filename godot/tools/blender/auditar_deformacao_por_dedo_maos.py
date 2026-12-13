"""Audita deformacao visivel por cadeia digital, isolando metricas por grupo de vertices.
Nao modifica nem sobrescreve os GLBs de origem.
"""
import argparse
import json
import sys
from pathlib import Path

import bpy

HERE = Path(__file__).resolve().parent
if str(HERE) not in sys.path:
    sys.path.insert(0, str(HERE))
import renderizar_poses_completas_maos_candidatas as pose_tool

SOURCES = [
    ("girush_source", "girush"),
    ("innerscene_masculina", "innerscene"),
    ("innerscene_feminina", "innerscene"),
]


def args_parse():
    p = argparse.ArgumentParser()
    for key in ("source", "male", "female", "candidates", "opposition", "output"):
        p.add_argument("--" + key, required=True)
    return p.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])


def evaluated(meshes):
    deps = bpy.context.evaluated_depsgraph_get()
    deps.update()
    out = []
    for obj in meshes:
        ev = obj.evaluated_get(deps)
        me = ev.to_mesh()
        try:
            original_count = len(obj.data.vertices)
            evaluated_count = len(me.vertices)
            if evaluated_count != original_count:
                raise RuntimeError(
                    f"{obj.name}: topologia avaliada mudou "
                    f"({original_count} vertices originais, {evaluated_count} avaliados); "
                    "nao e seguro mapear deslocamentos por indice de vertice"
                )
            out.append([ev.matrix_world @ v.co for v in me.vertices])
        finally:
            ev.to_mesh_clear()
    return out


def weighted_group_motion(meshes, before, after, group_names):
    totals = {name: {"weighted_displacement": 0.0, "weight_sum": 0.0, "influenced_vertices": 0} for name in group_names}
    for obj_index, obj in enumerate(meshes):
        indices = {g.index: g.name for g in obj.vertex_groups}
        for vertex in obj.data.vertices:
            delta = (after[obj_index][vertex.index] - before[obj_index][vertex.index]).length
            for assignment in vertex.groups:
                name = indices.get(assignment.group)
                if name in totals and assignment.weight > 0.02:
                    item = totals[name]
                    item["weighted_displacement"] += delta * assignment.weight
                    item["weight_sum"] += assignment.weight
                    if delta > 1e-7:
                        item["influenced_vertices"] += 1
    for item in totals.values():
        item["mean_weighted_displacement"] = round(item["weighted_displacement"] / item["weight_sum"], 9) if item["weight_sum"] else 0.0
        item["weighted_displacement"] = round(item["weighted_displacement"], 9)
        item["weight_sum"] = round(item["weight_sum"], 6)
    return totals


def main():
    args = args_parse()
    candidate_data = json.loads(Path(args.candidates).read_text(encoding="utf-8"))
    opposition_data = json.loads(Path(args.opposition).read_text(encoding="utf-8"))
    if candidate_data.get("purpose") != "palm_directed_flexion_candidate_audit" or not candidate_data.get("completed"):
        raise RuntimeError("Relatorio de candidatos ausente ou incompleto")
    if opposition_data.get("purpose") != "thumb_opposition_axis_candidate_audit" or not opposition_data.get("completed"):
        raise RuntimeError("Relatorio de oposicao ausente ou incompleto")
    by_label = {r["label"]: r for r in candidate_data["rigs"]}
    opposition_by_label = {r["label"]: r for r in opposition_data["rigs"]}
    if set(opposition_by_label) != set(by_label):
        raise RuntimeError("Rigs divergentes entre flexao e oposicao")
    source_paths = {
        "girush_source": (args.source, "girush"),
        "innerscene_masculina": (args.male, "innerscene"),
        "innerscene_feminina": (args.female, "innerscene"),
    }
    results = []
    for label, (source, kind) in source_paths.items():
        bpy.ops.object.select_all(action="SELECT")
        bpy.ops.object.delete(use_global=False)
        bpy.ops.import_scene.gltf(filepath=str(Path(source).resolve()))
        arms = [o for o in bpy.context.scene.objects if o.type == "ARMATURE"]
        if len(arms) != 1:
            raise RuntimeError(label + ": armature unica nao encontrada")
        arm = arms[0]
        meshes = [o for o in bpy.context.scene.objects if o.type == "MESH" and any(m.type == "ARMATURE" and m.object == arm for m in o.modifiers)]
        if not meshes:
            raise RuntimeError(label + ": malha skinnada ausente")
        sides = {}
        for side in ("L", "R"):
            pose_tool.reset_pose(arm)
            baseline = evaluated(meshes)
            per_bone = pose_tool.CHAINS[kind][side]
            pose_metrics = {}
            for pose_name in pose_tool.POSES:
                pose_tool.apply_pose(arm, kind, side, pose_name, by_label[label], opposition_by_label[label])
                current = evaluated(meshes)
                per_digit = {}
                for digit, bones in per_bone.items():
                    per_digit[digit] = weighted_group_motion(meshes, baseline, current, bones)
                pose_metrics[pose_name] = per_digit
            sides[side] = {
                # Mantem o campo legado para consumidores existentes; o relatorio
                # completo agora inclui todas as quatro poses em pose_metrics.
                "pose": "fist_candidate",
                "digits": pose_metrics["fist_candidate"],
                "pose_metrics": pose_metrics,
                "audited_poses": list(pose_tool.POSES.keys()),
                "interpretation": "Deslocamento ponderado por grupo em repouso relativo a cada pose candidata; mede resposta da malha associada ao dedo, nao certifica anatomia nem contato com objeto."
            }
        results.append({"rig": label, "sides": sides})
    report = {
        "purpose": "per_digit_skinning_deformation_audit",
        "rig_count": len(results),
        "interpretation": "Mede deslocamento ponderado dos vertices associados a cada dedo nas quatro poses candidatas (relaxed_curl, fist, pinch e sword_grip), em ambos os lados e nos tres rigs. Nao comprova anatomia correta nem contato com empunhadura; essas validacoes exigem revisao visual e teste com cabo de espada.",
        "rotation_composition": "thumb_root: opposition_quaternion @ flexion_quaternion; same composed pose as renderer",
        "results": results,
        "approval": "none; requires visual review and sword-handle contact validation"
    }
    output = Path(args.output)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print("PER_DIGIT_DEFORMATION_AUDIT_OK rigs=3")


if __name__ == "__main__":
    main()
