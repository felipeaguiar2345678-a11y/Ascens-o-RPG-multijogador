"""Audita pesos de skinning e cobertura dos grupos ósseos sem alterar GLBs."""
import argparse
import json
import sys
from pathlib import Path
import bpy

def args():
    raw = sys.argv
    raw = raw[raw.index("--") + 1:] if "--" in raw else []
    p = argparse.ArgumentParser()
    p.add_argument("--source", required=True)
    p.add_argument("--male", required=True)
    p.add_argument("--female", required=True)
    p.add_argument("--output", required=True)
    return p.parse_args(raw)

def reset():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for collection in (bpy.data.meshes, bpy.data.armatures, bpy.data.materials, bpy.data.actions):
        for item in list(collection):
            if item.users == 0:
                collection.remove(item)

def inspect(label, path):
    reset()
    bpy.ops.import_scene.gltf(filepath=str(Path(path).resolve()))
    armatures = [o for o in bpy.context.scene.objects if o.type == "ARMATURE"]
    if len(armatures) != 1:
        raise RuntimeError(f"{label}: esperado um armature, encontrado {len(armatures)}")
    arm = armatures[0]
    bone_names = {b.name for b in arm.data.bones}
    meshes = []
    for obj in bpy.context.scene.objects:
        if obj.type != "MESH":
            continue
        modifiers = [m for m in obj.modifiers if m.type == "ARMATURE" and m.object == arm]
        if not modifiers:
            continue
        group_index_to_name = {g.index: g.name for g in obj.vertex_groups}
        weights_by_group = {g.name: {"weighted_vertices": 0, "weight_sum": 0.0, "max_weight": 0.0} for g in obj.vertex_groups}
        unweighted = 0
        max_influences = 0
        influence_histogram = {}
        for vertex in obj.data.vertices:
            influences = [g for g in vertex.groups if g.weight > 1e-6]
            if not influences:
                unweighted += 1
            max_influences = max(max_influences, len(influences))
            influence_histogram[str(len(influences))] = influence_histogram.get(str(len(influences)), 0) + 1
            for influence in influences:
                name = group_index_to_name.get(influence.group)
                if name is None:
                    continue
                stat = weights_by_group[name]
                stat["weighted_vertices"] += 1
                stat["weight_sum"] += float(influence.weight)
                stat["max_weight"] = max(stat["max_weight"], float(influence.weight))
        groups = []
        for name, stat in sorted(weights_by_group.items()):
            groups.append({
                "name": name,
                "matches_bone": name in bone_names,
                "weighted_vertices": stat["weighted_vertices"],
                "weight_sum": round(stat["weight_sum"], 6),
                "max_weight": round(stat["max_weight"], 6)
            })
        missing_bone_groups = [g["name"] for g in groups if not g["matches_bone"] and g["weighted_vertices"] > 0]
        meshes.append({
            "name": obj.name,
            "vertices": len(obj.data.vertices),
            "armature_modifier_count": len(modifiers),
            "unweighted_vertices": unweighted,
            "max_influences_per_vertex": max_influences,
            "influence_histogram": influence_histogram,
            "groups": groups,
            "weighted_groups_without_matching_bone": missing_bone_groups
        })
    if not meshes:
        raise RuntimeError(f"{label}: nenhuma malha skinned ligada ao armature {arm.name}")
    return {
        "label": label,
        "file": str(path),
        "armature": arm.name,
        "bone_count": len(arm.data.bones),
        "skinned_meshes": meshes
    }

def main():
    a = args()
    result = {
        "blender_version": bpy.app.version_string,
        "purpose": "weight_coverage_audit_only_not_deformation_validation",
        "rigs": [
            inspect("girush_source", a.source),
            inspect("innerscene_masculina", a.male),
            inspect("innerscene_feminina", a.female)
        ]
    }
    out = Path(a.output).resolve()
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(result, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    summary = []
    for rig in result["rigs"]:
        summary.append({
            "label": rig["label"],
            "bones": rig["bone_count"],
            "meshes": len(rig["skinned_meshes"]),
            "unweighted_vertices": sum(m["unweighted_vertices"] for m in rig["skinned_meshes"]),
            "weighted_groups_without_matching_bone": sum(len(m["weighted_groups_without_matching_bone"]) for m in rig["skinned_meshes"])
        })
    print("SKIN_WEIGHT_AUDIT=" + json.dumps(summary))

if __name__ == "__main__":
    main()
