#!/usr/bin/env python3
"""Gera malhas OBJ MakeHuman HM08 e pesos por vértice a partir de MHCLO.

A ferramenta preserva o OBJ original, recalcula apenas as posições de vértices
usando a base HM08 e produz pesos interpolados para o rig default de 163 ossos.
A montagem final da cena/armature e a exportação GLB continuam sendo uma etapa
separada de Blender.
"""
from __future__ import annotations

import argparse
import json
import math
from pathlib import Path
from typing import Any


def ler_vertices_obj(caminho: Path) -> list[tuple[float, float, float]]:
    vertices = []
    for linha in caminho.read_text(encoding="utf-8", errors="replace").splitlines():
        if not linha.startswith("v "):
            continue
        partes = linha.split()
        if len(partes) < 4:
            raise ValueError(f"Vértice OBJ inválido em {caminho}: {linha}")
        ponto = tuple(float(valor) for valor in partes[1:4])
        if not all(math.isfinite(valor) for valor in ponto):
            raise ValueError(f"Vértice OBJ não finito em {caminho}")
        vertices.append(ponto)
    return vertices


def ler_mapeamento_mhclo(caminho: Path) -> tuple[dict[str, list[str]], list[dict[str, Any]]]:
    header: dict[str, list[str]] = {}
    registros: list[dict[str, Any]] = []
    iniciou = False
    for numero, linha in enumerate(caminho.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
        texto = linha.strip()
        if not texto or texto.startswith("#"):
            continue
        partes = texto.split()
        if not iniciou:
            if partes[0] == "verts":
                iniciou = True
            else:
                header[partes[0]] = partes[1:]
            continue
        if len(partes) != 9:
            # Diretivas como delete_verts podem vir após a lista de mapeamentos.
            break
        try:
            indices = [int(valor) for valor in partes[:3]]
            valores = [float(valor) for valor in partes[3:]]
        except ValueError:
            break
        if not all(math.isfinite(valor) for valor in valores):
            raise ValueError(f"Valor não finito no MHCLO {caminho}, linha {numero}")
        registros.append({"indices": indices, "valores": valores})
    if not iniciou:
        raise ValueError(f"MHCLO sem seção verts: {caminho}")
    return header, registros


def calcular_escalas(header: dict[str, list[str]], base: list[tuple[float, float, float]]) -> tuple[float, float, float]:
    resultado = []
    for eixo, componente in (("x_scale", 0), ("y_scale", 1), ("z_scale", 2)):
        partes = header.get(eixo, [])
        if len(partes) != 3:
            raise ValueError(f"Escala {eixo} ausente ou inválida no MHCLO")
        indice_a, indice_b = int(partes[0]), int(partes[1])
        distancia_referencia = float(partes[2])
        if min(indice_a, indice_b) < 0 or max(indice_a, indice_b) >= len(base):
            raise ValueError(f"Índice de escala {eixo} fora da base HM08")
        if not math.isfinite(distancia_referencia) or distancia_referencia <= 0:
            raise ValueError(f"Distância de referência {eixo} inválida")
        distancia_atual = abs(base[indice_a][componente] - base[indice_b][componente])
        resultado.append(distancia_atual / distancia_referencia)
    return tuple(resultado)


def montar_pesos_por_vertice(documento_pesos: dict[str, Any], quantidade_vertices: int) -> list[dict[str, float]]:
    resultado: list[dict[str, float]] = [dict() for _ in range(quantidade_vertices)]
    pesos = documento_pesos.get("weights", {})
    if not isinstance(pesos, dict):
        raise ValueError("Arquivo MHW sem dicionário weights")
    for osso, entradas in pesos.items():
        if not isinstance(entradas, list):
            raise ValueError(f"Pesos inválidos para o osso {osso}")
        for entrada in entradas:
            if not isinstance(entrada, list) or len(entrada) != 2:
                raise ValueError(f"Entrada de peso inválida para {osso}")
            indice, peso = entrada
            if not isinstance(indice, int) or indice < 0 or indice >= quantidade_vertices:
                raise ValueError(f"Índice de peso fora da base: {osso}/{indice}")
            valor = float(peso)
            if not math.isfinite(valor) or valor < 0:
                raise ValueError(f"Peso inválido: {osso}/{indice}")
            if valor > 0:
                resultado[indice][str(osso)] = valor
    return resultado


def interpolar_pesos(indices: list[int], bary: list[float], pesos_base: list[dict[str, float]]) -> dict[str, float]:
    combinado: dict[str, float] = {}
    for indice, fator in zip(indices, bary):
        if indice < 0 or indice >= len(pesos_base):
            raise ValueError(f"Índice MHCLO fora da base: {indice}")
        for osso, peso in pesos_base[indice].items():
            combinado[osso] = combinado.get(osso, 0.0) + fator * peso
    combinado = {osso: max(0.0, peso) for osso, peso in combinado.items() if peso > 1e-7}
    total = sum(combinado.values())
    if total <= 1e-8:
        raise ValueError("Vértice de roupa sem influência óssea válida")
    return {osso: peso / total for osso, peso in combinado.items() if peso / total > 1e-5}


def gerar_roupa(
    caminho_mhclo: Path,
    base: list[tuple[float, float, float]],
    pesos_base: list[dict[str, float]],
) -> dict[str, Any]:
    header, registros = ler_mapeamento_mhclo(caminho_mhclo)
    if (header.get("basemesh") or [""])[0] != "hm08":
        raise ValueError(f"Basemesh não suportada em {caminho_mhclo}")
    obj_nome = (header.get("obj_file") or [""])[0]
    if not obj_nome:
        raise ValueError(f"obj_file ausente em {caminho_mhclo}")
    caminho_obj = caminho_mhclo.parent / obj_nome
    if not caminho_obj.is_file():
        raise FileNotFoundError(caminho_obj)
    linhas_obj = caminho_obj.read_text(encoding="utf-8", errors="replace").splitlines()
    linhas_v = [linha for linha in linhas_obj if linha.startswith("v ")]
    if len(linhas_v) != len(registros):
        raise ValueError(
            f"{caminho_mhclo}: {len(registros)} mapeamentos para {len(linhas_v)} vértices OBJ"
        )
    escalas = calcular_escalas(header, base)
    novas_posicoes: list[tuple[float, float, float]] = []
    novos_pesos: list[dict[str, float]] = []
    for registro in registros:
        i1, i2, i3 = registro["indices"]
        w1, w2, w3, dx, dy, dz = registro["valores"]
        if min(i1, i2, i3) < 0 or max(i1, i2, i3) >= len(base):
            raise ValueError(f"Índice de base fora da faixa em {caminho_mhclo}")
        posicao = []
        for eixo in range(3):
            valor = (
                base[i1][eixo] * w1
                + base[i2][eixo] * w2
                + base[i3][eixo] * w3
                + (dx, dy, dz)[eixo] * escalas[eixo]
            )
            posicao.append(valor)
        novas_posicoes.append(tuple(posicao))
        novos_pesos.append(interpolar_pesos([i1, i2, i3], [w1, w2, w3], pesos_base))

    iter_posicoes = iter(novas_posicoes)
    linhas_saida = []
    for linha in linhas_obj:
        if linha.startswith("v "):
            x, y, z = next(iter_posicoes)
            linhas_saida.append(f"v {x:.8f} {y:.8f} {z:.8f}")
        else:
            linhas_saida.append(linha)
    return {
        "nome": caminho_mhclo.parent.name,
        "arquivo_origem": str(caminho_mhclo),
        "arquivo_obj_origem": str(caminho_obj),
        "escalas": list(escalas),
        "obj_texto": "\n".join(linhas_saida) + "\n",
        "pesos": novos_pesos,
    }


def gerar_pacote(raiz: Path, destino: Path) -> dict[str, Any]:
    pasta_hm08 = raiz / "godot/assets/characters/makehuman/hm08"
    base = ler_vertices_obj(pasta_hm08 / "base.obj")
    documento_pesos = json.loads((pasta_hm08 / "default_weights.mhw").read_text(encoding="utf-8"))
    pesos_base = montar_pesos_por_vertice(documento_pesos, len(base))
    pasta_roupas = raiz / "godot/assets/clothing/makehuman"
    resultados = []
    falhas = []
    for caminho in sorted(pasta_roupas.rglob("*.mhclo")):
        try:
            gerado = gerar_roupa(caminho, base, pesos_base)
            relativo = caminho.parent.relative_to(pasta_roupas)
            pasta_saida = destino / relativo
            pasta_saida.mkdir(parents=True, exist_ok=True)
            nome = caminho.stem
            (pasta_saida / f"{nome}.obj").write_text(gerado["obj_texto"], encoding="utf-8")
            (pasta_saida / f"{nome}.weights.json").write_text(
                json.dumps({
                    "rig": "MakeHuman default 163",
                    "source_mhclo": gerado["arquivo_origem"],
                    "scales": gerado["escalas"],
                    "vertices": gerado["pesos"],
                }, ensure_ascii=False, separators=(",", ":")) + "\n",
                encoding="utf-8",
            )
            resultados.append({
                "nome": gerado["nome"],
                "obj": str(pasta_saida / f"{nome}.obj"),
                "vertices": len(gerado["pesos"]),
            })
        except (OSError, ValueError, KeyError, StopIteration) as erro:
            falhas.append({"arquivo": str(caminho), "erro": str(erro)})
    return {
        "base_vertices": len(base),
        "roupas_geradas": len(resultados),
        "roupas_rejeitadas": falhas,
        "resultados": resultados,
        "ok": bool(resultados),
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--project-root", type=Path, default=Path(__file__).resolve().parents[2])
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    try:
        resultado = gerar_pacote(args.project_root.expanduser().resolve(), args.output.expanduser().resolve())
    except (OSError, ValueError, KeyError, json.JSONDecodeError) as erro:
        print(json.dumps({"ok": False, "erro": str(erro)}, ensure_ascii=False, indent=2))
        return 2
    print(json.dumps(resultado, ensure_ascii=False, indent=2))
    return 0 if resultado["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
