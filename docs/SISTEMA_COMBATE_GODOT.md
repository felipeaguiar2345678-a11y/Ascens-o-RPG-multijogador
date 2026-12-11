# Núcleo de combate por turnos

## Implementado
- Regras isoladas em `godot/scripts/sistema_combate.gd`, sem dependência de cena ou interface.
- Estado inicial construído a partir do perfil e dos dados da criatura fornecidos pela lógica confiável do servidor.
- Atributos efetivos e defesa de equipamentos são calculados pelo sistema de equipamentos existente, sem alterar os atributos-base.
- Ações permitidas: ataque, magia, defender e esquivar.
- Magia consome 8 pontos de mana; criatura que usa poder mágico consome 5 pontos por ataque mágico.
- Dano considera poder ofensivo, defesa, esquiva baseada na agilidade do alvo e crítico baseado na agilidade do atacante, ambos com limites.
- A rodada resolve a ação do jogador e a resposta controlada da criatura, reconhecendo vitória e derrota.
- Histórico de combate limitado às 30 entradas mais recentes.
- A função recebe uma semente de sorteio que deve ser criada exclusivamente no servidor.

## Integração multiplayer realizada nesta etapa
- `RedeMultiplayer.iniciar_combate_servidor(peer_id, criatura)` cria uma sessão por jogador no servidor, usando o perfil autenticado e a criatura fornecida pela lógica interna confiável.
- O cliente envia somente uma das quatro ações permitidas por `solicitar_acao_combate`; o servidor executa o cálculo e envia o estado atualizado por RPC confiável.
- Ao encerrar a batalha, o servidor persiste HP/MP. Na vitória, conserva os valores finais e então concede drops; na derrota, recupera HP/MP ao máximo efetivo e não concede drops.
- Movimento e alterações de equipamento são recusados enquanto o jogador está em combate. A sessão é descartada na desconexão.
- A interface recebe os sinais `combate_atualizado`, `combate_finalizado` e `erro_combate` para construir a tela de batalha.

## Limites atuais
- Este é o núcleo de regras, ainda não conectado a uma tela de combate nem a um encontro real no mundo.
- Ainda não há sessão de combate persistida, RPC de ação, cooldowns, efeitos de estado, habilidades geradas por IA, fuga, partes corporais, experiência ou recompensas automáticas.
- HP/MP agora são persistidos no perfil. Bônus de vida/mana de equipamentos são considerados no limite efetivo sem alterar os máximos-base. Derrota restaura HP/MP ao máximo, mas a regra de respawn por ponto de retorno e as penalidades de XP/ouro ainda não foram integradas; por isso, o fluxo de derrota continua em desenvolvimento.
- O cálculo de dano é uma primeira base de balanceamento e precisará de testes com criaturas de diferentes níveis e ranks.
- Não representa ainda um teste multiplayer com dois clientes conectados. Ainda não existe um gerenciador de encontros do mundo chamando `iniciar_combate_servidor`, nem uma tela de combate.

## Segurança
A interface deverá enviar apenas o identificador da ação permitida. O servidor deve recuperar a sessão ativa pelo peer autenticado, gerar a semente, executar a rodada e publicar o estado resultante. Nunca aceitar do cliente dano, vida do inimigo, vitória, drops ou atributos de criatura.

## Próxima integração
Criar a interface de combate e conectar encontros autoritativos do mundo; depois integrar respawn e penalidades de XP/ouro. Depois adicionar habilidades, efeitos, cooldowns e recompensas.


## Interface inicial de combate

A cena do mundo instancia `interface_combate.gd` como uma camada de interface. Ela acompanha os sinais de combate da camada de rede e apresenta:
- barras de vida e mana do personagem;
- vida da criatura;
- histórico textual das ações;
- botões Atacar, Usar magia (8 PM), Defender e Esquivar;
- bloqueio dos botões enquanto aguarda a resposta do servidor;
- resultado de vitória/derrota e quantidade de recompensas recebidas.

A interface não calcula dano, não escolhe criaturas e não concede itens: envia apenas a ação escolhida ao servidor. Ela só aparece quando recebe um estado de combate. O encontro ainda depende de uma lógica confiável do servidor chamar `iniciar_combate_servidor`; esta interface não cria encontros por conta própria.

A apresentação é uma primeira versão funcional com controles nativos do Godot, ainda sem arte pixelada final, animações, efeitos sonoros ou teste real com dois dispositivos conectados.


## Elegibilidade individual de saque por criatura

- O mínimo para receber drops é causar pelo menos 10% da vida máxima do indivíduo derrotado.
- A conta é feita separadamente por UID e ID do indivíduo; dano em outra criatura do mesmo grupo não completa o requisito desta.
- Exatamente 10% é elegível; 9,99% não é.
- O dano contabilizado por ataques comuns não excede a vida que a criatura ainda possuía antes do golpe final. Overkill não infla a contribuição.
- A experiência continua distribuída conforme a regra de XP do encontro; a exigência de 10% controla somente o saque.
- Em encontros com múltiplas criaturas, o estado registra `elegibilidadePorCriatura`, permitindo liquidar cada tabela de drop somente para os jogadores elegíveis àquele indivíduo.
- A interface de aventura apresenta o dano e o percentual do alvo selecionado; o identificador individual tem fallback para criaturas legadas sem `individuoId`.

## Baú compartilhado e recompensas privadas

Regra de produto definida: a criatura gera no máximo um baú compartilhado, com uma única raridade visível a todos os participantes elegíveis. A abertura concede rolagens de conteúdo independentes por jogador, respeitando o limite de 10% por criatura. A raridade do baú é coletiva; o conteúdo e a persistência dos itens são individuais. A animação sincronizada e a resolução autoritativa do baú ainda precisam ser conectadas ao fluxo de liquidação e testadas em multiplayer real.


## Base técnica de raridade de baú
- `SistemaDrops.validar_probabilidades_bau` valida uma tabela configurada de raridades em frações entre 0 e 1. A soma pode ser inferior a 100%, permitindo que não apareça baú.
- `SistemaDrops.sortear_raridade_bau` executa uma única rolagem ponderada por criatura e semente; retorna uma raridade ou string vazia. Não há múltiplos baús na mesma morte.
- Não foram fixadas probabilidades finais de raridade: elas devem vir da configuração de criatura/servidor, sem valores de balanceamento inventados nesta etapa.
- `SistemaDrops.resolver_tabela` aceita `multiplicadorChanceBau` no contexto, aplicado às chances das recompensas privadas de cada jogador elegível. O valor deve ser derivado da raridade do baú no servidor.
- Esta etapa cria e testa os mecanismos de probabilidade; ainda não liga a rolagem ao snapshot multiplayer, à cena visual do baú, nem à confirmação de abertura.
