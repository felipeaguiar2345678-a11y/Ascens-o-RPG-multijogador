import importlib.util
import json
import struct
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).parents[1] / "tools" / "auditar_roupas_makehuman.py"
SPEC = importlib.util.spec_from_file_location("auditar_roupas_makehuman", SCRIPT)
MOD = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MOD)


def escrever_glb(caminho: Path):
    documento = {
        "asset": {"version": "2.0"},
        "nodes": [{"name": "root"}],
        "skins": [{"joints": [0]}],
    }
    dados = json.dumps(documento, separators=(",", ":")).encode("utf-8")
    dados += b" " * ((4 - len(dados) % 4) % 4)
    chunk = struct.pack("<II", len(dados), 0x4E4F534A) + dados
    caminho.write_bytes(struct.pack("<4sII", b"glTF", 2, 12 + len(chunk)) + chunk)


class TestAuditoriaRoupasMakeHuman(unittest.TestCase):
    def test_le_mapeamento_barycentrico_e_obj(self):
        with tempfile.TemporaryDirectory() as tmp:
            raiz = Path(tmp)
            roupa = raiz / "camisa.mhclo"
            roupa.write_text(
                "basemesh hm08\nobj_file camisa.obj\nverts 0\n"
                "0 1 2 1 0 0 0 0 0\n", encoding="utf-8"
            )
            (raiz / "camisa.obj").write_text(
                "v 0 0 0\nvt 0 0\nf 1/1 1/1 1/1\n", encoding="utf-8"
            )
            resultado = MOD.auditar_roupa(roupa, 3)
            self.assertTrue(resultado["compativel"])
            self.assertEqual(resultado["mapeamentos"], 1)
            self.assertEqual(resultado["max_indice_base"], 2)

    def test_rejeita_indice_fora_da_base(self):
        with tempfile.TemporaryDirectory() as tmp:
            raiz = Path(tmp)
            roupa = raiz / "camisa.mhclo"
            roupa.write_text(
                "basemesh hm08\nobj_file camisa.obj\nverts 0\n"
                "0 1 9 1 0 0 0 0 0\n", encoding="utf-8"
            )
            (raiz / "camisa.obj").write_text("v 0 0 0\n", encoding="utf-8")
            resultado = MOD.auditar_roupa(roupa, 3)
            self.assertFalse(resultado["compativel"])
            self.assertTrue(any("fora da base" in item for item in resultado["motivos"]))

    def test_detecta_obj_incompleto_em_relacao_ao_mhclo(self):
        with tempfile.TemporaryDirectory() as tmp:
            raiz = Path(tmp)
            roupa = raiz / "camisa.mhclo"
            roupa.write_text(
                "basemesh hm08\nobj_file camisa.obj\nverts 0\n"
                "0 1 2 1 0 0 0 0 0\n"
                "0 1 2 1 0 0 0 0 0\n", encoding="utf-8"
            )
            (raiz / "camisa.obj").write_text("v 0 0 0\n", encoding="utf-8")
            resultado = MOD.auditar_roupa(roupa, 3)
            self.assertFalse(resultado["compativel"])
            self.assertTrue(any("difere do OBJ" in item for item in resultado["motivos"]))

    def test_extrai_nomes_de_juntas_glb(self):
        with tempfile.TemporaryDirectory() as tmp:
            caminho = Path(tmp) / "rig.glb"
            escrever_glb(caminho)
            self.assertEqual(MOD.nomes_juntas_glb(caminho), {"root"})


if __name__ == "__main__":
    unittest.main()
