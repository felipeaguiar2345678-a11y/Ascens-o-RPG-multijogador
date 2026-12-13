import bpy, json
from pathlib import Path

source = Path("godot/assets/characters/girush_stylized_humanoid/extracted/baseMesh_A1_(human_YW)_by_Girush.blend").resolve()
dest = Path("/tmp/girush_humanoide.glb")
bpy.ops.wm.open_mainfile(filepath=str(source))
meshes = [o for o in bpy.data.objects if o.type == "MESH"]
rigs = [o for o in bpy.data.objects if o.type == "ARMATURE"]
if not meshes or len(rigs) != 1:
    raise RuntimeError(f"Estrutura inesperada: {len(meshes)} malhas, {len(rigs)} armatures")

base = source.parent
image_files = {
    "baseMesh_A1_body.png": base / "baseMesh_A1_body.png",
    "baseMesh_A1_face.png": base / "baseMesh_A1_face.png",
    "black_eye.png": base / "black_eye.png",
    "baseMesh_A1_body_paint.png": base / "baseMesh_A1_body_paint.png",
}
loaded = {}
image_diagnostics = []
for filename, filepath in image_files.items():
    if not filepath.is_file():
        image_diagnostics.append({"file": filename, "exists": False})
        continue
    img = bpy.data.images.load(str(filepath), check_existing=True)
    img.pack()
    loaded[filename] = img
    image_diagnostics.append({"file": filename, "exists": True,
                              "size": list(img.size), "packed": img.packed_file is not None})

# O .blend original contém materiais legados com shaders padrão, mas sem
# conexões de imagem. Reconstituímos apenas associações inequívocas pelo
# nome do material e pelas texturas presentes no pacote CC0.
texture_map = {
    "body": "baseMesh_A1_body.png",
    "head": "baseMesh_A1_face.png",
    "mat_eye": "black_eye.png",
    "Material.000": "black_eye.png",
}
material_repairs = []
for mat in bpy.data.materials:
    filename = texture_map.get(mat.name)
    if not filename or filename not in loaded:
        material_repairs.append({"material": mat.name, "texture": None,
                                 "action": "preservado_sem_mapeamento_inequivoco"})
        continue
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    principled = next((n for n in nodes if n.type == "BSDF_PRINCIPLED"), None)
    if principled is None:
        principled = nodes.new("ShaderNodeBsdfPrincipled")
    output = next((n for n in nodes if n.type == "OUTPUT_MATERIAL"), None)
    if output is None:
        output = nodes.new("ShaderNodeOutputMaterial")
    if not any(l.from_node == principled and l.to_node == output for l in mat.node_tree.links):
        mat.node_tree.links.new(principled.outputs["BSDF"], output.inputs["Surface"])
    image_node = next((n for n in nodes if n.type == "TEX_IMAGE" and n.image == loaded[filename]), None)
    if image_node is None:
        image_node = nodes.new("ShaderNodeTexImage")
        image_node.image = loaded[filename]
    image_node.interpolation = "Linear"
    image_node.label = "Textura original recuperada"
    base_color = principled.inputs.get("Base Color")
    if base_color is None:
        raise RuntimeError(f"Material {mat.name} sem entrada Base Color.")
    if not any(l.from_node == image_node and l.to_node == principled and l.to_socket == base_color for l in mat.node_tree.links):
        mat.node_tree.links.new(image_node.outputs["Color"], base_color)
    material_repairs.append({"material": mat.name, "texture": filename,
                             "action": "imagem_conectada_ao_base_color"})

for obj in meshes:
    for slot in obj.material_slots:
        if slot.material is None:
            raise RuntimeError(f"Material vazio em {obj.name}.")

material_diagnostics = []
for mat in bpy.data.materials:
    nodes_info = []
    links_info = []
    if mat.node_tree:
        for node in mat.node_tree.nodes:
            item = {"type": node.type, "name": node.name}
            if node.type == "TEX_IMAGE":
                item.update({"image": node.image.name if node.image else None,
                             "packed": bool(node.image and node.image.packed_file)})
            nodes_info.append(item)
        links_info = [{"from": l.from_node.name, "from_socket": l.from_socket.name,
                       "to": l.to_node.name, "to_socket": l.to_socket.name}
                      for l in mat.node_tree.links]
    material_diagnostics.append({"name": mat.name, "nodes": nodes_info, "links": links_info})

# A action "NONE" contém F-curves com data_path inválido (confirmado nos
# logs do Blender 5.0.1). Excluímos somente essa ação da CÓPIA em memória
# usada no GLB; o .blend original e todas as ações originais permanecem intactos.
excluded_actions = []
for action in list(bpy.data.actions):
    if action.name == "NONE":
        excluded_actions.append({
            "name": action.name,
            "reason": "fcurves_com_data_path_invalido_no_exportador_gltf"
        })
        bpy.data.actions.remove(action, do_unlink=True)

bpy.ops.object.select_all(action="DESELECT")
for obj in meshes + rigs:
    obj.select_set(True)
bpy.context.view_layer.objects.active = rigs[0]
result = bpy.ops.export_scene.gltf(
    filepath=str(dest), export_format="GLB", use_selection=True,
    export_apply=False, export_animations=True, export_skins=True,
    export_morph=True, export_materials="EXPORT",
    export_image_format="AUTO", export_yup=True,
    export_animation_mode="ACTIONS"
)
if "FINISHED" not in result or not dest.is_file() or dest.stat().st_size < 10000:
    raise RuntimeError("Exportação GLB não produziu arquivo plausível.")

manifest = {
    "source": str(source),
    "license": "CC0 declarado; ver ORIGEM_E_LICENCA.md",
    "blender": bpy.app.version_string,
    "meshes": [o.name for o in meshes],
    "armature": rigs[0].name,
    "bones": len(rigs[0].data.bones),
    "actions": [a.name for a in bpy.data.actions],
    "excluded_actions_from_export_copy": excluded_actions,
    "images": image_diagnostics,
    "material_repairs": material_repairs,
    "materials": material_diagnostics,
    "glb_bytes": dest.stat().st_size,
    "status": "exportado_para_validacao_godot; nao_aprovado_como_avatar_final"
}
Path("/tmp/girush_manifest.json").write_text(
    json.dumps(manifest, ensure_ascii=False, indent=2) + "\n"
)
print("GIRUSH_EXPORT_OK", json.dumps(manifest, ensure_ascii=False))
