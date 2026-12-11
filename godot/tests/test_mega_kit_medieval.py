import importlib.util
import json
import tempfile
import unittest
import zipfile
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "tools" / "auditar_mega_kit_medieval.py"
SPEC = importlib.util.spec_from_file_location("auditar_mega_kit_medieval", SCRIPT)
MODULE = importlib.util.module_from_spec(SPEC)
assert SPEC and SPEC.loader
SPEC.loader.exec_module(MODULE)


class TestAuditoriaMegaKitMedieval(unittest.TestCase):
    def _archive(self, root: Path, unsafe: bool = False) -> Path:
        archive_path = root / "kit.zip"
        with zipfile.ZipFile(archive_path, "w") as archive:
            archive.writestr("Kit/License_Standard.txt", "CC0 1.0")
            archive.writestr("Kit/glTF/Teste.bin", b"\\x00\\x01")
            archive.writestr("Kit/glTF/Textura.png", b"PNG")
            gltf = {
                "asset": {"version": "2.0"},
                "buffers": [{"uri": "Teste.bin", "byteLength": 2}],
                "images": [{"uri": "Textura.png"}],
            }
            archive.writestr("Kit/glTF/Teste.gltf", json.dumps(gltf))
            if unsafe:
                archive.writestr("../fora.txt", "não extrair")
        return archive_path

    def test_audita_dependencias_e_extrai_sem_perder_estrutura(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            archive = self._archive(root)
            report = MODULE.audit_archive(archive)
            self.assertEqual(report["gltf_models"], 1)
            self.assertEqual(report["missing_external_references"], [])
            destination = root / "projeto" / "assets" / "MegaKit"
            written = MODULE.extract_archive(archive, destination)
            self.assertEqual(written, 4)
            self.assertTrue((destination / "glTF" / "Teste.gltf").is_file())
            self.assertTrue((destination / "glTF" / "Teste.bin").is_file())
            self.assertTrue((destination / "glTF" / "Textura.png").is_file())
            self.assertTrue((destination / "License_Standard.txt").is_file())

    def test_rejeita_dependencia_ausente(self):
        with tempfile.TemporaryDirectory() as temp:
            archive = Path(temp) / "missing.zip"
            with zipfile.ZipFile(archive, "w") as z:
                z.writestr("Kit/License_Standard.txt", "CC0")
                z.writestr("Kit/glTF/A.gltf", json.dumps({"asset": {"version": "2.0"}, "buffers": [{"uri": "nao-existe.bin"}]}))
            with self.assertRaises(ValueError):
                MODULE.audit_archive(archive)

    def test_rejeita_caminho_de_extracao_inseguro(self):
        with tempfile.TemporaryDirectory() as temp:
            archive = self._archive(Path(temp), unsafe=True)
            with self.assertRaises(ValueError):
                MODULE.audit_archive(archive)


if __name__ == "__main__":
    unittest.main()
