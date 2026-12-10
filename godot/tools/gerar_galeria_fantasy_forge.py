#!/usr/bin/env python3
"""Gera uma galeria HTML local dos modelos Fantasy Forge já extraídos.

Não baixa, move, modifica nem reexporta os GLBs. Copia somente previews PNG/JPG
para a pasta de saída e cria um catálogo HTML/JSON/CSV para seleção visual.
"""
from __future__ import annotations

import argparse
import csv
import html
import json
import re
import shutil
from pathlib import Path
from typing import Any

EXTENSOES_IMAGEM = {".png", ".jpg", ".jpeg", ".webp"}
TERMOS = {
    "Criaturas": ("creature", "monster", "beast", "dragon", "golem", "goblin",
                  "skeleton", "wolf", "serpent", "crab", "centipede", "jellyfish",
                  "leech", "spider", "slime", "orc", "mage", "siren", "wraith"),
    "Construções": ("house", "tavern", "chapel", "abbey", "bridge", "mill",
                    "stable", "watchtower", "well", "castle", "tower", "door",
                    "boathouse", "windmill", "gate", "forge"),
    "Vegetação": ("tree", "oak", "spruce", "willow", "fern", "mushroom",
                  "flower", "grass", "bush", "vine", "plant", "root", "leaf",
                  "reed", "ivy", "moss", "shrub"),
}


def categoria(nome: str) -> str:
    texto = nome.lower()
    for grupo, termos in TERMOS.items():
        if any(re.search(rf"(^|[_\-\s]){re.escape(t)}([_\-\s]|$)", texto)
               for t in termos):
            return grupo
    return "Props e outros"


def _strings_animacao(valor: Any) -> list[str]:
    encontrados: list[str] = []
    chaves = {"animation", "animations", "animation_names", "clips", "clip"}
    def visitar(item: Any, chave: str = "") -> None:
        if isinstance(item, dict):
            for k, v in item.items():
                if k.lower() in chaves:
                    if isinstance(v, str):
                        encontrados.append(v)
                    elif isinstance(v, list):
                        for entrada in v:
                            if isinstance(entrada, str):
                                encontrados.append(entrada)
                            elif isinstance(entrada, dict):
                                nome = entrada.get("name") or entrada.get("Name")
                                if isinstance(nome, str):
                                    encontrados.append(nome)
                    elif isinstance(v, dict):
                        nome = v.get("name") or v.get("Name")
                        if isinstance(nome, str):
                            encontrados.append(nome)
                visitar(v, k)
        elif isinstance(item, list):
            for v in item:
                visitar(v, chave)
    visitar(valor)
    return sorted(set(encontrados), key=str.casefold)


def _ler_json(caminho: Path) -> dict[str, Any]:
    try:
        valor = json.loads(caminho.read_text(encoding="utf-8"))
        return valor if isinstance(valor, dict) else {}
    except (OSError, UnicodeDecodeError, json.JSONDecodeError):
        return {}


def _encontrar_modelos(raiz: Path) -> list[Path]:
    candidatos = list(raiz.glob("FantasyForge/assets/*/*.glb"))
    if not candidatos:
        candidatos = list(raiz.glob("assets/*/*.glb"))
    if not candidatos:
        candidatos = list(raiz.rglob("*.glb"))
    # Exclui cópias de LOD para manter um cartão por modelo-base.
    candidatos = [p for p in candidatos
                  if not any(parte.lower() in {"lod1", "lod2", "lods"}
                             for parte in p.parts)]
    unicos = {p.resolve(): p for p in candidatos}
    return sorted(unicos.values(), key=lambda p: p.parent.name.casefold())


def _preview(pasta: Path, nome: str, metadados: dict[str, Any],
             raiz: Path) -> Path | None:
    # A coleção Fantasy Forge mantém os previews centralizados em
    # FantasyForge/previews; asset.json informa o caminho com barras Windows.
    arquivos = metadados.get("files", {})
    declarado = arquivos.get("preview") if isinstance(arquivos, dict) else None
    candidatos: list[Path] = []
    if isinstance(declarado, str) and declarado.strip():
        relativo = Path(declarado.replace("\\\\", "/").replace("\\", "/"))
        candidatos.extend((raiz / relativo, raiz / "FantasyForge" / relativo,
                           raiz.parent / relativo))
    candidatos.extend((raiz / "FantasyForge" / "previews" / f"{nome}{ext}"
                       for ext in sorted(EXTENSOES_IMAGEM)))
    for candidato in candidatos:
        if candidato.is_file() and candidato.suffix.lower() in EXTENSOES_IMAGEM:
            return candidato

    imagens = sorted((p for p in pasta.iterdir()
                      if p.is_file() and p.suffix.lower() in EXTENSOES_IMAGEM),
                     key=lambda p: p.name.casefold())
    exatos = [p for p in imagens if p.stem.casefold() == nome.casefold()]
    return exatos[0] if exatos else (imagens[0] if imagens else None)


def gerar(raiz: Path, saida: Path) -> dict[str, Any]:
    raiz = raiz.expanduser().resolve()
    saida = saida.expanduser().resolve()
    if not raiz.is_dir():
        raise FileNotFoundError(f"Pasta de assets não encontrada: {raiz}")
    modelos = _encontrar_modelos(raiz)
    if not modelos:
        raise FileNotFoundError(
            "Nenhum GLB encontrado. Esperado: FantasyForge/assets/<modelo>/<modelo>.glb"
        )

    pasta_imagens = saida / "previews"
    pasta_imagens.mkdir(parents=True, exist_ok=True)
    registros: list[dict[str, Any]] = []
    for glb in modelos:
        nome = glb.stem
        metadados = _ler_json(glb.parent / "asset.json")
        preview = _preview(glb.parent, nome, metadados, raiz)
        preview_relativo = ""
        if preview:
            destino = pasta_imagens / f"{nome}{preview.suffix.lower()}"
            shutil.copy2(preview, destino)
            preview_relativo = destino.relative_to(saida).as_posix()
        try:
            tamanho = glb.stat().st_size
        except OSError:
            tamanho = 0
        animacoes = _strings_animacao(metadados)
        registros.append({
            "nome": nome,
            "categoria": categoria(nome),
            "arquivo_glb": str(glb.relative_to(raiz)),
            "tamanho_bytes": tamanho,
            "tamanho_mb": round(tamanho / (1024 * 1024), 2),
            "preview": preview_relativo,
            "tem_preview": bool(preview_relativo),
            "animacoes": animacoes,
            "quantidade_animacoes_metadados": len(animacoes),
            "metadados": metadados,
        })

    dados = json.dumps(registros, ensure_ascii=False).replace("</", "<\\/")
    cards = []
    for item in registros:
        nome = html.escape(item["nome"])
        grupo = html.escape(item["categoria"])
        imagem = (f'<img loading="lazy" src="{html.escape(item["preview"])}" '
                  f'alt="Prévia de {nome}">') if item["preview"] else (
                  '<div class="sem-preview">Prévia não encontrada</div>')
        anim = ", ".join(item["animacoes"][:8]) or "Não informado no asset.json"
        extra = f" (+{len(item['animacoes']) - 8})" if len(item["animacoes"]) > 8 else ""
        cards.append(
            f'<article class="card" data-category="{grupo}" data-name="{nome.lower()}">'
            f'<div class="thumb">{imagem}</div><div class="body">'
            f'<span class="tag">{grupo}</span><h2>{nome}</h2>'
            f'<p>{item["tamanho_mb"]:.2f} MB · {len(item["animacoes"])} animações no JSON</p>'
            f'<details><summary>Ver dados</summary><p class="path">{html.escape(item["arquivo_glb"])}</p>'
            f'<p class="anims">{html.escape(anim + extra)}</p></details>'
            f'</div></article>'
        )

    categorias = ["Todas", *TERMOS.keys(), "Props e outros"]
    opcoes = "".join(
        f'<option value="{html.escape(x)}">{html.escape(x)}</option>'
        for x in categorias
    )
    pagina = f"""<!doctype html>
<html lang="pt-BR"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Ascensão do Soberano — Galeria Fantasy Forge</title>
<style>
:root{{color-scheme:dark;font-family:system-ui,sans-serif;background:#111713;color:#edf3eb}}
body{{margin:0}}header{{padding:24px clamp(16px,4vw,48px);background:#1b2820;border-bottom:1px solid #34463a}}
h1{{margin:0 0 8px;font-size:clamp(22px,4vw,34px)}}header p{{margin:4px 0;color:#bdcbbf}}
.controls{{display:flex;gap:10px;flex-wrap:wrap;margin-top:18px}}
input,select{{background:#0e1511;color:#f4f7f3;border:1px solid #526858;border-radius:9px;padding:11px;font:inherit}}
input{{flex:1;min-width:190px}}main{{padding:22px clamp(12px,3vw,36px)}}
.grid{{display:grid;grid-template-columns:repeat(auto-fill,minmax(210px,1fr));gap:16px}}
.card{{background:#1b241e;border:1px solid #34463a;border-radius:13px;overflow:hidden;min-width:0}}
.thumb{{height:180px;background:#0c120e;display:flex;align-items:center;justify-content:center}}
.thumb img{{width:100%;height:100%;object-fit:contain}}.sem-preview{{color:#8fa292;font-size:13px}}
.body{{padding:12px}}h2{{font-size:16px;margin:7px 0;overflow-wrap:anywhere}}
.body p{{font-size:12px;color:#b6c5b9;margin:6px 0}}.tag{{font-size:11px;color:#c5e1c8;border:1px solid #536d58;border-radius:20px;padding:3px 8px}}
summary{{cursor:pointer;color:#d9e8db;font-size:12px}}.path,.anims{{overflow-wrap:anywhere}}
#contador{{color:#c7d7ca;margin-bottom:15px}}footer{{padding:20px;color:#9eafa2;font-size:12px}}
</style></head><body>
<header><h1>Galeria Fantasy Forge</h1>
<p>Catálogo visual dos modelos já extraídos. Os GLBs originais não são copiados nem modificados.</p>
<p>{len(registros)} modelos encontrados · {sum(1 for x in registros if x['tem_preview'])} previews disponíveis · {sum(1 for x in registros if x['animacoes'])} assets com animações listadas no JSON</p>
<div class="controls"><input id="busca" placeholder="Buscar modelo pelo nome…"><select id="filtro">{opcoes}</select></div></header>
<main><div id="contador"></div><section class="grid" id="galeria">{''.join(cards)}</section></main>
<footer>Classificação sugerida pelo nome do arquivo. Metadados de animação são indicativos; validar no Godot antes da integração.</footer>
<script>
const busca=document.getElementById('busca'),filtro=document.getElementById('filtro');
function filtrar(){{let q=busca.value.toLocaleLowerCase('pt-BR'),cat=filtro.value,n=0;
document.querySelectorAll('.card').forEach(c=>{{let ok=c.dataset.name.includes(q)&&(cat==='Todas'||c.dataset.category===cat);c.hidden=!ok;if(ok)n++;}});
document.getElementById('contador').textContent=n+' de {len(registros)} modelos';}}
busca.addEventListener('input',filtrar);filtro.addEventListener('change',filtrar);filtrar();
</script></body></html>"""
    (saida / "index.html").write_text(pagina, encoding="utf-8")
    (saida / "catalogo.json").write_text(
        json.dumps(registros, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    with (saida / "catalogo.csv").open("w", newline="", encoding="utf-8-sig") as f:
        campos = ["nome", "categoria", "arquivo_glb", "tamanho_mb",
                  "tem_preview", "quantidade_animacoes_metadados"]
        writer = csv.DictWriter(f, fieldnames=campos)
        writer.writeheader()
        writer.writerows({k: item[k] for k in campos} for item in registros)

    resumo = {
        "raiz": str(raiz),
        "saida": str(saida),
        "modelos_encontrados": len(registros),
        "com_preview": sum(1 for x in registros if x["tem_preview"]),
        "com_animacoes_no_json": sum(1 for x in registros if x["animacoes"]),
        "por_categoria": {
            grupo: sum(1 for x in registros if x["categoria"] == grupo)
            for grupo in categorias[1:]
        },
        "arquivos_glb_preservados": True,
    }
    (saida / "resumo.json").write_text(
        json.dumps(resumo, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    return resumo


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--raiz", default="/opt/ascensao/_imports/fantasy_forge/extracted",
                        help="Pasta extraída que contém FantasyForge/assets.")
    parser.add_argument("--saida", default="/opt/ascensao/_imports/fantasy_forge/galeria",
                        help="Pasta de saída da galeria.")
    args = parser.parse_args()
    resumo = gerar(Path(args.raiz), Path(args.saida))
    print(json.dumps(resumo, ensure_ascii=False, indent=2))
    print(f"\nAbra no navegador: {Path(args.saida) / 'index.html'}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
