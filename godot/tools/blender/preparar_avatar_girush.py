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
    texture_map = {
        "baseMesh_A1_body.png": texture_dir / "baseMesh_A1_body.png",
        "baseMesh_A1_face.png": texture_dir / "baseMesh_A1_face.png",
        "black_eye.png": texture_dir / "black_eye.png",
        "baseMesh_A1_body_paint.png": texture_dir / "baseMesh_A1_body_paint.png",
        "displacemap.png": texture_dir / "displacemap.png",
    }
    texture_report = []
    for image in bpy.data.images:
        key = image.name.split(".")[0]
        if key in texture_map and texture_map[key].is_file():
            image.filepath = str(texture_map[key])
            image.reload()
        elif image.source == "FILE" and image.size[0] == 0:
            basename = Path(image.filepath).name
            candidate = texture_dir / basename
            if candidate.is_file():
                image.filepath = str(candidate)
                image.reload()
        if image.source == "FILE":
            if image.size[0] == 0 or image.size[1] == 0:
                raise RuntimeError(f"Textura não carregou: {image.name} ({image.filepath})")
            image.pack()
        texture_report.append({
            "name": image.name,
            "size": list(image.size),
            "packed": bool(image.packed_file),
            "filepath": image.filepath,
        })

    armatures = [o for o in bpy.data.objects if o.type == "ARMATURE"]
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    if len(armatures) != 1:
        raise RuntimeError(f"Esperado exatamente 1 armature; encontrado {len(armatures)}")
    armature = armatures[0]
    if len(armature.data.bones) < 50:
        raise RuntimeError("Rig inesperadamente pequeno; abortando exportação.")

    modifier_changes = []
    for mesh in meshes:
        bound = []
        for modifier in list(mesh.modifiers):
            if modifier.type == "ARMATURE":
                if modifier.object is None:
                    mesh.modifiers.remove(modifier)
                    modifier_changes.append({"mesh": mesh.name, "removed": modifier.name,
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
            mesh.modifiers.remove(duplicate)
            modifier_changes.append({"mesh": mesh.name, "removed": duplicate.name,
                                     "reason": "modificador de armature duplicado"})
        if mesh.parent != armature:
            mesh.parent = armature

    # Objetos de câmera/luz não pertencem ao avatar exportado.
    removed_scene_objects = []
    for obj in list(bpy.data.objects):
        if obj.type in {"CAMERA", "LIGHT"}:
            removed_scene_objects.append(obj.name)
            bpy.data.objects.remove(obj, do_unlink=True)

    # Confirma existência de ações; não inventa nem retargeta animações.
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
        bpy.ops.export_scene.gltf(export_animation_mode="ACTIONS", **export_kwargs)
        animation_mode = "ACTIONS"
    except TypeError:
        bpy.ops.export_scene.gltf(**export_kwargs)
        animation_mode = "DEFAULT_COMPATIBILITY"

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
