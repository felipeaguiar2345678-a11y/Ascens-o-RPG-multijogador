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

## Limites que ainda precisam ser fechados para a mini versão

- O encontro começa por interação explícita com a criatura; ainda não há um gatilho automático de encontro por exploração/entrada em zona.
- O núcleo de drops já entende `partesDanificadas` e `partesIntactas`, mas o motor de combate ainda não produz nem envia essas condições anatômicas. Portanto, a regra de impedir drops de partes destruídas e bonificar partes intactas ainda não está integrada ao combate real.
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
- Nesta primeira integração, golpes em área de Supremas, ataques automáticos de invocações e dano contínuo ainda precisam passar pelo mesmo registrador anatômico; eles não devem ser tratados como impactos anatômicos já contabilizados.
- O teste `teste_combate_anatomia.gd` cobre impacto leve, dano grave e bloqueio do material da parte destruída.
## Próximos passos

1. Integrar condições anatômicas ao combate de forma autoritativa, com origem verificável em cada ataque e sem aceitar partes escolhidas pelo cliente como fato.
2. Validar o percurso completo interação → combate → vitória/derrota → inventário/XP → retorno ao mapa.
3. Executar teste real com dois clientes e verificar a persistência global antes de preparar o APK de teste.
4. Finalizar apresentação visual e controles móveis sem substituir o estilo 2.5D definido para o jogo.
