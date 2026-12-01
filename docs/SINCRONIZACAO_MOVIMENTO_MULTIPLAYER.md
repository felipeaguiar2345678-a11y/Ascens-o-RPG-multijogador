# Sincronização inicial de movimento multiplayer

## Implementado

- O cliente envia sua posição ao servidor em intervalos de aproximadamente 100 ms.
- O servidor verifica a sessão autenticada e a presença do peer no mundo, limita a posição aos limites do mapa e aplica a borda circular do mundo quando configurada.
- O servidor mede o tempo usando seu próprio relógio monotônico, rejeita pacotes recebidos com intervalo inferior a 35 ms e calcula a distância permitida conforme o tempo decorrido e a velocidade-base de 165 px/s, com tolerância inicial para variações de rede.
- Pacotes fora dos limites, com deslocamento excessivo ou que atravessem obstáculos do cenário são rejeitados; o servidor envia a última posição aceita ao cliente. A colisão autoritativa percorre o trajeto em amostras de 5 px e considera árvores, abrigos, fogueira, placa, rochas, estruturas, áreas destruídas e marcas temporárias de destruição.
- Posições aceitas são retransmitidas aos clientes.
- Após operações assíncronas de visita/persistência, o servidor revalida UID e geração da sessão antes de alterar o perfil ou retransmitir a posição. Se chegarem novos pacotes durante a espera, publica a posição aceita mais recente, evitando que uma coroutine antiga sobrescreva uma sessão reconectada.
- O cliente atualiza a posição dos jogadores remotos e corrige sua própria posição quando recebe confirmação/correção do servidor.
- O canal de posição usa RPC não confiável e ordenado, adequado para atualizações frequentes em que a posição mais recente substitui a anterior.

## Limites

Esta é uma barreira inicial contra spam e teletransporte grosseiro, não um sistema antitrapaça completo. O servidor já valida velocidade, limites e trajeto contra a geometria estática conhecida do mapa, mas ainda não usa navmesh/rotas completas nem valida todas as colisões dinâmicas (outros jogadores, criaturas e objetos móveis). A tolerância precisa ser calibrada com latência real e teste de carga. Ainda faltam interpolação visual dos jogadores remotos, predição e reconciliação mais robustas no cliente e testes com vários clientes em rede externa. Não usar esta etapa, isoladamente, como segurança suficiente para PvP, economia ou recompensas.

A tela inicial exige endereço e conexão ENet confirmada antes de carregar o mapa. O fluxo de cadastro/login por e-mail e senha usa Firebase Authentication; o cliente envia o ID token pelo ENet e o servidor valida o token diretamente no Firebase, obtendo o UID da resposta oficial antes de criar a presença. Isso confirma que a autenticação está implementada no código, mas ainda precisa de teste com o provedor E-mail/senha habilitado e credenciais reais. A exigência de endereço também não significa que exista servidor público: o host dedicado ainda precisa ser implantado e configurado.

O movimento local continua sendo preditivo simples no cliente; a posição aceita pelo servidor é retransmitida como confirmação/correção. O teste real exige dois clientes conectados ao mesmo servidor ENet acessível.

## Proteção de operações assíncronas por geração de sessão

A validação de sessão também é reaplicada depois de confirmações remotas que podem aguardar I/O. Atualizações de missão e de equipamento capturam UID e geração da sessão no início; após a espera, só atualizam o perfil em memória ou enviam RPC se o peer ainda representar exatamente a mesma sessão. Isso impede que uma resposta atrasada de uma conexão antiga publique dados para uma reconexão que reutilizou o mesmo identificador de peer.

## Proteção das operações assíncronas da Ally

As operações de saída e aceitação de convite capturam UID e geração de sessão antes de confirmar a persistência global. Depois do `await`, a alteração persistida é publicada aos membros atualmente conectados, mas respostas privadas só são enviadas se o peer ainda representar a mesma sessão autenticada. Assim, uma reconexão que reutilize o identificador de rede não recebe mensagens destinadas à conexão anterior.
