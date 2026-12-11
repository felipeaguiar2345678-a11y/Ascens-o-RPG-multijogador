import importlib.util
import tempfile
import unittest
import zipfile
from pathlib import Path

SCRIPT = Path(__file__).parents[1] / "tools" / "auditar_fantasy_forge.py"
SPEC = importlib.util.spec_from_file_location("auditar_fantasy_forge", SCRIPT)
MOD = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MOD)


class TestAuditoriaFantasyForge(unittest.TestCase):
    def test_classifica_modelos_por_nome(self):
        self.assertEqual(MOD.classificar("forest/ancient_oak.glb", ".glb"), "vegetacao")
        self.assertEqual(MOD.classificar("monsters/forest_beast.gltf", ".gltf"), "criatura")
        self.assertEqual(MOD.classificar("town/wayfarer_tavern.glb", ".glb"), "construcao")
        self.assertEqual(MOD.classificar("props/unknown.glb", ".glb"), "modelo_nao_classificado")

    def test_classifica_imagens_e_dependencias(self):
        self.assertEqual(MOD.classificar("textures/bark.png", ".png"), "textura_ou_imagem")
        self.assertEqual(MOD.classificar("models/mesh.bin", ".bin"), "dependencia_modelo")

    def test_inventaria_zip_sem_extrair(self):
        with tempfile.TemporaryDirectory() as tmp:
            raiz = Path(tmp)
            arquivo = raiz / "teste.zip"
            with zipfile.ZipFile(arquivo, "w") as pacote:
                pacote.writestr("trees/ancient_oak.glb", b"fake-model")
                pacote.writestr("textures/bark.png", b"fake-image")
            linhas = MOD.inventariar(arquivo)
            self.assertEqual(len(linhas), 2)
            self.assertEqual(linhas[0]["categoria_sugerida"], "vegetacao")
            self.assertFalse((raiz / "trees").exists())

    def test_gera_resumo_json_legivel(self):
        with tempfile.TemporaryDirectory() as tmp:
            raiz = Path(tmp)
            arquivo = raiz / "teste.zip"
            with zipfile.ZipFile(arquivo, "w") as pacote:
                pacote.writestr("town/wayfarer_tavern.glb", b"fake-model")
            saida = raiz / "relatorio"
            resumo = MOD.gerar_relatorios([arquivo], saida)
            import json
            lido = json.loads((saida / "resumo.json").read_text(encoding="utf-8"))
            self.assertEqual(resumo["total_modelos_3d"], 1)
            self.assertEqual(lido["por_categoria"]["construcao"], 1)


if __name__ == "__main__":
    unittest.main()
