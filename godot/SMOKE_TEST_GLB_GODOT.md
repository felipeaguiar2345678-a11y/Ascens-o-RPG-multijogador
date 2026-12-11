# Smoke test de importação dos seis GLBs no Godot

Este teste cria um projeto Godot temporário fora do jogo e copia apenas seis modelos selecionados. Não altera o projeto principal, o catálogo, os GLBs originais, a cena de entrada nem o servidor.

## Modelos cobertos

- `building_wayfarer_tavern`: seis animações de portas, janelas, letreiro e telhado.
- `ancient_oak`: animações Wind e Gust.
- `neural_09_wayfarer_merchant`: esqueleto e quatro animações.
- `ashen_direwolf`: esqueleto e quatro animações.
- `weapons_01_royal_longsword`: Attack e Inspect.
- `relic_moonwell_portal`: PortalIdle, Activate e Deactivate.

## Execução na VPS

Com os GLBs extraídos em `/opt/ascensao/_imports/fantasy_forge/extracted/FantasyForge/assets`:

```bash
cd /opt/ascensao-3d
python3 godot/tools/smoke_test_glb_godot.py \
  --assets-root /opt/ascensao/_imports/fantasy_forge/extracted/FantasyForge/assets \
  --godot godot
```

O executável precisa ser Godot **4.7.2**. Se o comando `godot` não existir, informe o caminho completo com `--godot /caminho/para/godot`.

## O que é verificado

1. Importação dos GLBs pelo importador oficial do Godot.
2. Carregamento como PackedScene e instanciação.
3. Existência de malhas, superfícies e materiais.
4. Texturas reconhecidas nas propriedades de StandardMaterial3D.
5. Existência de AnimationPlayer e dos nomes de animação esperados.
6. Existência de Skeleton3D no mercador e no lobo.

## Limites

Um resultado aprovado confirma importação e estrutura básica no Godot 4.7.2. Não certifica fidelidade visual, qualidade artística, colisões, pivôs, deformação correta do rig, reprodução sem artefatos, custo de GPU, memória ou desempenho Android. Esses itens exigem inspeção visual e testes em aparelho real. A contagem de texturas é conservadora: considera texturas referenciadas por StandardMaterial3D, não todos os tipos de shader.
