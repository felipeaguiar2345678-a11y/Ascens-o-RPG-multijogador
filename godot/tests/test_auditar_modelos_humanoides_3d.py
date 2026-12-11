import importlib.util
import json
import struct
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).parents[1] / "tools" / "auditar_modelos_humanoides_3d.py"
SPEC = importlib.util.spec_from_file_location("auditar_modelos_humanoides_3d", SCRIPT)
MOD = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MOD)


def documento_humanoide():
    nomes = ["Hips", "Spine", "Head", "LeftArm", "RightArm", "LeftLeg", "RightLeg"]
    return {
        "asset": {"version": "2.0"},
        "nodes": [{"name": nome} for nome in nomes],
        "skins": [{"joints": list(range(len(nomes)))}],
        "animations": [{"name": "Idle"}, {"name": "Run"}],
        "meshes": [{"name": "Body"}],
    }


def escrever_glb(caminho: Path, documento: dict):
    dados_json = json.dumps(documento, separators=(",", ":")).encode("utf-8")
    dados_json += b" " * ((4 - len(dados_json) % 4) % 4)
    chunk = struct.pack("<I", len(dados_json)) + struct.pack("<I", 0x4E4F534A) + dados_json
    tamanho = 12 + len(chunk)
    caminho.write_bytes(struct.pack("<4sII", b"glTF", 2, tamanho) + chunk)


class TestAuditoriaModelosHumanoides(unittest.TestCase):
    def test_detecta_rig_e_grupos_humanoides(self):
        resultado = MOD.auditar_documento(documento_humanoide(), "personagem.gltf")
        self.assertTrue(resultado["candidato_humanoide"])
        self.assertEqual(resultado["skins"], 1)
        self.assertEqual(resultado["animacoes"], 2)
        self.assertEqual(len(resultado["grupos_humanoides_detectados"]), 5)

    def test_nao_classifica_malha_sem_skin_como_humanoide(self):
        documento = documento_humanoide()
        documento["skins"] = []
        resultado = MOD.auditar_documento(documento)
        self.assertFalse(resultado["candidato_humanoide"])

    def test_le_glb_binario_e_inventaria_pasta(self):
        with tempfile.TemporaryDirectory() as tmp:
            raiz = Path(tmp)
            escrever_glb(raiz / "avatar.glb", documento_humanoide())
            (raiz / "tree.gltf").write_text(json.dumps({
                "nodes": [{"name": "Oak"}], "meshes": [{"name": "Oak"}]
            }), encoding="utf-8")
            relatorio = MOD.inventariar(raiz)
            self.assertEqual(relatorio["total_modelos"], 2)
            self.assertEqual(relatorio["modelos_com_rig"], 1)
            self.assertEqual(relatorio["candidatos_humanoides"], 1)

    def test_rejeita_glb_truncado(self):
        with tempfile.TemporaryDirectory() as tmp:
            caminho = Path(tmp) / "ruim.glb"
            caminho.write_bytes(b"glTF")
            resultado = MOD.auditar_arquivo(caminho)
            self.assertIn("erro", resultado)
            self.assertFalse(resultado["candidato_humanoide"])


if __name__ == "__main__":
    unittest.main()
