# Aurélia — cidade segura e centro social

## Regra central de mundo

Aurélia é uma zona urbana segura. Monstros selvagens não podem nascer, vagar, perseguir jogadores ou iniciar encontros dentro da área urbana. A cidade é o ponto de encontro e preparação dos jogadores; a exploração e o combate contra monstros acontecem fora dos limites urbanos.

A segurança não significa instanciar um mapa separado: a cidade continua pertencendo ao mesmo mundo persistente e compartilhado, com jogadores, estado de mundo, relógio e eventos sincronizados.

## Serviços obrigatoriamente localizados na cidade

- **Ferreiro:** reparo, fabricação, aprimoramento e gestão de equipamentos.
- **Curandeiro:** cura e serviços de recuperação.
- **Mercadores:** lojas de armas, armaduras, consumíveis, materiais e itens especiais.
- **NPCs de missões:** oferecer quests opcionais, histórias, contratos e recompensas. Não criar quadro obrigatório de missões nem tutorial compulsório.
- **Praças e pontos sociais:** encontro de jogadores, convites para Ally, trocas e preparação de grupos.

Esses serviços não devem depender de NPCs itinerantes fora da cidade. As funções de serviço permanecem acessíveis em Aurélia.

## Construções fixas e serviços presenciais

Cada serviço deve ter uma construção física própria, permanente e identificável no mapa de Aurélia. O jogador precisa deslocar-se até o local e interagir com o NPC, balcão, bancada ou estação correspondente. Não haverá menu global que permita forjar, curar, comprar ou concluir serviços de qualquer ponto do mapa.

### Locais fixos obrigatórios

- **Ferraria:** prédio próprio, com fornalha, bigorna, bancada e ferreiro. Forjar, reparar, desmontar e aprimorar equipamentos acontece somente na ferraria, usando as estações apropriadas.
- **Clínica / Casa do Curandeiro:** construção própria, com curandeiro e espaço de atendimento. Cura e serviços de recuperação são feitos ali.
- **Mercado / lojas:** área comercial permanente, com lojas físicas e mercadores em seus estabelecimentos. Separar, quando fizer sentido, armeiro, armeiro de armaduras, alquimista/consumíveis e comerciante de materiais.
- **Sede de aventureiros / guilda:** edifício próprio para contratos, registros de missões e recompensas. As quests continuam opcionais; não é um quadro obrigatório nem uma introdução compulsória.
- **Estalagem:** edifício próprio para descanso e convivência, se os sistemas de descanso/serviços forem ativados.
- **Praça central:** espaço público para encontro de jogadores, anúncios e eventos sociais; não substitui os estabelecimentos de serviço.

Cada estabelecimento deve ter endereço lógico fixo (ID estável), coordenada no mundo, entrada, área interna ou área de interação, NPC responsável e estações/serviços associados. Os IDs e posições devem ser dados persistentes e não depender da ordem em que os nós são instanciados. O jogador deve conseguir aprender onde fica cada lugar por placas, arquitetura, sinalização e referências visuais.

### Prédios fechados e interiores sob demanda

Os estabelecimentos podem permanecer fechados por fora. O interior não precisa ficar renderizado nem carregado enquanto o jogador circula pela cidade. Cada porta funciona como entrada para o interior específico daquele prédio:

- Ao interagir com a porta válida, carregar/abrir somente o interior correspondente (por exemplo, entrar na ferraria abre a ferraria; entrar na biblioteca abre a biblioteca).
- Não abrir todos os interiores simultaneamente e não mostrar o interior através de uma interface global na rua.
- Cada interior é uma área/cena própria, com identidade visual, layout, iluminação, decoração, NPCs e pontos de interação adequados à sua função.
- Ao sair pela porta, retornar à rua na entrada correta, preservando posição, personagem, inventário e estado das interações confirmadas.
- A transição deve evitar tela preta, perda de estado ou duplicação do jogador. O carregamento pode ser sob demanda, com apresentação de transição curta e coerente.
- O interior continua pertencendo ao mundo persistente compartilhado: jogadores que entram no mesmo estabelecimento devem encontrar-se no mesmo interior compartilhado, e não em cópias privadas isoladas. A autoridade do servidor valida entrada, saída, presença e ações.
- O prédio e seu interior usam um ID estável comum, ligando porta exterior, cena/interior, NPCs, estações e ponto de retorno. A entrada deve validar distância, estado da porta e permissões no servidor.

A biblioteca é um exemplo de interior próprio, não um serviço global: livros, NPCs e atividades ficam dentro dela. O mesmo padrão vale para ferraria, clínica, lojas, guilda e estalagem.

### Regras de interação

- A interação só abre o serviço correspondente quando o jogador estiver no alcance da estação/NPC dentro do estabelecimento.
- Sair do alcance ou deixar o estabelecimento encerra a interação de forma segura, sem perder transações confirmadas.
- Ações econômicas e de fabricação continuam validadas pelo servidor; a presença física não substitui validação de inventário, custos, permissões ou persistência.
- Interfaces de serviço não devem oferecer atalhos globais para executar a função longe do local.
- NPCs de serviço ficam vinculados ao estabelecimento e não vagam para fora da cidade.
- Jogadores continuam livres para abrir inventário e consultar informações pessoais fora da cidade, mas as ações presenciais de forja, cura, comércio e contratos ocorrem em seus locais fixos.

### Organização urbana e leitura espacial

Distribuir os estabelecimentos em bairros reconhecíveis, ligados por ruas caminháveis:
- distrito de ofícios: ferraria e oficinas;
- distrito comercial: mercado e lojas;
- distrito de cura: clínica/casa do curandeiro;
- distrito de aventureiros: guilda e contratos;
- praça central: encontro e circulação;
- área residencial e estalagem: escala e vida urbana.

Não colocar todos os NPCs e estações em uma única praça. Os bairros devem criar motivos para atravessar a cidade e reforçar a escala da capital. Os estabelecimentos precisam ser reconhecíveis pela silhueta e decoração, e não apenas por placas ou ícones flutuantes.

## Transição e escala urbana

A chegada à cidade deve ser contínua, sem tela de carregamento ou corte de cena:
1. Região selvagem: vegetação e trilhas naturais.
2. Arredores: campos, fazendas, pequenas construções e estradas.
3. Aproximação: muralhas e torres aparecem à distância, com aumento gradual da densidade arquitetônica.
4. Portões: entrada monumental, guardas e passagem visualmente legível.
5. Interior: bairros, ruas, praça/mercado e marcos arquitetônicos; o castelo deve funcionar como referência visual distante.

A cidade deve parecer maior do que a área visível na tela. Usar ruas que continuam além do enquadramento, quarteirões parcialmente ocultos por construções, variação de altura, fachadas em profundidade, pátios e marcos ao longe. Evitar concentrar todos os edifícios numa única praça ou exibir toda a cidade de uma vez.

## Regras de encontro e segurança

- O habitat urbano de Aurélia é uma zona sem spawn de criaturas selvagens.
- A validação deve ocorrer no servidor/autoritativo, não apenas ocultando monstros na renderização.
- Grupos de criaturas não podem ser criados, movidos ou persistidos com território urbano como destino.
- Uma criatura perseguindo um jogador deve abandonar a perseguição ao alcançar o limite seguro e não atravessar os portões.
- Jogadores podem sair da cidade para encontrar monstros; ao retornar, não devem trazer encontros hostis para dentro.
- NPCs de serviço e de quests permanecem na cidade e não são alvos de encontros selvagens.
- Eventos globais podem ser anunciados na cidade, mas monstros de evento só entram nela se houver um evento de invasão explicitamente projetado e aprovado; por padrão, não há invasões.

## Integração técnica — ordem de trabalho

1. Preservar o identificador ecológico urbano já reconhecido pelo sistema de ambientes (imperio / urbano) e formalizar uma consulta única de zona segura.
2. Aplicar a regra no servidor nos pontos de criação, movimentação, perseguição e persistência de grupos de criaturas.
3. Criar os pontos de serviço e interação dos NPCs na cidade, conectando-os aos sistemas existentes de inventário, comércio, cura e quests.
4. Integrar a composição 3D de Aurélia ao fluxo regional, mantendo coordenadas e pontos de interação do mapa autoritativo.
5. Criar a transição gradual exterior → arredores → muralhas → portões → bairros, sem trocar de mundo ou desconectar jogadores.
6. Adicionar testes automatizados para bloqueio de spawn urbano, recusa de destino urbano, retorno de perseguição no limite e disponibilidade dos pontos de serviço.

## Critérios de aceite

- Nenhum monstro selvagem nasce ou permanece dentro da zona urbana.
- A regra é imposta pelo servidor e continua válida após reconexão/reinício.
- Ferreiro, curandeiro, mercadores e NPCs de quests estão acessíveis em Aurélia.
- Quests são opcionais.
- Jogadores continuam compartilhando o mesmo mundo e podem se encontrar na cidade.
- A saída da cidade leva naturalmente às áreas de exploração com monstros.
- A cidade tem leitura visual de capital extensa, com bairros e profundidade, não apenas um conjunto compacto de prédios.
- A mudança de região não provoca tela preta, teleporte, perda de estado ou desaparecimento de outros jogadores.