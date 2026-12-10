# Roadmap de construção do mundo vivo

Este arquivo é o quadro de execução do plano preservado integralmente em `PLANO_MUNDO_EXPLORAVEL_E_BONITO.md`. Ele registra fatos do repositório, estado das etapas, critérios de aprovação e próximas ações. Atualize o quadro a cada avanço; não marque uma região como concluída só por ter novos objetos ou texturas.

## Direção que não muda

- A imagem enviada pelo jogador é a referência artística e geográfica do mundo.
- O mapa-múndi ilustrado e os cenários exploráveis são entregas diferentes: o primeiro apresenta o mundo; os segundos são áreas realmente jogáveis.
- Adotar uma direção 2.5D de fantasia pintada, preservando o renderizador Compatibility e a legibilidade em Android.
- Não construir pontes terrestres sobre o Mar Eterno. Continentes separados; travessias por barco, com portos, ilhas, encontros e criaturas aquáticas.
- Preservar o multiplayer, a autoridade do servidor, a persistência, os perfis, os equipamentos, o relógio global e a ecologia que já existem.
- Não usar dispersão aleatória ou grandes quantidades de objetos repetidos como substituto de composição artística.
- Qualquer ferramenta paga, serviço externo pago ou API com custo exige explicação de custos e aprovação explícita antes de ser ativada.

## Migração do mundo jogável para apresentação 2.5D — 9 de dezembro de 2026

### Remoção da NPC Iren — 9 de dezembro de 2026

A personagem Iren foi retirada da Clareira Inicial: não é mais instanciada, não aparece na camada 2.5D e seu diálogo e sistema de teste exclusivos foram removidos. A interface de contratos foi separada da antiga viajante e permanece vinculada somente a Orven, na Guilda de Aurélia. Os testes genéricos de missões usam agora um NPC fictício de teste; o ponto de visita da antiga Iren também foi removido. Nenhum ponto de renascimento, abrigo, NPC guarda ou sistema geral de missões foi removido.

A cena principal já instancia `ApresentacaoMundo25D`, conecta o personagem autoritativo e, ao entrar no mundo externo, ativa a apresentação 2.5D e o streaming regional. O gerenciador regional gera terreno com relevo, colisões, água, vegetação, recursos coletáveis, pontos de interesse e a representação visual de Aurélia nas regiões carregadas. Jogadores remotos e criaturas persistentes possuem representações visuais sincronizadas a partir das entidades 2D autoritativas.

A decisão agora é promover essa camada de apresentação à direção visual oficial do mundo, e não mantê-la como estudo isolado. O mapa e o servidor continuam usando as coordenadas 2D atuais como fonte de verdade durante esta fase: isso preserva movimento, combate, persistência e multiplayer enquanto os sistemas visuais são migrados. Não criar uma segunda simulação de movimento 3D concorrente.

### Sequência técnica da migração

1. **Mundo externo:** consolidar o terreno regional 2.5D, o streaming por posição, água, vegetação, recursos, pontos de interesse e transições de bioma; garantir que a cobertura visual acompanhe toda a janela carregada.
2. **Atores:** usar o avatar oficial como fonte de aparência para personagem local e peers; integrar NPCs e criaturas com escala, animação, profundidade e oclusão coerentes.
3. **Cidade e interiores:** manter Aurélia sem reforma estética nesta etapa, mas garantir que sua representação 2.5D e os interiores não interrompam a continuidade nem percam serviços/interações.
4. **Gameplay:** ligar colisões e interações 3D à posição autoritativa existente, sem duplicar dano, coleta, combate ou autoridade do servidor.
5. **Aceite:** validar caminhada contínua, transição de regiões, combate, fauna, coleta, dois jogadores e desempenho Android. Capturas isoladas não bastam.

### Estado real e limites atuais

- A cena principal continua com raiz `Node2D`; a apresentação 2.5D é renderizada em `SubViewport` sobre o mundo, enquanto o servidor e a movimentação permanecem autoritativos em 2D.
- O gerenciador regional já cria uma janela 3×3 de terreno 3D com altura e colisão, água, vegetação, recursos, cidade e pontos de interesse. Isso é streaming visual, não ainda um mundo 3D nativo.
- Jogador local, jogadores remotos e criaturas persistentes já têm ponte de coordenadas e representação 3D. NPCs, todos os objetos interativos, animações completas e combate ainda precisam ser verificados/integrados na camada.
- A ativação da camada na entrada do mundo já ocorre automaticamente; o trabalho restante não é simplesmente habilitar o modo, e sim completar cobertura, integração e qualidade sem regressões.
- Não declarar a migração concluída até validar o percurso real no Android e uma sessão multiplayer.


A prioridade foi alterada para entregar uma mini versão que dê vontade de jogar. Aurélia permanece exatamente no estado atual: não abrir novas reformas visuais, reposicionamento de estabelecimentos ou capturas dedicadas da cidade enquanto o ciclo jogável inicial não estiver pronto.

### Ordem de execução obrigatória

1. **Mapa explorável da mini área:** consolidar Clareira Inicial e Floresta Arcana como percurso contínuo, com caminhos naturais legíveis, limites e colisões corretos, pontos de interesse, recursos coletáveis e carregamento estável. Preservar Aurélia sem ampliar sua reforma.
2. **Fauna e monstros:** garantir que espécies compatíveis com cada habitat realmente apareçam no mundo, com identidade visual reconhecível, variação de porte/raridade, comportamento, aproximação e sincronização entre jogadores. Não depender de marcadores genéricos como apresentação final.
3. **Combate jogável:** fechar o percurso interação/encontro → transição para arena → ações e habilidades → resposta da criatura → vitória/derrota → XP, drops e persistência → retorno ao mapa. Priorizar animações, telegráficos, efeitos e legibilidade em Android sem enfraquecer a autoridade do servidor.
4. **Integração e estabilidade:** validar movimento, controles móveis, inventário/equipamentos, desempenho e sessão multiplayer na mesma mini área. Corrigir regressões antes de adicionar conteúdo.
5. **Expansão posterior:** só depois do ciclo acima estar jogável, retomar acabamento artístico profundo, interiores e novas regiões.

### Regras para acelerar sem degradar o jogo

- Não reabrir a reforma de Aurélia nesta fase.
- Não gastar ciclos em capturas estáticas que não desbloqueiem gameplay; manter apenas testes automatizados que encontrem falhas reais.
- Reaproveitar sistemas já implementados de catálogo, ecologia, encontros, anatomia, habilidades, Supremas, drops e persistência; integrar e testar antes de criar sistemas paralelos.
- Trabalhar em fatias verticais pequenas que possam ser jogadas e validadas, em vez de abrir várias frentes visuais simultâneas.
- Não reduzir artificialmente variedade de monstros nem remover sistemas existentes para acelerar.
- Não publicar no servidor de produção nem gerar/distribuir APK sem autorização explícita.

## Etapas e estado atual

| Etapa | Escopo | Estado |
|---|---|---|
| 1 | Entrada: login, criação/recuperação do personagem e transição sem tela vazia | Teste automatizado de runtime aprovado; teste com conta real no Android pendente |
| 2 | Mundo principal inicializável: personagem, avatar, câmera, mapa Tiled, HUD e inventário | Teste de runtime aprovado: jogador/avatar/câmera, 52 objetos Tiled, 341 células de terreno e inventário |
| 3 | Clareira Inicial e Floresta Arcana completas em 2.5D | Base 2D existente; piloto visual 2.5D isolado e aprovado como referência técnica, mas integração e expansão regional pendentes |
| 4 | Transição natural e parte central acessível de Aurélia | Sem estradas ou trilhas rurais; arte 2.5D e integração contínua pendentes |
| 5 | Criaturas, habitats, combate, recompensas, recursos, fabricação e progressão nessa área | Sistemas e testes automatizados existentes; validar o ciclo completo durante gameplay |
| 6 | Dois jogadores reais, sincronização, persistência e reconexão na mini área | ENet, sala cooperativa, retomada de combate e persistência aprovados em testes automatizados; teste prático de dois clientes na mini área pendente |
| 7 | HUD, controles móveis, desempenho e estabilidade Android | Ajuste de layout da mochila em andamento; teste real no dispositivo pendente |
| 8 | Outros biomas, continentes, navegação marítima e mapa-múndi expandido | Fora do escopo ativo; só depois do aceite da mini versão |

## Escopo ativo — mini área jogável de Aurélia

A decisão atual é completar a região jogável descrita em `MAPA_REGIONAL_AURELIA_25D.md`: Clareira Inicial, Floresta Arcana explorável, transição selvagem sem estradas ou trilhas desenhadas e parte central visitável de Aurélia. O jogador deve poder entrar, explorar, encontrar criaturas, combater, coletar, fabricar, progredir, interagir com NPCs e outros jogadores, sair e retornar sem perder seu progresso.

Não construir agora o mapa regional inteiro nem desenvolver em paralelo Montanhas Gélidas, Deserto, Sombras, Região Central ou novos continentes. A arte e a geografia dessas regiões permanecem como referência futura.

A geografia autoritativa continua em `scripts/sistema_geometria_mundo.gd`. Preservar coordenadas, spawn, colisões, validação terrestre, autoridade do servidor e persistência. A representação 2.5D deve acompanhar a mesma simulação e as mesmas posições; não criar um segundo mundo divergente.

O panorama `scenes/mapa_regional_aurelia_25d.tscn` fica como estudo isolado de apresentação e captura, sem expansão adicional até a mini versão estar integrada e aprovada. A cena principal jogável continua `scenes/mundo_principal.tscn`.

## Cenário-piloto 2.5D — Clareira Inicial

A especificação fornecida pelo jogador continua preservada em `ESPECIFICACAO_CENARIOS_25D.md`. O piloto da Clareira é uma amostra de qualidade e um dos ambientes da primeira composição, não o mapa inteiro nem a fronteira do escopo. A expansão visual deve avançar para a região de Aurélia e seus biomas, em vez de permanecer indefinidamente no mesmo pequeno trecho.

### Decisão atual de escopo (2026-12-03)

O trabalho ativo está concentrado exclusivamente no mapa e na apresentação 2.5D da região inicial. Não abrir frentes de combate, missões, economia, progressão ou expansão de sistemas enquanto o mapa não estiver completo. Não criar limites de espécies/criaturas para contornar problemas de desempenho; consultar as definições existentes e otimizar a representação visual/streaming quando necessário.

A Clareira Inicial, a Floresta Arcana e Aurélia devem formar uma área contínua, sem estradas rurais, trilhas desenhadas, placas ou corredores artificiais. A descoberta deve ocorrer pela exploração do relevo, da vegetação e de marcos naturais. Ruas internas da cidade permanecem permitidas.

### Arquitetura técnica atual

- O projeto principal usa Godot 4.7.2, renderer GL Compatibility e cena de mundo com raiz `Node2D`.
- A geografia autoritativa permanece em coordenadas 2D 2400 × 2400, compartilhada pelo servidor. O protótipo 3D deve ser uma cena isolada de apresentação/avaliação; não alterar ainda a cena principal, as posições do jogador, colisões autoritativas, protocolos ou persistência.
- A primeira integração deve permitir avaliar terreno em malha, câmera predominantemente superior, modelos 3D, profundidade, oclusão, iluminação e sombras no renderer Compatibility e em Android.
- Caso o piloto seja aprovado, a visualização 2.5D será integrada gradualmente, com sincronização explícita entre as coordenadas 2D da simulação e as transformações 3D visuais. A autoridade de movimento e combate continuará no servidor.

### Implementação inicial do piloto (em validação)

- Criada cena isolada `scenes/prototipo_clareira_25d.tscn` com raiz `Node3D`; a cena principal de produção continua `Node2D`.
- Criada malha de terreno subdividida, relevo suave por ruído determinístico e material com a textura de folhagem fornecida pelo jogador.
- Adicionados agrupamentos de árvores volumétricas, sub-bosque, pedras, duas trilhas e um pequeno curso d'água.
- Adicionadas câmera ortográfica inclinada e uma única luz direcional com sombras; nenhuma troca do renderer GL Compatibility.
- Criados teste automatizado de carregamento/estrutura e captura visual isolada do piloto.
- Este piloto usa formas 3D geradas por script para validar composição, câmera, volume, caminhos e custo inicial. Ainda não substitui assets finais de Blender, nem inclui personagem 3D, animação de água ou sincronização multiplayer; esses pontos seguem como trabalho posterior.
- O piso WebP do piloto está temporariamente em 256 × 256 px para manter baixo o custo do protótipo; a versão de produção deve usar o original em resolução maior, com escala e repetição validadas visualmente.
- A primeira execução automatizada encontrou inferência de tipo inválida numa posição de pedra; as listas de posições agora declaram `Array[Vector2]` e a variável local declara `Vector2`.
- A primeira captura 2.5D ficou preta porque o script de cena não carregou após o erro de parse, e a primeira captura seguinte mostrou apenas o fundo. A câmera foi movida para ativação após entrar no SceneTree; o material do solo foi configurado para dupla face; um manequim 3D temporário foi adicionado como referência de escala e oclusão.
- O teste automatizado verifica agora a presença do manequim. O capturador exige script, câmera, terreno e diversidade de pixels em relação à cor do fundo; PNG sem geometria não será publicado.
- A orientação dos triângulos das faixas de água e trilha foi corrigida para faces/normais voltadas para cima. Os ajustes mais recentes aguardam nova execução da suíte e captura real; a área ainda não está aprovada visualmente.
- A captura real do commit `4778d94f828100e85492f101fef603e6fb0f8229` mostrou que o GLB de árvore Quaternius era renderizado com casca e folhagem brancas. A inspeção do GLB confirmou duas superfícies distintas (`Bark_Birch` e `Leaves_Birch`) com variação de luminosidade em cores de vértice, mas sem texturas de imagem incorporadas.
- O piloto agora aplica materiais próprios por superfície, preserva as cores de vértice e varia de forma controlada a paleta verde das copas. O fallback procedural foi separado do carregamento do GLB e o modelo é carregado uma única vez.
- O teste `teste_prototipo_clareira_25d.gd` agora verifica o modelo CC0 real, as duas superfícies, o uso das cores de vértice, folhagem verde e casca marrom. Essas alterações aguardam uma nova execução automatizada e captura; a etapa permanece em desenvolvimento e não aprovada visualmente.
- Na revisão da nova captura, as copas ainda estavam claras demais e os arbustos pareciam esferas isoladas. A paleta das folhas foi escurecida para tons de verde mais naturais, o material da água passou a usar um tom opaco menos saturado e o sub-bosque foi reconstruído com massas orgânicas de folhagem.
- A composição das árvores foi reorganizada em agrupamentos periféricos assimétricos, em vez de um anel regular. O centro e as áreas de passagem permanecem desobstruídos.
- O teste do piloto passou a exigir folhagem agrupada em malhas orgânicas no sub-bosque, impedindo a regressão para esferas geométricas provisórias. 
- A escala das árvores 3D agora varia separadamente em largura, altura e profundidade, além da rotação, reduzindo a repetição de silhuetas. O teste compara pelo menos dois exemplares para confirmar proporções diferentes.
- A textura do terreno agora usa repetição mais ampla e uma tonalidade menos saturada para reduzir a granulação excessiva. O riacho foi trazido para dentro da área visível e alargado com margem mais legível; os arbustos foram reduzidos e reposicionados em grupos próximos às árvores.
- A passada de escala foi capturada com sucesso e mostra proporções distintas, mas o padrão de uma única espécie ainda é provisório. A próxima captura deve validar também a nova escala de textura, o riacho e o sub-bosque compacto.
- A câmera ortográfica foi ampliada para 38 unidades após a captura anterior ainda mostrar copas cortadas; o teste agora exige a faixa de 36 a 40 unidades.
- A captura anterior também revelou folhagem clara e recortada no modelo importado, arbustos achatados, riacho angular e textura de solo excessivamente granular. A revisão atual prioriza árvores procedurais de três silhuetas, arbustos com volumes mais altos, samambaias em malha própria, riacho suavizado e repetição mais ampla da textura.
- A captura do commit `145814e5` confirmou copas inteiras e curso d'água contínuo, mas revelou árvores pequenas e excessivamente estilizadas, solo ainda muito saturado e sub-bosque rarefeito. O piloto segue não aprovado visualmente.
- A segunda revisão ampliou o terreno para 80×80 unidades (para remover a borda retangular do enquadramento), agrupou as árvores em maciços assimétricos, aumentou altura e volume das copas, refinou a malha de folhagem, escureceu água/pedras/folhas e engrossou as frondes das samambaias.
- A captura dessa revisão eliminou a borda do terreno e a repetição de alta frequência, mas deixou o piso claro e homogêneo demais. A terceira passada escurece e amplia a variação tonal do solo em três escalas de ruído, suaviza normais das copas por indexação da malha, unifica materiais das massas de folhagem e acrescenta folíolos às frondes. A opacidade das sombras é reduzida sem depender de PCSS no renderer Compatibility.
- Os testes agora verificam extensão mínima do terreno, material de solo sem textura repetitiva, pelo menos 16 árvores procedurais e 18 grupos de samambaias, além de manter a validação de água, trilhas e colisões. A nova captura ainda precisa ser inspecionada.

### Elementos a produzir e validar no piloto

| Elemento | Técnica | Critério |
|---|---|---|
| Terreno | Meshes e texturas | Relevo suave, bordas naturais, sem aspecto de placa plana |
| Grama | Textura de solo + vegetação 3D | Escala correta e leitura contínua em movimento |
| Árvores | Modelos 3D variados | Copas com volume, silhuetas distintas e oclusão correta |
| Arbustos | Modelos modulares | Densidade por habitat, espaçamento e passagem livre |
| Rios | Malhas 3D e materiais | Margens naturais e colisões coerentes |
| Cachoeiras | Partículas e animações | Movimento legível sem custo excessivo |
| Construções | Modelos 3D | Escala e integração com terreno |
| Pedras e ruínas | Assets modulares | Distribuição intencional, sem repetição visível |
| Iluminação | Luzes e sombras dinâmicas | Uma luz direcional principal com sombras controladas |
| Ambientação | Partículas, neblina e efeitos | Identidade visual sem poluir a tela |

### Pipeline híbrido

1. Terreno/geografia: definir a forma natural, pequenas elevações, rios, lagos e áreas abertas; qualquer ferramenta de geração fornece base, nunca o layout final sem revisão.
2. Geração de vegetação: regras determinísticas de espaçamento, densidade, inclinação e bioma; o mesmo seed e os mesmos dados devem produzir o mesmo resultado para todos os jogadores.
3. Composição manual: clareiras especiais, ruínas, cavernas, vilarejos, trilhas e pontos de exploração desenhados à mão.
4. Camada 2.5D: modelos 3D, câmera ortográfica inclinada, sombras, iluminação e oclusão.
5. Vida do ambiente: habitats, animais, vento, água animada e ciclos de dia/noite conectados ao relógio global.
6. Otimização: LOD, instanciamento, limites de partículas, gestão de sombras, carregamento por região e medição em Android e multiplayer.

### Ferramentas

- Godot Engine: motor principal, cenas 3D, meshes, materiais, física, luzes, sombras, partículas e integração de gameplay.
- Blender: produção de modelos e assets 3D; o exportador GLB existente deve continuar como pipeline.
- World Machine: licença Indie anunciada por US$ 119 (pagamento único) e Professional por US$ 299; não é necessária para o piloto inicial. 
- Gaea: edição Community gratuita para avaliação não comercial, com exportação limitada a 1024 × 1024; a edição Indie aparece por US$ 99 e Professional por US$ 199 na página oficial. Não comprar sem aprovação. Gaea 3 RC, na página oficial consultada, é indicado apenas para avaliação não comercial.
- World Machine e Gaea: opções para estudos e geração de mapas de elevação/erosão, não dependências obrigatórias do jogo. Antes de qualquer compra ou contratação, comparar custo/licença e aprovar explicitamente.
- O piloto deve funcionar com assets criados no repositório e ferramentas sem custo adicional sempre que possível.

### Critérios de aprovação específicos

- [ ] A pequena área parece um cenário 2.5D, não uma imagem plana com objetos sobrepostos.
- [ ] A câmera mantém leitura de cima, profundidade e orientação estáveis.
- [ ] Árvores, rochas, construções e personagens demonstram volume e escala coerentes.
- [ ] O personagem pode caminhar e passar à frente/atrás dos objetos com oclusão correta.
- [ ] Caminhos, água e áreas abertas permanecem legíveis durante movimento contínuo da câmera.
- [ ] Dia, entardecer e noite preservam a identidade artística.
- [ ] Sombras e luzes não causam quedas excessivas de desempenho no renderer Compatibility.
- [ ] A cena roda em Android-alvo e multiplayer sem modificar a autoridade do servidor.
- [ ] Captura em movimento e percurso real aprovados; uma única captura estática não basta.

### Decisão de renderer

Manter GL Compatibility durante o primeiro piloto. A documentação do Godot 4.7 o descreve como otimizado para GPUs móveis antigas/baixa potência; também informa que luzes com sombras no Compatibility usam passes adicionais, portanto o piloto deve limitar luzes que projetam sombras e medir o custo. Uma troca para Mobile só poderá ser proposta depois de testes em aparelhos-alvo, não por suposição.

## Etapa 1 — Clareira Inicial

### Já existe no projeto

- Mapa regional Tiled em `godot/maps/clareira_inicial.tmj`.
- Camada de terreno com 341 células ocupadas.
- Camadas autorais da Floresta Arcana: 66 árvores, 23 objetos de sub-bosque e 8 objetos de troncos/rochas.
- Camadas próprias da Clareira Inicial com 7 árvores, 9 objetos de sub-bosque, 3 objetos de troncos/rochas e 4 detalhes de flores/fungos.
- Textura vetorial de solo da clareira ampliada para 1024 × 768.
- Filtro no importador Tiled para restringir a decoração da clareira ao perímetro permitido no Império de Aurélia.
- Testes ampliados para verificar camadas, objetos, limites geográficos e espaço central.
- Textura vetorial do prado retrabalhada para remover anéis concêntricos e bordas escuras; a transição agora usa alpha suave para misturar com o terreno.
- Três abrigos com silhuetas próprias (cabana, abrigo de lona e construção redonda em pedra/palha); as coordenadas e interações originais foram preservadas.
- Estradas redesenhadas para alcançar as bordas oeste e sudeste do prado; não partem mais do centro do acampamento nem cruzam fogueira/abrigos.
- Captura real do commit `d4441ce103c27d2f519942415b18bb014e80e870` concluída com sucesso e revisada; o cenário confirma o solo mais suave, abrigos variados e caminhos fora do centro.
- Captura e suíte automatizada do commit anterior à nova textura foram aprovadas; a nova textura e os três abrigos aguardam a próxima captura e execução da suíte.

### Ainda não aprovada

A captura real do Godot mostrou que a clareira continua com leitura artificial: bordas e manchas do terreno chamam atenção, os abrigos ainda parecem elementos isolados e o caminho não se integra suficientemente à composição. A vegetação periférica precisa formar grupos mais convincentes, com escala, profundidade e transição natural. A área central deve permanecer desobstruída para circulação, fogueira, abrigos e interações.

### Próximas ações, em ordem

1. Revisar a composição do solo e eliminar contornos/gradientes que pareçam anéis geométricos.
2. Harmonizar a borda do prado com o terreno ao redor; nenhuma forma deve parecer um decalque circular sobre o mapa.
3. Redesenhar a trilha como parte do terreno, com largura variável, curvas suaves, bordas gastas e conexão coerente com a estrada para Aurélia.
4. Reorganizar os bosques periféricos em grupos assimétricos com clareiras secundárias, árvores de espécies e alturas variadas e sub-bosque de escala compatível.
5. Revisar os abrigos, fogueira, bancada, placa e elementos de descanso para que pertençam ao mesmo estilo visual.
6. Verificar sobreposição por profundidade, colisões, corredores e pontos de interação; não deslocar as coordenadas autoritativas sem migração planejada.
7. Capturar a cena real de dia, crepúsculo e noite; inspecionar a região em movimento e em diferentes posições de câmera.
8. Rodar os testes da clareira, Tiled, arte, movimento, ecologia e multiplayer. Só aprovar após revisão visual e técnica.

## Aceite da mini versão jogável

- Entrada de ponta a ponta: autenticação Firebase, validação ENet, criação ou recuperação de personagem e entrada na Clareira sem tela preta.
- Inicialização real do mundo: jogador e avatar visíveis, câmera atual ativa, mapa Tiled carregado, terreno preenchido e inventário integrado.
- Exploração contínua entre Clareira, Floresta Arcana e trecho acessível de Aurélia, com colisões e caminhos coerentes.
- Criaturas do primeiro habitat com arte, comportamento, encontro e animações; derrota com recompensas persistidas.
- Combate completo do encontro ao resultado, com transição visual, quatro habilidades, Suprema, poções e alvos selecionáveis.
- Coleta, inventário, equipamentos, fabricação, NPCs e missões opcionais funcionando dentro da área.
- Dois clientes reais compartilhando presença, posição, encontros, combate e recompensas; reconexão sem perda de progresso.
- Revisão de controles, HUD, desempenho e estabilidade em Android.
- Capturas e testes de gameplay servem como evidência; carregar cenas ou compilar scripts não basta.

## Critérios obrigatórios para aprovar qualquer região

- [ ] Composição visual coerente em zoom próximo e distante.
- [ ] Terreno, vegetação, objetos e construções usam a mesma direção artística.
- [ ] Transições naturais entre materiais e biomas.
- [ ] Nenhuma repetição evidente, carimbo visual ou dispersão sem intenção.
- [ ] Escala consistente com personagens, criaturas e equipamentos.
- [ ] Profundidade e oclusão corretas quando o jogador passa atrás/à frente de objetos.
- [ ] Colisões, passagens e navegação funcionais; água e falésias bloqueiam o movimento a pé quando apropriado.
- [ ] Pontos de interesse exploráveis, com entradas, recursos, NPCs ou descobertas relevantes.
- [ ] Fauna e recursos correspondem ao habitat e ao ciclo de horário/eventos.
- [ ] Aparência de dia, entardecer, noite e eventos celestes validada por capturas reais.
- [ ] Áudio e atmosfera regional revisados.
- [ ] Desempenho medido em Android; qualidade não deve depender de efeitos impossíveis de manter no aparelho-alvo.
- [ ] Multiplayer e persistência preservados.
- [ ] Suíte automatizada relevante aprovada e captura revisada antes de marcar a etapa concluída.

### Revisão visual do piloto — 3 de dezembro de 2026

- O piloto permanece isolado em `scenes/prototipo_clareira_25d.tscn`; nenhuma alteração foi integrada à cena principal, às coordenadas autoritativas ou ao multiplayer.
- O terreno agora é uma malha 80×80 com relevo, shader procedural de três escalas e a textura vetorial original `clareira_solo.svg` aplicada com transparência sobre o relevo. O riacho usa curvas suavizadas.
- O conjunto procedural inclui copa larga contínua, pinheiro de malha afunilada, salgueiro com frondes pendentes, raízes expostas, sub-bosque e samambaias. A revisão atual forma dois planos de mata com 28 árvores, raízes visíveis, copas mais irregulares e riacho um pouco mais largo.
- A captura do commit `3465ca473f17be9df5142effd198617e4ddfc694` foi gerada com sucesso no workflow `47084159725`. A imagem mostra avanço no solo e na integração do prado, mas as copas ainda têm leitura low-poly; faltam detalhes de folhagem, vegetação rasteira e acabamento de cenário. A Clareira não está aprovada visualmente.
- A revisão mais recente está no commit `f92890a5b43b985354fbc879ec1d1b8b036bd7ea`; importação e checagens de câmera/transição passaram na captura em andamento. A validação automatizada completa e a captura isolada desse commit ainda precisam terminar.
- A validação completa do commit `1097372c305d8fdac9797b6e4b05c05c4e841d5a` terminou com sucesso, incluindo 114 testes, lease, Worker sem publicação, persistência e imagens Docker x86_64/ARM64. Essa aprovação não se estende automaticamente aos commits posteriores.

## Ferramentas e responsabilidades

- **Godot 4.7.2:** cena jogável, TileMapLayer, Terrain Sets, física, navegação, shaders, iluminação, oclusão, partículas e integração multiplayer.
- **Tiled 1.12.2:** composição manual de camadas de terreno, objetos, vegetação, caminhos e pontos de interesse.
- **Blender:** produção de modelos e assets 2.5D/3D, com exportação GLB pelo pipeline já existente em `godot/tools/blender/exportar_glb_ascensao.py`.
- **Krita:** pintura e retoque de texturas e elementos ilustrados.
- **Inkscape:** arte vetorial e materiais de terreno.
- **Python:** ferramentas auxiliares para validar mapas, distribuir dados de forma controlada, gerar relatórios e inspecionar a composição.
- **GitHub Actions:** importação do projeto, testes automatizados e capturas reais do Godot.

Ferramentas não substituem direção de arte. Cada recurso produzido deve ter uso definido, escala coerente, integração no jogo e aprovação visual.

## Estado confirmado da mini versão — 3 de dezembro de 2026

- O workflow `47189305632` concluiu com sucesso no commit `e7f3563fe1711a32cf413dbf338055840ed26de6`: importação, compilação dos scripts, todos os testes automatizados, lease, Worker Cloudflare em dry-run (sem publicar), API global, imagem Docker x86_64 e imagem Docker ARM64.
- O teste `teste_integracao_mundo_jogavel.gd` entra na árvore de cenas e confirma jogador, avatar, câmera ativa, mapa Tiled com 52 objetos e 341 células, inventário integrado, mochila compacta, mercador de Aurélia, lista do catálogo e abertura/fechamento do painel por proximidade.
- O teste `teste_fluxo_entrada_miniversao.gd` percorre as trocas reais Login → Criação de Personagem → Mundo Principal, sem depender de credenciais externas. A tela preta ficou coberta por teste automatizado; a confirmação com uma conta real no Android continua pendente.
- A loja de Aurélia está funcional na primeira versão: catálogo fixo do servidor, preços em bronzes, poções, espada de madeira, capuz de folhas e peitoral de casca. O servidor verifica sessão, proximidade do mercador, estado de combate, ID do produto, quantidade e saldo; grava débito e item no inventário, confirma a persistência global e impede compras concorrentes na mesma sessão.
- `teste_moedas.gd` verifica preços, compra de duas poções, saldo debitado, presença no inventário, compra/equipamento da espada, produto desconhecido, quantidade zero e saldo insuficiente. Também registra uma coleta de cinco madeiras arcanas, vende três pelo preço fixo de 2 bronzes cada, confirma crédito de 6 bronzes, confirma que restam duas unidades e rejeita venda de equipamento ou quantidade acima do estoque.
- O painel do mercador agora alterna entre Comprar e Vender materiais. O modo de venda lista somente madeira arcana, erva lunar e cogumelo arcano que existem no inventário, com quantidade e preço unitário do catálogo fixo. O cliente envia apenas item e quantidade; o servidor verifica sessão, proximidade, combate, estoque, preço e persistência global.
- `teste_integracao_mundo_jogavel.gd` alterna os dois modos, verifica os materiais disponíveis e os preços mostrados, e confirma que o catálogo completo de compras é restaurado ao voltar ao modo Comprar.
- A captura real do workflow `47194778139` (commit `7d79bd0bccab88bed1872854979567cb53f74388`) foi publicada. O painel compacto fica no canto superior esquerdo; o seletor Comprar/Vender mantém os produtos em uma lista rolável. A mochila permanece compacta abaixo dos controles do mapa. O teste de runtime alterna para o modo de venda com materiais reais de inventário e retorna ao catálogo de compras.
- O mapa jogável continua sendo a cena principal 2D, com Clareira Inicial, trecho da Floresta Arcana e área central de Aurélia. O comércio funciona; a cidade ainda precisa de mais NPCs e interações, e sua arte deve ser refinada sem bloquear circulação ou esconder construções.
- O guarda do portão leste de Aurélia foi adicionado com avatar oficial, armadura, espada e escudo. O diálogo opcional orienta o jogador sobre o mercado, Iren e a Floresta Arcana, sem iniciar uma missão obrigatória. Sua colisão é parte do mesmo sistema autoritativo usado pelo servidor e mantém a passagem lateral livre.
- O teste `teste_integracao_mundo_jogavel.gd` confirma a presença do guarda, a abertura/fechamento do diálogo por proximidade e as falas de orientação. O teste `teste_validacao_movimento.gd` confirma que o personagem não atravessa o guarda e que o espaço livre ao lado continua caminhável.
- A primeira posição do guarda, ao sul do portão, ficou parcialmente encoberta pela vegetação na captura. Ele foi movido para o portão leste em `(1450, 1060)`; a captura real do workflow `47192163044` mostra o corpo e a identificação visíveis sem bloquear a praça. Imagem revisada: `/mnt/data/captura-guarda-portao-leste/ascensao-aurelia.png`.
- O workflow `47192163062`, no commit `cea1b37bc77ef6828c50f31f7c78363757a126a4`, concluiu com sucesso: importação, compilação, todos os testes automatizados, lease, Worker em dry-run sem publicação, API global e builds Docker x86_64/ARM64. O guarda, portanto, está validado no código e nos testes automatizados.
- O workflow `47194778129`, no commit `7d79bd0bccab88bed1872854979567cb53f74388`, concluiu com sucesso após a venda de materiais: todos os testes automatizados, lease, Worker em dry-run, API global e imagens Docker x86_64/ARM64. A captura `47194778139` foi publicada com sucesso.
- O teste prático com conta real no Android ainda está pendente. A tela preta relatada após login/criação só poderá ser considerada definitivamente resolvida depois de testar no dispositivo real.
- O piloto `prototipo_clareira_25d.tscn` continua isolado. A ponte 2D→3D sincroniza jogador local, jogador remoto e criatura nos testes e reutiliza o avatar oficial por `SubViewport`, mas ainda não está conectada ao personagem da cena de produção. A próxima integração deve manter a autoridade 2D, colisões, rede e persistência, sem sobrepor uma segunda simulação.
- A captura automática permanece limitada à Clareira Inicial, trecho de Floresta Arcana, Aurélia e piloto 2.5D. Deserto, Montanhas, Sombras, mapa-múndi e expansão de continentes continuam fora do escopo ativo.
- A validação automatizada não substitui o teste de sessão com uma conta real no Android. A tela preta relatada após login/criação só poderá ser considerada definitivamente resolvida depois de testar no dispositivo real.

## Validação registrada até agora

- Captura real do mundo, dos biomas e do mapa-múndi concluída com sucesso no workflow `Capturar cena real do mundo` associado ao commit `d4441ce103c27d2f519942415b18bb014e80e870`.
- A suíte completa, a compilação dos scripts, a configuração do Worker (sem publicação), a API de persistência e a validação da imagem Docker padrão passaram no commit `81cdc6d25ec005313b6cf3b6200f92078947bb4a`; a etapa ARM64 ainda estava em andamento. A validação do ajuste final das coordenadas está pendente.
- A captura revelou que o mapa-múndi ainda é uma representação circular simplificada e que a clareira precisa de mais trabalho artístico.
- A suíte completa falhou no teste antigo `teste_filtro_bioma_tiled.gd`, que interpretava camadas novas da clareira como se fossem camadas da floresta. O teste foi corrigido para avaliar somente as camadas `Floresta_Arcana/*`; falta confirmar uma execução posterior bem-sucedida.
- A captura visual anterior é uma referência de diagnóstico, não uma aprovação da etapa 1.

## Regra de progresso

Trabalhar uma melhoria por vez, com calma. Antes de editar, identificar os sistemas afetados. Depois de editar, validar importação, testes e captura real. Corrigir regressões antes de avançar. Não acelerar a conclusão, não substituir a referência artística e não marcar etapas como prontas sem evidência.


## Estado verificado em 2026-12-03

- Commit `45386cc5ff5b8d36fc95af769ba902d8e2343775`: suíte automatizada completa do Godot 4.7.2 aprovada; validações de importação, scripts críticos, persistência e servidor aprovadas.
- Captura real publicada para esse commit: o piloto isolado mostra a base de terreno, árvores, sub-bosque, pedras e riacho em 2.5D; a cena de produção ainda aparece em 2D. Não confundir captura do piloto com integração no jogo.
- Próxima etapa: projetar e validar uma composição 2.5D integrada que preserve a simulação 2D autoritativa, a câmera, colisões, multiplayer e coordenadas. Não adicionar um Node3D diretamente sob o mundo 2D sem uma estratégia de viewport/câmera e correspondência espacial testada.

A prioridade foi alterada para entregar uma mini versão que dê vontade de jogar. Aurélia permanece exatamente no estado atual: não abrir novas reformas visuais, reposicionamento de estabelecimentos ou capturas dedicadas da cidade enquanto o ciclo jogável inicial não estiver pronto.

### Ordem de execução obrigatória

1. **Mapa explorável da mini área:** consolidar Clareira Inicial e Floresta Arcana como percurso contínuo, com caminhos naturais legíveis, limites e colisões corretos, pontos de interesse, recursos coletáveis e carregamento estável. Preservar Aurélia sem ampliar sua reforma.
2. **Fauna e monstros:** garantir que espécies compatíveis com cada habitat realmente apareçam no mundo, com identidade visual reconhecível, variação de porte/raridade, comportamento, aproximação e sincronização entre jogadores. Não depender de marcadores genéricos como apresentação final.
3. **Combate jogável:** fechar o percurso interação/encontro → transição para arena → ações e habilidades → resposta da criatura → vitória/derrota → XP, drops e persistência → retorno ao mapa. Priorizar animações, telegráficos, efeitos e legibilidade em Android sem enfraquecer a autoridade do servidor.
4. **Integração e estabilidade:** validar movimento, controles móveis, inventário/equipamentos, desempenho e sessão multiplayer na mesma mini área. Corrigir regressões antes de adicionar conteúdo.
5. **Expansão posterior:** só depois do ciclo acima estar jogável, retomar acabamento artístico profundo, interiores e novas regiões.

### Regras para acelerar sem degradar o jogo

- Não reabrir a reforma de Aurélia nesta fase.
- Não gastar ciclos em capturas estáticas que não desbloqueiem gameplay; manter apenas testes automatizados que encontrem falhas reais.
- Reaproveitar sistemas já implementados de catálogo, ecologia, encontros, anatomia, habilidades, Supremas, drops e persistência; integrar e testar antes de criar sistemas paralelos.
- Trabalhar em fatias verticais pequenas que possam ser jogadas e validadas, em vez de abrir várias frentes visuais simultâneas.
- Não reduzir artificialmente variedade de monstros nem remover sistemas existentes para acelerar.
- Não publicar no servidor de produção nem gerar/distribuir APK sem autorização explícita.

## Etapas e estado atual

| Etapa | Escopo | Estado |
|---|---|---|
| 1 | Entrada: login, criação/recuperação do personagem e transição sem tela vazia | Teste automatizado de runtime aprovado; teste com conta real no Android pendente |
| 2 | Mundo principal inicializável: personagem, avatar, câmera, mapa Tiled, HUD e inventário | Teste de runtime aprovado: jogador/avatar/câmera, 52 objetos Tiled, 341 células de terreno e inventário |
| 3 | Clareira Inicial e Floresta Arcana completas em 2.5D | Base 2D existente; piloto visual 2.5D isolado e aprovado como referência técnica, mas integração e expansão regional pendentes |
| 4 | Transição natural e parte central acessível de Aurélia | Sem estradas ou trilhas rurais; arte 2.5D e integração contínua pendentes |
| 5 | Criaturas, habitats, combate, recompensas, recursos, fabricação e progressão nessa área | Sistemas e testes automatizados existentes; validar o ciclo completo durante gameplay |
| 6 | Dois jogadores reais, sincronização, persistência e reconexão na mini área | ENet, sala cooperativa, retomada de combate e persistência aprovados em testes automatizados; teste prático de dois clientes na mini área pendente |
| 7 | HUD, controles móveis, desempenho e estabilidade Android | Ajuste de layout da mochila em andamento; teste real no dispositivo pendente |
| 8 | Outros biomas, continentes, navegação marítima e mapa-múndi expandido | Fora do escopo ativo; só depois do aceite da mini versão |

## Escopo ativo — mini área jogável de Aurélia

A decisão atual é completar a região jogável descrita em `MAPA_REGIONAL_AURELIA_25D.md`: Clareira Inicial, Floresta Arcana explorável, transição selvagem sem estradas ou trilhas desenhadas e parte central visitável de Aurélia. O jogador deve poder entrar, explorar, encontrar criaturas, combater, coletar, fabricar, progredir, interagir com NPCs e outros jogadores, sair e retornar sem perder seu progresso.

Não construir agora o mapa regional inteiro nem desenvolver em paralelo Montanhas Gélidas, Deserto, Sombras, Região Central ou novos continentes. A arte e a geografia dessas regiões permanecem como referência futura.

A geografia autoritativa continua em `scripts/sistema_geometria_mundo.gd`. Preservar coordenadas, spawn, colisões, validação terrestre, autoridade do servidor e persistência. A representação 2.5D deve acompanhar a mesma simulação e as mesmas posições; não criar um segundo mundo divergente.

O panorama `scenes/mapa_regional_aurelia_25d.tscn` fica como estudo isolado de apresentação e captura, sem expansão adicional até a mini versão estar integrada e aprovada. A cena principal jogável continua `scenes/mundo_principal.tscn`.

## Cenário-piloto 2.5D — Clareira Inicial

A especificação fornecida pelo jogador continua preservada em `ESPECIFICACAO_CENARIOS_25D.md`. O piloto da Clareira é uma amostra de qualidade e um dos ambientes da primeira composição, não o mapa inteiro nem a fronteira do escopo. A expansão visual deve avançar para a região de Aurélia e seus biomas, em vez de permanecer indefinidamente no mesmo pequeno trecho.

### Decisão atual de escopo (2026-12-03)

O trabalho ativo está concentrado exclusivamente no mapa e na apresentação 2.5D da região inicial. Não abrir frentes de combate, missões, economia, progressão ou expansão de sistemas enquanto o mapa não estiver completo. Não criar limites de espécies/criaturas para contornar problemas de desempenho; consultar as definições existentes e otimizar a representação visual/streaming quando necessário.

A Clareira Inicial, a Floresta Arcana e Aurélia devem formar uma área contínua, sem estradas rurais, trilhas desenhadas, placas ou corredores artificiais. A descoberta deve ocorrer pela exploração do relevo, da vegetação e de marcos naturais. Ruas internas da cidade permanecem permitidas.

### Arquitetura técnica atual

- O projeto principal usa Godot 4.7.2, renderer GL Compatibility e cena de mundo com raiz `Node2D`.
- A geografia autoritativa permanece em coordenadas 2D 2400 × 2400, compartilhada pelo servidor. O protótipo 3D deve ser uma cena isolada de apresentação/avaliação; não alterar ainda a cena principal, as posições do jogador, colisões autoritativas, protocolos ou persistência.
- A primeira integração deve permitir avaliar terreno em malha, câmera predominantemente superior, modelos 3D, profundidade, oclusão, iluminação e sombras no renderer Compatibility e em Android.
- Caso o piloto seja aprovado, a visualização 2.5D será integrada gradualmente, com sincronização explícita entre as coordenadas 2D da simulação e as transformações 3D visuais. A autoridade de movimento e combate continuará no servidor.

### Implementação inicial do piloto (em validação)

- Criada cena isolada `scenes/prototipo_clareira_25d.tscn` com raiz `Node3D`; a cena principal de produção continua `Node2D`.
- Criada malha de terreno subdividida, relevo suave por ruído determinístico e material com a textura de folhagem fornecida pelo jogador.
- Adicionados agrupamentos de árvores volumétricas, sub-bosque, pedras, duas trilhas e um pequeno curso d'água.
- Adicionadas câmera ortográfica inclinada e uma única luz direcional com sombras; nenhuma troca do renderer GL Compatibility.
- Criados teste automatizado de carregamento/estrutura e captura visual isolada do piloto.
- Este piloto usa formas 3D geradas por script para validar composição, câmera, volume, caminhos e custo inicial. Ainda não substitui assets finais de Blender, nem inclui personagem 3D, animação de água ou sincronização multiplayer; esses pontos seguem como trabalho posterior.
- O piso WebP do piloto está temporariamente em 256 × 256 px para manter baixo o custo do protótipo; a versão de produção deve usar o original em resolução maior, com escala e repetição validadas visualmente.
- A primeira execução automatizada encontrou inferência de tipo inválida numa posição de pedra; as listas de posições agora declaram `Array[Vector2]` e a variável local declara `Vector2`.
- A primeira captura 2.5D ficou preta porque o script de cena não carregou após o erro de parse, e a primeira captura seguinte mostrou apenas o fundo. A câmera foi movida para ativação após entrar no SceneTree; o material do solo foi configurado para dupla face; um manequim 3D temporário foi adicionado como referência de escala e oclusão.
- O teste automatizado verifica agora a presença do manequim. O capturador exige script, câmera, terreno e diversidade de pixels em relação à cor do fundo; PNG sem geometria não será publicado.
- A orientação dos triângulos das faixas de água e trilha foi corrigida para faces/normais voltadas para cima. Os ajustes mais recentes aguardam nova execução da suíte e captura real; a área ainda não está aprovada visualmente.
- A captura real do commit `4778d94f828100e85492f101fef603e6fb0f8229` mostrou que o GLB de árvore Quaternius era renderizado com casca e folhagem brancas. A inspeção do GLB confirmou duas superfícies distintas (`Bark_Birch` e `Leaves_Birch`) com variação de luminosidade em cores de vértice, mas sem texturas de imagem incorporadas.
- O piloto agora aplica materiais próprios por superfície, preserva as cores de vértice e varia de forma controlada a paleta verde das copas. O fallback procedural foi separado do carregamento do GLB e o modelo é carregado uma única vez.
- O teste `teste_prototipo_clareira_25d.gd` agora verifica o modelo CC0 real, as duas superfícies, o uso das cores de vértice, folhagem verde e casca marrom. Essas alterações aguardam uma nova execução automatizada e captura; a etapa permanece em desenvolvimento e não aprovada visualmente.
- Na revisão da nova captura, as copas ainda estavam claras demais e os arbustos pareciam esferas isoladas. A paleta das folhas foi escurecida para tons de verde mais naturais, o material da água passou a usar um tom opaco menos saturado e o sub-bosque foi reconstruído com massas orgânicas de folhagem.
- A composição das árvores foi reorganizada em agrupamentos periféricos assimétricos, em vez de um anel regular. O centro e as áreas de passagem permanecem desobstruídos.
- O teste do piloto passou a exigir folhagem agrupada em malhas orgânicas no sub-bosque, impedindo a regressão para esferas geométricas provisórias. 
- A escala das árvores 3D agora varia separadamente em largura, altura e profundidade, além da rotação, reduzindo a repetição de silhuetas. O teste compara pelo menos dois exemplares para confirmar proporções diferentes.
- A textura do terreno agora usa repetição mais ampla e uma tonalidade menos saturada para reduzir a granulação excessiva. O riacho foi trazido para dentro da área visível e alargado com margem mais legível; os arbustos foram reduzidos e reposicionados em grupos próximos às árvores.
- A passada de escala foi capturada com sucesso e mostra proporções distintas, mas o padrão de uma única espécie ainda é provisório. A próxima captura deve validar também a nova escala de textura, o riacho e o sub-bosque compacto.
- A câmera ortográfica foi ampliada para 38 unidades após a captura anterior ainda mostrar copas cortadas; o teste agora exige a faixa de 36 a 40 unidades.
- A captura anterior também revelou folhagem clara e recortada no modelo importado, arbustos achatados, riacho angular e textura de solo excessivamente granular. A revisão atual prioriza árvores procedurais de três silhuetas, arbustos com volumes mais altos, samambaias em malha própria, riacho suavizado e repetição mais ampla da textura.
- A captura do commit `145814e5` confirmou copas inteiras e curso d'água contínuo, mas revelou árvores pequenas e excessivamente estilizadas, solo ainda muito saturado e sub-bosque rarefeito. O piloto segue não aprovado visualmente.
- A segunda revisão ampliou o terreno para 80×80 unidades (para remover a borda retangular do enquadramento), agrupou as árvores em maciços assimétricos, aumentou altura e volume das copas, refinou a malha de folhagem, escureceu água/pedras/folhas e engrossou as frondes das samambaias.
- A captura dessa revisão eliminou a borda do terreno e a repetição de alta frequência, mas deixou o piso claro e homogêneo demais. A terceira passada escurece e amplia a variação tonal do solo em três escalas de ruído, suaviza normais das copas por indexação da malha, unifica materiais das massas de folhagem e acrescenta folíolos às frondes. A opacidade das sombras é reduzida sem depender de PCSS no renderer Compatibility.
- Os testes agora verificam extensão mínima do terreno, material de solo sem textura repetitiva, pelo menos 16 árvores procedurais e 18 grupos de samambaias, além de manter a validação de água, trilhas e colisões. A nova captura ainda precisa ser inspecionada.

### Elementos a produzir e validar no piloto

| Elemento | Técnica | Critério |
|---|---|---|
| Terreno | Meshes e texturas | Relevo suave, bordas naturais, sem aspecto de placa plana |
| Grama | Textura de solo + vegetação 3D | Escala correta e leitura contínua em movimento |
| Árvores | Modelos 3D variados | Copas com volume, silhuetas distintas e oclusão correta |
| Arbustos | Modelos modulares | Densidade por habitat, espaçamento e passagem livre |
| Rios | Malhas 3D e materiais | Margens naturais e colisões coerentes |
| Cachoeiras | Partículas e animações | Movimento legível sem custo excessivo |
| Construções | Modelos 3D | Escala e integração com terreno |
| Pedras e ruínas | Assets modulares | Distribuição intencional, sem repetição visível |
| Iluminação | Luzes e sombras dinâmicas | Uma luz direcional principal com sombras controladas |
| Ambientação | Partículas, neblina e efeitos | Identidade visual sem poluir a tela |

### Pipeline híbrido

1. Terreno/geografia: definir a forma natural, pequenas elevações, rios, lagos e áreas abertas; qualquer ferramenta de geração fornece base, nunca o layout final sem revisão.
2. Geração de vegetação: regras determinísticas de espaçamento, densidade, inclinação e bioma; o mesmo seed e os mesmos dados devem produzir o mesmo resultado para todos os jogadores.
3. Composição manual: clareiras especiais, ruínas, cavernas, vilarejos, trilhas e pontos de exploração desenhados à mão.
4. Camada 2.5D: modelos 3D, câmera ortográfica inclinada, sombras, iluminação e oclusão.
5. Vida do ambiente: habitats, animais, vento, água animada e ciclos de dia/noite conectados ao relógio global.
6. Otimização: LOD, instanciamento, limites de partículas, gestão de sombras, carregamento por região e medição em Android e multiplayer.

### Ferramentas

- Godot Engine: motor principal, cenas 3D, meshes, materiais, física, luzes, sombras, partículas e integração de gameplay.
- Blender: produção de modelos e assets 3D; o exportador GLB existente deve continuar como pipeline.
- World Machine: licença Indie anunciada por US$ 119 (pagamento único) e Professional por US$ 299; não é necessária para o piloto inicial. 
- Gaea: edição Community gratuita para avaliação não comercial, com exportação limitada a 1024 × 1024; a edição Indie aparece por US$ 99 e Professional por US$ 199 na página oficial. Não comprar sem aprovação. Gaea 3 RC, na página oficial consultada, é indicado apenas para avaliação não comercial.
- World Machine e Gaea: opções para estudos e geração de mapas de elevação/erosão, não dependências obrigatórias do jogo. Antes de qualquer compra ou contratação, comparar custo/licença e aprovar explicitamente.
- O piloto deve funcionar com assets criados no repositório e ferramentas sem custo adicional sempre que possível.

### Critérios de aprovação específicos

- [ ] A pequena área parece um cenário 2.5D, não uma imagem plana com objetos sobrepostos.
- [ ] A câmera mantém leitura de cima, profundidade e orientação estáveis.
- [ ] Árvores, rochas, construções e personagens demonstram volume e escala coerentes.
- [ ] O personagem pode caminhar e passar à frente/atrás dos objetos com oclusão correta.
- [ ] Caminhos, água e áreas abertas permanecem legíveis durante movimento contínuo da câmera.
- [ ] Dia, entardecer e noite preservam a identidade artística.
- [ ] Sombras e luzes não causam quedas excessivas de desempenho no renderer Compatibility.
- [ ] A cena roda em Android-alvo e multiplayer sem modificar a autoridade do servidor.
- [ ] Captura em movimento e percurso real aprovados; uma única captura estática não basta.

### Decisão de renderer

Manter GL Compatibility durante o primeiro piloto. A documentação do Godot 4.7 o descreve como otimizado para GPUs móveis antigas/baixa potência; também informa que luzes com sombras no Compatibility usam passes adicionais, portanto o piloto deve limitar luzes que projetam sombras e medir o custo. Uma troca para Mobile só poderá ser proposta depois de testes em aparelhos-alvo, não por suposição.

## Etapa 1 — Clareira Inicial

### Já existe no projeto

- Mapa regional Tiled em `godot/maps/clareira_inicial.tmj`.
- Camada de terreno com 341 células ocupadas.
- Camadas autorais da Floresta Arcana: 66 árvores, 23 objetos de sub-bosque e 8 objetos de troncos/rochas.
- Camadas próprias da Clareira Inicial com 7 árvores, 9 objetos de sub-bosque, 3 objetos de troncos/rochas e 4 detalhes de flores/fungos.
- Textura vetorial de solo da clareira ampliada para 1024 × 768.
- Filtro no importador Tiled para restringir a decoração da clareira ao perímetro permitido no Império de Aurélia.
- Testes ampliados para verificar camadas, objetos, limites geográficos e espaço central.
- Textura vetorial do prado retrabalhada para remover anéis concêntricos e bordas escuras; a transição agora usa alpha suave para misturar com o terreno.
- Três abrigos com silhuetas próprias (cabana, abrigo de lona e construção redonda em pedra/palha); as coordenadas e interações originais foram preservadas.
- Estradas redesenhadas para alcançar as bordas oeste e sudeste do prado; não partem mais do centro do acampamento nem cruzam fogueira/abrigos.
- Captura real do commit `d4441ce103c27d2f519942415b18bb014e80e870` concluída com sucesso e revisada; o cenário confirma o solo mais suave, abrigos variados e caminhos fora do centro.
- Captura e suíte automatizada do commit anterior à nova textura foram aprovadas; a nova textura e os três abrigos aguardam a próxima captura e execução da suíte.

### Ainda não aprovada

A captura real do Godot mostrou que a clareira continua com leitura artificial: bordas e manchas do terreno chamam atenção, os abrigos ainda parecem elementos isolados e o caminho não se integra suficientemente à composição. A vegetação periférica precisa formar grupos mais convincentes, com escala, profundidade e transição natural. A área central deve permanecer desobstruída para circulação, fogueira, abrigos e interações.

### Próximas ações, em ordem

1. Revisar a composição do solo e eliminar contornos/gradientes que pareçam anéis geométricos.
2. Harmonizar a borda do prado com o terreno ao redor; nenhuma forma deve parecer um decalque circular sobre o mapa.
3. Redesenhar a trilha como parte do terreno, com largura variável, curvas suaves, bordas gastas e conexão coerente com a estrada para Aurélia.
4. Reorganizar os bosques periféricos em grupos assimétricos com clareiras secundárias, árvores de espécies e alturas variadas e sub-bosque de escala compatível.
5. Revisar os abrigos, fogueira, bancada, placa e elementos de descanso para que pertençam ao mesmo estilo visual.
6. Verificar sobreposição por profundidade, colisões, corredores e pontos de interação; não deslocar as coordenadas autoritativas sem migração planejada.
7. Capturar a cena real de dia, crepúsculo e noite; inspecionar a região em movimento e em diferentes posições de câmera.
8. Rodar os testes da clareira, Tiled, arte, movimento, ecologia e multiplayer. Só aprovar após revisão visual e técnica.

## Aceite da mini versão jogável

- Entrada de ponta a ponta: autenticação Firebase, validação ENet, criação ou recuperação de personagem e entrada na Clareira sem tela preta.
- Inicialização real do mundo: jogador e avatar visíveis, câmera atual ativa, mapa Tiled carregado, terreno preenchido e inventário integrado.
- Exploração contínua entre Clareira, Floresta Arcana e trecho acessível de Aurélia, com colisões e caminhos coerentes.
- Criaturas do primeiro habitat com arte, comportamento, encontro e animações; derrota com recompensas persistidas.
- Combate completo do encontro ao resultado, com transição visual, quatro habilidades, Suprema, poções e alvos selecionáveis.
- Coleta, inventário, equipamentos, fabricação, NPCs e missões opcionais funcionando dentro da área.
- Dois clientes reais compartilhando presença, posição, encontros, combate e recompensas; reconexão sem perda de progresso.
- Revisão de controles, HUD, desempenho e estabilidade em Android.
- Capturas e testes de gameplay servem como evidência; carregar cenas ou compilar scripts não basta.

## Critérios obrigatórios para aprovar qualquer região

- [ ] Composição visual coerente em zoom próximo e distante.
- [ ] Terreno, vegetação, objetos e construções usam a mesma direção artística.
- [ ] Transições naturais entre materiais e biomas.
- [ ] Nenhuma repetição evidente, carimbo visual ou dispersão sem intenção.
- [ ] Escala consistente com personagens, criaturas e equipamentos.
- [ ] Profundidade e oclusão corretas quando o jogador passa atrás/à frente de objetos.
- [ ] Colisões, passagens e navegação funcionais; água e falésias bloqueiam o movimento a pé quando apropriado.
- [ ] Pontos de interesse exploráveis, com entradas, recursos, NPCs ou descobertas relevantes.
- [ ] Fauna e recursos correspondem ao habitat e ao ciclo de horário/eventos.
- [ ] Aparência de dia, entardecer, noite e eventos celestes validada por capturas reais.
- [ ] Áudio e atmosfera regional revisados.
- [ ] Desempenho medido em Android; qualidade não deve depender de efeitos impossíveis de manter no aparelho-alvo.
- [ ] Multiplayer e persistência preservados.
- [ ] Suíte automatizada relevante aprovada e captura revisada antes de marcar a etapa concluída.

### Revisão visual do piloto — 3 de dezembro de 2026

- O piloto permanece isolado em `scenes/prototipo_clareira_25d.tscn`; nenhuma alteração foi integrada à cena principal, às coordenadas autoritativas ou ao multiplayer.
- O terreno agora é uma malha 80×80 com relevo, shader procedural de três escalas e a textura vetorial original `clareira_solo.svg` aplicada com transparência sobre o relevo. O riacho usa curvas suavizadas.
- O conjunto procedural inclui copa larga contínua, pinheiro de malha afunilada, salgueiro com frondes pendentes, raízes expostas, sub-bosque e samambaias. A revisão atual forma dois planos de mata com 28 árvores, raízes visíveis, copas mais irregulares e riacho um pouco mais largo.
- A captura do commit `3465ca473f17be9df5142effd198617e4ddfc694` foi gerada com sucesso no workflow `47084159725`. A imagem mostra avanço no solo e na integração do prado, mas as copas ainda têm leitura low-poly; faltam detalhes de folhagem, vegetação rasteira e acabamento de cenário. A Clareira não está aprovada visualmente.
- A revisão mais recente está no commit `f92890a5b43b985354fbc879ec1d1b8b036bd7ea`; importação e checagens de câmera/transição passaram na captura em andamento. A validação automatizada completa e a captura isolada desse commit ainda precisam terminar.
- A validação completa do commit `1097372c305d8fdac9797b6e4b05c05c4e841d5a` terminou com sucesso, incluindo 114 testes, lease, Worker sem publicação, persistência e imagens Docker x86_64/ARM64. Essa aprovação não se estende automaticamente aos commits posteriores.

## Ferramentas e responsabilidades

- **Godot 4.7.2:** cena jogável, TileMapLayer, Terrain Sets, física, navegação, shaders, iluminação, oclusão, partículas e integração multiplayer.
- **Tiled 1.12.2:** composição manual de camadas de terreno, objetos, vegetação, caminhos e pontos de interesse.
- **Blender:** produção de modelos e assets 2.5D/3D, com exportação GLB pelo pipeline já existente em `godot/tools/blender/exportar_glb_ascensao.py`.
- **Krita:** pintura e retoque de texturas e elementos ilustrados.
- **Inkscape:** arte vetorial e materiais de terreno.
- **Python:** ferramentas auxiliares para validar mapas, distribuir dados de forma controlada, gerar relatórios e inspecionar a composição.
- **GitHub Actions:** importação do projeto, testes automatizados e capturas reais do Godot.

Ferramentas não substituem direção de arte. Cada recurso produzido deve ter uso definido, escala coerente, integração no jogo e aprovação visual.

## Estado confirmado da mini versão — 3 de dezembro de 2026

- O workflow `47189305632` concluiu com sucesso no commit `e7f3563fe1711a32cf413dbf338055840ed26de6`: importação, compilação dos scripts, todos os testes automatizados, lease, Worker Cloudflare em dry-run (sem publicar), API global, imagem Docker x86_64 e imagem Docker ARM64.
- O teste `teste_integracao_mundo_jogavel.gd` entra na árvore de cenas e confirma jogador, avatar, câmera ativa, mapa Tiled com 52 objetos e 341 células, inventário integrado, mochila compacta, mercador de Aurélia, lista do catálogo e abertura/fechamento do painel por proximidade.
- O teste `teste_fluxo_entrada_miniversao.gd` percorre as trocas reais Login → Criação de Personagem → Mundo Principal, sem depender de credenciais externas. A tela preta ficou coberta por teste automatizado; a confirmação com uma conta real no Android continua pendente.
- A loja de Aurélia está funcional na primeira versão: catálogo fixo do servidor, preços em bronzes, poções, espada de madeira, capuz de folhas e peitoral de casca. O servidor verifica sessão, proximidade do mercador, estado de combate, ID do produto, quantidade e saldo; grava débito e item no inventário, confirma a persistência global e impede compras concorrentes na mesma sessão.
- `teste_moedas.gd` verifica preços, compra de duas poções, saldo debitado, presença no inventário, compra/equipamento da espada, produto desconhecido, quantidade zero e saldo insuficiente. Também registra uma coleta de cinco madeiras arcanas, vende três pelo preço fixo de 2 bronzes cada, confirma crédito de 6 bronzes, confirma que restam duas unidades e rejeita venda de equipamento ou quantidade acima do estoque.
- O painel do mercador agora alterna entre Comprar e Vender materiais. O modo de venda lista somente madeira arcana, erva lunar e cogumelo arcano que existem no inventário, com quantidade e preço unitário do catálogo fixo. O cliente envia apenas item e quantidade; o servidor verifica sessão, proximidade, combate, estoque, preço e persistência global.
- `teste_integracao_mundo_jogavel.gd` alterna os dois modos, verifica os materiais disponíveis e os preços mostrados, e confirma que o catálogo completo de compras é restaurado ao voltar ao modo Comprar.
- A captura real do workflow `47194778139` (commit `7d79bd0bccab88bed1872854979567cb53f74388`) foi publicada. O painel compacto fica no canto superior esquerdo; o seletor Comprar/Vender mantém os produtos em uma lista rolável. A mochila permanece compacta abaixo dos controles do mapa. O teste de runtime alterna para o modo de venda com materiais reais de inventário e retorna ao catálogo de compras.
- O mapa jogável continua sendo a cena principal 2D, com Clareira Inicial, trecho da Floresta Arcana e área central de Aurélia. O comércio funciona; a cidade ainda precisa de mais NPCs e interações, e sua arte deve ser refinada sem bloquear circulação ou esconder construções.
- O guarda do portão leste de Aurélia foi adicionado com avatar oficial, armadura, espada e escudo. O diálogo opcional orienta o jogador sobre o mercado, Iren e a Floresta Arcana, sem iniciar uma missão obrigatória. Sua colisão é parte do mesmo sistema autoritativo usado pelo servidor e mantém a passagem lateral livre.
- O teste `teste_integracao_mundo_jogavel.gd` confirma a presença do guarda, a abertura/fechamento do diálogo por proximidade e as falas de orientação. O teste `teste_validacao_movimento.gd` confirma que o personagem não atravessa o guarda e que o espaço livre ao lado continua caminhável.
- A primeira posição do guarda, ao sul do portão, ficou parcialmente encoberta pela vegetação na captura. Ele foi movido para o portão leste em `(1450, 1060)`; a captura real do workflow `47192163044` mostra o corpo e a identificação visíveis sem bloquear a praça. Imagem revisada: `/mnt/data/captura-guarda-portao-leste/ascensao-aurelia.png`.
- O workflow `47192163062`, no commit `cea1b37bc77ef6828c50f31f7c78363757a126a4`, concluiu com sucesso: importação, compilação, todos os testes automatizados, lease, Worker em dry-run sem publicação, API global e builds Docker x86_64/ARM64. O guarda, portanto, está validado no código e nos testes automatizados.
- O workflow `47194778129`, no commit `7d79bd0bccab88bed1872854979567cb53f74388`, concluiu com sucesso após a venda de materiais: todos os testes automatizados, lease, Worker em dry-run, API global e imagens Docker x86_64/ARM64. A captura `47194778139` foi publicada com sucesso.
- O teste prático com conta real no Android ainda está pendente. A tela preta relatada após login/criação só poderá ser considerada definitivamente resolvida depois de testar no dispositivo real.
- O piloto `prototipo_clareira_25d.tscn` continua isolado. A ponte 2D→3D sincroniza jogador local, jogador remoto e criatura nos testes e reutiliza o avatar oficial por `SubViewport`, mas ainda não está conectada ao personagem da cena de produção. A próxima integração deve manter a autoridade 2D, colisões, rede e persistência, sem sobrepor uma segunda simulação.
- A captura automática permanece limitada à Clareira Inicial, trecho de Floresta Arcana, Aurélia e piloto 2.5D. Deserto, Montanhas, Sombras, mapa-múndi e expansão de continentes continuam fora do escopo ativo.
- A validação automatizada não substitui o teste de sessão com uma conta real no Android. A tela preta relatada após login/criação só poderá ser considerada definitivamente resolvida depois de testar no dispositivo real.

## Validação registrada até agora

- Captura real do mundo, dos biomas e do mapa-múndi concluída com sucesso no workflow `Capturar cena real do mundo` associado ao commit `d4441ce103c27d2f519942415b18bb014e80e870`.
- A suíte completa, a compilação dos scripts, a configuração do Worker (sem publicação), a API de persistência e a validação da imagem Docker padrão passaram no commit `81cdc6d25ec005313b6cf3b6200f92078947bb4a`; a etapa ARM64 ainda estava em andamento. A validação do ajuste final das coordenadas está pendente.
- A captura revelou que o mapa-múndi ainda é uma representação circular simplificada e que a clareira precisa de mais trabalho artístico.
- A suíte completa falhou no teste antigo `teste_filtro_bioma_tiled.gd`, que interpretava camadas novas da clareira como se fossem camadas da floresta. O teste foi corrigido para avaliar somente as camadas `Floresta_Arcana/*`; falta confirmar uma execução posterior bem-sucedida.
- A captura visual anterior é uma referência de diagnóstico, não uma aprovação da etapa 1.

## Regra de progresso

Trabalhar uma melhoria por vez, com calma. Antes de editar, identificar os sistemas afetados. Depois de editar, validar importação, testes e captura real. Corrigir regressões antes de avançar. Não acelerar a conclusão, não substituir a referência artística e não marcar etapas como prontas sem evidência.


## Estado verificado em 2026-12-03

- Commit `45386cc5ff5b8d36fc95af769ba902d8e2343775`: suíte automatizada completa do Godot 4.7.2 aprovada; validações de importação, scripts críticos, persistência e servidor aprovadas.
- Captura real publicada para esse commit: o piloto isolado mostra a base de terreno, árvores, sub-bosque, pedras e riacho em 2.5D; a cena de produção ainda aparece em 2D. Não confundir captura do piloto com integração no jogo.
- Próxima etapa: projetar e validar uma composição 2.5D integrada que preserve a simulação 2D autoritativa, a câmera, colisões, multiplayer e coordenadas. Não adicionar um Node3D diretamente sob o mundo 2D sem uma estratégia de viewport/câmera e correspondência espacial testada.
