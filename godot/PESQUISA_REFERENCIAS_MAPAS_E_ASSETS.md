# Pesquisa de referências visuais, mapas e biblioteca de assets

**Projeto:** Ascensão do Soberano  
**Branch:** `reconstrucao-3d`  
**Escopo inicial:** Aurélia + Floresta Arcana  
**Status:** plano de pesquisa e inventário inicial; nenhum mapa ou asset externo foi integrado por este documento.

## 1. Princípio

Não projetar o continente por improviso. Antes de fechar o layout de Aurélia e Floresta Arcana, comparar referências de mapas, fluxos de navegação, densidade de conteúdo, arquitetura, silhuetas, vegetação e escala.

Referências servem para estudar soluções e gerar critérios. Não copiar mapas, layouts exatos, nomes, modelos, texturas, personagens, monstros ou outros conteúdos protegidos de jogos comerciais. Ascensão terá geografia, composição e identidade visual próprias.

## 2. Referência de estrutura de mundo: Toram Online

Fonte consultada:
- Toram Nexus — Map Database & World Map: https://toramnexus.com/maps/
- Guia da base: https://toramnexus.com/guides/map-database/

A base consultada disponibiliza mapa mundial SVG interativo, separação entre mundos, busca por mapa/região/monstro/ID e fichas com ligações de portais, criaturas, NPCs e drops. Isso permite estudar relações entre áreas e como cada mapa é povoado, não apenas olhar imagens isoladas.

### O que observar e documentar
- Como cidades se conectam a campos, florestas, cavernas e áreas de chefe.
- Como entradas, saídas e portais dão orientação espacial.
- Como mapas de uma mesma região mudam de subárea para subárea.
- Como densidade de monstros, NPCs, baús e recompensas varia por espaço.
- Como caminhos principais e desvios conduzem exploração.
- Como áreas seguras e áreas de risco são comunicadas visualmente.
- Como a progressão geográfica cria sensação de descoberta.

### Limite de uso
Toram é referência de estudo de estrutura e ritmo. Não importar mapa extraído, cenário, geometria, textura ou recurso do jogo. A planta de Aurélia e o traçado da Floresta Arcana serão originais.

## 3. Outras fontes públicas de referência e assets

Estas fontes são pontos de partida para inspeção, não aprovação automática de qualquer modelo:

- AssetHoard — ambientes CC0 catalogados: https://assethoard.com/free-game-assets/environments
- Quaternius — https://quaternius.com/
- Kenney — https://kenney.nl/assets
- Poly Haven — https://polyhaven.com/
- ambientCG — https://ambientcg.com/
- KayKit — https://kaylousberg.itch.io/

O catálogo consultado apresenta, entre outros, kits de vilas medievais, peças modulares de edifícios, ruas, cavernas, ruínas, natureza estilizada, árvores, vegetação e cogumelos. A seleção deve considerar a compatibilidade estética e técnica com os assets já disponíveis. CC0 indicado pelo catálogo deve ser confirmado na página original de cada pacote antes da inclusão no produto.

## 4. Inventário localizado no Dropbox

Pesquisa por `FantasyForge` encontrou quatro arquivos ZIP na pasta `/Fantasy Forge`. Metadados consultados em 10/12/2026:

| Arquivo | Tamanho informado pelo Dropbox | Papel |
|---|---:|---|
| FantasyForge_Original_GLB.zip | 866.00 MB | modelos GLB originais |
| FantasyForge_LOD1_GLB.zip | 734.91 MB | modelos LOD1 |
| FantasyForge_LOD2_GLB.zip | 700.04 MB | modelos LOD2 |
| FantasyForge_Blender_Sources.zip | 868.17 MB | fontes Blender |

Total aproximado: 3.17 GB (valores de exibição do Dropbox). Estes arquivos foram localizados e seus metadados confirmados; este documento não afirma que todos os modelos foram extraídos, revisados ou importados no Godot.

### Exemplos de itens já descritos no relatório do projeto
- Natureza: ancient_oak, northern_spruce, weeping_willow, royal_fern, thornroot_vine, mooncap_colony e marsh_iris.
- Construções e pontos de interesse: forest abbey chapel, wayfarer tavern, rivergate stone bridge, riverside watermill, boathouse, stables, watchtower e well.

O relatório do projeto lista metadados dimensionais e ressalta que isso não comprova importação, colisão, navegação, materiais, animações ou desempenho no Android. Cada asset precisa de inspeção real.

### Política de preservação
- Não apagar, substituir ou editar os ZIPs originais.
- Não sobrescrever os arquivos Blender-fonte.
- Importar cópias/derivados otimizados em pastas separadas do projeto.
- Manter vínculo de cada modelo com arquivo de origem, licença, LOD e transformações aplicadas.
- Não subir os ZIPs inteiros para o GitHub; selecionar apenas os recursos efetivamente usados e compatíveis com limites do repositório.

## 5. Plano de pesquisa visual antes do layout

### Aurélia
Montar painel de referências para:
- silhueta urbana vista de longe;
- praça central e hierarquia dos caminhos;
- muralhas, portões e acessos;
- mercado, ferreiro, biblioteca e tavernas;
- telhados, fachadas, materiais e iluminação;
- interiores funcionais e conexões com ruas;
- NPCs, circulação e pontos de encontro.

### Floresta Arcana
Montar painel de referências para:
- silhueta da floresta e leitura de profundidade;
- variação de densidade, clareiras e trilhas;
- árvores de portes e espécies diferentes;
- raízes, rochas, água, cogumelos e vegetação baixa;
- ruínas e estruturas antigas integradas ao terreno;
- áreas comuns, habitats raros e territórios de ameaça;
- pistas ambientais para encontros especiais.

### Composição e identidade
Definir uma direção artística consistente entre cidade, floresta, personagens, criaturas e interface. Não misturar assets de estilos incompatíveis só porque são gratuitos. Se necessário, adaptar materiais, paleta, iluminação e pós-processamento sem destruir a identidade dos modelos.

## 6. Ficha obrigatória para cada asset selecionado

Registrar:
- nome e criador;
- URL original e licença;
- arquivo de origem e formato;
- escala, pivô e orientação;
- polígonos/complexidade e materiais/texturas;
- rig e animações, se aplicável;
- colisão e navegação necessárias;
- LODs disponíveis e distância de troca;
- uso pretendido (Aurélia, floresta, criatura, interior, prop);
- resultado da importação no Godot;
- desempenho medido em dispositivo Android real.

## 7. Pipeline de mapas e níveis

1. Reunir referências e capturas autorizadas de fontes públicas, anotando a finalidade de cada referência.
2. Produzir mapas de análise: conexões, fluxo, densidade, landmarks e zonas de risco.
3. Criar planta original de Aurélia e mapa topográfico/biomas da Floresta Arcana.
4. Validar escala caminhando pelo espaço com personagem de tamanho real.
5. Bloquear os volumes principais com peças finais ou representações de escala, não com geometria que será confundida com arte aprovada.
6. Compor terreno, arquitetura e vegetação com os assets aprovados.
7. Testar visibilidade, streaming, colisões, navegação, iluminação e performance.
8. Ajustar com evidências de gameplay antes de expandir.

## 8. Decisões ainda abertas

- Planta e dimensões exatas de Aurélia.
- Traçado exato das trilhas e subáreas da Floresta Arcana.
- Quais modelos Fantasy Forge entram em cada local.
- Quais assets externos complementares realmente são necessários.
- Alvos de FPS, memória e qualidade gráfica para os dispositivos Android de teste.
- Configuração final de LOD, streaming e densidade de vegetação.

## 9. Critério de conclusão desta pesquisa

A pesquisa não termina quando reunirmos imagens bonitas. Ela termina quando houver:
- painel visual organizado por função;
- mapa de conexões e fluxo de referências;
- inventário de modelos com licença e origem;
- seleção aprovada de assets para Aurélia e Floresta;
- planta original e coerente das duas áreas;
- teste de importação e desempenho dos assets principais no Godot/Android.

Só então a construção do cenário entra em produção com decisões fundamentadas.


---

# Atualização da auditoria — 10/12/2026

## 10. Referências externas verificadas

### 10.1 Toram Nexus — mapa e relações entre áreas

- Mapa: https://toramnexus.com/maps/
- Guia: https://toramnexus.com/guides/map-database/

A base consultada descreve mapa SVG interativo, dois conjuntos de mundos, busca por mapa/região/monstro/ID e fichas de áreas com portais conectados, monstros, NPCs e drops. A página informa 218 pontos de mapa, 576 referências de áreas e 211 segmentos visuais de estradas.

**Uso no projeto:** estudar topologia, ligações entre áreas, hierarquia de caminhos, posição de hubs, variedade de pontos de interesse e distribuição de encontros. Esses dados são de uma base de fãs não oficial, não um mapa-fonte oficial nem licença de reutilização de conteúdo. Não extrair ou incorporar mapa, imagem, geometria, textura ou recurso de Toram.

### 10.2 Pacotes de construção e cidade

| Referência | Conteúdo observado | Licença declarada na fonte |
|---|---|---|
| Quaternius Medieval Village Pack — https://quaternius.com/packs/medievalvillage.html | 44 modelos de edifícios e props medievais | CC0 |
| Quaternius Medieval Village MegaKit — https://quaternius.itch.io/medieval-village-megakit | kit modular de vila; versão com projeto Godot indicada na página | CC0 |
| Kenney Fantasy Town Kit — https://kenney.nl/assets/fantasy-town-kit | 160 itens 3D de cidade fantástica | CC0 |
| Kenney Castle Kit — https://kenney.nl/assets/castle-kit | 75 itens 3D de castelo | CC0 |
| Kenney Modular Buildings — https://kenney.nl/assets/modular-buildings | 100 peças/variações de edifícios modulares | CC0 |
| Quaternius Ultimate Fantasy RTS — https://quaternius.com/packs/ultimatefantasyrts.html | 128 modelos de edifícios em estágios e natureza | CC0 |

**Avaliação:** Quaternius e Kenney são candidatos para complementar estruturas, mas não devem ser misturados indiscriminadamente. Primeiro comparar proporções, linguagem de formas, escala de portas/janelas, materiais e acabamento com Fantasy Forge. A escolha pode ser uma biblioteca principal e poucas peças secundárias adaptadas, em vez de uma colagem de estilos.

### 10.3 Pacotes de monstros e personagens

| Referência | Conteúdo declarado | Licença declarada |
|---|---|---|
| Quaternius Ultimate Monsters — https://quaternius.com/packs/ultimatemonsters.html | 50 monstros animados | CC0 |
| Quaternius Cute Animated Monsters — https://quaternius.com/packs/cutemonsters.html | 21 monstros animados e texturizados | CC0 |
| Quaternius Animated Monster Pack — https://quaternius.com/packs/animatedmonster.html | 4 monstros animados | CC0 |
| Quaternius RPG Character Pack — https://quaternius.com/packs/rpgcharacters.html | 6 personagens de fantasia rigados, animados e texturizados | CC0 |
| Quaternius Ultimate Animated Animal Pack — https://quaternius.com/ | animais animados; verificar conteúdo e licença do pacote específico antes de selecionar | confirmar por pacote |

**Avaliação:** Ultimate Monsters é candidato para variedade de inimigos e Cute Animated Monsters pode oferecer criaturas secundárias ou mascotes. Nenhum deles está confirmado como baixado ou integrado neste projeto. A página de cada pacote e o arquivo de licença incluído no download precisam ser arquivados antes do uso.

A licença geral QAL atual de Quaternius permite incorporar assets em produtos comerciais, mas proíbe redistribuir os arquivos de asset isoladamente. A licença específica indicada na página de cada pacote e no arquivo incluído no download prevalece para o pacote selecionado; não assumir que todos os kits são CC0.

### 10.4 Materiais e iluminação

- Poly Haven — https://polyhaven.com/license — a fonte declara CC0 para modelos, texturas e HDRIs, inclusive uso comercial.
- ambientCG — https://ambientcg.com/ — a página consultada declara CC0 para materiais, HDRIs e modelos.

Uso: materiais de pedra, madeira, terra, telhados, rochas e iluminação de referência. Para Android, priorizar resoluções dimensionadas e evitar HDRI/texturas de alta resolução sem necessidade comprovada.

### 10.5 Regra de licença

A pesquisa de uma página de catálogo não substitui a licença do arquivo efetivamente baixado. Registrar URL, data de verificação, autor, nome exato do pacote, versão e licença contida no download. Não incluir no jogo conteúdo extraído de jogos comerciais ou de fontes sem permissão clara.

## 11. Auditoria concreta do branch atual

Árvore consultada no commit `7f0229909ef13a3afa16c81ac04470c555c2282b`:
- 764 caminhos no repositório (árvore recursiva completa, sem truncamento).
- Existe biblioteca de natureza Quaternius em `godot/assets/nature/quaternius/`.
- A subpasta `megakit` contém modelos glTF/GLB, binários e texturas para árvores, arbustos, trevos, seixos, samambaias, grama, flores, cogumelos e rochas.
- Existe documentação de créditos que identifica o pacote Stylized Nature MegaKit e a licença CC0.
- Existem artes vetoriais e texturas em `godot/assets/biomas/` com nomes de árvores, casas, castelo, muralha, portão, ruínas, recursos, terreno e vegetação.
- Há um atlas de detalhes de terreno e textura webp para floresta.
- Há arquivos de modelos 3D localizados na árvore do repositório para natureza; a busca por extensões GLB/GLTF/FBX/Blend não encontrou uma biblioteca de criaturas 3D equivalente já integrada.
- A biblioteca Fantasy Forge foi inspecionada anteriormente pelo usuário via Termux e extraída no servidor em `/opt/ascensao/_imports/fantasy_forge/extracted`. Ela não está versionada dentro da árvore Git; os arquivos-fonte permanecem fora do repositório. O inventário técnico da inspeção está registrado na seção 14.
- O controlador de câmera 3D atual é básico: órbita por arraste e zoom de roda do mouse. Não implementa ainda enquadramento por bounding box de criatura/grupo, colisão de câmera, nem arbitragem robusta de gestos Android.
- A cena 3D atual instancia um plano de terreno verde, luz, ambiente e cápsula de colisão do jogador. Não representa a cidade, a floresta final, avatar animado ou criaturas.

### Consequência

A base de vegetação é real e reaproveitável, mas os arquivos vetoriais de bioma não equivalem a cenário 3D final. Os pacotes Fantasy Forge ainda não foram inspecionados por dentro. O combate 3D e seus modelos de criaturas ainda precisam de produção/integração. Não declarar a biblioteca de arte completa.

## 12. Seleção inicial recomendada (sujeita a teste de integração)

### Aurélia
1. Usar Fantasy Forge como primeira biblioteca a auditar para construções de destaque: taverna, abadia/capela, ponte, moinho, estábulo, torre de vigia, poço e casas.
2. Avaliar Quaternius Medieval Village como conjunto de módulos e props secundários se escala, proporção e estilo combinarem.
3. Avaliar Kenney Fantasy Town/Castle como alternativa modular, não misturar antes de teste visual lado a lado.
4. Criar arquitetura autoral de composição: praça, eixo principal, mercado, ferreiro, biblioteca, muralha, portão e castelo. Nenhum kit sozinho define o mapa.

### Floresta Arcana
1. Reaproveitar árvores e sub-bosque Quaternius já versionados para variação de silhueta.
2. Auditar Fantasy Forge para árvores ancestrais, samambaias, fungos, flores e vegetação mais singular.
3. Complementar com rochas, raízes, água e ruínas somente quando mantiverem a mesma linguagem visual.
4. Compor clareiras e corredores de visão intencionais; evitar distribuição aleatória uniforme.

### Criaturas
1. Usar o inventário já realizado dos ZIPs Fantasy Forge para selecionar as criaturas e modelos que cobrem a fauna/monstros necessários.
2. Se a biblioteca não cobrir as espécies necessárias, avaliar Quaternius Ultimate Monsters e Cute Animated Monsters por silhueta, rig, clips de animação, materiais, escala e licença.
3. Criar criaturas autorais ou modificar legalmente modelos permitidos para preencher lacunas e garantir identidade.
4. Não aceitar um monstro apenas por ter animação: verificar proporção, loop de idle, locomoção, ataque, dano, morte, pivô, rig, colisão e leitura na câmera adaptativa.

## 13. Próximas tarefas técnicas

1. Criar um inventário automatizado do conteúdo interno dos ZIPs Fantasy Forge sem alterar os arquivos originais.
2. Gerar folhas de contato/miniaturas dos modelos de construção, natureza e criaturas para inspeção visual.
3. Classificar cada asset como aprovado, candidato, rejeitado por estilo, ou pendente de teste técnico.
4. Construir uma cena de avaliação no Godot com os mesmos parâmetros de câmera, iluminação e escala para comparar assets de fontes diferentes.
5. Importar apenas uma pequena seleção de teste; verificar materiais, colisão, rig, animações, LOD, memória e FPS no Android.
6. Desenhar mapa topológico original de Aurélia e Floresta Arcana com rotas, zonas, landmarks e entradas/saídas antes do mapa de produção.

Nenhum pacote externo adicional foi baixado ou integrado por esta atualização. As fontes acima foram pesquisadas e avaliadas em páginas públicas; download e incorporação permanecem tarefas posteriores de seleção e licença.


## 14. Resultado da inspeção Fantasy Forge via Termux — 10/12/2026

Esta seção registra resultados que o usuário já obteve por inspeção no Termux. **Não repetir a transferência, extração ou inventário básico dos quatro ZIPs.** A ferramenta Python de auditoria do repositório é complementar e não substitui os resultados existentes.

### 14.1 Integridade, estrutura e quantidade

- Os quatro arquivos ZIP foram encontrados íntegros.
- Biblioteca: **144 modelos**.
- `FantasyForge_Original_GLB.zip`: estrutura de assets com **144 GLB**, **145 JSON**, **144 PNG**, **29 TXT**, **2 MD** e **1 JPG** (465 arquivos no total; aproximadamente 1,09 GB após extração).
- `FantasyForge_LOD1_GLB.zip`: **144 GLB**, mais README, LICENSE e índice (147 arquivos; aproximadamente 0,87 GB após extração).
- `FantasyForge_LOD2_GLB.zip`: **144 GLB**, mais README, LICENSE e índice (147 arquivos; aproximadamente 0,77 GB após extração).
- `FantasyForge_Blender_Sources.zip`: **144 BLEND**, mais dois TXT e um JSON (147 arquivos; aproximadamente 0,85 GB após extração).
- Estrutura observada no pacote original: `FantasyForge/assets/<nome>/<nome>.glb`, `asset.json` e preview PNG. LODs organizados em `FantasyForge/lods/LOD1/<nome>.glb` e `FantasyForge/lods/LOD2/<nome>.glb`.
- A extração segura foi concluída no servidor em `/opt/ascensao/_imports/fantasy_forge/extracted`, com **897 arquivos novos** registrados na operação. Os ZIPs originais foram preservados.

### 14.2 Licença e animações

- README e licença consultados: **CC0 1.0**; uso, modificação e redistribuição comercial permitidos sem atribuição, respeitando a licença do pacote.
- A documentação nomeia **479 animações**.
- O README classifica os modelos como experimentais e alerta para qualidade variável. CC0 não significa que todos os modelos estejam prontos para produção.

### 14.3 Exemplos de modelos identificados

Os caminhos/nome de asset observados incluem:
- Geologia/props mágicos: `aether_geode`, `alchemy_cantilever_field_case`.
- Vegetação: `ancient_oak`.
- Fauna aquática: `aquatic_01_spectral_jellyfish`, `aquatic_02_abyssal_leech`.
- Arquitetura/props: `arched_oak_door`.
- Criaturas: `armored_cave_crab`, `armored_centipede`, `ashen_direwolf`.
- Outros nomes já descritos no relatório: `northern_spruce`, `weeping_willow`, `royal_fern`, `thornroot_vine`, `mooncap_colony`, `marsh_typha_cluster`, `marsh_moonwater_iris`, `forest_abbey_chapel`, `wayfarer_tavern`, `rivergate_stone_bridge`, `riverside_watermill`, `riverside_boathouse`, `wayfarer_stables`, `border_watchtower` e `winch_stone_well`.

### 14.4 Metadados de animação já observados

- `mooncap_colony`: aproximadamente 4,19 MB, 42 nós, 36 malhas, 5 materiais; clips `Wind`, `Gust` e `Spore_drift`.
- `aether_geode`: clips `Resonance` e `Awaken`.
- Árvores e plantas têm animações de vento documentadas, incluindo `Wind` e `Gust`.

Esses exemplos são dados de inspeção, não aprovação de integração. A presença de clips não comprova rig de personagem, qualidade de loop, colisão ou desempenho.

### 14.5 Próxima etapa correta — seleção e validação, não re-inspeção

1. Gerar folhas de contato/miniaturas dos 144 modelos a partir da pasta já extraída, separadas em construções, criaturas, vegetação e props.
2. Escolher um conjunto pequeno para Aurélia e Floresta Arcana, mantendo todos os modelos originais disponíveis.
3. Importar cópias de teste no Godot, usando Original/LOD1/LOD2 de forma comparável.
4. Validar escala, orientação, pivôs, materiais, transparência, rig, clips, colisões, navegação e custo de renderização.
5. Montar uma cena de avaliação com câmera e iluminação consistentes para comparar os assets lado a lado.
6. Somente após a avaliação, definir quais modelos entram no cenário jogável e quais precisam de otimização.

**Estado real:** inspeção dos arquivos e extração concluídas pelo usuário; seleção artística final, validação no Godot e medição em Android continuam pendentes.
