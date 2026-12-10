# Combate contra criaturas

## Fluxo implementado

- Cada criatura persistente e cada indivíduo visual de um grupo selvagem emite uma interação ao toque/clique.
- `mundo_principal.gd` encaminha somente o identificador visual para `RedeMultiplayer.solicitar_interacao_criatura`.
- O servidor valida autenticação, sessão, estado do personagem, distância, existência do indivíduo e correspondência de ecossistema, bioma e habitat. O cliente não escolhe atributos, tabela de drops, resultado ou recompensa.
- Para indivíduos de grupos selvagens, o servidor monta o encontro com os indivíduos vivos e elegíveis daquele grupo. Em Ally, jogadores próximos podem confirmar a intenção de participar; caso contrário, o encontro segue individual.
- `RedeMultiplayer.iniciar_combate_servidor` consulta a espécie no catálogo autoritativo e preserva somente os atributos individuais obtidos do repositório de grupos.
- `interface_combate.gd` é instanciada pela cena principal e acompanha os sinais de estado, finalização e erro da camada de rede. A interface apresenta o palco de batalha, barras de recursos, histórico e ações disponíveis; não calcula dano nem concede itens.
- As ações são processadas pelo servidor com semente gerada nele. Movimento e alterações de equipamento são bloqueados durante o combate.
- Na vitória, o servidor registra a derrota da criatura, calcula XP e drops, concede os itens ao perfil e envia o perfil atualizado. O fluxo de recompensas usa recibos e confirmação global para reduzir risco de duplicação.
- Na derrota, HP/MP são atualizados e a criatura sobrevivente pode registrar a vitória sobre o jogador. O servidor não concede os drops da criatura derrotada.
- Ao finalizar, a interface de recompensas recebe o resultado e os itens obtidos.

## Segurança e autoridade

O cliente envia somente a intenção de interação e a ação de combate permitida. O servidor consulta o perfil autenticado e os catálogos persistidos; calcula dano, vida, vitória, XP, moedas e itens. Nenhum desses resultados é aceito como dado confiável vindo do cliente.

## Sobrevivência de criaturas após derrotar jogadores

- Quando todos os participantes de um encontro cooperativo são derrotados, o servidor grava primeiro cada inimigo sobrevivente no mesmo indivíduo do grupo selvagem, antes de restaurar os personagens.
- A gravação preserva a anatomia recebida do estado de batalha, a vida restante, os eventos anatômicos recentes e a identidade persistente do indivíduo.
- O sobrevivente registra o encontro e os jogadores que representaram ameaça, aumenta sua agressividade individual e recebe um estado emocional hostil/furioso com duração de raiva definida pelo servidor.
- A operação é idempotente por ID do encontro, evitando duplicar memória ou agressividade em tentativas de recuperação.
- Isso registra as consequências da batalha, mas ainda não implementa a caça automática a jogadores: percepção, seleção de alvo, perseguição de personagens e gatilho de emboscada continuam sendo uma etapa própria.

## Limites que ainda precisam ser fechados para a mini versão

- O encontro começa por interação explícita com a criatura; ainda não há um gatilho automático de encontro por exploração/entrada em zona.
- A sessão PvE individual permanece em memória no processo do servidor; a reconexão durante uma batalha individual não equivale à retomada persistida dos encontros cooperativos.
- A tela é funcional, mas ainda precisa da arte final de batalha, animações, efeitos visuais e sonoros e revisão de legibilidade em telas Android menores.
- Os testes automatizados cobrem componentes e fluxos de rede, mas ainda falta um teste prático com dois dispositivos Android conectados à mini área, incluindo reconexão e persistência após a batalha.
- Dano e progressão precisam de balanceamento com uma amostra ampla de espécies, ranks, níveis, classes e equipamentos.

## Anatomia durante o combate

- O estado de cada inimigo carrega as partes corporais declaradas no registro da espécie.
- Cada acerto direto de ataque básico, magia ou habilidade ofensiva do jogador seleciona uma parte com o RNG criado no servidor e acumula dano nessa região.
- Uma parte passa a constar como danificada quando o dano acumulado nela alcança 60% da parcela de vida máxima atribuída a cada parte anatômica.
- O estado de combate mantém `danoPorParte`, `partesDanificadas` e `partesIntactas`; esses campos são derivados no servidor e enviados junto ao estado da batalha.
- Na vitória, o servidor associa a condição anatômica ao inimigo derrotado e encaminha `partesDanificadas`/`partesIntactas` ao cálculo de drops. A parte danificada não pode fornecer seu material; as intactas recebem o bônus de chance já definido pelo sistema de drops.
- O cliente não escolhe partes atingidas, dano anatômico nem resultados de loot.
- O mesmo registrador também recebe dano de Supremas normais e de classe, inclusive quando atingem vários inimigos; a associação usa o ID do alvo retornado pelo módulo de Suprema.
- Ataques automáticos básicos e habilidades ofensivas de invocações registram seus impactos com o RNG da rodada no servidor.
- Efeitos de dano contínuo registram cada aplicação de dano como um novo impacto anatômico, sem confiar em dados enviados pelo cliente.
- O motor das aventuras compartilhadas/Ally também inicializa a anatomia em encontros individuais e em grupos selvagens; ataques básicos e Supremas (normais e de classe, inclusive multi-alvo) usam o mesmo registrador do servidor.
- Na distribuição de recompensas cooperativas, a condição anatômica de cada indivíduo é correlacionada pelo ID persistente do indivíduo e copiada para o contexto de loot antes da rolagem de cada participante.
- O teste `teste_combate_anatomia.gd` cobre impacto leve, dano grave, bloqueio do material da parte destruída, ataques reais individuais/em grupo, associação de dano de Suprema por ID e ataques dos dois formatos de combate cooperativo.
## Próximos passos

1. Validar em CI a integração anatômica dos combates individuais, cooperativos e de grupo, incluindo Supremas multi-alvo.
2. Validar o percurso completo interação → combate → vitória/derrota → inventário/XP → retorno ao mapa.
3. Executar teste real com dois clientes e verificar a persistência global antes de preparar o APK de teste.
4. Finalizar apresentação visual e controles móveis sem substituir o estilo 2.5D definido para o jogo.


## Percepção e hostilidade de criaturas contra jogadores

O módulo `SistemaComportamentoCriaturas.avaliar_percepcao_jogador` passou a calcular uma decisão sensorial por espécie, sem iniciar combate por conta própria:
- visão, audição e olfato possuem alcances independentes; audição exige ruído e olfato exige rastro detectável;
- uma criatura pode perceber e apenas observar, fugir ou manter distância; detectar não significa atacar automaticamente;
- espécies predadoras e territoriais precisam declarar a reação correspondente na ecologia;
- indivíduos que sobreviveram a um combate reconhecem os UIDs registrados na memória de ameaça e podem manter hostilidade enquanto a raiva persistir;
- emboscada só é escolhida se a espécie declarar a capacidade e o habitat atual estiver na lista permitida;
- a decisão só libera o início de combate após aproximação; o controlador do servidor aplica uma janela curta de reação antes de abrir o encontro;
- zona segura, jogador já em combate, criatura já em combate e interior bloqueiam a reação ofensiva.

**Integração atual no mundo:** o ciclo autoritativo de grupos agora consulta posições confirmadas dos jogadores, compara habitat/ecossistema, verifica caminho livre para visão e usa pacotes recentes de movimento como sinal de ruído/rastro. Espécies aquáticas não são forçadas a usar a validação de terreno terrestre. A intenção de caça é gravada temporariamente no indivíduo e consumida por `sistema_movimento_grupos.gd`, que move o caçador na direção da última posição conhecida, respeitando o limite territorial e a velocidade de perseguição configurada pela espécie. Emboscadores declarados permanecem escondidos até o alvo se aproximar; formações ecológicas ativas têm prioridade e não são sobrescritas. A perseguição possui duração máxima configurável (10–120 segundos, padrão 45) e bloqueio temporário do mesmo alvo após desistência. Se o jogador entra em combate, desconecta, muda de habitat ou alcança uma área protegida, a perseguição é interrompida.

**Aviso visual da perseguição aberta:** `criatura_errante_visual.gd` desenha uma exclamação vermelha pequena acima da criatura somente quando o comportamento recebido é `perseguindo_jogador`. O símbolo não é colocado no nome/etiqueta da criatura, não pisca e não aparece no palco de combate. `preparando_emboscada`, `aproximando_furtivamente` e demais estados furtivos não exibem esse aviso. O aviso é apresentação visual, não revela distância, espécie ou posição de outros predadores.
**Ataque autônomo conectado no servidor:** o ciclo ecológico agora verifica a distância de engajamento após o movimento e chama o fluxo de interação/combate já existente. A validação de sessão, interior, zona segura e combate ativo é repetida; uma reserva por indivíduo/alvo evita chamadas duplicadas por vários ticks. Encontros de grupo e a confirmação cooperativa da Ally são reaproveitados. A emboscada não exibe alerta durante a preparação.
Antes de abrir o encontro, o servidor aguarda uma janela curta de reação: padrão de 0,75 s na perseguição aberta e 0,40 s na emboscada. Cada espécie pode ajustar `tempoPreparacaoPerseguicao` e `tempoRevelacaoEmboscada` em `ecologia.cacaJogadores` (limites de 0,15 a 2,5 s). Depois da espera, sessão, alvo, região, distância, área segura e estado de combate são revalidados; se qualquer condição mudou, o bote é cancelado. A reserva evita disparos concorrentes e cobre a janela de confirmação cooperativa.


**Revelação e bote visual:** no instante em que o servidor revalida o alvo e confirma o ataque, publica um evento RPC confiável com ID único, indivíduo, tipo (perseguição/emboscada), direção e duração. Todos os clientes que possuem o indivíduo visual aplicam a mesma animação curta; a emboscada permanece sem exclamação durante toda a preparação e só revela o movimento no evento confirmado. IDs repetidos são ignorados no ator. A animação desloca/comprime a silhueta localmente, sem alterar posição autoritativa, dano ou física do mundo; o encontro continua sendo iniciado pelo fluxo normal do servidor.

**Perfis de movimento e articulação procedural:** o bote escolhe um perfil determinístico pela espécie/família: aracnídeos recolhem patas segmentadas; répteis articulam cauda em dois segmentos e estendem o pescoço durante a investida; aves alteram a abertura das asas; aquáticos ondulam; minerais avançam com impacto pesado; quadrúpedes alternam as patas. A família aquática é consultada antes do token genérico de serpente, evitando que serpentes marinhas recebam bote terrestre. Caudas amputadas não recebem impulso e permanecem apenas com o coto. No palco de combate, avisos especiais do servidor são ligados ao indivíduo de origem e colocam a parte corporal correspondente em postura de preparação: elevar a cauda antes de uma chicotada, estender o pescoço para mordidas, abrir asas e baixar a cabeça para investidas com chifres. Quando a resolução do servidor confirma o golpe, o estado transporta um evento de impacto com ID estável, origem, ataque, parte corporal e `animacaoId`; o palco encaminha esse evento ao mesmo ator e inicia um movimento procedural específico para cauda, cabeça, asas ou chifres/patas. Eventos repetidos não reiniciam a animação, e partes amputadas ou destruídas não podem executar o movimento dependente delas. O movimento atual ainda é uma articulação procedural 2D do protótipo, não uma animação final com rig/esqueleto ou sprite 2.5D; os perfis de cada espécie e a sincronização em partidas reais ainda precisam de validação.

**Ainda pendente:** substituir as formas procedurais 2D por rigs/esqueletos e animações finais por espécie, com articulações reais de patas, caudas, asas e pescoço, além de efeitos de contato; telemetria de combate em servidor real e calibração de tempos/alcances por espécie também precisam de validação. O evento confiável e os novos perfis ainda precisam passar pela validação Godot/CI e por sessão multiplayer real.


## Continuidade cinematográfica da emboscada na entrada do combate

- O evento autoritativo do bote inclui o peer-alvo além do ID do indivíduo, tipo, direção e duração.
- Todos os clientes próximos continuam vendo a criatura executar o bote no mapa; somente o jogador efetivamente atacado entrega o evento à sua interface de combate.
- A interface guarda o evento se o estado inicial do combate ainda não chegou. Quando o palco cria o mesmo indivíduo visual, reproduz o bote na perspectiva da arena, em vez de iniciar a criatura numa pose neutra.
- A composição da arena direciona o movimento para o aventureiro no quadrante inferior esquerdo. O impacto é orientado para o herói (não como se ele atacasse a criatura), com recuo corporal do jogador e avanço do inimigo. Isso é somente apresentação: dano, esquiva e resultado continuam sendo calculados uma única vez pelo servidor.
- O ator de combate aceita a mesma animação curta de bote sem criar uma segunda identidade ou evento. A deduplicação por ID impede que a atualização do estado reinicie o movimento.
- O teste `teste_transicao_emboscada.gd` verifica a reprodução do bote na arena, a reação visual e o bloqueio de repetição do mesmo evento.
- Limite atual: a continuidade cobre o bote procedural 2D e a reação inicial. Ainda não é uma captura contínua de câmera/pose 2.5D entre as duas cenas, nem uma animação final de rig; isso exige a integração da apresentação 2.5D e das animações finais por espécie.


## Criaturas voadoras no palco de combate

A máquina de estados sistema_voo_combate.gd é consumida durante a resposta da criatura no sistema de combate. A cadência considera espécie, temperamento, vida, pressão corpo a corpo e condição anatômica das asas. O ciclo pode decolar, sair do campo visível, retornar preparando rajada de fogo (quando a criatura possui elemento ígneo) ou rasante e concluir com mergulho. A saída e o reposicionamento aéreo consomem a ação da criatura; não concedem ataques extras.

O alcance é validado antes da ação do jogador: ataques físicos comuns não atingem alvos fora da arena ou em altitude elevada; magia e habilidades explicitamente de longo alcance continuam válidas. Ações defensivas, consumíveis e fuga não são bloqueadas pelo estado de voo. A autoridade de combate continua calculando dano, defesa, esquiva e resultado.

**Apresentação no palco:** criatura_errante_visual.gd recebe estadoVoo e altitudeCombate. A sombra é desenhada no plano do chão enquanto o corpo é deslocado verticalmente; fora da arena, o ator é ocultado e o palco mostra um sinal aéreo discreto. No retorno e mergulho, rastros indicam a trajetória. Eventos especiais confirmados transportam ataqueId, estadoVooVisual e altitudeVisual; a rajada de fogo é desenhada do indivíduo atacante em direção ao herói, enquanto o ator executa a animação corporal de mergulho.

**Falha anatômica:** asas feridas podem ceder durante uma manobra; asa destruída/amputada força a queda. A altura e a gravidade anatômica determinam o dano, e a criatura recebe atordoamento por um ou dois turnos. O efeito de queda interrompe ataques aéreos pendentes. A apresentação de atordoamento inclina e desequilibra o corpo, sem calcular dano localmente.

Os testes em teste_animacoes_corporais_criaturas.gd cobrem decisões de voo, alcance, queda, desaparecimento visual, retorno em altitude, metadados do evento e geração do efeito de fogo. Ainda é uma apresentação procedural 2D; não representa rig 3D, partículas volumétricas ou captura de animação final. A validação Godot/CI e a sessão multiplayer real permanecem pendentes.


### Assinaturas aéreas por espécie

O perfil de voo é resolvido por `SistemaVooCombate.obter_perfil_voo`, usando `perfilVoo` explícito quando definido, ou os campos de espécie, tipo corporal, porte e elemento. Dragões/wyverns ígneos anunciam `rajada_fogo`; dragões não ígneos usam `mergulho_dragao`; aves usam `rasante_ave`; planadores usam `mergulho_planador`; alados colossais usam `impacto_descendente`; demais alados usam `rasante_alado`. Cada perfil tem cadência e metadados de animação próprios. Os eventos continuam sendo validados e resolvidos pelo sistema de combate, e a camada visual apenas os reproduz.


### Falhas de voo e pousos por anatomia

Quando uma asa comprometida cede, `SistemaVooCombate.aplicar_falha_aerea` calcula o dano e registra `quedaVisual` no estado individual da criatura. O perfil determina a reação: dragões tombam de lado; aves tentam abrir as asas e frear num pouso forçado; planadores mantêm o corpo horizontal e tentam planar até o chão; alados colossais atingem o terreno com impacto pesado. A altura, a amputação e o porte influenciam o dano e os marcadores de impacto ambiental. O estado visual é propagado para o ator compartilhado, que reproduz a pose, a abertura das asas, a sombra e o efeito de impacto sem decidir dano localmente. O servidor continua sendo a autoridade sobre dano, atordoamento e disponibilidade de ações.


## Consequências locomotoras persistentes de ferimentos

A anatomia individual alimenta a adaptação de locomoção no mundo. O servidor deriva o perfil a partir de `estadoAnatomicoPartes`, sem inventar cura ou restaurar membros:

- Dragões e wyverns com asa destruída/amputada deixam de ser tratados como voadores estáveis, permanecem no solo e podem recuar em vez de perseguir.
- Aves com asa inutilizada passam a ter perfil de fuga por saltos curtos; o estado não concede voo.
- Planadores com asa inutilizada recebem a intenção de buscar um ponto elevado, mas só poderão planar quando o sistema de terreno oferecer um ponto de lançamento válido.
- Uma asa apenas ferida permite tentativas de voo instáveis; duas asas comprometidas ou uma perdida bloqueiam o voo estável.
- Pernas/patas inutilizadas reduzem a velocidade de deslocamento; a anatomia continua sendo apresentada pelo mesmo ator visual do mapa e do combate.

A adaptação é recalculada no servidor a partir do estado anatômico persistido, enviada junto dos dados visuais e aplicada à velocidade e à decisão de recuo. A sincronização não expõe números de dano por membro ao HUD.
