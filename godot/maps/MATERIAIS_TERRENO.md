# Materiais de terreno — mapa-múndi

O mapa agora usa materiais vetoriais diferentes para cada região. Os SVGs têm 512 × 512 px e são repetidos em coordenadas do mundo, mantendo a leitura consistente no cenário, no minimapa e no mapa-múndi.

- `terreno_montanhas_gelidas.svg`: rocha, neve, gelo e cristas.
- `terreno_floresta_arcana.svg`: musgo, folhas e relva.
- `terreno_aurelia.svg`: campos e prados do império.
- `terreno_sombras.svg`: ardósia, rocha escura e cristais.
- `terreno_regiao_central.svg`: prados úmidos e vegetação baixa.
- `terreno_deserto_ancestral.svg`: areia e dunas no sul das Terras Ocidentais.
- `oceano_mareterno.svg`: ondulações e brilho de superfície.

A geografia permanece em `scripts/sistema_geometria_mundo.gd`. As costas suavizadas são compartilhadas pelo desenho e pela validação de movimento; as texturas não alteram colisões, caminhos ou a autoridade do servidor.

## Ferramentas

- Tiled Map Editor 1.12.2 continua como editor de objetos e vegetação em `maps/clareira_inicial.tmj`.
- Godot 4.7.2 desenha os materiais diretamente na cena.
- Os SVGs podem ser retocados em Inkscape ou Krita, preservando os vetores.

Nenhuma ferramenta paga foi adicionada.