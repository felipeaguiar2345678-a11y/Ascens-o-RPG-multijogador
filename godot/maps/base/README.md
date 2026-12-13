# Base cartográfica da primeira região — Aurélia e Floresta Arcana

**Branch de trabalho:** `mapa-aurelia-layout-2026-12`  
**Base:** branch `reconstrucao-3d`, sem alterar a cena principal ou a simulação autoritativa.  
**Estado:** primeiro conjunto de plantas vetoriais de composição; ainda não é cenário 3D nem mapa jogável.

## O que foi produzido

- `godot/maps/base/mapa_regional_aurelia_floresta.svg`: mapa-base regional em vista superior, com Aurélia, Floresta Arcana, curso d'água e Clareira Inicial. Não desenha estradas rurais.
- `godot/maps/base/planta_urbana_aurelia.svg`: planta urbana detalhada de Aurélia, com castelo-catedral no centro, praça, muralhas, portão sul e corredor de ofícios/comércio.
- `godot/maps/base/planta_urbana_aurelia.json`: pontos de interesse e transformação provisória para as coordenadas autoritativas existentes.

## Organização de Aurélia

O castelo-catedral é o marco central e dominante. A praça fica diante dele; o corredor sul liga a praça ao portão e concentra ferreiro, mercado, biblioteca, estalagem, curandeiro, taberna e sede dos aventureiros. Residências, jardins, muralhas e torres formam bairros ao redor. Ruas são parte da cidade; não devem virar estradas que conduzem o jogador pela floresta.

## Coordenadas e integração

A planta preserva a âncora atual da capital em `(1260, 1010)`. O JSON registra uma transformação de planta para coordenadas legadas. O fator de escala é **provisório** e precisa ser calibrado com a altura do avatar, portas, mobiliário, edifícios e escala da câmera antes de qualquer integração de gameplay. Não alterar spawn, NPCs, colisões, perfis, limites ou servidor para fazer a arte caber.

## Uso de bases externas

O Azgaar Fantasy Map Generator é uma ferramenta aberta e permite uso comercial dos mapas gerados. Ele será útil para estudos macro de continentes, rios, zonas e elevação; exporta SVG/PNG, GeoJSON e JSON, além de heightmap via editor. A entrega ativa, porém, é a primeira região de Aurélia, então estas plantas vetoriais foram desenhadas como base regional própria em vez de importar um continente aleatório.

Referências:
- https://azgaar.github.io/
- https://github.com/Azgaar/Fantasy-Map-Generator/wiki/Knowledge-Base
- https://github.com/Azgaar/Fantasy-Map-Generator/wiki/Heightmap-customization

## Próximas verificações técnicas

1. Revisar as plantas com o jogador.
2. Calibrar a transformação de coordenadas com escala humana real.
3. Auditar e importar arquitetura 3D licenciada (os SVGs antigos e blocos primitivos não contam como edifícios finais).
4. Gerar terreno 3D, muralhas, edifícios, colisões e interiores separados.
5. Capturar a cena real no Godot e validar em movimento antes de chamar qualquer setor de concluído.

**Importante:** os desenhos SVG são bases de implantação e orientação, não uma declaração de que Aurélia ou a região estejam prontas.