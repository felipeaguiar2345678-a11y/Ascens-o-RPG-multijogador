# Mapa autoral da Clareira Inicial — Tiled

O cenário deixa de espalhar árvores e arbustos por fórmulas repetitivas. A vegetação desta região agora é organizada no arquivo **`clareira_inicial.tmj`**, que pode ser aberto e editado no Tiled Map Editor.

## Abrir e editar

1. Instale o Tiled Map Editor gratuito: https://www.mapeditor.org/
2. Abra `godot/maps/clareira_inicial.tmj`.
3. Edite o chão na camada `Detalhes_do_terreno` usando o atlas `Detalhes sutis dos biomas`. `Floresta_Arcana/Arvores`, `Floresta_Arcana/Subbosque` e `Floresta_Arcana/Troncos_e_rochas` organizam a mata. `Clareira_Inicial/Arvores`, `Clareira_Inicial/Subbosque`, `Clareira_Inicial/Troncos_e_rochas` e `Clareira_Inicial/Flores_e_fungos` formam o anel natural ao redor da clareira.
4. Preserve o tileset incorporado ao mapa e os caminhos de imagem relativos para `../assets/biomas/`.
5. Salve no formato JSON do Tiled (`.tmj`).

O mapa tem 75 × 75 células de 32 px, compatível com o limite atual de 2400 × 2400 unidades do mundo. Os objetos usam alinhamento inferior esquerdo: a coordenada Y do objeto representa a base do tronco/prop. A posição da base também controla a profundidade visual para que o personagem possa passar atrás ou à frente das copas.

## Regras de composição

- A Clareira Inicial permanece aberta, com um raio livre de pelo menos 300 px a partir de (1190, 1520); árvores, pedras e folhagens do perímetro ficam fora desse círculo.
- As árvores são posicionadas em bosques legíveis, com intervalos e silhuetas alternadas, em vez de grade ou dispersão aleatória.
- A decoração `Clareira_Inicial/*` é validada dentro do continente do Império de Aurélia e de uma elipse de perímetro; nenhum objeto dessa camada pode aparecer no mar ou migrar para outro bioma.
- O solo da clareira usa uma textura vetorial de alta resolução, com bordas orgânicas, manchas sutis de relva e variações naturais de terra; o centro fica visualmente limpo para personagens e interações.
- O caminho para Aurelia e o corredor do rio permanecem transitáveis.
- O sub-bosque usa poucos agrupamentos intencionais; não preencher cada espaço vazio.
- As camadas são visuais. Colisões, recursos, criaturas, NPCs e estado multiplayer continuam sob controle dos sistemas existentes do jogo.

## Integração

`scripts/mapa_tiled_runtime.gd` lê o JSON do Tiled, converte camadas de tiles em `TileMapLayer` nativa do Godot e instancia as imagens das camadas de objetos. Não é necessário instalar plugin de terceiros no Godot: o importador é pequeno, fica no próprio projeto e não altera autoridade do servidor nem a persistência multiplayer.

O teste `tests/teste_mapa_tiled_clareira.gd` valida o formato, os objetos, o espaço livre da clareira e o carregamento real das texturas pelo runtime.


## Pintura do terreno

A camada `Detalhes_do_terreno` usa uma grade de 32 px com um atlas transparente separado em cinco famílias: floresta, deserto, neve, sombras/cristais e prados. Os tiles são detalhes de superfície, não blocos opacos; a textura-base do bioma continua visível por baixo. Mantenha caminhos, clareiras e áreas de cidade com poucos detalhes para preservar leitura e circulação.

O mapa importa apenas tiles sem transformações de espelhamento/rotação neste primeiro atlas. A pintura pode ser alterada no Tiled; o runtime usa os GIDs e as coordenadas da grade para construir a camada nativa.
