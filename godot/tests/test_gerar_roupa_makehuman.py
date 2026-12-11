import json
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).parents[1] / "tools" / "gerar_roupa_makehuman.py"
import importlib.util
SPEC = importlib.util.spec_from_file_location("gerar_roupa_makehuman", SCRIPT)
MOD = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MOD)


class TestGerarRoupaMakeHuman(unittest.TestCase):
    def test_calcula_posicao_e_pesos_barycentricos(self):
        with tempfile.TemporaryDirectory() as tmp:
            raiz = Path(tmp)
            base = [(0.0, 0.0, 0.0), (1.0, 0.0, 0.0), (0.0, 1.0, 1.0)]
            (raiz / "camisa.obj").write_text(
                "v 9 9 9\nvt 0 0\nf 1/1 1/1 1/1\n", encoding="utf-8"
            )
            (raiz / "camisa.mhclo").write_text(
                "basemesh hm08\nobj_file camisa.obj\n"
                "x_scale 0 1 1\ny_scale 0 2 1\nz_scale 1 2 1\nverts 0\n"
                "0 1 2 0.2 0.3 0.5 0.1 0.2 0.3\n", encoding="utf-8"
            )
            pesos_base = [
                {"root": 1.0},
                {"root": 1.0, "arm": 0.5},
                {"root": 1.0, "arm": 0.5},
            ]
            gerado = MOD.gerar_roupa(raiz / "camisa.mhclo", base, pesos_base)
            linha_v = next(x for x in gerado["obj_texto"].splitlines() if x.startswith("v "))
            valores = [float(x) for x in linha_v.split()[1:]]
            self.assertAlmostEqual(valores[0], 0.4, places=6)
            self.assertAlmostEqual(valores[1], 0.7, places=6)
            self.assertAlmostEqual(valores[2], 0.8, places=6)
            pesos = gerado["pesos"][0]
            self.assertAlmostEqual(sum(pesos.values()), 1.0, places=6)
            self.assertIn("vt 0 0", gerado["obj_texto"])

    def test_rejeita_mapeamento_incompleto(self):
        with tempfile.TemporaryDirectory() as tmp:
            raiz = Path(tmp)
            (raiz / "camisa.obj").write_text("v 0 0 0\nv 1 0 0\n", encoding="utf-8")
            (raiz / "camisa.mhclo").write_text(
                "basemesh hm08\nobj_file camisa.obj\n"
                "x_scale 0 1 1\ny_scale 0 1 1\nz_scale 0 1 1\nverts 0\n"
                "0 1 2 1 0 0 0 0 0\n", encoding="utf-8"
            )
            with self.assertRaisesRegex(ValueError, "mapeamentos"):
                MOD.gerar_roupa(
                    raiz / "camisa.mhclo",
                    [(0,0,0),(1,0,0),(0,1,1)],
                    [{"root":1},{"root":1},{"root":1}],
                )

    def test_rejeita_peso_de_osso_inexistente_na_base(self):
        with self.assertRaisesRegex(ValueError, "fora da base"):
            MOD.montar_pesos_por_vertice({"weights":{"root":[[3,1.0]]}}, 3)

    def test_rejeita_vertice_sem_influencia_ossea(self):
        with self.assertRaisesRegex(ValueError, "sem influência óssea"):
            MOD.interpolar_pesos([0, 1, 2], [1.0, 0.0, 0.0], [{}, {}, {}])

    def test_normaliza_influencias_de_varios_ossos(self):
        pesos = MOD.interpolar_pesos(
            [0, 1, 2],
            [0.25, 0.25, 0.5],
            [
                {"pelvis": 1.0},
                {"pelvis": 0.5, "spine": 0.5},
                {"spine": 1.0},
            ],
        )
        self.assertAlmostEqual(sum(pesos.values()), 1.0, places=7)
        self.assertGreater(pesos["pelvis"], 0.0)
        self.assertGreater(pesos["spine"], 0.0)


if __name__ == "__main__":
    unittest.main()
