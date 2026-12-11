#!/usr/bin/env python3
"""Audita compatibilidade de roupas MakeHuman HM08 com a base e os rigs do jogo.

Não modifica assets. Confere o mapeamento barycêntrico MHCLO, OBJ, pesos CC0
do esqueleto MakeHuman e nomes das juntas nos GLBs Innerscene.
"""
from __future__ import annotations

import argparse
import json
import math
import struct
from pathlib import Path
from typing import Any


def carregar_obj_vertices(caminho: Path) -> int:
    return sum(1 for linha in caminho.read_text(encoding="utf-8", errors="replace").splitlines()
               if linha.startswith("v "))


def carregar_glb(caminho: Path) -> dict[str, Any]:
    dados = caminho.read_bytes()
    if len(dados) < 20:
        raise ValueError("GLB truncado")
    magic, versao, tamanho = struct.unpack_from("<4sII", dados, 0)
    if magic != b"glTF" or versao != 2 or tamanho != len(dados):
        raise ValueError("Cabeçalho GLB inválido")
    tamanho_json, tipo_json = struct.unpack_from("<II", dados, 12)
    if tipo_json != 0x4E4F534A or 20 + tamanho_json > len(dados):
        raise ValueError("Chunk JSON glTF ausente")
    return json.loads(dados[20:20 + tamanho_json].decode("utf-8").rstrip(" \t\r\n\0"))


def nomes_juntas_glb(caminho: Path) -> set[str]:
    documento = carregar_glb(caminho)
    skins = documento.get("skins", [])
    if len(skins) != 1:
        raise ValueError(f"Esperado 1 skin, encontrado {len(skins)}")
    nos = documento.get("nodes", [])
    nomes = set()
    for indice in skins[0].get("joints", []):
        if not isinstance(indice, int) or indice < 0 or indice >= len(nos):
            raise ValueError("Índice de junta inválido no GLB")
        nome = str(nos[indice].get("name", "")).strip()
        if not nome:
            raise ValueError("Junta sem nome no GLB")
        nomes.add(nome)
    return nomes


def ler_mhclo(caminho: Path) -> dict[str, Any]:
    linhas = caminho.read_text(encoding="utf-8", errors="replace").splitlines()
    cabecalho: dict[str, list[str]] = {}
    iniciou = False
    registros: list[dict[str, Any]] = []
    linhas_extras: list[str] = []
    for numero, linha in enumerate(linhas, start=1):
        texto = linha.strip()
        if not texto or texto.startswith("#"):
            continue
        partes = texto.split()
        if not iniciou:
            if partes[0] == "verts":
                iniciou = True
                cabecalho["verts"] = partes[1:]
            else:
                cabecalho[partes[0]] = partes[1:]
            continue
        if len(partes) != 9:
            linhas_extras.append(f"{numero}:{texto}")
            continue
        try:
            indices = [int(valor) for valor in partes[:3]]
            valores = [float(valor) for valor in partes[3:]]
        except ValueError:
            linhas_extras.append(f"{numero}:{texto}")
            continue
        if not all(math.isfinite(valor) for valor in valores):
            linhas_extras.append(f"{numero}:valor não finito")
            continue
        registros.append({"indices": indices, "valores": valores, "linha": numero})
    return {"header": cabecalho, "vertices": registros, "linhas_extras": linhas_extras}


def auditar_roupa(caminho: Path, base_vertices: int) -> dict[str, Any]:
    dados = ler_mhclo(caminho)
    header = dados["header"]
    obj_name = (header.get("obj_file") or [""])[0]
    obj_path = caminho.parent / obj_name
    resultado = {
        "arquivo": str(caminho),
        "nome": (header.get("name") or [caminho.stem])[0],
        "basemesh": (header.get("basemesh") or [""])[0],
        "obj_file": obj_name,
        "mapeamentos": len(dados["vertices"]),
        "max_indice_base": -1,
        "obj_vertices": 0,
        "compativel": False,
        "motivos": [],
    }
    if resultado["basemesh"] != "hm08":
        resultado["motivos"].append("basemesh diferente de hm08")
    if not obj_name or not obj_path.is_file():
        resultado["motivos"].append("OBJ associado não encontrado")
        return resultado
    obj_vertices = carregar_obj_vertices(obj_path)
    resultado["obj_vertices"] = obj_vertices
    if not dados["vertices"]:
        resultado["motivos"].append("nenhum mapeamento MHCLO válido")
        return resultado
    max_indice = max(indice for registro in dados["vertices"] for indice in registro["indices"])
    resultado["max_indice_base"] = max_indice
    if max_indice >= base_vertices or max_indice < 0:
        resultado["motivos"].append("índice de vértice fora da base HM08")
    if len(dados["vertices"]) != obj_vertices:
        resultado["motivos"].append(
            f"quantidade MHCLO ({len(dados['vertices'])}) difere do OBJ ({obj_vertices})"
        )
    soma_invalida = 0
    for registro in dados["vertices"]:
        soma = sum(registro["valores"][:3])
        if abs(soma - 1.0) > 0.002:
            soma_invalida += 1
    if soma_invalida:
        resultado["motivos"].append(f"{soma_invalida} coordenadas barycêntricas não somam 1")
    resultado["linhas_extras"] = len(dados["linhas_extras"])
    resultado["compativel"] = not resultado["motivos"]
    return resultado


def auditar_projeto(raiz: Path) -> dict[str, Any]:
    pasta_hm08 = raiz / "godot/assets/characters/makehuman/hm08"
    base = pasta_hm08 / "base.obj"
    rig = pasta_hm08 / "default.mhskel"
    pesos = pasta_hm08 / "default_weights.mhw"
    if not all(caminho.is_file() for caminho in (base, rig, pesos)):
        raise FileNotFoundError("Base HM08, rig ou pesos não encontrados")
    base_vertices = carregar_obj_vertices(base)
    documento_rig = json.loads(rig.read_text(encoding="utf-8"))
    documento_pesos = json.loads(pesos.read_text(encoding="utf-8"))
    ossos = set(documento_rig.get("bones", {}).keys())
    pesos_por_osso = documento_pesos.get("weights", {})
    nomes_pesos = set(pesos_por_osso.keys())
    ossos_sem_pesos = sorted(ossos - nomes_pesos)
    rig_pesos_ok = nomes_pesos.issubset(ossos) and len(ossos) == 163 and bool(nomes_pesos)
    indices_pesos_validos = True
    for lista in pesos_por_osso.values():
        for item in lista:
            if not isinstance(item, list) or len(item) != 2:
                indices_pesos_validos = False
                continue
            indice, peso = item
            if not isinstance(indice, int) or indice < 0 or indice >= base_vertices:
                indices_pesos_validos = False
            if not isinstance(peso, (int, float)) or not math.isfinite(float(peso)) or float(peso) < 0:
                indices_pesos_validos = False

    rigs_glb: dict[str, Any] = {}
    rig_glb_ok = True
    for sexo, nome in (("masculina", "base_masculina.glb"), ("feminina", "base_feminina.glb")):
        caminho = raiz / "godot/assets/characters/innerscene/base_humanoide" / nome
        try:
            juntas = nomes_juntas_glb(caminho)
            faltantes = sorted(ossos - juntas)
            extras = sorted(juntas - ossos)
            rigs_glb[sexo] = {"juntas": len(juntas), "faltantes": faltantes, "extras": extras}
            if faltantes or extras or len(juntas) != 163:
                rig_glb_ok = False
        except (OSError, ValueError, KeyError, json.JSONDecodeError) as erro:
            rigs_glb[sexo] = {"erro": str(erro)}
            rig_glb_ok = False

    pasta_roupas = raiz / "godot/assets/clothing/makehuman"
    roupas = [auditar_roupa(caminho, base_vertices)
              for caminho in sorted(pasta_roupas.rglob("*.mhclo"))]
    compativeis = [item for item in roupas if item["compativel"]]
    incompativeis = [item for item in roupas if not item["compativel"]]
    return {
        "ok": base_vertices == 19158 and rig_pesos_ok and indices_pesos_validos
              and rig_glb_ok and bool(compativeis),
        "base_hm08": {"vertices": base_vertices, "faces_quadrilateras": 18486},
        "rig": {"ossos": len(ossos), "pesos_ossos": len(nomes_pesos),
                "nomes_pesos_validos": rig_pesos_ok, "ossos_sem_pesos": ossos_sem_pesos, "indices_pesos_validos": indices_pesos_validos},
        "rigs_innerscene": rigs_glb,
        "roupas_total": len(roupas),
        "roupas_compativeis": len(compativeis),
        "roupas_incompativeis": incompativeis,
        "roupas_validas": compativeis,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--project-root", type=Path, default=Path(__file__).resolve().parents[2])
    parser.add_argument("--json", type=Path)
    args = parser.parse_args()
    try:
        resultado = auditar_projeto(args.project_root.expanduser().resolve())
    except (OSError, ValueError, KeyError, json.JSONDecodeError) as erro:
        print(json.dumps({"ok": False, "erro": str(erro)}, ensure_ascii=False, indent=2))
        return 2
    serializado = json.dumps(resultado, ensure_ascii=False, indent=2)
    print(serializado)
    if args.json:
        args.json.expanduser().resolve().write_text(serializado + "\n", encoding="utf-8")
    return 0 if resultado["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
