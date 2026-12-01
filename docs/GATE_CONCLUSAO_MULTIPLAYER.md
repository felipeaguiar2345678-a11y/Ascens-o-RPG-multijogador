# Gate de conclusão do multiplayer

Este gate separa o que a suíte automatizada consegue comprovar do que depende de infraestrutura externa.

## Cobertura automatizada obrigatória

O workflow `Validar projeto Godot` executa todos os arquivos `godot/tests/teste_*.gd`, incluindo:

- `teste_salas_multiplayer.gd`: criação, lotação, matchmaking, isolamento de aventura, restauração, reconexão e recuperação de encontros.
- `teste_validacao_sessao.gd`: invalidação de callbacks antigos e proteção contra reutilização de `peer_id`.
- `teste_integracao_sessao_sala_coop.gd`: integração das duas proteções anteriores com retomada de um combate ativo.
- `teste_combate_cooperativo.gd`, `teste_morte_cooperativa.gd` e `teste_recompensas_cooperativas.gd`: turnos, morte individual/coletiva, recompensas e retomada idempotente.
- `teste_duelo_pvp.gd`, `teste_troca_inventario.gd` e testes de limpeza: regras sociais, integridade do inventário e expiração de propostas/convites.
- `teste_integracao_ally_enet.gd`: servidor e dois clientes ENet reais no mesmo processo, RPCs de convite/recusa/aceitação, desconexão, reconexão com o mesmo UID e novo `peer_id`, restauração do snapshot Ally, cancelamento de convite e proteção contra vazamento de UIDs privados.
- Testes do servidor autoritativo, movimento, snapshots públicos, persistência global e Worker/D1.

## Evidência automatizada atual

- Commit `7700c58` (`test: cobrir prontidão pública da persistência D1`).
- Workflow Godot #1799: sucesso integral em todas as etapas, incluindo importação Godot 4.7.2, compilação dos scripts críticos, todos os testes automatizados, espera de renovação da lease, validação do Worker sem publicação, API de persistência global e construção das imagens AMD64 e ARM64.
- Workflow Godot #1831, execução `46692763906`, no commit `c72dd75` (01/12/2026): sucesso integral confirmado em todas as etapas, incluindo importação/validação Godot 4.7.2, compilação dos scripts críticos, todos os testes automatizados, renovação da lease, dry-run do Worker sem publicação, API de persistência global e construção das imagens AMD64 e ARM64. [Execução #1831](https://github.com/felipeaguiar2345678-a11y/Ascens-o-RPG-multijogador/actions/runs/46692763906).\n- Workflow Godot #1808, no commit `2d8fb7d` (01/12/2026): sucesso integral; todos os testes automatizados, validação da lease, dry-run do Worker, API de persistência global e construção/validação das imagens AMD64 e ARM64 concluídos com sucesso. [Execução #1808](https://github.com/felipeaguiar2345678-a11y/Ascens-o-RPG-multijogador/actions/runs/46645391508).
- Workflow Godot #1801, no commit `036727a`: sucesso integral em todas as etapas, incluindo importação Godot 4.7.2, compilação dos scripts críticos, todos os testes automatizados, espera de renovação da lease, dry-run do Worker sem publicação, API de persistência global e construção das imagens AMD64 e ARM64.
- Workflow Godot #1811, no commit `8cf340d` (01/12/2026): sucesso integral confirmado. Passaram importação/validação Godot 4.7.2, compilação dos scripts críticos, todos os testes automatizados, testes de renovação/encerramento da lease, dry-run do Worker sem publicação, verificação da API de persistência global e construção das imagens do servidor dedicado AMD64 e ARM64. [Execução #1811](https://github.com/felipeaguiar2345678-a11y/Ascens-o-RPG-multijogador/actions/runs/46648234124).
- Workflow Godot #1800, execução `46650003999` (01/12/2026): sucesso integral confirmado após a compilação ARM64 terminar. As 13 etapas passaram: importação/validação Godot 4.7.2, compilação dos scripts críticos, todos os testes automatizados, lease, dry-run do Worker sem publicação, API de persistência global e imagens AMD64/ARM64. [Execução #1800](https://github.com/felipeaguiar2345678-a11y/Ascens-o-RPG-multijogador/actions/runs/46650003999).
- Workflow de renderização `46651078966`, no commit `93531ff` (01/12/2026): importação dos recursos, registro das classes, captura das cenas reais de Aurelia e Clareira e publicação do artefato `captura-real-ascensao-do-soberano` concluídos com sucesso. O artefato fica disponível até 08/12/2026. [Execução de renderização](https://github.com/felipeaguiar2345678-a11y/Ascens-o-RPG-multijogador/actions/runs/46651078966).
- O conjunto de testes inclui a integração ENet com dois clientes, RPCs sociais, desconexão, reconexão do mesmo UID com novo `peer_id`, restauração do snapshot Ally, cancelamento de convite e proteção contra vazamento de UIDs privados.
- Workflow de renderização #176: sucesso ao capturar as cenas reais de Aurelia e Clareira; artefato de captura visual gerado.
- Workflow de renderização `46651078966`, no commit `93531ff` (01/12/2026): importação dos recursos, registro das classes, captura das cenas reais de Aurelia e Clareira e publicação do artefato `captura-real-ascensao-do-soberano` concluídos com sucesso. O artefato fica disponível até 08/12/2026. [Execução de renderização](https://github.com/felipeaguiar2345678-a11y/Ascens-o-RPG-multijogador/actions/runs/46651078966).
- Essas evidências comprovam validação automatizada no commit indicado; não comprovam Firebase real, dispositivos físicos, hospedagem pública ou restauração de backup em produção.

## Monitoramento da infraestrutura externa

Foi criado `.github/workflows/verificar-cloudflare.yml`, com execução manual e agendamento diário, para consultar `GET /health` sem modificar a produção. A execução `46665529421` confirmou `status: online`, `worldStorageConfigured: true`, `worldStorageSchemaReady: true` e `worldStorageReady: true` em 01/12/2026 às 14:16:45Z. Isso comprova a prontidão pública do Worker e do D1 naquele momento. O workflow é somente leitura e não publica o Worker nem altera o D1.

## Critérios para declarar a etapa concluída

1. O workflow Godot da branch `main` termina com sucesso em todos os testes.
2. A configuração Firebase real é aplicada fora do Git e o login por e-mail/senha é validado.
3. O Worker/D1 e os segredos do host são configurados sem expor credenciais ao cliente.
4. Um servidor dedicado real inicia com lease válida e porta UDP 2456 acessível.
5. Dois ou mais dispositivos entram no mesmo mundo e confirmam movimento/snapshots em tempo real.
6. Em dispositivos reais são verificados: criação/entrada por código, Ally, troca, PvP, combate cooperativo, desconexão, reconexão e persistência após reinício.
7. Backups e restauração do volume persistente são verificados.

## Limites conhecidos

- O teste ENet atual usa transporte ENet e RPCs reais entre dois clientes independentes no mesmo processo, mas isola Firebase/D1 no fixture. Na reconexão, o teste prepara manualmente a sessão autenticada do UID para verificar a restauração da Ally; portanto, não comprova login Firebase real nem a recuperação ponta a ponta após uma queda de rede em dispositivos externos.
- O teste de Ally entre salas verifica a separação das salas técnicas e o estado global da Ally; não substitui a validação com dispositivos físicos.
- A captura de Aurelia/Clareira confirma que as cenas reais renderizam no pipeline CI, mas não substitui inspeção visual e jogabilidade em aparelho Android.
- O repositório não publica nem contrata hospedagem. O endereço público, firewall UDP e credenciais Cloudflare/Firebase dependem da configuração da conta do responsável.
- Não habilitar múltiplas instâncias independentes enquanto o armazenamento local dos repositórios ainda existir.
- Não gerar APK de teste como critério intermediário; a exportação Android permanece para o fim da Mini Versão Completa.


- O teste `teste_configuracao_firebase.gd` agora cobre respostas `accounts:lookup`: extração de UID, ausência de usuários/UID, conta desativada e formato inválido. A validação foi extraída para helper puro, sem exigir credenciais reais ou rede.


- CI #1825, execução `46653604843`, commit `bfe3704` (01/12/2026): sucesso integral nas 13 etapas, incluindo importação Godot 4.7.2, compilação dos scripts críticos, todos os testes automatizados, validação de lease, dry-run do Worker sem publicação, API de persistência global e imagens do servidor dedicado AMD64/ARM64. [Execução #1825](https://github.com/felipeaguiar2345678-a11y/Ascens-o-RPG-multijogador/actions/runs/46653604843).
- Renderização #201, execução `46653604692`, no mesmo commit `bfe3704`: sucesso na captura das cenas reais do mundo. [Execução de renderização #201](https://github.com/felipeaguiar2345678-a11y/Ascens-o-RPG-multijogador/actions/runs/46653604692).
- O commit `bfe3704` adiciona revalidação da identidade/geração da sessão após cada confirmação assíncrona no D1 durante entrada e recuperação de sala, evitando que uma conexão antiga prossiga após reutilização do `peer_id`.
