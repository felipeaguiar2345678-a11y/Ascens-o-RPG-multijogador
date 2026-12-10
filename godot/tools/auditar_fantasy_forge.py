#!/usr/bin/env python3
"""Inventaria ZIPs Fantasy Forge sem extrair nem modificar os arquivos originais.

Uso:
  python3 godot/tools/auditar_fantasy_forge.py \
    --zip "/caminho/FantasyForge_Original_GLB.zip" \
    --zip "/caminho/FantasyForge_LOD1_GLB.zip" \
    --zip "/caminho/FantasyForge_LOD2_GLB.zip" \
    --zip "/caminho/FantasyForge_Blender_Sources.zip" \
    --saida "build/auditoria_fantasy_forge"

A ferramenta lê somente o diretório central dos ZIPs. Não extrai arquivos,
não altera fontes e não envia assets para o Git.
"""
from __future__ import annotations

import argparse
import csv
import json
import re
import zipfile
from collections import Counter
from pathlib import Path
from typing import Any

EXTENSOES_MODELO = {".glb", ".gltf", ".fbx", ".obj", ".blend"}
TERMOS = {
    "criatura": ("monster", "creature", "beast", "dragon", "golem", "goblin",
                 "skeleton", "wolf", "serpent", "boss", "spider", "slime"),
    "construcao": ("building", "house", "tavern", "chapel", "abbey", "bridge",
                   "mill", "stable", "watchtower", "well", "castle", "tower"),
    "vegetacao": ("tree", "oak", "spruce", "willow", "fern", "mushroom",
                  "flower", "grass", "bush", "vine", "plant", "root"),
}


def classificar(nome: str, extensao: str) -> str:
    texto = nome.lower()
    if extensao in EXTENSOES_MODELO:
        for categoria, termos in TERMOS.items():
            if any(re.search(rf"(^|[/_ -]){re.escape(t)}([/_ .-]|$)", texto)
                   for t in termos):
                return categoria
        return "modelo_nao_classificado"
    if extensao in {".png", ".jpg", ".jpeg", ".webp", ".tga"}:
        return "textura_ou_imagem"
    if extensao in {". gltf", ".bin"}:
        return "dependencia_modelo"
    return "outro"


def inventariar(arquivo_zip: Path) -> list[dict[str, Any]]:
    linhas: list[dict[str, Any]] = []
    with zipfile.ZipFile(arquivo_zip) as pacote:
        for info in pacote.infolist():
            if info.is_dir():
                continue
            caminho = info.filename
            ext = Path(caminho).suffix.lower()
            linhas.append({
                "arquivo_zip": arquivo_zip.name,
                "caminho_interno": caminho,
                "extensao": ext,
                "tamanho_bytes": info.file_size,
                "compressao": info.compress_type,
                "categoria_sugerida": classificar(caminho, ext),
                "modelo_3d": ext in EXTENSOES_MODELO,
            })
    return linhas


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--zip", dest="zips", action="append", required=True,
                        help="Arquivo ZIP; pode ser informado várias vezes.")
    parser.add_argument("--saida", required=True, help="Pasta para relatórios.")
    args = parser.parse_args()

    saida = Path(args.saida)
    saida.mkdir(parents=True, exist_ok=True)
    todos: list[dict[str, Any]] = []
    erros: list[str] = []

    for nome in args.zips:
        caminho = Path(nome)
        if not caminho.is_file():
            erros.append(f"Arquivo não encontrado: {caminho}")
            continue
        try:
            linhas = inventariar(caminho)
            todos.extend(linhas)
            print(f"[OK] {caminho.name}: {len(linhas)} arquivos indexados")
        except (OSError, zipfile.BadZipFile, RuntimeError) as exc:
            erros.append(f"{caminho}: {exc}")

    campos = ["arquivo_zip", "caminho_interno", "extensao", "tamanho_bytes",
              "compressao", "categoria_sugerida", "modelo_3d"]
    with (saida / "inventario.csv").open("w", newline="", encoding="utf-8-sig") as f:
        escritor = csv.DictWriter(f, fieldnames=campos)
        escritor.writeheader()
        escritor.writerows(todos)

    contagem = Counter(linha["categoria_sugerida"] for linha in todos)
    resumo = {
        "arquivos_zip_solicitados": args.zips,
        "total_arquivos_indexados": len(todos),
        "total_modelos_3d": sum(1 for x in todos if x["modelo_3d"]),
        "por_categoria": dict(sorted(contagem.items())),
        "erros": erros,
        "observacao": (
            "Classificação por nome é apenas sugestão. Não confirma conteúdo, "
            "qualidade, rig, animações, licença, importação ou desempenho."
        ),
    }
    (saida / "resumo.json").write_text(
        json.dumps(resumo, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(f"[FIM] {len(todos)} arquivos; {len(erros)} erro(s). Saída: {saida}")
    return 1 if erros else 0


if __name__ == "__main__":
    raise SystemExit(main())
