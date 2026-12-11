# Migração do multiplayer para autoridade espacial 3D

## Estado verificado na branch `reconstrucao-3d`

Este documento registra a fronteira real entre o piloto 2.5D e o multiplayer legado. Não declara a migração concluída.

- `godot/scripts/3d/jogador_3d.gd` movimenta um `CharacterBody3D`, cria snapshots pelo contrato espacial e, no envio periódico atual, ainda chama `enviar_posicao_jogador(Vector2)` por meio de `AdaptadorCoordenadas3D.mundo_3d_para_2d()`.
- `godot/scripts/rede_multiplayer.gd` mantém presença em `_jogadores_no_mundo: Dictionary` com posições `Vector2`. A entrada inicial, os sinais de entrada/atualização e o RPC `solicitar_atualizacao_posicao(Vector2)` também usam o formato legado.
- O servidor mede o intervalo com seu relógio monotônico, verifica sessão/combate, valida velocidade e limites por `SISTEMA_VALIDACAO_MOVIMENTO`, verifica o trajeto por `SISTEMA_COLISOES_MUNDO` e devolve a última posição confirmada.
- `ContratoEspacial3D` já define snapshots versionados com região, posição XYZ, rotação, velocidade e estado no chão. `ValidacaoMovimento3D` e `SistemaValidacaoMovimento3D` são validadores geométricos isolados; nenhum deles está ligado ao RPC de movimento do servidor.
- A maior parte dos sistemas de mundo ainda consome `Vector2`: fauna, encontros, visitas a locais, trocas, PvP, Ally, colisões e pontos seguros. Converter o eixo vertical 3D diretamente no segundo eixo legado seria incorreto.

## Decisão de arquitetura

A migração deve ser aditiva e por etapas. O servidor continua sendo a única autoridade de posição; o cliente pode prever movimento para resposta imediata, mas não confirma a própria posição.

O snapshot espacial v1 mantém este formato:

- `schema_version`: versão inteira do contrato.
- `region_id`: identificador da região carregada e autorizada.
- `position`: vetor serializado `[x, y, z]`, em metros do mundo 3D.
- `rotation_y`: rotação horizontal.
- `velocity`: vetor `[x, y, z]`; serve apenas para plausibilidade, nunca para conceder velocidade.
- `grounded`: estado informado pelo cliente, também sujeito a validação do servidor.

O servidor deve manter a posição 3D confirmada separada da projeção 2D de compatibilidade. A projeção para sistemas antigos deve ser explícita e centralizada em um adaptador; a altura `y` nunca pode ser confundida com a coordenada planar legada.

## Sequência obrigatória de integração

1. **Estado espacial por peer:** adicionar um registro autoritativo por sessão contendo posição 3D, região, rotação, velocidade derivada/validada pelo servidor e instante monotônico da última confirmação. Limpar esse estado junto com a presença e a geração de sessão do peer.
2. **Entrada e reaparecimento:** definir spawn 3D por região e migrar entrada inicial, reconexão e ponto de renascimento. Enquanto houver consumidores 2D, calcular uma projeção planar derivada do spawn 3D, sem persistir altura no campo legado `y`.
3. **RPC espacial:** adicionar um RPC versionado, separado do RPC legado, com canal `unreliable_ordered`. Rejeitar pacote sem sessão autenticada, região não autorizada, esquema desconhecido, valores não finitos, intervalo inválido, limites excedidos, velocidade impossível ou teleporte. O tempo aceito vem do relógio do servidor; limitar o crédito temporal para impedir acumulação durante desconexões.
4. **Autoridade e correção:** só depois da validação atualizar o estado 3D confirmado e retransmitir o snapshot aceito. Pacotes recusados recebem a última posição 3D confirmada. Não usar posição, velocidade ou região do cliente como autorização.
5. **Compatibilidade dos sistemas existentes:** expor uma projeção planar calculada a partir do estado 3D confirmado e migrar, um por um, colisões, fauna, interações, combate, trocas, PvP, Ally, visitas e persistência. Para cada sistema, decidir explicitamente se a distância deve ser planar ou tridimensional.
6. **Persistência e migração de dados:** introduzir campos versionados para posição 3D e região. Ler perfis antigos usando o adaptador de spawn/conversão documentado; não sobrescrever os campos antigos até que todos os leitores e escritores estejam migrados e haja caminho de rollback.
7. **Remoção do legado:** retirar o RPC `Vector2` somente quando nenhum cliente suportado ou sistema do servidor depender dele. Não remover adaptadores antes da migração dos consumidores.
8. **Validação de rede real:** testar dois ou mais clientes, latência/jitter, reconexão com reutilização de peer, troca de região, teleporte, salto/queda, combate que bloqueia movimento, persistência e espectadores no mundo compartilhado.

## Critérios de aceite

- A posição 3D confirmada nunca é substituída por uma posição prevista pelo cliente.
- O eixo vertical é independente das coordenadas planares.
- Cada peer tem estado espacial vinculado a UID e geração de sessão; callbacks atrasados não podem atualizar uma sessão nova.
- Região e limites são validados no servidor, inclusive em transições entre regiões.
- O estado de combate bloqueia movimento no mesmo ponto autoritativo já usado pelo multiplayer.
- Sistemas legados recebem somente uma projeção planar derivada do estado confirmado.
- Entrada inicial, reconexão, reaparecimento e persistência não perdem altura/região.
- Os testes automatizados passam e a sincronização é exercitada em rede com múltiplos clientes.

## Bloqueios conhecidos

A validação 3D existente ainda não cobre, por si só, colisões autoritativas com terreno, obstáculos dinâmicos, rampas, degraus, plataformas e mudanças de região. Também não substitui uma simulação física no servidor. Esses recursos precisam de regras próprias antes de tratar o movimento 3D como seguro para recompensas, economia ou PvP.

A execução headless do Godot 4.7.2 no GitHub Actions é necessária para validar sintaxe e testes. O ambiente desta auditoria não executou o motor localmente; portanto, nenhum resultado de execução Godot é afirmado aqui.
