# Arquitetura da reconstrução 3D — Ascensão do Soberano

**Estado:** arquitetura em consolidação; implementação ainda inicial.  
**Branch de trabalho:** `reconstrucao-3d`.  
**Motor-alvo:** Godot 4.7.2.  
**Regra de segurança:** nenhuma alteração neste plano autoriza deploy, alteração do servidor de produção, migração de dados ou publicação de APK.

## 1. Decisão central

O produto final é um MMORPG 3D de mundo aberto, persistente e compartilhado. A apresentação 2D/2.5D existente não é a arquitetura visual de destino. Código antigo será tratado como fonte de regras, contratos, dados e sistemas que mereçam reaproveitamento; cenas, HUD, câmera, personagens, criaturas, geografia e apresentação serão reconstruídos em 3D.

Esta decisão prevalece sobre documentos antigos que descrevam exploração solo separada, aventura espacial sem mapa ou 2.5D como destino final. Tais arquivos continuam como histórico e referência de mecanismos, não como especificação visual vigente.

## 2. Princípios que não podem ser quebrados

1. **Mundo realmente contínuo:** caminhar, explorar, encontrar criaturas, interagir e combater no mesmo espaço 3D. Não trocar para uma arena ou tela isolada ao iniciar combate.
2. **Mundo compartilhado:** jogadores, NPCs, criaturas, clima, ciclo celeste, eventos e chefe mundial observam o mesmo estado autoritativo.
3. **Servidor autoritativo:** cliente solicita ações e apresenta resultados; servidor valida movimento, combate, inventário, recompensas, economia, eventos e persistência.
4. **Compatibilidade incremental:** preservar temporariamente contratos de rede comprovadamente úteis, incluindo coordenadas `Vector2`, enquanto o cliente 3D converte posições por um adaptador explícito. Não alterar protocolo ou banco sem auditoria e plano de migração.
5. **Arte integrada:** nenhum bloco, cápsula, plano colorido, ícone genérico ou imagem promocional pode ser confundido com personagem, cenário ou conteúdo final.
6. **Android como plataforma real:** qualidade escalável, controles por toque, safe areas, carregamento por região, orçamento de memória e testes em aparelhos reais.
7. **Sem regressão de produção:** trabalhar nesta branch; não trocar a cena principal de produção, não alterar `main`, não publicar servidor e não distribuir APK até aceite explícito.

## 3. Camadas de arquitetura

### Cliente 3D
- Apresentação: mundo, terreno, materiais, iluminação, céu, água, vegetação, construções, partículas e áudio.
- Entidades: jogador local, jogadores remotos, NPCs, criaturas, invocações, recursos e chefes.
- Controles: movimento por toque/joystick virtual, câmera de terceira pessoa, interação contextual e acessibilidade.
- Interface: HUD compacto, inventário, atributos, diálogos, mapa/minimapa, grupos, combate e feedback.
- Adaptadores: conversão de coordenadas e tradução entre eventos de rede e estados visuais.

### Domínio e sincronização
- Regras de gameplay não devem morar em scripts de apresentação.
- Cada entidade visual recebe estado validado e mantém interpolação local sem se tornar autoridade.
- Ações preditivas são apenas cosméticas; dano, drops, moedas e resultados dependem da confirmação do servidor.
- Reconexão deve reconstruir a apresentação a partir de snapshots autoritativos.

### Servidor e persistência
- Manter a autoridade existente enquanto seus contratos forem compatíveis e seguros.
- Reutilizar sistemas de perfil, sessões, ecologia, criaturas, combate, missões, equipamentos, recursos, economia, eventos, Ally e chefe mundial após auditoria individual.
- D1/Worker e mecanismos de lease permanecem fora do escopo de mudanças desta branch, salvo autorização separada.

## 4. Coordenadas e escala

O contrato legado usa um plano de coordenadas de mundo de aproximadamente 2400 × 2400 unidades. A primeira adaptação usa 30 unidades legadas por metro 3D:

- X legado → X 3D.
- Y legado → Z 3D.
- altura física → Y 3D.
- velocidade legada → velocidade em metros por segundo pela mesma escala.

O adaptador é a única fronteira permitida para conversão. Não espalhar divisões por 30 em scripts de entidades. Antes de ampliar o mapa, validar limites, centro, spawn, colisões, navegação e posições persistidas. O valor `CENTRO_MUNDO` ainda não está integrado ao cálculo atual e precisa ser resolvido em uma etapa de calibração, sem deslocar silenciosamente personagens existentes.

## 5. Mundo, streaming e conteúdo

- Construir regiões modulares com limites, biomas, pontos de interesse, navegação e colisões coerentes.
- Separar terreno, materiais, decoração, colisões, áudio ambiente e objetos interativos.
- Carregar e descarregar setores por proximidade; não manter o mundo inteiro e todos os objetos ativos.
- Usar sementes determinísticas para conteúdo ecológico que precise coincidir entre clientes.
- Criaturas e NPCs têm estados de atividade, habitat, percepção, deslocamento e animação independentes da câmera.
- Aurelia, Clareira Inicial e Floresta Arcana devem ser reconhecíveis pela composição e não por placas ou texto excessivo.

## 6. Personagens, criaturas e recursos 3D

- Definir escala humana, pivôs, rigs, esqueleto, retargeting e convenção de animações.
- Importar modelos licenciados e compatíveis com o pipeline; preservar originais e produzir LODs otimizados, colisões simples e materiais móveis.
- Avatar precisa mostrar corpo, equipamento e animações coerentes; cápsula de colisão nunca é representação visual.
- Criaturas precisam de idle, locomoção, ataque, reação, dano, morte e variações ambientais.
- Usar AnimationTree/AnimationPlayer, Skeleton3D, MultiMesh, occlusion/visibility e instancing quando medidos e adequados.
- Validar escala, materiais, transparência, sombras, rig, animações e custo de GPU em Android.

## 7. Combate no próprio mundo

O combate é por turnos, mas a cena do mundo não é substituída nem congelada. O encontro cria uma camada de estado e interface sobre o espaço atual. Participantes executam ações sincronizadas; aliados podem entrar segundo regras do servidor. Jogadores externos podem continuar circulando e assistir. NPCs e criaturas não participantes continuam suas rotinas. Efeitos e animações comunicam ações confirmadas sem bloquear o mundo.

A interface deve distinguir claramente turno, alvo, ação, tempo de resposta, aliado, dano, defesa e resultado. A lógica de combate permanece separada da câmera, dos efeitos e dos painéis.

## 8. Renderização e desempenho

A decisão entre Compatibility e Mobile não será tomada por preferência ou por ligar todos os efeitos. Criar uma cena de benchmark representativa e comparar renderers em dispositivos Android reais. Medir frame time, memória, draw calls, luzes, sombras, transparência, partículas, temperatura e consumo.

Usar qualidade escalável (Econômico, Equilibrado e Alto), com limites explícitos para distância, sombras, efeitos e densidade. Forward+ não será requisito para Android. Texturas, meshes, LODs, compressão e carregamento devem ser dimensionados para o pacote móvel.

## 9. Estado auditado em 10/12/2026

### Confirmado no GitHub
- Branch `reconstrucao-3d` criada a partir da linha principal de trabalho.
- Cinco arquivos de base 3D presentes: adaptador de coordenadas, câmera, controlador do jogador, script do mundo e cena do mundo.
- A cena 3D **não** é a cena principal do projeto.
- `project.godot` ainda declara renderer Compatibility, resolução lógica 640×360, stretch `canvas_items` e cena principal 2D `conexao_multiplayer.tscn`.
- O jogador 3D possui cápsula física, mas ainda não possui malha visual.
- O mundo usa um plano verde simples; ainda não há geografia, biomas, vegetação, cidade, criaturas, áudio, UI ou streaming 3D integrado.
- O controlador usa ações `ui_left/right/up/down`; ainda falta um joystick virtual funcional para celular.
- A câmera aceita arraste de toque, mas ainda não há arbitragem de gestos com joystick e interface.
- O adaptador converte posição e velocidade, mas `CENTRO_MUNDO` não participa do cálculo.
- O cliente envia posição pela API existente; a validação de autoridade, colisão e reconciliação precisa ser testada no cenário 3D.

### Não comprovado
- Execução visual da cena 3D em aparelho Android.
- Sincronização de dois clientes 3D.
- Carregamento de perfil, aparência e equipamentos no avatar 3D.
- Importação e integração de modelos/rigs/animações no mundo 3D.
- Combate por turnos no espaço compartilhado 3D.
- Benchmark dos renderers Mobile e Compatibility.

## 10. Portões de qualidade

1. **Fundação executável:** cena 3D carrega, câmera e controles funcionam, colisão e escala estão calibradas.
2. **Vertical slice visual:** personagem final, terreno, vegetação, iluminação, água e um conjunto de criaturas integrados; nenhuma primitiva substitui arte.
3. **Gameplay:** interações, NPCs, criaturas, combate no mundo, HUD e áudio funcionando.
4. **Multiplayer:** dois clientes, interpolação, reconexão, eventos compartilhados e combate sincronizado.
5. **Android:** perfil de qualidade, estabilidade térmica, memória, desempenho e teste prolongado em dispositivo.
6. **Aceite:** evidência visual real e checklist funcional aprovado antes de trocar a cena principal ou gerar APK para usuário.

**Status geral: reconstrução iniciada; nenhum portão de qualidade foi declarado concluído.**


## 11. Diretrizes oficiais do continente e do streaming regional

Esta seção incorpora o relatório de diretrizes do mapa. A única parte descartada é a apresentação 2.5D: a implementação e o produto final serão 3D integral. As regiões, biomas, regras ecológicas, exploração e carregamento descritos abaixo continuam válidos.

### 11.1 Escopo geográfico e identidade regional

O núcleo inicial inclui **Aurélia** e **Floresta Arcana**, mas o continente deve ser vasto, explorável e preparado para expansão. Biomas variados ocupam o continente e se conectam por transições naturais. O Mar Eterno e um grande redemoinho ficam reservados como passagem para regiões ou continentes futuros. Não reduzir a escala do mundo apenas para acelerar a produção.

Regiões conceituais registradas (geografia, dimensão e ligações exatas ainda abertas):
- **Aurélia:** centro comercial e social, ferreiros, biblioteca, residências, NPCs, muralhas, portões, ruas, castelo e interiores.
- **Campos da Aurora:** campos abertos, estradas, criaturas iniciais, ruínas e caminhos.
- **Floresta Arcana:** floresta antiga, clareiras, árvores ancestrais, cogumelos mágicos, ruínas e criaturas mágicas.
- **Pântano Velado:** brejos, águas escuras, vegetação alagada, plantas aquáticas e fauna própria.
- **Terras Altas:** montanhas, cavernas, vales, passagens e criaturas resistentes.
- **Campos Dourados:** pradarias, fazendas, animais selvagens e vegetação de campo.
- **Picos Gelados:** neve, pinheiros, tempestades e criaturas adaptadas ao frio.
- **Costa Esmeralda:** praias, falésias, portos, litoral e acesso ao Mar Eterno.
- **Cavernas Antigas:** exploração subterrânea, descobertas, recursos e encontros especiais.

Cada região deve ter identidade própria de relevo, vegetação, arquitetura, materiais, iluminação, clima, sons, fauna, pontos de interesse e silhueta visual. Evitar repetição artificial de árvores e edifícios.

### 11.2 Streaming regional — referência de arquitetura, não cópia de conteúdo

Inspirar-se no conceito de áreas conectadas de Toram Online: o continente não fica inteiro carregado de uma vez, mas continua sendo **um único mundo persistente compartilhado**. Regiões podem conter subáreas, rotas, passagens e segredos. Carregar a região atual e os recursos necessários à transição; quando possível, pré-carregar a próxima antes de liberar a anterior. Usar estradas, portões, pontes, cavernas, trilhas e barcos como transições naturais.

Implementar streaming com setores e limites explícitos, LOD por distância, instanciamento, visibilidade/proximidade, pooling e limites de população. Regiões podem ter tamanhos diferentes conforme função. O streaming existe para permitir mais detalhe e qualidade com memória controlada, nunca como desculpa para encolher o continente. Jogadores em regiões diferentes permanecem no mesmo mundo; ciclo de dia/noite, eventos e chefes mundiais seguem sincronizados. Transição preserva personagem, aparência, equipamentos, inventário e progresso.

### 11.3 Ecossistema e zonas de spawn

Criaturas não aparecem indiscriminadamente. Cada zona precisa declarar bioma/habitat, espécies e variantes, faixas de nível, densidade máxima simultânea, raio e distribuição, exclusões, intervalo e condição de reaparecimento, horário, fase lunar, clima, comportamento territorial, formação de grupos, eventos e limites contra excesso ou repetição abusiva de chefes.

Tipos de zona: comum; rara; território de elite; território de chefe; área noturna; área secreta. Ativar apenas zonas relevantes à região e aos jogadores, preservando um estado ecológico coerente e compartilhado. Jogadores próximos devem observar as mesmas entidades ambientais; persistência e autoridade do servidor governam aparição, morte, coleta e reaparecimento.

### 11.4 Encontros, raridade e perigo

A área inicial não oferece segurança absoluta. Criaturas raras, variantes mutantes, predadores noturnos e até chefes podem surpreender jogadores em regiões iniciais. A raridade não determina automaticamente a força: criatura rara pode ser fraca; criatura comum pode ter variante perigosa; elite pode exigir cooperação; chefe oculto pode exigir grupo e estratégia; criatura extraordinária pode ser praticamente impossível solo.

O relatório registra como **exemplo ilustrativo, não balanceamento aprovado**: comuns 65%, incomuns 20%, raras 9%, elites 4%, chefes/encontros extraordinários 2%. A unidade proposta é uma oportunidade/ciclo de spawn, não cada criatura individual. Antes de implementar, definir e testar unidade exata de sorteio, frequência, independência entre ciclos, modificadores, limites e anti-repetição.

Fatores candidatos a modificar probabilidades: horário, fase da lua, clima, condições ambientais, bioma e localização, histórico de encontros, eventos, presença/atividade de jogadores e condições secretas. Não inventar valores numéricos finais sem balanceamento.

A descoberta deve premiar observação: sons, rastros, vegetação alterada, restos, mudança climática e sinais visuais. Nem todos os encontros raros ou chefes serão anunciados. Exemplos de intenção: criatura rara durante coleta; variante mutante de espécie comum; predador noturno; chefe ancestral despertando em local isolado; ameaça próxima da cidade.

### 11.5 Biblioteca Fantasy Forge e preservação

O inventário do relatório registra 144 modelos, com Original, LOD1, LOD2 e fontes Blender. Preservar todos os originais, versões LOD e fontes; não apagar modelos considerados inferiores. A integração deve ocorrer por cópias/derivados otimizados, mantendo a biblioteca fonte intacta.

Modelos citados como candidatos incluem ancient_oak, northern_spruce, weeping_willow, royal_fern, thornroot_vine, mooncap_colony, marsh_typha_cluster, marsh_moonwater_iris, forest_abbey_chapel, wayfarer_tavern, rivergate_stone_bridge, riverside_watermill, riverside_boathouse, wayfarer_stables, border_watchtower e winch_stone_well.

Metadados documentados incluem: ancient_oak (~4,7506 × 5,2272 × 4,8295 m; Wind/Gust); northern_spruce (~3,4462 × 3,596 × 6,1844 m; 83.412 agulhas; Wind/Gust); weeping_willow (~5,0908 × 4,9056 × 5,2788 m; 5.000 folhas; Wind/Gust); royal_fern (~1,309 × 1,706 × 0,9982 m; estrutura botânica e pivôs de vento). A capela forest_abbey_chapel possui nave, ábside, vitrais, coro acessível, escadaria, campanário, sino, portas, compartimento secreto e animações. A wayfarer_tavern tem dois andares e interiores; rivergate_stone_bridge tem 23 m, dois arcos, ponte levadiça e mecanismos animados.

Esses metadados não provam integração pronta. Testar importação, escala, pivôs, materiais, transparência, colisão, navegação, rig/animações e desempenho no Godot e Android. Usar LOD, instanciamento, visibilidade, compressão e streaming medidos; não manter vegetação densa e animações caras ativas fora da área necessária.

### 11.6 Multiplayer e persistência regional

Regiões são unidades de carregamento, não mundos ou servidores separados. Jogadores podem estar em regiões diferentes simultaneamente. Dia/noite, lua, eventos e chefes mundiais permanecem sincronizados. Estado de criaturas e recursos segue regras autoritativas e persistentes; entidades ambientais próximas são compartilhadas. Troca de região preserva integralmente personagem e progresso. Integrar com D1 e sistemas multiplayer existentes depois de auditar o contrato atual; não criar banco paralelo nem mudar produção nesta etapa.

### 11.7 Pendências explicitamente abertas

Não tratar como decisão fechada: dimensões definitivas do continente/regiões; coordenadas e ligações geográficas; distribuição final e unidade de sorteio de spawn; modificadores numéricos de clima/horário/lua/população/eventos; anti-repetição, limites de chefes e persistência por zona; distâncias de streaming; níveis LOD; orçamento de memória e metas FPS por classe de dispositivo; alocação final de modelos Fantasy Forge e eventuais recursos externos.

### 11.8 Princípio de aceite do mapa

O resultado deve ser um continente vasto, belo, explorável e vivo, com regiões independentes conectadas naturalmente, biomas distintos, ecossistemas persistentes e encontros capazes de surpreender em qualquer fase. Streaming regional deve ampliar a qualidade possível sem quebrar o mundo compartilhado ou impedir expansão futura.
