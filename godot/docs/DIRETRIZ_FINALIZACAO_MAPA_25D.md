# Diretriz ativa — finalizar o mapa 2.5D antes de qualquer outra frente

Data: 3 de dezembro de 2026

Esta diretriz registra a decisão mais recente do jogador e prevalece sobre a ordem anterior de priorizar a mini versão funcional.

## Prioridade única

**Não avançar em combate, missões, economia, novos sistemas de criaturas, multiplayer adicional, menus ou expansão dos outros continentes enquanto o mapa da primeira região não estiver visualmente completo e aprovado.**

A tarefa ativa é produzir o mapa explorável da região de Aurélia com qualidade visual final em 2.5D, incluindo a Clareira Inicial que já está definida como referência central do trabalho.

Não confundir:
- Mapa-múndi: apresentação geográfica dos continentes; não é a entrega ativa.
- Panorama regional: estudo visual de composição; não é, sozinho, um mapa jogável concluído.
- Clareira Inicial: cenário de referência e parte obrigatória do mapa, não o limite de toda a região.
- Mapa explorável de Aurélia: entrega visual 2.5D que precisa ser concluída antes de mudar de frente.

## Escopo geográfico desta entrega

Construir e finalizar a área regional que já existe no projeto, sem expandir agora para outros continentes:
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
