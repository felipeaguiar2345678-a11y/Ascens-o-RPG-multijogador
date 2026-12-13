import bpy, json
from pathlib import Path
source = Path("godot/assets/characters/girush_stylized_humanoid/extracted/baseMesh_A1_(human_YW)_by_Girush.blend").resolve()
dest = Path("/tmp/girush_humanoide.glb")
bpy.ops.wm.open_mainfile(filepath=str(source))
meshes = [o for o in bpy.data.objects if o.type == "MESH"]
rigs = [o for o in bpy.data.objects if o.type == "ARMATURE"]
if not meshes or len(rigs) != 1:
    raise RuntimeError(f"Estrutura inesperada: {len(meshes)} malhas, {len(rigs)} armatures")
images = []
for img in bpy.data.images:
    if img.source == "FILE":
        try:
            img.filepath = bpy.path.abspath(img.filepath)
            img.reload()
            exists = Path(img.filepath).is_file()
            images.append({"name": img.name, "size": list(img.size), "exists": exists})
            if exists: img.pack()
        except Exception as exc:
            images.append({"name": img.name, "error": str(exc)})
bpy.ops.object.select_all(action="DESELECT")
for obj in meshes + rigs: obj.select_set(True)
bpy.context.view_layer.objects.active = rigs[0]
result = bpy.ops.export_scene.gltf(filepath=str(dest), export_format="GLB",
    use_selection=True, export_apply=False, export_animations=True,
    export_skins=True, export_morph=True, export_materials="EXPORT",
    export_image_format="AUTO", export_yup=True, export_animation_mode="ACTIONS")
if "FINISHED" not in result or not dest.is_file() or dest.stat().st_size < 10000:
    raise RuntimeError("Exportação GLB não produziu arquivo plausível.")
material_diagnostics = []
for mat in bpy.data.materials:
    entry = {"name": mat.name, "use_nodes": mat.use_nodes, "nodes": []}
    if mat.use_nodes and mat.node_tree:
        for node in mat.node_tree.nodes:
            if node.type == "TEX_IMAGE":
                entry["nodes"].append({
                    "type": node.type,
                    "image": node.image.name if node.image else None,
                    "filepath": bpy.path.abspath(node.image.filepath) if node.image else None,
                    "exists": bool(node.image and node.image.source == "FILE" and Path(bpy.path.abspath(node.image.filepath)).is_file())
                })
    material_diagnostics.append(entry)
manifest = {"source": str(source), "license": "CC0 declarado; ver ORIGEM_E_LICENCA.md",
    "blender": bpy.app.version_string, "meshes": [o.name for o in meshes],
    "armature": rigs[0].name, "bones": len(rigs[0].data.bones),
    "actions": [a.name for a in bpy.data.actions], "images": images, "materials": material_diagnostics,
    "glb_bytes": dest.stat().st_size,
    "status": "exportado_para_validacao_godot_nao_aprovado_como_avatar_final"}
Path("/tmp/girush_manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2)+"\n")
print("GIRUSH_EXPORT_OK", json.dumps(manifest, ensure_ascii=False))
