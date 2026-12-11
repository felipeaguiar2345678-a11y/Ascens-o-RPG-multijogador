# Ascensão do Soberano

Projeto ativo do RPG 2D online, atualmente em migração e desenvolvimento com **Godot 4.7.2**.

## Projeto ativo

- Projeto Godot em `godot/`.
- Cena inicial: `godot/scenes/conexao_multiplayer.tscn`.
- Renderização compatível com dispositivos móveis usando GL Compatibility.
- Rede ENet e autenticação de conta Firebase validadas pelo servidor.
- Mundo compartilhado com jogadores, criaturas persistentes, ecologia, ciclo celeste e eventos globais.
- Combate, inventário, equipamentos, companheiros e recompensas processados por lógica autoritativa do servidor.
- Salas cooperativas com aventura narrativa compartilhada; a sala não usa mapa espacial próprio.

## Missões opcionais do mundo

As missões são oportunidades narrativas, não uma trilha obrigatória. O jogador pode explorar o mundo sem aceitar missões.

- NPCs podem apresentar ofertas próprias; o jogador pode aceitar ou recusar.
- Missões aceitas podem ser abandonadas quando permitido e entregues ao NPC responsável após os objetivos serem concluídos.
- O servidor valida identidade, proximidade do NPC, vínculo da missão e estado dos objetivos.
- Derrotas de criaturas só avançam objetivos depois da vitória confirmada pelo motor de combate.
- O catálogo de ofertas do mundo é salvo em `user://dados/ofertas_missoes_mundo.json` e recarregado quando o serviço do servidor é recriado.
- O painel de viajante já consulta ofertas e progresso. **O catálogo ainda não contém uma missão autoral registrada para ela**, portanto a lista pode aparecer vazia. Nenhuma missão fictícia foi inserida para preencher a interface.
- Visitas à Clareira Inicial, fogueira, placa, abrigos e área de viajante são detectadas pelo servidor a partir de posições de movimento já validadas; há proteção contra repetição contínua do mesmo ponto.
- Coleta de recursos ainda não possui uma interação de colheita do jogador conectada ao inventário; por isso, objetivos de coleta continuam sem evento de progresso até existir essa mecânica real.

## Validação

O fluxo de integração contínua está em `.github/workflows/validar-godot.yml`. O workflow legado de correção do pacote Android/Kotlin foi removido para não confundir a validação do projeto Godot. Ele instala Godot 4.7.2, importa o projeto, inicia uma execução headless e roda os scripts em `godot/tests/teste_*.gd`.

Para validar localmente com Godot 4.7.2:

```bash
godot --headless --editor --path godot --quit
godot --headless --path godot --quit-after 5

for arquivo in godot/tests/teste_*.gd; do
  godot --headless --path godot --script "res://tests/$(basename "$arquivo")"
done
```

## Estado da entrega

- O projeto Godot está em desenvolvimento; os sistemas descritos acima não significam que o jogo esteja finalizado.
- A validação automatizada mais recente deve ser conferida na aba **Actions** antes de considerar uma alteração aprovada.
- **APK ainda não é a etapa atual.** A exportação Android fica para depois da estabilização e validação do projeto.
- Não há geração de criaturas por IA externa ativa neste código apenas por existir catálogo/ecologia; qualquer integração paga ou que exija chave/API precisa de aprovação explícita antes de ser adicionada.

## Multiplayer — recursos sociais e PvP

- Allys persistentes no disco do servidor, com liderança e saída voluntária.
- Trocas bilaterais de itens com aceitação explícita, validação de inventário e gravação conjunta dos perfis.
- Duelos PvP por turnos, com convite/aceitação, validação de proximidade e sala, ações calculadas pelo servidor e liquidação única de 20% do valor da carteira comum do derrotado.
- A carteira atualmente possui Bronzhar, Ferrak, Auréon, Diamyr e Jaderys; Ankhar ainda não está integrado ao repositório monetário.
- O servidor dedicado limita a capacidade configurada a 40 jogadores. O compose publica UDP 2456 e mantém caches/espelhos locais em volume.
- **Ainda pendente:** iniciar uma instância real em VPS/host, configurar DNS/firewall, validar autenticação Firebase no servidor público e testar dois aparelhos simultâneos. A prontidão pública do Worker/D1 foi confirmada pelo health check `46665529421`; os estados compartilhados integrados usam D1 como fonte autoritativa, enquanto caches e repositórios ainda não migrados permanecem no volume local. Não há descoberta automática de servidor.

Consulte `docs/HOSPEDAGEM_SERVIDOR_PUBLICO.md` para preparar uma instância única do mundo. Não execute várias instâncias independentes: partes ainda dependem do volume local e a operação multi-host não foi validada.

## Estrutura principal

- `godot/scripts/`: sistemas de jogo, rede e serviços do servidor.
- `godot/scenes/`: cenas do jogo.
- `godot/tests/`: testes automatizados.
- `.github/workflows/validar-godot.yml`: validação contínua do Godot.
