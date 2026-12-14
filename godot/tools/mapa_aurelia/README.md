# Primeiro quarteirão arquitetônico de Aurélia

Ferramenta: `montar_quarteirao_aurelia.py`

## Objetivo

Produzir uma primeira composição Blender com a catedral importada e três edifícios modulares (ferreiro, biblioteca e mercado), usando os GLTFs já extraídos em:

`/opt/ascensao-3d/_imports/mapa_aurelia`

A ferramenta mantém a escala física importada dos módulos. As paredes são posicionadas em segmentos nominais de 2 m, com altura importada de aproximadamente 3,12 m; o telhado selecionado mede aproximadamente 8,25 × 9,68 m. A catedral GLB é importada sem redimensionamento.

## Execução no VPS

A partir de uma sessão SSH já conectada:

```bash
cd /opt/ascensao-3d/_imports/mapa_aurelia
mkdir -p /opt/ascensao-3d/tools/mapa_aurelia
# Se a cópia do repositório já contém o script, use:
blender -b --python /opt/ascensao-3d/godot/tools/mapa_aurelia/montar_quarteirao_aurelia.py 2>&1 | tee montar_quarteirao_aurelia.log
```

Saídas em `_build_aurelia/`:
- `quarteirao_aurelia.blend`
- `quarteirao_aurelia.png`
- `quarteirao_aurelia.glb`

## Limites desta versão

- É um estudo de montagem arquitetônica em Blender, não uma cena Godot integrada nem um mapa jogável.
- A posição dos edifícios é uma composição local de validação; ainda não aplica a transformação provisória da planta urbana para coordenadas autoritativas.
- O encaixe visual de portas, janelas, paredes e telhados precisa ser inspecionado no render. Os módulos foram medidos, mas seus pivôs e encaixes não foram todos validados visualmente.
- O GLB exportado precisa de importação, colisões, navegação e testes de escala no Godot antes de ser usado no jogo.
- Não substitui a Clareira Inicial, a Floresta Arcana, nem a integração regional contínua.
- Os arquivos originais e os pacotes ZIP não são alterados.

## Próxima validação

1. Executar a ferramenta e confirmar que PNG, BLEND e GLB foram criados.
2. Inspecionar a imagem em busca de paredes desalinhadas, telhados flutuantes, portas bloqueadas ou peças fora de escala.
3. Ajustar módulos com base no render, sem escalar cada peça individualmente.
4. Só então preparar a integração no projeto Godot e a ligação à planta urbana.
