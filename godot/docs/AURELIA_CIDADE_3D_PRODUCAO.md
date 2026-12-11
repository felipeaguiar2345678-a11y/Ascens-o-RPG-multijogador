# Aurélia — direção de produção da primeira cidade 3D

**Branch:** `reconstrucao-3d`  
**Motor-alvo:** Godot 4.7.2  
**Prioridade:** primeira área de produção do MMORPG  
**Estado:** direção de produção e auditoria de dependências; cidade ainda não construída.

## 1. Objetivo de qualidade

Aurélia será a primeira cidade definitiva do jogo. Deve oferecer a sensação de escala, densidade, orientação e descoberta de uma cidade de MMORPG como Toram Online, sem copiar mapas, edifícios, nomes, interfaces ou identidade visual de outro jogo.

Não entregar uma maquete, uma cidade de primitivas, uma coleção de fachadas 2D, uma galeria de modelos ou uma cena isolada como se fosse a cidade pronta. A composição final deve ser construída com arquitetura 3D real, materiais, interiores, iluminação, colisão, navegação, áudio e conteúdo ligado aos sistemas do jogo.

## 2. Direção arquitetônica proposta

Aurélia deve parecer uma capital habitada, antiga e próspera, construída em níveis suaves ao redor de uma praça central e de um núcleo cívico elevado.

Identidade visual proposta:
- pedra clara envelhecida nas construções públicas e muralhas;
- madeira escura nas estruturas residenciais e comerciais;
- telhados com silhuetas variadas, evitando repetição de uma única casa;
- detalhes metálicos, ferragens, lanternas e ornamentos com acabamento de fantasia;
- bandeiras, brasões e sinalização próprios de Aurélia;
- vegetação urbana pontual, fontes, poços, bancos e pequenos jardins;
- iluminação quente nos estabelecimentos e iluminação pública integrada ao ciclo dia/noite.

A paleta e os materiais serão calibrados com os ativos 3D efetivamente selecionados. Esta direção não autoriza substituir arquitetura de qualidade por materiais coloridos aplicados em blocos genéricos.

## 3. Organização urbana

A planta deve ser legível sem transformar a cidade em corredores artificiais. As ruas e praças urbanas são parte da arquitetura; a proibição de estradas refere-se à ligação rural e à exploração fora da cidade.

### 3.1 Portão e chegada
- entrada monumental com guaritas, muralhas, ferragens e espaço de circulação;
- área de recepção dos viajantes, guardas e avisos;
- vista de descoberta que revele gradualmente a praça e a silhueta do núcleo central;
- espaço para jogadores se encontrarem sem bloquear a passagem.

### 3.2 Praça central
- principal marco de orientação e ponto social;
- espaço aberto suficiente para grupos de jogadores, eventos e circulação;
- fonte ou monumento central com identidade própria;
- conexões visuais para mercado, serviços e núcleo cívico;
- NPCs com rotinas e posições coerentes, sem multidão estática decorativa.

### 3.3 Mercado e comércio
- conjunto de bancas e lojas com fachadas individualizadas;
- mercador existente ligado ao sistema de moeda e inventário;
- áreas para compradores, mercadorias, toldos, caixas, barris e sinalização;
- não transformar o mercado inteiro em uma única interface ou balcão genérico.

### 3.4 Distrito de ofícios
- ferreiro com forja, bigorna, ferramentas, brasa, fumaça e áudio de trabalho;
- oficina com espaço para inspeção, reparo e fabricação;
- acesso funcional às receitas existentes, incluindo a fabricação da Tripla Katana com consumo das três espadas componentes;
- outros ofícios poderão ocupar edifícios próprios conforme os sistemas existentes.

### 3.5 Biblioteca e núcleo de conhecimento
- edifício reconhecível, com salão, estantes, mesas, arquivos e área de consulta;
- função ligada ao aprendizado e treino de habilidades/classes e ao conhecimento do mundo;
- não converter a biblioteca em loja comum.

### 3.6 Taberna Escanor/Rhitta
A composição registrada em `docs/TABERNA_AURELIA_ESCANOR_RHITTA.md` é requisito de direção artística:
- Escanor atrás do balcão;
- Rhitta exposta acima dele;
- grande porta circular metálica ao fundo;
- interior rochoso, balcão largo, prateleiras, garrafas, barris e luz quente;
- interior visitável e ligado a conversas/rumores.
A implementação precisa respeitar as pendências de licenciamento de personagens e propriedade intelectual descritas no documento de referência. Não substituir silenciosamente os elementos exigidos por personagens genéricos.

### 3.7 Residências e vida urbana
- casas de diferentes larguras, alturas, materiais e funções;
- pátios, varandas, escadas, passagens e pequenos jardins;
- portas e janelas com profundidade real;
- NPCs residentes, comerciantes e trabalhadores com rotinas;
- evitar edifícios repetidos em espelho ou cópias visíveis.

### 3.8 Núcleo cívico e silhueta distante
- castelo ou sede de governo como marco visual dominante;
- torres, muralhas internas e níveis elevados;
- áreas de acesso restrito podem ser reservadas, mas não devem parecer fachadas falsas;
- a silhueta precisa ser reconhecível a partir da praça e de pontos de chegada.

## 4. Interiores e serviços

Os interiores devem fazer parte da arquitetura e do ciclo de jogo. Portas devem ter estado e interação coerentes; a passagem para interior não pode apagar personagem, sessão, grupo ou progresso.

Prioridade de produção:
1. ferreiro/oficina;
2. mercado/loja;
3. biblioteca;
4. taberna;
5. estalagem;
6. curandeiro;
7. edifício de missões/aventureiros;
8. residência ou salão cívico de referência.

Cada interior precisa de planta, escala, mobiliário, colisões, iluminação, áudio e interação real. A estalagem concede o benefício previsto sem avançar o relógio global do servidor.

## 5. Escala, coordenadas e compatibilidade

O projeto mantém referências legadas importantes, mas elas ainda precisam ser calibradas para a nova escala 3D:
- centro do mundo legado: `(1200, 1200)`;
- referência da capital de Aurélia: `(1260, 1010)`;
- referência do mercador: `(1314, 1022)`;
- referência do guarda/portão sul: `(1450, 1060)`.

Esses valores são âncoras de compatibilidade, não coordenadas 3D prontas. Não deslocar NPCs, spawn, colisões, perfis ou limites apenas para acomodar um modelo. A migração deve definir origem, escala, orientação, altura do terreno e transformação reversível antes de ligar a cidade à simulação autoritativa.

## 6. Auditoria de ativos — situação encontrada na branch

Na árvore de arquivos de `reconstrucao-3d`:
- há modelos 3D de personagens, cabelos/animações e natureza Quaternius;
- há SVGs conceituais de casa, castelo, muralha, portão, torre e mercado em `godot/assets/biomas`;
- não foram encontrados modelos arquitetônicos 3D de edifícios em `godot/assets`;
- `scenes/3d/mundo_3d.tscn` instancia uma clareira procedural de 80 × 80 m, não Aurélia;
- `scenes/mapa_regional_aurelia_25d.tscn` é um estudo panorâmico isolado, não uma cidade jogável;
- os pacotes Fantasy Forge auditados anteriormente não aparecem versionados nesta branch.

Portanto, os SVGs não podem ser tratados como edifícios finais, e os modelos de natureza não resolvem a lacuna arquitetônica.

## 7. Biblioteca arquitetônica gratuita a avaliar

### Quaternius — Medieval Village MegaKit
Página oficial: https://quaternius.com/packs/medievalvillagemegakit.html

A página oficial descreve mais de 300 peças modulares, incluindo paredes internas/externas, pisos, escadas, telhados, portas e janelas; informa formatos FBX, OBJ, Blend e glTF e licença CC0. A página também esclarece que somente uma parte do kit é gratuita e que as implementações completas de engine/source fazem parte de versões específicas.

Regras de aquisição:
- usar somente a parcela explicitamente gratuita;
- não comprar versão, fonte ou serviço;
- preservar pacote original, licença e estrutura recebida;
- auditar a lista exata de arquivos disponibilizados gratuitamente antes de planejar edifícios;
- não presumir que os 304 modelos inteiros estão incluídos no download gratuito;
- importar apenas depois de verificar escala, pivôs, materiais, colisões, topologia e compatibilidade com Godot 4.7.2.

### Quaternius — Medieval Village Pack
Página oficial: https://quaternius.com/packs/medievalvillage.html

A página descreve 44 modelos de edifícios e objetos em FBX, OBJ e Blend, com licença CC0 e uso pessoal/comercial permitido. É um candidato complementar para edifícios completos e adereços; precisa ser baixado e auditado antes de entrar no projeto.

A biblioteca externa será uma base de produção e não a identidade final pronta. A composição de Aurélia exige seleção, ajustes, variação, integração de materiais, peças complementares e, quando necessário, modelagem própria.

## 8. Pipeline de integração obrigatório

Para cada ativo:
1. registrar URL de origem, autor, licença e data de obtenção;
2. preservar arquivo original e arquivos de projeto/fonte fornecidos;
3. registrar dimensões, escala, orientação e pivô;
4. verificar UVs, materiais, texturas, transparência e normais;
5. inspecionar malha, contagem de polígonos e custo de draw calls;
6. criar colisão simplificada adequada sem deformar a malha visual;
7. preparar LODs e versões móveis sem apagar a fonte;
8. validar importação no Godot 4.7.2;
9. verificar interior/exterior, oclusão, iluminação e sombras;
10. integrar ao setor urbano e testar streaming e navegação.

Não versionar somente uma captura ou um arquivo de cena que dependa de ativos ausentes da branch. O projeto precisa ser reproduzível a partir do repositório.

## 9. Estrutura técnica alvo

A cidade deverá ser organizada em setores persistentes e identificáveis, com limites claros entre:
- geometria e apresentação arquitetônica;
- colisões e navegação;
- pontos de interação e portas;
- NPCs e rotinas;
- serviços/economia/ofícios;
- rede e persistência;
- iluminação, áudio e ambiente.

Os setores podem ser carregados de forma progressiva, mas a transição não deve duplicar NPCs, jogadores, inventários ou recompensas. A cena urbana não deve virar uma segunda simulação independente.

A cena de Aurélia não será definida como cena principal antes da integração com autenticação, criação/recuperação de personagem, sessão multiplayer e retorno seguro ao mundo.

## 10. Portão de conclusão de Aurélia

Aurélia só será considerada pronta quando:
- a cidade inteira prevista nesta primeira entrega tiver composição 3D coerente e identidade própria;
- praça, portões, ruas, muralhas, edifícios e interiores essenciais forem navegáveis;
- nenhum edifício importante for apenas um SVG, billboard ou fachada sem volume;
- escala de personagem, portas, escadas, mobiliário e edifícios for consistente;
- os serviços essenciais funcionarem com inventário, moeda e persistência reais;
- NPCs tiverem presença e comportamento integrado, não apenas posições decorativas;
- iluminação diurna/noturna, sombras e áudio estiverem integrados;
- colisões, navegação, portas e setores funcionarem no mundo compartilhado;
- desempenho e memória forem avaliados para Android;
- houver revisão visual dentro do jogo em execução.

Verificações técnicas internas durante a construção são permitidas. A bateria final de gameplay com dois jogadores permanece para depois da construção da Floresta Arcana e da integração do mundo completo.

## 11. Restrições

- Trabalhar na branch `reconstrucao-3d`.
- Não iniciar a Floresta Arcana antes do portão de Aurélia.
- Não criar cidade com primitivas/maquetes como conteúdo final.
- Não usar artes SVG como substituto de edifícios 3D.
- Não comprar ativos.
- Não excluir fontes, LODs, arquivos Blender, previews ou versões inferiores preservadas.
- Não trocar a cena principal nem alterar produção/servidor publicado.
- Não gerar nem publicar APK.
- Não afirmar que Aurélia está construída antes de cumprir os critérios de conclusão.
