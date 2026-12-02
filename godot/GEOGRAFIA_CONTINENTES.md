# Geografia do mundo — cinco continentes

O mapa-múndi usa cinco massas terrestres dentro do anel oceânico de Jǫrmungandr:

- **Montanhas Gélidas** ao norte, com a Arena da Cabeça na costa setentrional.
- **Terras Ocidentais**, com a Floresta Arcana ao norte e o Deserto Ancestral ao sul.
- **Império de Aurélia** no centro, preservando a capital, o Lago de Aurélia e a Clareira Inicial.
- **Região das Sombras** a leste.
- **Região Central** ao sul.

O Mar Eterno ocupa os canais entre os continentes e a faixa externa ao litoral. Não existem pontes terrestres entre as massas de terra: os canais permanecem água e bloqueiam deslocamento a pé. A ligação entre continentes deverá acontecer exclusivamente por embarcações. Durante a travessia de barco, o jogador poderá sofrer ataques e encontrar criaturas aquáticas do ecossistema marinho.

## Fonte de verdade

`scripts/sistema_geometria_mundo.gd` contém os polígonos costeiros. O cenário, o minimapa, o mapa-múndi e a classificação dos habitats consultam a mesma geometria. Os objetos ambientais do Tiled são verificados para não ficarem posicionados no mar.

As coordenadas persistidas não foram alteradas. A migração vertical legada permanece intacta. O habitat `mar_eternal/oceano/mar_aberto` já é classificado como aquático e reconhecido pelo sistema de combate. A navegação por embarcação, os ataques durante a viagem e a geração de encontros com criaturas marinhas ainda precisam ser implementados; não devem ser simulados por pontes ou deslocamento terrestre.
