# Diretriz ativa — finalizar o mapa 2.5D antes de qualquer outra frente

Data: 3 de dezembro de 2026

Esta diretriz registra a decisão mais recente do jogador e prevalece sobre a ordem anterior de priorizar a mini versão funcional.

## Prioridade única

**Não avançar em combate, missões, economia, novos sistemas de criaturas, multiplayer adicional, menus ou expansão dos outros continentes enquanto o mapa da primeira região não estiver visualmente completo e aprovado.**

A tarefa ativa é produzir um território inicial amplo, contínuo e realmente explorável em 2.5D, tendo Aurélia, a Clareira Inicial e a Floresta Arcana como núcleos importantes — nunca como limites de um mapa pequeno. A entrega inclui as extensões naturais das Terras Ocidentais e do Império de Aurélia que pertencem à geografia ativa da mini versão.

Não confundir:
- Mapa-múndi: apresentação geográfica dos continentes; não é a entrega ativa.
- Panorama regional: estudo visual de composição; não é, sozinho, um mapa jogável concluído.
- Clareira Inicial: cenário de referência e parte obrigatória do mapa, não o limite de toda a região.
- Mapa explorável de Aurélia: entrega visual 2.5D que precisa ser concluída antes de mudar de frente.

## Escopo geográfico desta entrega

Construir e finalizar uma grande área jogável contínua dentro da geografia inicial existente, aproveitando a extensão territorial já definida para as Terras Ocidentais e o Império de Aurélia, sem abrir agora os continentes separados pelo Mar Eterno:
1. Clareira Inicial completa, incluindo seu terreno, acampamento, abrigo, fogueira, margens, bosques e detalhes naturais.
2. Floresta Arcana conectada à clareira, com profundidade, áreas densas, clareiras secundárias, passagens naturais e pontos visuais de interesse.
3. Transição natural entre floresta, campos, vegetação de borda e arredores de Aurélia.
4. Aurélia como marco visual da região, com muralhas, portões, torres, telhados, ruas, praça, construções e quarteirões visivelmente coerentes.
5. Todos os limites, costas, rios, elevações e conexões terrestres necessários para que a região pareça contínua e geograficamente plausível.

Não abrir agora Montanhas Gélidas, Deserto Ancestral, Região das Sombras, Região Central ou novas ilhas/continentes. O Mar Eterno continua sem pontes; navegação marítima é uma etapa futura.

## Direção de arte obrigatória

- Câmera predominantemente superior, inclinada, com leitura 2.5D e profundidade real.
- Modelos 3D de árvores, rochas, construções e objetos, com escala e proporções consistentes.
- Terreno em malha com relevo orgânico, variação de solo e transições naturais entre materiais.
- Vegetação em grupos e camadas intencionais; não usar distribuição aleatória como substituto de composição. Usar densidade e espécies para esconder parcialmente pontos de interesse e recompensar exploração.
- Árvores com silhuetas, alturas, copas, troncos e espécies variadas; arbustos, raízes, samambaias, capim, flores, fungos, pedras e troncos caídos integrados ao habitat.
- Não criar estradas, trilhas desenhadas, placas direcionais ou corredores óbvios ligando pontos de interesse. A exploração deve depender da observação e descoberta do jogador.
- Conectar os setores por continuidade natural do terreno, relevo, vegetação, água e limites de habitat. Passagens podem existir organicamente entre árvores e formações naturais, sem virar caminhos marcados.
- Rios com leito, margens, pedras, espuma e água animada; cachoeiras e quedas quando a geografia justificar.
- Edificações com volume, telhados, paredes, portas, janelas, fundações e detalhes arquitetônicos, não apenas desenhos planos.
- Iluminação, sombras, oclusão, neblina, partículas e atmosfera coerentes com o ciclo de dia/noite.
- A composição precisa continuar bonita durante o movimento da câmera e do personagem, não somente em imagens estáticas.
- Preservar legibilidade, desempenho e o renderer Compatibility enquanto os testes em Android não justificarem outra decisão.

## Método de trabalho

1. Revisar a geografia e dividir a região em setores visuais contínuos.
2. Fechar a Clareira Inicial como cenário de referência de qualidade: terreno, caminhos, água, árvores, vegetação baixa, acampamento e iluminação.
3. Aplicar o padrão artístico aprovado à Floresta Arcana e suas transições.
4. Construir a aproximação e os arredores de Aurélia.
5. Completar a cidade com composição urbana coerente e assets tridimensionais.
6. Integrar os setores sem costuras, saltos de escala, bordas artificiais ou mudanças de estilo.
7. Capturar e inspecionar o mapa em diferentes posições, alturas de câmera e horários; fazer percurso real contínuo.
8. Corrigir problemas visuais, de navegação, oclusão, colisão visual e desempenho antes de avançar.

## Limites técnicos e compatibilidade

- A geografia e as posições autoritativas existentes em 2D, o servidor, os perfis e a persistência não devem ser alterados para acomodar arte.
- A representação 2.5D deve mapear fielmente as coordenadas existentes; não criar um segundo mundo com posições divergentes.
- Não remover ou reescrever sistemas existentes de criaturas e ecologia. Eles ficam congelados durante esta frente, salvo ajustes mínimos estritamente necessários para a representação visual.
- Não estabelecer teto de espécies, variedades ou conteúdo de criaturas. Limites técnicos temporários de população simultânea são configuração de desempenho/ecologia e não um limite de conteúdo; não os converter em meta de variedade.
- Não ativar ferramentas, APIs, plugins ou serviços pagos sem autorização explícita.

## Critérios para considerar o mapa pronto

- [ ] Clareira Inicial completa, sem aparência de protótipo.
- [ ] Floresta Arcana extensa e conectada, com composição e profundidade consistentes.
- [ ] Transições naturais de terreno e vegetação entre todos os setores.
- [ ] Os setores se conectam sem estradas ou trilhas artificiais; pontos de interesse são descobertos por exploração, marcos naturais e pistas ambientais.
- [ ] Aurélia tem identidade visual urbana clara, com muralhas, portões, torres, telhados, ruas e praça.
- [ ] Modelos 3D, escala, materiais e texturas têm acabamento consistente.
- [ ] Oclusão correta: árvores e construções escondem/mostram o personagem conforme a profundidade.
- [ ] Iluminação e sombras aprovadas de dia, entardecer e noite.
- [ ] Água, vegetação e atmosfera têm animações discretas e integradas.
- [ ] Não existem retângulos de terreno, anéis, manchas duras, objetos repetidos em padrão, copas cortadas ou elementos flutuando.
- [ ] A região pode ser percorrida continuamente sem costuras visuais nem bloqueios inesperados.
- [ ] Capturas reais do Godot e percurso em movimento foram revisados.
- [ ] Desempenho medido em Android e estabilidade verificada.
- [ ] Nenhuma regressão na geografia autoritativa, colisões ou multiplayer existente.

## Regra de avanço

**Só depois de todos os critérios visuais e técnicos acima serem aprovados o jogador decidirá qual será a próxima frente.** Até lá, as atualizações devem concentrar-se exclusivamente no mapa 2.5D de Aurélia e Clareira Inicial.

## Decisão arquitetural definitiva — substituição integral do mundo antigo

Esta decisão foi confirmada pelo jogador em 8 de dezembro de 2026 e complementa os critérios acima:

- O cenário explorável 2.5D de Aurélia será o **único mundo visual e jogável**. Não será uma camada de apresentação, um modo opcional, uma cena de demonstração ou um panorama sobreposto.
- O cenário antigo não poderá permanecer visível, nem parcialmente, nem como fundo, sombra, mapa alternativo ou fallback visual. Não haverá mistura de estilos ou duplicação dos cenários.
- A cena de entrada/autenticação multiplayer permanece como fluxo de acesso; depois da entrada no mundo, a cena principal jogável deverá ser a cena 2.5D.
- A simulação autoritativa, a persistência D1 e as coordenadas compartilhadas do servidor continuam sendo a fonte de verdade durante a migração. Isso não autoriza manter o cenário antigo como representação visual.
- Pontes temporárias de dados podem existir apenas durante a migração, sem renderizar o mundo antigo. Cada sistema visual (personagem, jogadores remotos, criaturas, NPCs, construções, recursos, água e vegetação) deve ser representado no cenário 2.5D.
- O movimento e a câmera do jogador devem operar no cenário 2.5D. A conversão de coordenadas deve ser explícita, consistente e reversível, sem criar uma segunda geografia ou deslocar o mundo persistente.
- A retirada do cenário antigo só será considerada concluída quando nenhuma cena, CanvasLayer, viewport, sprite, TileMap ou fallback do antigo mundo participar da renderização do mundo jogável e quando os testes de entrada, movimento, colisão, interação, multiplayer e persistência passarem.
- Em caso de falha na inicialização do mundo 2.5D, apresentar uma tela de erro/retentativa apropriada; **nunca revelar o cenário antigo como fallback**.
- Não excluir código de sistemas autoritativos em lote. Primeiro migrar e validar cada responsabilidade; depois remover os componentes exclusivamente visuais antigos e suas dependências obsoletas.

### Ordem obrigatória da migração

1. Formalizar o mapeamento de coordenadas 2D autoritativas para o espaço 3D e validar origem, escala, eixo vertical, altura do terreno e retorno de coordenadas.
2. Tornar o personagem 2.5D o ator visual e controlável principal, com câmera própria, colisão e sincronização de movimento com o servidor.
3. Migrar jogadores remotos e criaturas persistentes para a mesma representação e transformação espacial.
4. Migrar NPCs, edifícios, recursos, objetos interativos, água, vegetação e limites navegáveis, preservando IDs e regras autoritativas.
5. Tornar a cena regional 2.5D o mundo principal carregado após a autenticação multiplayer.
6. Desconectar e remover a renderização antiga por completo; remover também os fallbacks que a reexibiriam.
7. Executar testes automatizados e percurso real no Godot; revisar capturas do cenário 2.5D em movimento antes de declarar a substituição concluída.

**Regra de aceite:** não chamar a integração de concluída enquanto o jogador ainda estiver vendo qualquer parte do mundo antigo ou enquanto algum sistema essencial depender dele para aparecer ou funcionar no mundo 2.5D.


## Requisito obrigatório de escala e exploração — atualização de 8 de dezembro de 2026

A região inicial **não pode ser reduzida à Clareira Inicial, a um pequeno trecho da Floresta Arcana ou a um conjunto de arenas/cenas próximas**. A clareira é apenas um ponto de partida. A mini versão precisa oferecer um território extenso, com distâncias perceptíveis entre marcos, áreas intermediárias e descobertas que recompensem caminhar e explorar.

### Escopo de mundo ativo

- Usar a extensão terrestre disponível das Terras Ocidentais e do Império de Aurélia como base do território inicial, respeitando os limites costeiros e o Mar Eterno.
- Manter os outros grandes continentes separados e reservados para a progressão marítima futura; não criar pontes artificiais nem misturar massas terrestres.
- Não confundir o raio de streaming carregado ao redor do jogador com o tamanho total do mundo. O streaming deve permitir percorrer o território inteiro progressivamente, sem telas de carregamento e sem limites invisíveis arbitrários dentro da área ativa.
- Aumentar a variedade geográfica dentro da área ativa: floresta profunda, bosques de transição, campos, planícies, vales, margens de rios, lagos, elevações, formações rochosas, zonas úmidas e litoral. Cada setor deve ter identidade ambiental e transições graduais.
- Distribuir pontos de interesse em diferentes distâncias e direções: ruínas, cavernas, clareiras escondidas, acampamentos abandonados, formações naturais e construções. Não concentrar todo o conteúdo em torno do spawn.
- A escala deve ser verificável no jogo: o jogador precisa realizar percursos longos entre setores, reconhecer mudanças de ecossistema e descobrir locais sem teleporte ou troca de cena.

### Regras técnicas para expansão segura

- Não alterar o sistema de coordenadas persistentes, o tamanho oficial do mundo, o centro, os raios de limite ou a geografia autoritativa do servidor apenas para aparentar expansão.
- Não desbloquear terra reservada nem transformar continentes futuros em território inicial por acidente.
- Antes de ampliar limites de caminhada, validar em conjunto: polígonos terrestres ativos, margem costeira, água, rios, colisões, spawn, sincronização multiplayer e classificação ecológica.
- O gerenciador de regiões deve carregar o terreno sob demanda ao longo de toda a área válida; a janela de regiões carregadas é uma otimização de memória, não um limite de exploração.
- Implementar carregamento antecipado e descarregamento seguro quando necessário, mantendo amostras de altura, materiais, vegetação e colisões determinísticas nas bordas compartilhadas entre regiões.
- Não aumentar indiscriminadamente a quantidade de malhas e objetos simultâneos. Usar níveis de detalhe, densidade por distância e orçamento de objetos para preservar desempenho em Android sem reduzir a extensão do mundo.
- A classificação ambiental precisa acompanhar a geografia real. Grandes áreas terrestres não podem receber o mesmo bioma genérico apenas porque ainda não receberam conteúdo visual.

### Critérios adicionais de aceite da escala

- [ ] O território inicial cobre uma extensão ampla e contínua das massas terrestres ativas, não apenas o entorno do spawn.
- [ ] Há vários setores ambientais distintos, conectados por transições naturais e sem costuras de terreno.
- [ ] Existem destinos e descobertas distribuídos em longas distâncias, não apenas objetos decorativos aleatórios.
- [ ] É possível caminhar por longos percursos entre Clareira Inicial, Floresta Arcana, arredores de Aurélia e os setores externos ativos sem tela de carregamento.
- [ ] O streaming mantém terreno, altura, água, vegetação e colisões coerentes ao atravessar qualquer borda de região.
- [ ] O percurso completo é testado em movimento, incluindo retorno ao ponto de origem, e não aprovado apenas por capturas estáticas.
- [ ] O desempenho é medido em Android em áreas densas e abertas, com o mundo continuando amplo.

**Aprovação:** a mini versão só pode chamar o mapa de extenso quando houver evidência de percurso jogável contínuo entre setores distantes. Uma imagem bonita, um mapa-múndi ilustrado ou a existência de polígonos no código não comprovam, por si só, que o território está construído e explorável.
