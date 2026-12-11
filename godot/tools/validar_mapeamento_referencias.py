#!/usr/bin/env python3
"""Valida os 18 candidatos de cenário mapeados às referências visuais do usuário.

A validação é somente de metadados: não aprova a qualidade visual nem substitui
a importação dos GLBs, a inspeção de colisões ou o benchmark Android.
"""
from __future__ import annotations

import argparse
import json
import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DEFAULT_MANIFEST = ROOT.parent / "assets" / "catalogos" / "triagem_funcional_v1.json"

# ID do catálogo -> descrição curta da referência visual correspondente.
REFERENCIAS = {
    "winch_stone_well": "Poço com telhado, guincho e balde",
    "tavern_witches_cauldron": "Caldeirão com tampa e líquido",
    "tavern_silverleaf_harp": "Harpa de madeira",
    "tavern_merchants_balance": "Balança de pratos",
    "tavern_enchanted_chess": "Tabuleiro de xadrez",
    "tavern_court_lute": "Alaúde",
    "tavern_apothecary_cabinet": "Armário de madeira",
    "building_riverside_watermill": "Roda d'água",
    "hamlet_windmill": "Moinho de vento",
    "geared_fortress_gate": "Portão duplo de fortaleza",
    "fieldcraft_06_tavern_tap_barrel": "Barril com torneira",
    "building_wayfarer_tavern": "Casa de dois pavimentos em enxaimel",
    "building_wayfarer_stables": "Edificação rural / estábulo",
    "building_rivergate_stone_bridge": "Ponte de pedra com vão móvel",
    "building_forest_abbey_chapel": "Capela de pedra",
    "building_dwarven_mine_gate": "Entrada de mina",
    "building_border_watchtower": "Torre de vigia",
    "arched_oak_door": "Porta em arco de pedra",
}


def validar_documento(documento: dict) -> list[str]:
    erros: list[str] = []
    assets = documento.get("assets")
    if not isinstance(assets, list):
        return ["Campo 'assets' ausente ou não é uma lista."]

    por_id: dict[str, dict] = {}
    duplicados: set[str] = set()
    for item in assets:
        if not isinstance(item, dict) or not isinstance(item.get("id"), str):
            erros.append("Existe registro sem ID textual.")
            continue
        asset_id = item["id"]
        if asset_id in por_id:
            duplicados.add(asset_id)
        por_id[asset_id] = item
    if duplicados:
        erros.append("IDs duplicados no manifesto: " + ", ".join(sorted(duplicados)))

    for asset_id, descricao in REFERENCIAS.items():
        item = por_id.get(asset_id)
        if item is None:
            erros.append(f"{asset_id}: candidato ausente ({descricao}).")
            continue

        glb = item.get("arquivo_glb")
        if not isinstance(glb, str) or not glb.endswith(f"/{asset_id}/{asset_id}.glb"):
            erros.append(f"{asset_id}: caminho GLB inesperado: {glb!r}.")

        dimensoes = item.get("dimensoes_m")
        if (not isinstance(dimensoes, list) or len(dimensoes) != 3
                or any(not isinstance(v, (int, float)) or not math.isfinite(v) or v <= 0
                       for v in dimensoes)):
            erros.append(f"{asset_id}: dimensões precisam ser três números positivos finitos.")

        animacoes = item.get("animacoes")
        if not isinstance(animacoes, list) or any(not isinstance(a, str) or not a for a in animacoes):
            erros.append(f"{asset_id}: lista de animações inválida.")

        preview = item.get("preview")
        if not isinstance(preview, str) or not preview:
            erros.append(f"{asset_id}: caminho de preview ausente.")

    return erros


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--manifest", type=Path, default=DEFAULT_MANIFEST)
    parser.add_argument("--json-out", type=Path, help="Grava relatório JSON opcional.")
    args = parser.parse_args()

    try:
        documento = json.loads(args.manifest.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        print(f"ERRO ao ler manifesto: {exc}", file=sys.stderr)
        return 2

    erros = validar_documento(documento)
    relatorio = {
        "referencias_mapeadas": len(REFERENCIAS),
        "candidatos_encontrados": len(REFERENCIAS) - sum(
            1 for erro in erros if "candidato ausente" in erro
        ),
        "erros": erros,
        "resultado": "APROVADO" if not erros else "REPROVADO",
        "limite": "Validação de metadados; não certifica qualidade visual ou integração no Godot.",
    }
    saida = json.dumps(relatorio, ensure_ascii=False, indent=2)
    print(saida)
    if args.json_out:
        args.json_out.parent.mkdir(parents=True, exist_ok=True)
        args.json_out.write_text(saida + "\n", encoding="utf-8")
    return 0 if not erros else 1


if __name__ == "__main__":
    raise SystemExit(main())
