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