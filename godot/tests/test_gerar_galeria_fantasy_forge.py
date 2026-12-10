import importlib.util
import json
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).parents[1] / "tools" / "gerar_galeria_fantasy_forge.py"
SPEC = importlib.util.spec_from_file_location("gerar_galeria_fantasy_forge", SCRIPT)
MOD = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MOD)


class TestGaleriaFantasyForge(unittest.TestCase):
    def test_classifica_categorias(self):
        self.assertEqual(MOD.categoria("ancient_oak"), "Vegetação")
        self.assertEqual(MOD.categoria("armored_cave_crab"), "Criaturas")
        self.assertEqual(MOD.categoria("wayfarer_tavern"), "Construções")
        self.assertEqual(MOD.categoria("aether_geode"), "Props e outros")

    def test_extrai_nomes_de_animacao_dos_metadados(self):
        dados = {
            "animations": [
                {"name": "Wind"},
                {"name": "Gust"},
                "Spore_drift",
            ]
        }
        self.assertEqual(MOD._strings_animacao(dados), ["Gust", "Spore_drift", "Wind"])

    def test_encontra_preview_centralizado_declarado_no_asset_json(self):
        with tempfile.TemporaryDirectory() as tmp:
            raiz = Path(tmp) / "extracted"
            pasta = raiz / "FantasyForge" / "assets" / "ancient_oak"
            previews = raiz / "FantasyForge" / "previews"
            pasta.mkdir(parents=True)
            previews.mkdir(parents=True)
            (pasta / "ancient_oak.glb").write_bytes(b"GLB")
            (pasta / "asset.json").write_text(json.dumps({
                "files": {"preview": "previews\\\\ancient_oak.png"},
                "clips": ["Wind", "Gust"],
            }), encoding="utf-8")
            (previews / "ancient_oak.png").write_bytes(b"PNG")
            saida = Path(tmp) / "galeria"

            resumo = MOD.gerar(raiz, saida)

            self.assertEqual(resumo["com_preview"], 1)
            self.assertTrue((saida / "previews" / "ancient_oak.png").is_file())

    def test_gera_galeria_sem_modificar_modelo_original(self):
        with tempfile.TemporaryDirectory() as tmp:
            base = Path(tmp)
            raiz = base / "extracted"
            pasta = raiz / "FantasyForge" / "assets" / "mooncap_colony"
            pasta.mkdir(parents=True)
            glb = pasta / "mooncap_colony.glb"
            glb.write_bytes(b"GLB-ORIGINAL-TESTE")
            (pasta / "asset.json").write_text(
                json.dumps({"animations": [{"name": "Wind"}, {"name": "Gust"}]}),
                encoding="utf-8",
            )
            (pasta / "mooncap_colony.png").write_bytes(b"PNG-TESTE")
            original = glb.read_bytes()

            saida = base / "galeria"
            resumo = MOD.gerar(raiz, saida)

            self.assertEqual(resumo["modelos_encontrados"], 1)
            self.assertEqual(resumo["com_preview"], 1)
            self.assertEqual(glb.read_bytes(), original)
            self.assertTrue((saida / "index.html").is_file())
            self.assertTrue((saida / "previews" / "mooncap_colony.png").is_file())
            catalogo = json.loads((saida / "catalogo.json").read_text(encoding="utf-8"))
            self.assertEqual(catalogo[0]["animacoes"], ["Gust", "Wind"])
            pagina = (saida / "index.html").read_text(encoding="utf-8")
            self.assertIn("mooncap_colony", pagina)
            self.assertIn("Wind", pagina)


if __name__ == "__main__":
    unittest.main()
