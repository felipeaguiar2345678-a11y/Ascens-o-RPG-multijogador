# Geografia do mundo — cinco continentes

O mapa-múndi usa cinco massas terrestres dentro do anel oceânico de Jǫrmungandr:

- **Montanhas Gélidas** ao norte, com a Arena da Cabeça na costa setentrional.
- **Terras Ocidentais**, com a Floresta Arcana ao norte e o Deserto Ancestral ao sul.
- **Império de Aurélia** no centro, preservando a capital, o Lago de Aurélia e a Clareira Inicial.
- **Região das Sombras** a leste.
- **Região Central** ao sul.

O Mar Eterno ocupa os canais entre os continentes e a faixa externa ao litoral. Quatro pontes estreitas preservam rotas terrestres iniciais sem apagar a separação visual entre as massas de terra. O servidor valida cada trajeto a pé contra a máscara de terra: posições no mar são rejeitadas, e as quatro pontes são as travessias terrestres disponíveis.

## Fonte de verdade

`scripts/sistema_geometria_mundo.gd` contém os polígonos costeiros e as pontes. O cenário, o minimapa, o mapa-múndi e a classificação dos habitats consultam a mesma geometria. Os objetos ambientais do Tiled são verificados para não ficarem posicionados no mar.

As coordenadas persistidas não foram alteradas. A migração vertical legada permanece intacta. Navegação por embarcação ainda não está implementada; por enquanto, os deslocamentos entre massas de terra acontecem pelas pontes.
