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
