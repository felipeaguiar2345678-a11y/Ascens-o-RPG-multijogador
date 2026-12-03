# Primeira região visual 2.5D — Aurélia no centro

## Decisão de escopo

A primeira entrega visual ampla do mundo será **o mapa regional representado na referência enviada em 3 de dezembro de 2026**, com Aurélia como âncora central. Não vamos tentar produzir todos os continentes futuros nem ampliar a fronteira do mundo nesta fase.

A imagem é uma referência de composição, paleta, silhuetas e identidade dos biomas. Ela não deve ser usada como uma textura plana para substituir o cenário jogável. O objetivo é reconstruir a região com terreno, estruturas, vegetação, relevo e objetos volumétricos em 2.5D.

## Geografia incluída nesta primeira versão

A primeira versão corresponde às cinco massas terrestres que já existem em `scripts/sistema_geometria_mundo.gd`. A geografia autoritativa e as coordenadas persistidas permanecem inalteradas.

| Área | Posição visual | Identidade que a cena deve transmitir |
|---|---|---|
| Montanhas Gélidas | Norte | Cordilheira alta, picos nevados, geleiras, lagos glaciais e penhascos frios |
| Terras Ocidentais — Floresta Arcana | Oeste/noroeste | Mata antiga em grupos orgânicos, árvores de silhuetas diferentes, rios, ruínas e pontos de luz mágicos |
| Terras Ocidentais — Deserto Ancestral | Oeste/sudoeste | Dunas, cânions, rocha exposta, ruínas soterradas e vegetação árida esparsa |
| Império de Aurélia | Centro | Capital como marco principal, muralhas, castelo, bairros, estradas, campos e Lago de Aurélia |
| Clareira Inicial | Sul do Império | Espaço inicial legível, prado integrado à mata, acampamento, rio e saídas exploráveis |
| Região das Sombras | Leste | Terreno escuro e acidentado, cristais arroxeados, ravinas e cidadela distante |
| Região Central | Sul | Campo amplo, ruínas, relevo rochoso e vulcão como marco distante |

A Floresta Arcana e o Deserto Ancestral são sub-regiões das Terras Ocidentais; não devem ser transformadas em continentes adicionais sem decisão geográfica posterior.

## Referências de posicionamento já existentes

Os seguintes pontos são rótulos ou marcos já usados pelo mapa do projeto. Servem como referência de composição, não como autorização para mover spawn, colisões ou dados persistidos:

- Capital de Aurélia: `(1260, 1010)`.
- Clareira Inicial: `(1190, 1520)`.
- Montanhas Gélidas: rótulo regional próximo de `(1380, 565)`.
- Floresta Arcana: rótulo regional próximo de `(550, 1120)`.
- Deserto Ancestral: rótulo regional próximo de `(680, 1570)`.
- Região das Sombras: rótulo regional próximo de `(1870, 1300)`.
- Região Central: rótulo regional próximo de `(1310, 2035)`.
- Lago de Aurélia: marco próximo de `(1540, 920)`.

A fonte de verdade continua sendo `scripts/sistema_geometria_mundo.gd`; os rótulos e elementos do mapa de apresentação não substituem essa geometria.

## Direção artística 2.5D

- Câmera predominantemente de cima, com inclinação suficiente para revelar altura e profundidade.
- Terreno em malha com relevo suave nas planícies e elevações mais marcadas em montanhas, penhascos e vulcão.
- Costas irregulares e falésias volumétricas; o litoral não deve parecer uma borda circular ou uma placa retangular.
- Árvores 3D em bosques compostos manualmente, com variação de espécie, altura, largura e espaçamento. Não preencher cada espaço vazio.
- Cidades e construções com silhueta própria; Aurélia precisa ser reconhecível antes de aproximar a câmera.
- Rios, lagos, trilhas e estradas devem acompanhar o relevo e conectar pontos de interesse sem atravessar água.
- Texturas pintadas de fantasia e materiais 3D devem pertencer à mesma paleta; evitar aspecto low-poly genérico, cores neon excessivas ou elementos provisórios.
- Iluminação e atmosfera devem responder ao mesmo ciclo global de dia, crepúsculo e noite do mundo.

## Ordem de construção

1. **Base geográfica da região:** representar as cinco massas terrestres existentes, as costas, os canais e os principais níveis de relevo em 2.5D, sem alterar as coordenadas de gameplay.
2. **Marcos de leitura distante:** capital de Aurélia, cordilheira gelada, floresta, deserto, cidadela sombria e vulcão. Primeiro garantir a composição completa; depois detalhar cada local.
3. **Áreas jogáveis:** construir os ambientes próximos da câmera por regiões, começando pelo entorno de Aurélia e pela Clareira Inicial. A Clareira é uma parte do mapa, não o limite do projeto.
4. **Vegetação e exploração:** distribuir modelos, ruínas, recursos e criaturas por habitat, com composição intencional e dados determinísticos compartilhados.
5. **Integração gradual:** conectar representação 3D, jogador, aliados e criaturas às coordenadas 2D já autoritativas. A física, o combate, a persistência e o multiplayer continuam sob autoridade dos sistemas atuais até que cada etapa seja validada.
6. **Revisão:** capturar a região inteira e as áreas próximas em dia, crepúsculo e noite; validar deslocamento contínuo, colisões, oclusão, legibilidade e desempenho Android.

## Limites desta fase

- Não adicionar novas massas terrestres para além da composição de referência.
- Não redesenhar as coordenadas dos cinco continentes já existentes.
- Não criar pontes sobre o Mar Eterno. Nesta fase, o mar aparece como separação visual e barreira terrestre; barcos, portos funcionais, ataques marítimos e criaturas aquáticas ficam para uma etapa posterior.
- Não trocar a cena principal de produção nem converter o projeto inteiro para 3D de uma só vez.
- Não declarar o mapa concluído por causa de uma captura estática ou de um único trecho polido.

## Estado real no início desta fase

- A geografia das cinco massas terrestres existe no sistema 2D e alimenta mapa, habitats e validações.
- Há texturas e marcos 2D para os biomas e uma cena-piloto 2.5D isolada da Clareira Inicial.
- O piloto da Clareira ainda não é o mapa regional completo e não substitui a cena principal.
- A integração visual 2.5D ampla, a construção tridimensional de Aurélia e dos demais marcos, e a revisão visual do mapa inteiro continuam pendentes.

A expansão para outras regiões do mundo só começa depois que esta primeira composição — Aurélia e os biomas mostrados na referência — tiver uma base visual coerente e validada.
