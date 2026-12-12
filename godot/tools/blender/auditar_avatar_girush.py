"""Audita visibilidade, bounds e materiais do .blend e do GLB Girush sem modificá-los."""
from __future__ import annotations
import argparse
import json
import sys
from pathlib import Path
import bpy
from mathutils import Vector

def cli():
    raw = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--blend", required=True)
    p.add_argument("--glb", required=True)
    p.add_argument("--output", required=True)
    return p.parse_args(raw)

def snapshot(label, meshes):
    rows = []
    all_points = []
    for obj in meshes:
        points = [obj.matrix_world @ Vector(corner) for corner in obj.bound_box]
        if points:
            all_points.extend(points)
            lo = [min(v[i] for v in points) for i in range(3)]
            hi = [max(v[i] for v in points) for i in range(3)]
        else:
            lo, hi = [0, 0, 0], [0, 0, 0]
        mats = []
        for slot in obj.material_slots:
            mat = slot.material
            if not mat:
                mats.append(None)
                continue
            color = list(mat.diffuse_color)
            nodes = list(mat.node_tree.nodes) if mat.use_nodes and mat.node_tree else []
            image_nodes = []
            links = []
            for node in nodes:
                if node.type == "TEX_IMAGE":
                    image = node.image
                    image_nodes.append({
                        "node": node.name,
                        "image": image.name if image else None,
                        "size": list(image.size) if image else None,
                        "packed": bool(image and image.packed_file),
                        "colorspace": image.colorspace_settings.name if image else None,
                    })
            if mat.use_nodes and mat.node_tree:
                for link in mat.node_tree.links:
                    links.append({
                        "from_node": link.from_node.name,
                        "from_socket": link.from_socket.name,
                        "to_node": link.to_node.name,
                        "to_socket": link.to_socket.name,
                    })
            mats.append({"name": mat.name, "diffuse_color": color,
                         "use_nodes": mat.use_nodes,
                         "nodes": [n.bl_idname for n in nodes],
                         "image_texture_nodes": image_nodes,
                         "node_links": links})
        rows.append({
            "name": obj.name, "vertices": len(obj.data.vertices),
            "polygons": len(obj.data.polygons), "dimensions": list(obj.dimensions),
            "bounds_min": lo, "bounds_max": hi,
            "hide_render": obj.hide_render, "hide_viewport": obj.hide_viewport,
            "hide_get": obj.hide_get(), "visible_get": obj.visible_get(),
            "collections": [c.name for c in obj.users_collection],
            "materials": mats,
            "image_texture_nodes": [
                {"material": slot.material.name, "images": [
                    node.image.name for node in slot.material.node_tree.nodes
                    if node.type == "TEX_IMAGE" and node.image
                ]}
                for slot in obj.material_slots if slot.material and slot.material.use_nodes
                and slot.material.node_tree
            ],
            "armature_modifiers": [{"name": m.name, "target": m.object.name if m.object else None}
                                   for m in obj.modifiers if m.type == "ARMATURE"],
            "vertex_groups": len(obj.vertex_groups),
        })
    if all_points:
        lo = [min(v[i] for v in all_points) for i in range(3)]
        hi = [max(v[i] for v in all_points) for i in range(3)]
    else:
        lo, hi = None, None
    return {"label": label, "mesh_count": len(meshes), "bounds_min": lo,
            "bounds_max": hi, "meshes": rows,
            "scene_objects": [{"name": o.name, "type": o.type,
                               "hide_render": o.hide_render, "hide_viewport": o.hide_viewport}
                              for o in bpy.context.scene.objects]}

def main():
    a = cli()
    results = []
    bpy.ops.wm.open_mainfile(filepath=str(Path(a.blend).resolve()))
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    results.append(snapshot("prepared_blend", meshes))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(Path(a.glb).resolve()))
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    results.append(snapshot("exported_glb", meshes))
    exported_texture_links = sum(
        len(entry["images"])
        for mesh in results[1]["meshes"]
        for entry in mesh.get("image_texture_nodes", [])
    )
    if exported_texture_links < 4:
        raise RuntimeError(
            f"GLB exportado sem as texturas esperadas: {exported_texture_links} ligações."
        )
    report = {"blender_version": bpy.app.version_string, "snapshots": results}
    dest = Path(a.output).resolve()
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print("GIRUSH_AUDIT=" + json.dumps({
        "blend_meshes": results[0]["mesh_count"],
        "glb_meshes": results[1]["mesh_count"],
        "glb_bounds_min": results[1]["bounds_min"],
        "glb_bounds_max": results[1]["bounds_max"],
        "glb_visible": sum(1 for m in results[1]["meshes"] if m["visible_get"] and not m["hide_render"]),
    }, ensure_ascii=False))

if __name__ == "__main__":
    main()
