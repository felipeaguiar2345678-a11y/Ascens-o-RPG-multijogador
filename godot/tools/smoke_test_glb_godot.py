#!/usr/bin/env python3
"""Importa seis GLBs em um projeto Godot descartável e valida a cena importada.

Não altera o projeto do jogo nem os arquivos de origem. Requer Godot 4.7.2
e os GLBs extraídos em um diretório externo.
"""
from __future__ import annotations

import argparse
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ASSETS = {
    "building_wayfarer_tavern": ["DoorOpen", "DoorClose", "ShuttersOpen", "ShuttersClose", "SignWind", "RoofInspect"],
    "ancient_oak": ["Wind", "Gust"],
    "neural_09_wayfarer_merchant": ["Idle", "Walk", "Offer", "Welcome"],
    "ashen_direwolf": ["Idle", "Walk", "Run", "Howl"],
    "weapons_01_royal_longsword": ["Attack", "Inspect"],
    "relic_moonwell_portal": ["PortalIdle", "Activate", "Deactivate"],
}


def run(command: list[str], *, cwd: Path | None = None) -> None:
    print("+", " ".join(str(part) for part in command), flush=True)
    subprocess.run(command, cwd=cwd, check=True)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--assets-root", required=True, type=Path,
                        help="Pasta FantasyForge/assets que contém as pastas dos modelos.")
    parser.add_argument("--godot", default="godot",
                        help="Executável Godot 4.7.2 (padrão: godot).")
    parser.add_argument("--work-parent", type=Path,
                        help="Pasta-pai opcional para manter o projeto temporário durante a execução.")
    args = parser.parse_args()

    source_root = args.assets_root.expanduser().resolve()
    missing = [name for name in ASSETS if not (source_root / name / f"{name}.glb").is_file()]
    if missing:
        print("ERRO: GLBs ausentes:", ", ".join(missing), file=sys.stderr)
        return 2

    version = subprocess.run([args.godot, "--version"], check=True, text=True,
                             stdout=subprocess.PIPE, stderr=subprocess.STDOUT).stdout.strip()
    print("Godot detectado:", version)
    if "4.7.2" not in version:
        print("ERRO: este smoke test está fixado em Godot 4.7.2.", file=sys.stderr)
        return 2

    script_dir = Path(__file__).resolve().parent
    validator = script_dir / "validar_importacao_glb.gd"
    if not validator.is_file():
        print(f"ERRO: script GDScript não encontrado: {validator}", file=sys.stderr)
        return 2

    with tempfile.TemporaryDirectory(prefix="ascensao-glb-smoke-",
                                     dir=str(args.work_parent.resolve()) if args.work_parent else None) as temp:
        project = Path(temp)
        (project / "assets").mkdir()
        for name in ASSETS:
            destination = project / "assets" / f"{name}.glb"
            shutil.copy2(source_root / name / f"{name}.glb", destination)
            print(f"Copiado: {name} ({destination.stat().st_size / 1024 / 1024:.2f} MB)")

        (project / "project.godot").write_text(
            '; Projeto temporário descartável para smoke test de GLB.\n'
            'config_version=5\n\n'
            '[application]\nconfig/name="Ascensao GLB Smoke Test"\n'
            'config/features=PackedStringArray("4.7", "GL Compatibility")\n\n'
            '[rendering]\nrenderer/rendering_method="gl_compatibility"\n',
            encoding="utf-8",
        )
        shutil.copy2(validator, project / "validar_importacao_glb.gd")

        run([args.godot, "--headless", "--editor", "--path", str(project), "--quit"])
        run([args.godot, "--headless", "--path", str(project),
             "--script", "res://validar_importacao_glb.gd"])

    print("\nSMOKE TEST GLB: APROVADO")
    print("Os seis modelos foram importados e suas malhas/animações verificadas no Godot 4.7.2.")
    print("Isto não substitui inspeção visual nem benchmark Android.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
