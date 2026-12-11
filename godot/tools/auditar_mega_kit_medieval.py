#!/usr/bin/env python3
"""Audita e extrai o Medieval Village MegaKit sem alterar/remover arquivos existentes."""
from __future__ import annotations

import argparse
import json
import os
import stat
import zipfile
from pathlib import Path, PurePosixPath
from typing import Any

EXPECTED_GLTF_COUNT = 176


def _safe_member(name: str) -> bool:
    path = PurePosixPath(name)
    return (
        not path.is_absolute()
        and ".." not in path.parts
        and "" not in path.parts
        and "\\" not in name
        and ":" not in path.parts[0]
    )


def audit_archive(archive_path: Path) -> dict[str, Any]:
    if not archive_path.is_file():
        raise FileNotFoundError(archive_path)
    with zipfile.ZipFile(archive_path) as archive:
        corrupt = archive.testzip()
        if corrupt:
            raise ValueError(f"ZIP corrompido no membro: {corrupt}")
        members = [info for info in archive.infolist() if not info.is_dir()]
        unsafe = [
            info.filename for info in members
            if not _safe_member(info.filename) or stat.S_ISLNK(info.external_attr >> 16)
        ]
        if unsafe:
            raise ValueError(f"Caminhos inseguros ou links simbólicos no ZIP: {unsafe[:5]}")
        roots = {PurePosixPath(info.filename).parts[0] for info in members}
        if len(roots) != 1:
            raise ValueError(f"Esperada uma única pasta raiz, encontradas: {sorted(roots)}")
        root = next(iter(roots))
        root_prefix = root.rstrip("/") + "/"
        gltf_names = sorted(
            info.filename for info in members
            if info.filename.startswith(root_prefix + "glTF/") and info.filename.lower().endswith(".gltf")
        )
        if not gltf_names:
            raise ValueError("Pasta glTF/ sem arquivos .gltf")
        member_names = {info.filename for info in members}
        missing_refs: list[dict[str, str]] = []
        model_records: list[dict[str, Any]] = []
        for name in gltf_names:
            data = json.loads(archive.read(name).decode("utf-8"))
            refs: list[str] = []
            for collection in ("buffers", "images"):
                for item in data.get(collection, []):
                    uri = item.get("uri")
                    if not uri or uri.startswith("data:"):
                        continue
                    resolved = str(PurePosixPath(name).parent.joinpath(uri))
                    normalized = os.path.normpath(resolved).replace("\\", "/")
                    if normalized not in member_names:
                        missing_refs.append({"model": name, "uri": uri, "resolved": normalized})
                    else:
                        refs.append(normalized)
            model_records.append({
                "file": str(PurePosixPath(name).relative_to(root)),
                "id": PurePosixPath(name).stem,
                "dependencies": sorted(set(refs)),
            })
        if missing_refs:
            raise ValueError(f"Dependências glTF ausentes: {missing_refs[:10]}")
        license_candidates = [n for n in member_names if n.endswith("/License_Standard.txt")]
        if not license_candidates:
            raise ValueError("License_Standard.txt não encontrado")
        extensions: dict[str, int] = {}
        for info in members:
            ext = PurePosixPath(info.filename).suffix.lower() or "(sem extensão)"
            extensions[ext] = extensions.get(ext, 0) + 1
        return {
            "archive": archive_path.name,
            "root": root,
            "files": len(members),
            "compressed_bytes": archive_path.stat().st_size,
            "uncompressed_bytes": sum(info.file_size for info in members),
            "gltf_models": len(gltf_names),
            "gltf_expected": EXPECTED_GLTF_COUNT,
            "gltf_count_matches_expected": len(gltf_names) == EXPECTED_GLTF_COUNT,
            "missing_external_references": missing_refs,
            "extensions": dict(sorted(extensions.items())),
            "license_file": str(PurePosixPath(license_candidates[0]).relative_to(root)),
            "models": model_records,
        }


def extract_archive(archive_path: Path, destination: Path, overwrite: bool = False) -> int:
    audit_archive(archive_path)
    destination.mkdir(parents=True, exist_ok=True)
    written = 0
    with zipfile.ZipFile(archive_path) as archive:
        infos = [info for info in archive.infolist() if not info.is_dir()]
        root = next(iter({PurePosixPath(info.filename).parts[0] for info in infos}))
        for info in infos:
            relative = PurePosixPath(info.filename).relative_to(root)
            target = destination.joinpath(*relative.parts)
            target.parent.mkdir(parents=True, exist_ok=True)
            if target.exists() and not overwrite:
                with archive.open(info) as source:
                    existing = target.read_bytes()
                    incoming = source.read()
                if existing == incoming:
                    continue
                raise FileExistsError(f"Arquivo existente com conteúdo diferente: {target}")
            with archive.open(info) as source, target.open("wb") as output:
                while chunk := source.read(1024 * 1024):
                    output.write(chunk)
            written += 1
    return written


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--archive", required=True, type=Path)
    parser.add_argument("--manifest", type=Path, help="Grava o inventário JSON nesta localização")
    parser.add_argument("--extract-to", type=Path, help="Extrai todos os formatos sem apagar arquivos existentes")
    parser.add_argument("--overwrite", action="store_true", help="Permite substituir arquivos de mesmo caminho")
    args = parser.parse_args()
    report = audit_archive(args.archive)
    if args.manifest:
        args.manifest.parent.mkdir(parents=True, exist_ok=True)
        args.manifest.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    if args.extract_to:
        count = extract_archive(args.archive, args.extract_to, args.overwrite)
        print(f"Arquivos extraídos/substituídos: {count}")
    print(json.dumps({k: v for k, v in report.items() if k != "models"}, ensure_ascii=False, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
