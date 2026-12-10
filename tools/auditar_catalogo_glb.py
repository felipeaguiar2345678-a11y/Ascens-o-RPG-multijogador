#!/usr/bin/env python3
"""Auditoria estrutural somente leitura dos GLBs listados no catálogo Ascensão.

Não modifica modelos, previews, LODs ou fontes Blender. Gera apenas um relatório JSON.
Compatível com Python 3.9+ e biblioteca padrão.
"""
import argparse
import json
import struct
from pathlib import Path

JSON_CHUNK = 0x4E4F534A
BIN_CHUNK = 0x004E4942
COMPONENT_BYTES = {5120: 1, 5121: 1, 5122: 2, 5123: 2, 5125: 4, 5126: 4}
TYPE_COMPONENTS = {
    "SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4,
    "MAT2": 4, "MAT3": 9, "MAT4": 16,
}

def read_glb(path):
    raw = path.read_bytes()
    if len(raw) < 20:
        raise ValueError("arquivo menor que o cabeçalho GLB")
    magic, version, declared_length = struct.unpack_from("<4sII", raw, 0)
    if magic != b"glTF":
        raise ValueError("assinatura não é glTF/GLB")
    if version != 2:
        raise ValueError("versão GLB não suportada: %s" % version)
    if declared_length != len(raw):
        raise ValueError("tamanho declarado difere do tamanho real")
    offset = 12
    doc = None
    bin_length = 0
    chunks = []
    while offset + 8 <= len(raw):
        chunk_length, chunk_type = struct.unpack_from("<II", raw, offset)
        offset += 8
        end = offset + chunk_length
        if end > len(raw):
            raise ValueError("chunk ultrapassa o fim do arquivo")
        chunks.append({"type": "JSON" if chunk_type == JSON_CHUNK else
                       "BIN" if chunk_type == BIN_CHUNK else hex(chunk_type),
                       "bytes": chunk_length})
        if chunk_type == JSON_CHUNK:
            doc = json.loads(raw[offset:end].decode("utf-8").rstrip(" \t\r\n\0"))
        elif chunk_type == BIN_CHUNK:
            bin_length = chunk_length
        offset = end
    if doc is None:
        raise ValueError("chunk JSON ausente")
    return doc, len(raw), bin_length, chunks

def accessor_bytes(doc, index):
    accessors = doc.get("accessors", [])
    if index is None or index >= len(accessors):
        return 0
    a = accessors[index]
    return int(a.get("count", 0)) * COMPONENT_BYTES.get(a.get("componentType"), 0) * TYPE_COMPONENTS.get(a.get("type"), 1)

def inspect(path, entry):
    doc, size, bin_size, chunks = read_glb(path)
    meshes = doc.get("meshes", [])
    vertices = 0
    indices = 0
    triangles = 0
    primitive_count = 0
    modes = {}
    for mesh in meshes:
        for prim in mesh.get("primitives", []):
            primitive_count += 1
            attrs = prim.get("attributes", {})
            pos = attrs.get("POSITION")
            if pos is not None:
                vertices += int(doc.get("accessors", [])[pos].get("count", 0))
            idx = prim.get("indices")
            count = int(doc.get("accessors", [])[idx].get("count", 0)) if idx is not None else int(doc.get("accessors", [])[pos].get("count", 0)) if pos is not None else 0
            indices += count if idx is not None else 0
            mode = int(prim.get("mode", 4))
            modes[str(mode)] = modes.get(str(mode), 0) + 1
            if mode == 4:
                triangles += count // 3
            elif mode in (5, 6):
                triangles += max(0, count - 2)
    materials = doc.get("materials", [])
    images = doc.get("images", [])
    textures = doc.get("textures", [])
    skins = doc.get("skins", [])
    animations = doc.get("animations", [])
    nodes = doc.get("nodes", [])
    channels = sum(len(a.get("channels", [])) for a in animations)
    samplers = sum(len(a.get("samplers", [])) for a in animations)
    joints = sum(len(s.get("joints", [])) for s in skins)
    texture_refs = 0
    for material in materials:
        pbr = material.get("pbrMetallicRoughness", {})
        texture_refs += sum(1 for k in ("baseColorTexture", "metallicRoughnessTexture") if k in pbr)
        texture_refs += sum(1 for k in ("normalTexture", "occlusionTexture", "emissiveTexture") if k in material)
    uri_images = sum(1 for im in images if "uri" in im)
    embedded_images = sum(1 for im in images if "bufferView" in im)
    return {
        "id": entry.get("nome"),
        "arquivo": str(path),
        "valido_glb_v2": True,
        "tamanho_bytes": size,
        "tamanho_mb": round(size / 1048576, 3),
        "chunk_bin_bytes": bin_size,
        "chunks": chunks,
        "malhas": len(meshes),
        "primitivas": primitive_count,
        "vertices_position": vertices,
        "indices": indices,
        "triangulos_estimados": triangles,
        "modos_primitiva": modes,
        "materiais": len(materials),
        "texturas": len(textures),
        "imagens": len(images),
        "imagens_embutidas": embedded_images,
        "imagens_uri_externas": uri_images,
        "referencias_textura_material": texture_refs,
        "nodos": len(nodes),
        "skins_esqueletos": len(skins),
        "juntas_esqueleto": joints,
        "animacoes": len(animations),
        "canais_animacao": channels,
        "samplers_animacao": samplers,
        "nomes_animacoes": [a.get("name", "sem_nome") for a in animations],
        "extensoes_usadas": doc.get("extensionsUsed", []),
        "extensoes_requeridas": doc.get("extensionsRequired", []),
        "dimensoes_catalogo_m": entry.get("metadados", {}).get("dimensions_m"),
        "animacoes_catalogo": entry.get("animacoes", []),
    }

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--catalog", default="assets/catalogos/catalago.json")
    parser.add_argument("--assets-root", default="/opt/ascensao/_imports/fantasy_forge/extracted/FantasyForge/assets")
    parser.add_argument("--output", default="/tmp/ascensao_auditoria_glb.json")
    parser.add_argument("--ids", nargs="*", help="IDs para auditar; omitindo, verifica o catálogo inteiro.")
    args = parser.parse_args()

    catalog_path = Path(args.catalog)
    root = Path(args.assets_root)
    entries = json.loads(catalog_path.read_text(encoding="utf-8"))
    if args.ids:
        wanted = set(args.ids)
        entries = [e for e in entries if e.get("nome") in wanted]
    results = []
    errors = []
    for entry in entries:
        asset_id = entry.get("nome", "")
        rel = entry.get("arquivo_glb", "")
        marker = "FantasyForge/assets/"
        if marker in rel:
            rel = rel.split(marker, 1)[1]
        path = root / rel if rel else root / asset_id / (asset_id + ".glb")
        try:
            if not path.is_file():
                raise FileNotFoundError("GLB não encontrado")
            results.append(inspect(path, entry))
        except Exception as exc:
            errors.append({"id": asset_id, "arquivo": str(path), "erro": str(exc)})

    report = {
        "schema": "ascensao.glb_audit.v1",
        "catalogo": str(catalog_path),
        "raiz_assets": str(root),
        "total_solicitado": len(entries),
        "total_validos": len(results),
        "total_erros": len(errors),
        "resumo": {
            "bytes_glb": sum(x["tamanho_bytes"] for x in results),
            "mb_glb": round(sum(x["tamanho_bytes"] for x in results) / 1048576, 2),
            "malhas": sum(x["malhas"] for x in results),
            "vertices_position": sum(x["vertices_position"] for x in results),
            "triangulos_estimados": sum(x["triangulos_estimados"] for x in results),
            "materiais": sum(x["materiais"] for x in results),
            "texturas": sum(x["texturas"] for x in results),
            "skins_esqueletos": sum(x["skins_esqueletos"] for x in results),
            "animacoes": sum(x["animacoes"] for x in results),
        },
        "assets": results,
        "erros": errors,
        "observacao": "Auditoria estrutural automatizada; não substitui inspeção visual, importação no Godot ou benchmark Android."
    }
    output = Path(args.output)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print("AUDITORIA GLB CONCLUÍDA")
    print("Solicitados: %d | GLBs válidos: %d | Erros: %d" % (len(entries), len(results), len(errors)))
    print("Tamanho total: %.2f MB" % report["resumo"]["mb_glb"])
    print("Malhas: %d | Vértices: %d | Triângulos estimados: %d" % (
        report["resumo"]["malhas"], report["resumo"]["vertices_position"], report["resumo"]["triangulos_estimados"]))
    print("Esqueletos: %d | Animações: %d" % (
        report["resumo"]["skins_esqueletos"], report["resumo"]["animacoes"]))
    print("Relatório: %s" % output)
    if errors:
        for item in errors[:20]:
            print("ERRO %s: %s" % (item["id"], item["erro"]))

if __name__ == "__main__":
    main()
