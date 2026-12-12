"""Prepara uma cópia de trabalho da base Girush para integração experimental no Godot.

O .blend original nunca é sobrescrito. O script religa/empacota texturas,
remove objetos de apresentação, corrige modificadores de armature sem alvo,
valida o rig e exporta um GLB de teste com ações.
"""
from __future__ import annotations

import argparse
import json
import shutil
import sys
from pathlib import Path

import bpy


def args_cli():
    raw = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", required=True)
    parser.add_argument("--work", required=True)
    parser.add_argument("--output", required=True)
    return parser.parse_args(raw)


def action_fcurves(action):
    """Compatível com ações clássicas e ações em camadas do Blender 4.4+."""
    encontrados = []
    legacy = getattr(action, "fcurves", None)
    if legacy is not None:
        try:
            encontrados.extend(list(legacy))
        except (TypeError, RuntimeError):
            pass
    for layer in getattr(action, "layers", []):
        for strip in getattr(layer, "strips", []):
            for slot in getattr(action, "slots", []):
                try:
                    bag = strip.channelbag(slot)
                except (AttributeError, TypeError, RuntimeError):
                    bag = None
                if bag is not None:
                    encontrados.extend(list(getattr(bag, "fcurves", [])))
    # Remove duplicatas mantendo a ordem.
    saida = []
    vistos = set()
    for curve in encontrados:
        pointer = curve.as_pointer()
        if pointer not in vistos:
            vistos.add(pointer)
            saida.append(curve)
    return saida


def main():
    args = args_cli()
    source = Path(args.source).resolve()
    work = Path(args.work).resolve()
    output = Path(args.output).resolve()
    if not source.is_file():
        raise RuntimeError(f"Arquivo-fonte não encontrado: {source}")
    work.parent.mkdir(parents=True, exist_ok=True)
    output.parent.mkdir(parents=True, exist_ok=True)

    # A cópia é o único arquivo Blender que será modificado.
    shutil.copy2(source, work)
    bpy.ops.wm.open_mainfile(filepath=str(work))

    texture_dir = source.parent
    texture_report = []
    for image in bpy.data.images:
        if image.source == "FILE":
            basename = Path(image.filepath).name
            candidate = texture_dir / basename
            if candidate.is_file():
                image.filepath = str(candidate)
                image.reload()
            if image.size[0] == 0 or image.size[1] == 0:
                raise RuntimeError(f"Textura não carregou: {image.name} ({image.filepath})")
            image.pack()
        texture_report.append({
            "name": image.name,
            "size": list(image.size),
            "packed": bool(image.packed_file),
            "filepath": image.filepath,
        })

    armatures = [obj for obj in bpy.data.objects if obj.type == "ARMATURE"]
    meshes = [obj for obj in bpy.data.objects if obj.type == "MESH"]
    if len(armatures) != 1:
        raise RuntimeError(f"Esperado exatamente 1 armature; encontrado {len(armatures)}")
    armature = armatures[0]
    if len(armature.data.bones) < 50:
        raise RuntimeError("Rig inesperadamente pequeno; abortando exportação.")

    # Religa texturas de personagem em materiais PBR simples e compatíveis com glTF.
    # O pacote original contém imagens empacotadas, mas alguns materiais chegam sem
    # nós Image Texture conectados ao Principled BSDF.
    imagens_por_arquivo = {}
    for image in bpy.data.images:
        if image.source == "FILE" and image.size[0] > 0 and image.size[1] > 0:
            imagens_por_arquivo.setdefault(Path(image.filepath).name.lower(), image)

    mapa_texturas = {
        "head": "baseMesh_A1_face.png",
        "body": "baseMesh_A1_body.png",
        "mat_eye": "black_eye.png",
        "material.000": "black_eye.png",
    }
    material_texturas = []
    for material in bpy.data.materials:
        arquivo = mapa_texturas.get(material.name.lower())
        if not arquivo:
            continue
        image = imagens_por_arquivo.get(arquivo.lower())
        if image is None:
            raise RuntimeError(f"Textura necessária ausente para {material.name}: {arquivo}")
        material.use_nodes = True
        nodes = material.node_tree.nodes
        principled = next((n for n in nodes if n.type == "BSDF_PRINCIPLED"), None)
        if principled is None:
            raise RuntimeError(f"Material {material.name} sem Principled BSDF.")
        texture_node = next((n for n in nodes if n.type == "TEX_IMAGE" and n.image == image), None)
        if texture_node is None:
            texture_node = nodes.new("ShaderNodeTexImage")
            texture_node.name = "Ascensao_Texture_" + material.name
            texture_node.image = image
            texture_node.interpolation = "Linear"
            texture_node.extension = "REPEAT"
        base_color = principled.inputs.get("Base Color")
        if base_color is None:
            raise RuntimeError(f"Material {material.name} sem entrada Base Color.")
        for link in list(material.node_tree.links):
            if link.to_node == principled and link.to_socket == base_color:
                material.node_tree.links.remove(link)
        material.node_tree.links.new(texture_node.outputs["Color"], base_color)
        # glTF requer Principled BSDF diretamente na entrada Surface do Material Output.
        output_material_node = next((n for n in nodes if n.type == "OUTPUT_MATERIAL"), None)
        if output_material_node is None:
            output_material_node = nodes.new("ShaderNodeOutputMaterial")
        surface = output_material_node.inputs.get("Surface")
        for link in list(material.node_tree.links):
            if link.to_node == output_material_node and link.to_socket == surface:
                material.node_tree.links.remove(link)
        material.node_tree.links.new(principled.outputs["BSDF"], surface)
        material_texturas.append({"material": material.name, "image": image.name,
                                  "file": arquivo, "size": list(image.size)})

    if len(material_texturas) < 4:
        raise RuntimeError(f"Texturas de personagem ligadas insuficientes: {material_texturas}")

    modifier_changes = []
    for mesh in meshes:
        bound = []
        for modifier in list(mesh.modifiers):
            if modifier.type == "ARMATURE":
                if modifier.object is None:
                    removed_name = modifier.name
                    mesh.modifiers.remove(modifier)
                    modifier_changes.append({"mesh": mesh.name, "removed": removed_name,
                                             "reason": "armature modifier sem alvo"})
                elif modifier.object == armature:
                    bound.append(modifier)
                else:
                    raise RuntimeError(
                        f"{mesh.name}: modificador aponta para outro armature ({modifier.object.name})"
                    )
        if not bound:
            raise RuntimeError(f"Malha sem vínculo de deformação: {mesh.name}")
        # Mantém o primeiro modificador válido; elimina duplicatas que aplicariam o rig duas vezes.
        for duplicate in bound[1:]:
            removed_name = duplicate.name
            mesh.modifiers.remove(duplicate)
            modifier_changes.append({"mesh": mesh.name, "removed": removed_name,
                                     "reason": "modificador de armature duplicado"})
        if mesh.parent != armature:
            mesh.parent = armature

    # Objetos de câmera/luz não pertencem ao avatar exportado.
    removed_scene_objects = []
    for obj in list(bpy.data.objects):
        if obj.type in {"CAMERA", "LIGHT"}:
            removed_scene_objects.append(obj.name)
            bpy.data.objects.remove(obj, do_unlink=True)

    # Corrige apenas caminhos de animação que apontam para nomes antigos do rig.
    # As malhas e os nomes dos ossos usados por pesos/vertex groups permanecem intactos.
    mapa_ossos_animacao = {
        'pose.bones["Spine3.001"]': 'pose.bones["Spine3.002"]',
        'pose.bones["hand001.L.001"]': 'pose.bones["hand001.L"]',
    }
    animation_track_retargets = []
    for action in bpy.data.actions:
        for curve in action_fcurves(action):
            caminho_original = curve.data_path
            caminho_novo = caminho_original
            for antigo, novo in mapa_ossos_animacao.items():
                caminho_novo = caminho_novo.replace(antigo, novo)
            if caminho_novo != caminho_original:
                curve.data_path = caminho_novo
                animation_track_retargets.append({
                    "action": action.name,
                    "from": caminho_original,
                    "to": caminho_novo,
                })
    if not animation_track_retargets:
        raise RuntimeError("Nenhuma trilha antiga de osso foi retargetada; validar API das ações do Blender.")

    # Confirma existência de ações depois do retarget.
    actions = []
    for action in bpy.data.actions:
        actions.append({
            "name": action.name,
            "frame_range": [float(action.frame_range[0]), float(action.frame_range[1])],
            "is_empty": bool(getattr(action, "is_empty", False)),
            "layers": len(action.layers) if hasattr(action, "layers") else None,
        })
    if not actions:
        raise RuntimeError("Nenhuma ação de animação foi encontrada.")

    bpy.context.scene["ascensao_tipo"] = "personagens"
    bpy.context.scene["ascensao_id"] = "girush_human_yw_preparacao"
    bpy.ops.object.select_all(action="DESELECT")
    export_objects = [armature] + meshes
    for obj in export_objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = armature

    # Salva a cópia editada antes da exportação para manter uma fonte de trabalho reproduzível.
    bpy.ops.wm.save_as_mainfile(filepath=str(work))

    export_kwargs = dict(
        filepath=str(output),
        export_format="GLB",
        use_selection=True,
        export_apply=False,
        export_animations=True,
        export_skins=True,
        export_materials="EXPORT",
        export_image_format="AUTO",
        export_yup=True,
    )
    # Exportar ações separadas, quando suportado pela versão instalada do add-on glTF.
    try:
        export_result = bpy.ops.export_scene.gltf(export_animation_mode="ACTIONS", **export_kwargs)
        animation_mode = "ACTIONS"
    except TypeError:
        export_result = bpy.ops.export_scene.gltf(**export_kwargs)
        animation_mode = "DEFAULT_COMPATIBILITY"

    if "FINISHED" not in export_result:
        raise RuntimeError(f"Exportador glTF não concluiu a operação: {export_result}")
    if not output.is_file() or output.stat().st_size < 10000:
        raise RuntimeError("GLB ausente ou pequeno demais; exportação não considerada válida.")

    report = {
        "source": str(source),
        "working_blend": str(work),
        "output_glb": str(output),
        "blender_version": bpy.app.version_string,
        "armature": armature.name,
        "bone_count": len(armature.data.bones),
        "meshes": [{"name": m.name, "vertices": len(m.data.vertices),
                    "polygons": len(m.data.polygons)} for m in meshes],
        "actions_found": actions,
        "animation_export_mode": animation_mode,
        "texture_status": texture_report,
        "modifier_changes": modifier_changes,
        "material_textures_linked": material_texturas,
        "animation_track_retargets": animation_track_retargets,
        "removed_camera_light_objects": removed_scene_objects,
        "glb_size_bytes": output.stat().st_size,
        "status": "EXPORTED_REQUIRES_GODOT_AND_VISUAL_VALIDATION",
    }
    report_path = output.with_suffix(".report.json")
    report_path.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n",
                           encoding="utf-8")
    print(json.dumps({
        "status": report["status"],
        "blender": report["blender_version"],
        "bones": report["bone_count"],
        "meshes": len(meshes),
        "actions": len(actions),
        "textures_packed": sum(1 for t in texture_report if t["packed"]),
        "glb_bytes": report["glb_size_bytes"],
        "animation_mode": animation_mode,
    }, ensure_ascii=False))


if __name__ == "__main__":
    main()
