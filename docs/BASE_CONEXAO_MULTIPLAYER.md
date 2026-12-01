# Base de conexão multiplayer — Godot

## Decisão desta etapa

O projeto usa transporte ENet por meio de `ENetMultiplayerPeer` e a API multiplayer de alto nível do Godot.

- O cliente Android conecta a um servidor dedicado.
- O servidor é a autoridade do estado do mundo e das operações sociais.
- A conexão usa UDP/ENet; a porta padrão inicial documentada é 2456, configurável.
- O singleton `RedeMultiplayer` gerencia conexão, estado e sinais de presença.
- A entrada no mundo exige autenticação Firebase validada no servidor.

## Autenticação e ciclo da sessão

- Cadastro/login por e-mail e senha usam os endpoints HTTPS oficiais do Firebase Authentication.
- O cliente mantém ID token e refresh token somente em memória; senha e tokens não são gravados em arquivo.
- O cliente agenda a renovação do ID token e do refresh token antes do vencimento. O novo ID token é revalidado pelo servidor para o mesmo UID e geração de sessão ativa.
- O servidor valida o ID token com `accounts:lookup`, obtém o UID diretamente da resposta Firebase e rejeita conta inexistente/desativada ou UID já conectado.
- A sessão autenticada carrega o perfil persistente por UID, restaura Ally e sala conforme a intenção de entrada e só então publica a presença do personagem.
- A Ally permanece associada aos UIDs quando um membro desconecta; ao autenticar novamente, o servidor publica o snapshot atualizado para o novo peer.
- Fechar o aplicativo encerra a sessão local: como os tokens não são persistidos, o jogador precisa entrar novamente. Reconexão automática após encerramento do app não está implementada.

Consulte `docs/AUTENTICACAO_FIREBASE_GODOT.md` para configuração e limitações do Firebase.

## Evidência automatizada atual

- A suíte Godot inclui validação de sessão, invalidação de callbacks antigos e proteção contra reutilização de `peer_id`.
- O teste de integração ENet cria um servidor e dois clientes no mesmo processo e exercita RPCs sociais, desconexão e restauração do snapshot Ally com novo peer.
- O fixture ENet isola Firebase/D1; portanto, esse teste não comprova autenticação Firebase real, nem reconexão ponta a ponta em aparelhos externos.
- O workflow Godot #1788, no commit `f70b355`, passou com a suíte automatizada, compilação/importação Godot 4.7.2 e validações de persistência/infraestrutura.
- A captura CI #166 renderizou as cenas reais de Aurelia e Clareira.

## Limites e próximos gates

A implementação de autenticação e renovação está no código, mas precisa de teste real com o provedor E-mail/senha habilitado no Firebase. Ainda faltam:
- validar login/cadastro Firebase com credenciais de teste reais;
- iniciar servidor dedicado real com lease D1 ativa e UDP 2456 acessível;
- validar em dois ou mais dispositivos o login, entrada no mesmo mundo, movimento e snapshots;
- verificar em aparelhos reais Ally, troca, PvP, combate cooperativo, desconexão, reconexão e persistência após reinício;
- testar backup e restauração do volume persistente.

Não tratar `iniciar_servidor()` como servidor de produção. Ele existe para testes técnicos locais. A conclusão do multiplayer depende dos critérios em `docs/GATE_CONCLUSAO_MULTIPLAYER.md`.

## Segurança e custos

Nunca aceitar do cliente valores finais de dano, vida, itens, moedas, recompensas ou estado do chefe mundial. O cliente envia intenções; o servidor valida e calcula os resultados.

Nenhuma hospedagem, API paga, Cloud Function paga ou outro serviço com cobrança foi ativado. Antes de escolher infraestrutura pública, comparar opções gratuitas/open-source, limites, segurança, disponibilidade e custos, e pedir aprovação explícita para qualquer opção paga.
