"""Exporta a seleção atual do Blender para o pipeline de modelos do Ascensão.

Uso:
1. Selecione os objetos que pertencem ao recurso (malhas, armature e raízes).
2. Defina em Scene > Custom Properties:
   ascensao_tipo = "personagens", "criaturas", "armas" ou "cenario"
   ascensao_id = identificador_estavel_sem_espacos
3. Execute este arquivo pelo Text Editor do Blender ou:
   blender arquivo.blend --background --python exportar_glb_ascensao.py

O script valida a estrutura e exporta GLB. Ele não cria arte automaticamente.
"""
from __future__ import annotations

import json
import re
from datetime import datetime, timezone
from pathlib import Path

import bpy

TIPOS_VALIDOS = {"personagens", "criaturas", "armas", "cenario"}
RAIZ_GODOT = Path(__file__).resolve().parents[2]
PASTA_ASSETS = RAIZ_GODOT / "assets" / "modelos"


def falhar(mensagem: str) -> None:
    raise RuntimeError(f"[Ascensão] {mensagem}")


def validar_recurso() -> tuple[str, str, list[bpy.types.Object]]:
    cena = bpy.context.scene
    tipo = str(cena.get("ascensao_tipo", "")).strip().lower()
    recurso_id = str(cena.get("ascensao_id", "")).strip().lower()

    if tipo not in TIPOS_VALIDOS:
        falhar("Defina ascensao_tipo como: " + ", ".join(sorted(TIPOS_VALIDOS)))
    if not re.fullmatch(r"[a-z0-9_]+", recurso_id):
        falhar("ascensao_id deve conter apenas letras minúsculas, números e _.")

    selecionados = list(bpy.context.selected_objects)
    if not selecionados:
        falhar("Nenhum objeto selecionado para exportação.")

    malhas = [obj for obj in selecionados if obj.type == "MESH"]
    armatures = [obj for obj in selecionados if obj.type == "ARMATURE"]
    if not malhas:
        falhar("A seleção precisa conter ao menos uma malha.")

    if tipo in {"personagens", "criaturas"}:
        if not armatures:
            falhar("Personagens e criaturas precisam exportar seu armature junto.")
        armatures_selecionados = set(armatures)
        for malha in malhas:
            vinculada = any(
                modificador.type == "ARMATURE"
                and modificador.object in armatures_selecionados
                for modificador in malha.modifiers
            )
            if not vinculada:
                falhar(f"A malha '{malha.name}' não está vinculada ao armature selecionado.")

    nomes = [obj.name for obj in selecionados]
    if len(nomes) != len(set(nomes)):
        falhar("Há nomes de objetos duplicados na seleção.")

    return tipo, recurso_id, selecionados


def exportar() -> Path:
    tipo, recurso_id, selecionados = validar_recurso()
    destino_dir = PASTA_ASSETS / tipo
    destino_dir.mkdir(parents=True, exist_ok=True)
    destino = destino_dir / f"{recurso_id}.glb"

    bpy.ops.object.select_all(action="DESELECT")
    for objeto in selecionados:
        objeto.select_set(True)
    bpy.context.view_layer.objects.active = selecionados[0]

    resultado = bpy.ops.export_scene.gltf(
        filepath=str(destino),
        export_format="GLB",
        use_selection=True,
        export_apply=False,
        export_animations=True,
        export_skins=True,
        export_materials="EXPORT",
        export_image_format="AUTO",
        export_yup=True,
    )
    if "FINISHED" not in resultado or not destino.is_file() or destino.stat().st_size == 0:
        falhar("O exportador glTF não produziu um arquivo GLB válido.")

    manifesto = {
        "id": recurso_id,
        "tipo": tipo,
        "arquivo": destino.name,
        "objetos": [obj.name for obj in selecionados],
        "blender": bpy.app.version_string,
        "exportado_em_utc": datetime.now(timezone.utc).isoformat(),
        "revisao_visual": "aguardando_validacao_no_godot",
    }
    destino.with_suffix(".json").write_text(
        json.dumps(manifesto, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(f"[Ascensão] GLB exportado: {destino}")
    print("[Ascensão] O arquivo ainda precisa ser importado, inspecionado e testado no Godot.")
    return destino


if __name__ == "__main__":
    exportar()
