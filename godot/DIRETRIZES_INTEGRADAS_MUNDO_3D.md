# Diretrizes integradas do mundo 3D — Ascensão do Soberano

**Status:** especificação de produto incorporada à reconstrução 3D.  
**Branch:** `reconstrucao-3d`.  
**Base documental:** relatório “Diretrizes do Novo Mapa — Ascensão do Soberano”.  
**Alteração de escopo:** descartar exclusivamente a apresentação 2.5D. Todas as demais diretrizes e propostas do relatório devem ser consideradas, respeitando o que está decidido e o que permanece em aberto.

## 1. Direção visual e de produto

Ascensão do Soberano será um MMORPG 3D real, de mundo aberto, vasto, persistente e compartilhado. A câmera, os personagens, criaturas, construções, terreno, vegetação, efeitos, animações e interface devem pertencer a uma experiência tridimensional. Não usar composição 2D/2.5D como destino final. A versão antiga serve como fonte de mecânicas, dados e contratos úteis; não como limite visual.

O núcleo inicial é Aurélia e Floresta Arcana, mas o continente deve ser amplo, ter biomas variados e permitir exploração, viagens e descobertas. Mar Eterno e um grande redemoinho ficam reservados como passagem para futuras regiões/continentes.

## 2. Regiões conceituais

A disposição geográfica, dimensões e conexões não estão fechadas.

| Região | Identidade e conteúdo planejados |
|---|---|
| Aurélia | Cidade comercial: ferreiros, biblioteca, residências, NPCs, muralhas, portões, ruas, castelo e interiores. |
| Campos da Aurora | Campos abertos, estradas, criaturas iniciais, ruínas e caminhos. |
| Floresta Arcana | Floresta antiga, clareiras, árvores ancestrais, cogumelos mágicos, ruínas e criaturas mágicas. |
| Pântano Velado | Brejos, águas escuras, vegetação alagada, plantas aquáticas e criaturas próprias. |
| Terras Altas | Montanhas, cavernas, vales, passagens e criaturas resistentes. |
| Campos Dourados | Pradarias, fazendas, animais selvagens e vegetação de campos. |
| Picos Gelados | Neve, pinheiros, tempestades e criaturas adaptadas ao frio. |
| Costa Esmeralda | Praias, falésias, portos, litoral e acesso ao Mar Eterno. |
| Cavernas Antigas | Exploração subterrânea, descobertas, recursos e encontros especiais. |

Cada região precisa de identidade visual própria: relevo, vegetação, arquitetura, materiais, luz, clima, sons, fauna e distribuição de criaturas. Evitar preencher o mundo com cópias repetidas de árvores e estruturas.

## 3. Streaming regional

Adotar regiões independentes conectadas, inspiradas no conceito de áreas de Toram Online, sem copiar conteúdo ou reduzir o mundo. O continente não fica inteiro carregado ao mesmo tempo. Cada região pode ter subáreas, rotas, passagens e segredos.

- Carregar região atual e recursos necessários à transição.
- Pré-carregar a próxima região quando possível, antes de liberar a anterior.
- Usar estradas, portões, pontes, cavernas, trilhas e barcos como passagens naturais.
- Usar LOD, instanciamento, visibilidade, pooling e ativação por proximidade.
- Limitar entidades ativas à população necessária.
- Permitir regiões de tamanhos diferentes.
- Streaming é ferramenta para aumentar detalhe e qualidade com memória controlada, não justificativa para diminuir o continente.

## 4. Um mundo multiplayer, mesmo com várias regiões

Regiões não são mundos separados. Jogadores podem estar em regiões diferentes simultaneamente, mantendo o mesmo mundo persistente. Dia/noite, lua, chefes mundiais e eventos são compartilhados. Criaturas e recursos seguem regras de persistência do servidor; jogadores próximos veem as mesmas entidades ambientais. Transições preservam personagem, aparência, equipamentos e progresso. Integrar com D1 e sistemas multiplayer existentes após auditoria, sem alterar produção ou criar persistência paralela.

## 5. Zonas de spawn e ecologia

Cada região terá zonas de surgimento específicas. Não gerar inimigos aleatoriamente em qualquer ponto. Respeitar bioma, território, espécie, variantes, nível, densidade, distância, horário e ambiente.

Tipos:
- Spawn comum — criaturas frequentes e reaparecimento regular.
- Spawn raro — criaturas especiais menos frequentes.
- Território de elite — ameaças maiores e recompensas melhores.
- Território de chefe — chefes próprios ou eventos especiais.
- Área noturna — criaturas que surgem ou mudam durante a noite.
- Área secreta — criaturas e recursos descobertos por exploração.

Cada zona poderá configurar espécies/variantes/níveis, limite simultâneo, raio e distribuição, exclusões, respawn e condições, hora/fase lunar/clima, comportamento territorial e grupos, eventos temporários, criaturas raras e limites contra excesso ou farming abusivo de chefes.

## 6. Probabilidades e surpresa

A área inicial não deve oferecer segurança absoluta. Jogadores podem encontrar criaturas raras, variantes perigosas ou chefes mesmo em áreas iniciais. Raridade e dificuldade são eixos separados: rara não significa automaticamente forte; comum pode ter variante perigosa; elite pode exigir cooperação; chefe oculto pode exigir grupo e estratégia; criatura extraordinária pode ser quase impossível solo.

Distribuição registrada como **exemplo ilustrativo por oportunidade/ciclo de spawn**, não implementação ou balanceamento final:

| Categoria | Percentual ilustrativo |
|---|---:|
| Comuns | 65% |
| Incomuns | 20% |
| Raras | 9% |
| Elite | 4% |
| Chefes/encontros extraordinários | 2% |

A unidade de sorteio não é cada criatura individual. Antes de implementar, especificar unidade, frequência, independência entre ciclos, modificadores, limites e regras anti-repetição; testar e balancear.

Fatores que podem modificar probabilidades: horário, fase da lua, clima, condições ambientais, bioma/localização, histórico de encontros, eventos, presença/atividade de jogadores e condições secretas. Não atribuir valores numéricos finais sem balanceamento.

## 7. Descoberta ambiental

A exploração deve recompensar observação. Pistas possíveis: sons, rastros, vegetação alterada, restos, mudança climática e sinais visuais. Nem todo encontro raro ou chefe será anunciado. Exemplos de intenção: criatura rara durante coleta de ervas; variante mutante de criatura comum; predador noturno; chefe ancestral despertando em área isolada; monstro perigoso próximo à cidade.

## 8. Biblioteca Fantasy Forge

O relatório registra catálogo de 144 modelos com Original, LOD1, LOD2 e fontes Blender. Preservar todos. Não apagar originais, LODs, fontes nem modelos considerados inferiores. Trabalhar com cópias e derivados otimizados, sem destruir a biblioteca fonte.

Modelos identificados incluem ancient_oak, northern_spruce, weeping_willow, royal_fern, thornroot_vine, mooncap_colony, marsh_typha_cluster, marsh_moonwater_iris, building_forest_abbey_chapel, building_wayfarer_tavern, building_rivergate_stone_bridge, building_riverside_watermill, building_riverside_boathouse, building_wayfarer_stables, building_border_watchtower e winch_stone_well.

Metadados registrados:
- ancient_oak: aproximadamente 4,7506 × 5,2272 × 4,8295 m; clips Wind/Gust.
- northern_spruce: aproximadamente 3,4462 × 3,596 × 6,1844 m; 83.412 agulhas; Wind/Gust.
- weeping_willow: aproximadamente 5,0908 × 4,9056 × 5,2788 m; 5.000 folhas; Wind/Gust.
- royal_fern: aproximadamente 1,309 × 1,706 × 0,9982 m; estrutura botânica detalhada e pivôs de vento.
- forest_abbey_chapel: nave, ábside, vitrais, coro acessível, escadaria, campanário, sino, portas, compartimento secreto e animações.
- wayfarer_tavern: dois andares, interiores, escada, piso superior, telhado inspecionável, balcão, lareira e bancos.
- rivergate_stone_bridge: 23 m, dois arcos, duas folhas móveis de ponte levadiça, mecanismos, travas, barreiras, sino e animações.

Metadados não comprovam integração. Testar importação no Godot, escala, pivôs, materiais, colisão, navegação, animações e desempenho em Android. Aplicar LOD, instanciamento, visibilidade e streaming conforme medições.

## 9. Preservação e segurança

- Não apagar ou sobrescrever modelos originais, LODs e fontes Blender.
- Não descartar modelos menos bons; podem servir para aprimoramento.
- Construir a nova arquitetura visual em paralelo e integrar gradualmente.
- Preservar criação de personagem, aparência, raças, equipamentos, movimentação, colisões, combate, criaturas, progressão, multiplayer e persistência.
- Não publicar em produção, fazer deploy, gerar APK ou executar alterações destrutivas sem autorização explícita.
- Validar integração e desempenho antes de substituir a apresentação antiga.

## 10. Pendências que continuam abertas

- Dimensões definitivas das regiões e do continente.
- Posicionamento geográfico e conexões entre biomas.
- Probabilidades finais e unidade exata de sorteio.
- Modificadores numéricos por clima, horário, lua, população e eventos.
- Anti-repetição, limites de chefes e persistência por zona.
- Distâncias de streaming, níveis LOD, orçamento de memória e metas de FPS por dispositivo.
- Seleção final de modelos Fantasy Forge por região e recursos externos necessários.

## 11. Princípio central

Construir um continente vasto, belo, explorável e vivo, dividido em regiões conectadas naturalmente, com biomas variados, ecossistemas persistentes e zonas de spawn capazes de surpreender o jogador com encontros raros ou perigosos em qualquer fase. O streaming deve liberar mais qualidade e detalhe sem quebrar o mundo multiplayer compartilhado nem a expansão futura.

## 12. Como isso se encaixa na reconstrução 3D

Esta especificação complementa `ARQUITETURA_RECONSTRUCAO_3D.md` e `PLANO_RECONSTRUCAO_VISUAL.md`. Ela não declara regiões, assets, spawn ou streaming como implementados. Cada item exige implementação, teste e evidência visual antes de ser marcado concluído.
