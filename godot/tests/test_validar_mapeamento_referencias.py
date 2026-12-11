import importlib.util
import json
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "tools" / "validar_mapeamento_referencias.py"
SPEC = importlib.util.spec_from_file_location("validar_mapeamento_referencias", SCRIPT)
MODULE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MODULE)


class TestMapeamentoReferencias(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.manifest_path = Path(__file__).resolve().parents[2].parent / "assets" / "catalogos" / "triagem_funcional_v1.json"
        cls.manifest = json.loads(cls.manifest_path.read_text(encoding="utf-8"))

    def test_manifesto_real_contem_os_18_candidatos(self):
        self.assertEqual(MODULE.validar_documento(self.manifest), [])

    def test_rejeita_dimensao_invalida(self):
        documento = json.loads(json.dumps(self.manifest))
        item = next(x for x in documento["assets"] if x["id"] == "winch_stone_well")
        item["dimensoes_m"] = [2.0, 0.0, 3.0]
        erros = MODULE.validar_documento(documento)
        self.assertTrue(any("dimensões" in erro for erro in erros))

    def test_rejeita_candidato_ausente(self):
        documento = json.loads(json.dumps(self.manifest))
        documento["assets"] = [x for x in documento["assets"] if x["id"] != "arched_oak_door"]
        erros = MODULE.validar_documento(documento)
        self.assertTrue(any("arched_oak_door" in erro and "ausente" in erro for erro in erros))


if __name__ == "__main__":
    unittest.main()
