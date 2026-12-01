# Convites e formação de Ally

## Fluxo implementado

- O jogador toca no avatar remoto e abre o menu contextual.
- A opção **Convidar para Ally** envia somente o peer de destino; o cliente não envia UID nem posição.
- O servidor resolve as identidades pelas sessões autenticadas e valida que os dois personagens estão no mundo, fora de combate e a até 150 unidades.
- A formação da Ally é global: os jogadores podem estar em salas cooperativas diferentes. A associação de Ally não altera automaticamente a sala nem o encontro cooperativo de cada jogador.
- Cada convite expira em 30 segundos e o jogador convidado precisa aceitar explicitamente.
- Uma Ally comporta até quatro integrantes. O servidor controla a associação entre UID e Ally e publica apenas os membros conectados.
- Ao aceitar convite, o servidor revalida conexão, distância, estado de combate, associação do remetente e limite de membros. O convite registra a Ally de origem no envio; se o remetente sair, trocar de Ally ou apresentar vínculos inconsistentes antes da aceitação, o convite antigo é recusado.
- Os dados públicos da Ally não expõem UID de conta; cada cliente recebe nome, peer conectado e indicação de liderança.
- A composição é persistida no documento global D1, com revisão otimista, e restaurada quando o servidor inicia. O arquivo local funciona como espelho/migração.
- Um convite pendente por destinatário e intervalo mínimo de 2,5 segundos por remetente reduzem spam.
- Convites são removidos ao expirar ou quando uma das contas desconecta. A composição da Ally permanece persistida durante a desconexão; ao voltar, o membro pode reaparecer na lista conectada.

## Integração com a incursão mundial

- A Serpente do Mundo possui estado e vida globais, compartilhados entre as salas.
- Para entrar na incursão, o jogador precisa estar autenticado, presente no mundo e pertencer a uma Ally ativa e consistente.
- A verificação exige que o UID conste na lista de membros e que a Ally respeite o limite de dois a quatro integrantes.
- A participação na incursão não depende de todos os membros estarem na mesma sala cooperativa.
- Encontros comuns continuam usando as regras próprias de sala; Ally global não funde automaticamente salas ou progressos de aventura.

## Limites desta entrega

- Na revisão `6655daed`, o workflow `Validar projeto Godot` terminou com sucesso: importação, compilação dos scripts críticos, suíte automatizada, validações de persistência/Worker e imagens do servidor AMD64/ARM64.
- Testes automatizados cobrem snapshots sem UIDs, expiração/cancelamento, Ally completa, membros duplicados, vínculos reversos ausentes/divergentes, invalidação após saída/troca de Ally e a separação entre salas técnicas. O teste de salas ainda é simulado: não comprova os RPCs de convite/aceitação em tráfego ENet. O fluxo completo com dois clientes reais continua pendente.
- Não declarar o multiplayer ponta a ponta concluído apenas pela compilação ou pelos testes unitários.

## Roteiro de validação manual

1. Entrar com duas contas próximas, mesmo que estejam em salas cooperativas diferentes.
2. Tocar no avatar remoto e enviar convite.
3. Confirmar que o outro cliente recebe o diálogo com o nome do remetente.
4. Aceitar e confirmar que os dois recebem o estado global da Ally.
5. Repetir com recusa, distância acima de 150, combate ativo e convite expirado.
6. Testar remetente que sai da Ally ou troca de grupo antes da aceitação; o convite antigo deve ser recusado.
7. Tentar convidar um quinto integrante e confirmar o limite de quatro.
8. Desconectar um membro, reconectar e conferir a composição persistida e a lista de membros conectados.
9. Com Ally ativa, entrar na incursão mundial em clientes que estejam em salas diferentes e conferir a mesma vida global.
10. Confirmar que jogador sem Ally ou com associação inconsistente não consegue entrar na incursão.
