#!/usr/bin/env python3
"""Audita rigs e animações de modelos glTF/GLB antes da integração no Godot.

A classificação humanoide é uma heurística baseada em nomes de juntas; ela
não substitui a inspeção do esqueleto nem a validação visual no motor.
Usa apenas a biblioteca padrão do Python.
"""
from __future__ import annotations

import argparse
import json
import struct
import sys
from pathlib import Path
from typing import Any

GLB_MAGIC = b"glTF"
GLB_JSON_CHUNK = 0x4E4F534A
HUMANOID_GROUPS = {
    "pelvis": ("hips", "pelvis", "root"),
    "spine": ("spine", "chest", "torso"),
    "head": ("head", "neck"),
    "arms": ("arm", "shoulder", "elbow", "wrist", "hand"),
    "legs": ("leg", "thigh", "knee", "ankle", "foot"),
}


def carregar_documento(caminho: Path) -> dict[str, Any]:
    dados = caminho.read_bytes()
    if caminho.suffix.lower() == ".gltf":
        documento = json.loads(dados.decode("utf-8"))
    elif caminho.suffix.lower() == ".glb":
        if len(dados) < 20:
            raise ValueError("GLB truncado: cabeçalho incompleto")
        magic, versao, tamanho = struct.unpack_from("<4sII", dados, 0)
        if magic != GLB_MAGIC or versao != 2:
            raise ValueError("Cabeçalho GLB inválido ou versão diferente de 2")
        if tamanho != len(dados):
            raise ValueError("Comprimento declarado no GLB não corresponde ao arquivo")
        tamanho_json, tipo_json = struct.unpack_from("<II", dados, 12)
        if tipo_json != GLB_JSON_CHUNK or 20 + tamanho_json > len(dados):
            raise ValueError("Chunk JSON principal ausente ou inválido")
        documento = json.loads(dados[20:20 + tamanho_json].decode("utf-8").rstrip(" \t\r\n\0"))
    else:
        raise ValueError(f"Formato não suportado: {caminho.suffix}")
    if not isinstance(documento, dict):
        raise ValueError("Documento glTF não é um objeto JSON")
    return documento


def auditar_documento(documento: dict[str, Any], caminho: str = "") -> dict[str, Any]:
    skins = documento.get("skins", [])
    animacoes = documento.get("animations", [])
    malhas = documento.get("meshes", [])
    nos = documento.get("nodes", [])
    nomes_juntas: list[str] = []
    for skin in skins if isinstance(skins, list) else []:
        if not isinstance(skin, dict):
            continue
        for indice in skin.get("joints", []):
            if isinstance(indice, int) and 0 <= indice < len(nos):
                no = nos[indice]
                if isinstance(no, dict):
                    nomes_juntas.append(str(no.get("name", "")))
    nomes = [nome.casefold() for nome in nomes_juntas if nome]
    grupos = [
        grupo for grupo, termos in HUMANOID_GROUPS.items()
        if any(any(termo in nome for termo in termos) for nome in nomes)
    ]
    return {
        "arquivo": caminho,
        "malhas": len(malhas) if isinstance(malhas, list) else 0,
        "skins": len(skins) if isinstance(skins, list) else 0,
        "animacoes": len(animacoes) if isinstance(animacoes, list) else 0,
        "nomes_animacoes": [
            str(item.get("name", f"animation_{i}"))
            for i, item in enumerate(animacoes) if isinstance(item, dict)
        ] if isinstance(animacoes, list) else [],
        "juntas_nomeadas": len(nomes_juntas),
        "grupos_humanoides_detectados": grupos,
        "candidato_humanoide": len(grupos) >= 4 and bool(skins),
        "observacao": "Heurística por nomes; confirmar rig, pesos, escala, pose e retarget no Godot.",
    }


def auditar_arquivo(caminho: Path) -> dict[str, Any]:
    try:
        return auditar_documento(carregar_documento(caminho), str(caminho))
    except (OSError, ValueError, UnicodeDecodeError, json.JSONDecodeError, struct.error) as erro:
        return {"arquivo": str(caminho), "erro": str(erro), "candidato_humanoide": False}


def inventariar(raiz: Path) -> dict[str, Any]:
    arquivos = sorted(
        arquivo for arquivo in raiz.rglob("*")
        if arquivo.is_file() and arquivo.suffix.lower() in {".gltf", ".glb"}
    )
    resultados = [auditar_arquivo(arquivo) for arquivo in arquivos]
    return {
        "raiz": str(raiz),
        "total_modelos": len(resultados),
        "modelos_com_rig": sum(item.get("skins", 0) > 0 for item in resultados),
        "modelos_com_animacoes": sum(item.get("animacoes", 0) > 0 for item in resultados),
        "candidatos_humanoides": sum(item.get("candidato_humanoide", False) for item in resultados),
        "modelos": resultados,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("raiz", type=Path, help="Pasta contendo modelos .gltf/.glb.")
    parser.add_argument("--json", dest="saida", type=Path, help="Gravar relatório JSON neste caminho.")
    parser.add_argument("--exigir-humanoide", action="store_true",
                        help="Retornar código 1 se nenhum candidato humanoide for encontrado.")
    args = parser.parse_args()
    raiz = args.raiz.expanduser().resolve()
    if not raiz.is_dir():
        print(f"ERRO: pasta não encontrada: {raiz}", file=sys.stderr)
        return 2
    relatorio = inventariar(raiz)
    serializado = json.dumps(relatorio, ensure_ascii=False, indent=2)
    print(serializado)
    if args.saida:
        args.saida.expanduser().resolve().write_text(serializado + "\n", encoding="utf-8")
    if args.exigir_humanoide and relatorio["candidatos_humanoides"] == 0:
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
