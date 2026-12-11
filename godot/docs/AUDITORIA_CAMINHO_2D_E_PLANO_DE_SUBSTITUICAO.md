# Auditoria de remoção do gameplay 2D — estado da branch

Auditoria estática da branch `reconstrucao-3d`, commit-base `e4cfe4be7f5b789c01310b1b9e92ce7512dd7cfe`.

## Resultado executivo

**A remoção definitiva ainda não aconteceu.** O caminho normal do jogador autenticado continua chegando ao mundo antigo 2D. A reconstrução 3D existe como cena/protótipo separado e ainda não substitui o fluxo principal.

## Caminho de inicialização confirmado

1. `godot/project.godot` define `res://scenes/conexao_multiplayer.tscn` como cena principal.
2. `conexao_multiplayer.tscn` abre a interface de autenticação.
3. `godot/scripts/conexao_multiplayer.gd` encaminha o jogador autenticado para `res://scenes/criacao_personagem.tscn`.
4. `godot/scripts/criacao_personagem.gd`, em `_entrar_no_mundo_principal()`, carrega `res://scenes/mundo_principal.tscn`.
5. `mundo_principal.tscn` tem raiz `Node2D` e instancia `apresentacao_mundo_25d.tscn`, que é uma apresentação 2.5D sobre o mundo legado, não a cena espacial `mundo_3d.tscn`.

Portanto, o jogo principal ainda não entra no mundo 3D autônomo.

## Evidências de gameplay 2D ainda ativo

- `godot/scripts/mundo_principal.gd` estende `Node2D`, instancia `jogador.tscn` como `CharacterBody2D` e usa `mapa_tiled_runtime.gd`.
- O mundo antigo ainda concentra lógica de exploração, interações, NPCs, coleta, oficinas, comércio, interfaces e eventos.
- `godot/scripts/criacao_personagem.gd` exige que a prévia seja `Node2D` e depois troca para `mundo_principal.tscn`.
- `godot/scripts/3d/mundo_3d.gd` é uma fundação 3D independente: cria ambiente, terreno, vegetação e jogador, mas ainda não contém integração dos sistemas completos do MMORPG.
- `godot/scripts/3d/jogador_3d.gd` usa `CharacterBody3D`, mas recebe entrada virtual `Vector2` (adequada para joystick de interface) e ainda sincroniza posição convertendo `global_position` para `Vector2` no RPC legado.
- `godot/project.godot` usa `canvas_items` como modo de stretch; isso pode continuar adequado à interface, mas deve ser revisado para a composição final de viewport 3D e HUD.

## Classificação de dependências

| Grupo | Estado | Ação necessária |
|---|---|---|
| Login e autenticação | Interface 2D legítima | Preservar; redirecionar para o novo fluxo do mundo |
| Criação de personagem | Interface 2D legítima, prévia/cena acoplada a 2D | Preservar regras e controles; substituir a prévia por personagem 3D |
| `mundo_principal.tscn` / `mundo_principal.gd` | Gameplay 2D ativo | Reimplementar sistemas no mundo 3D; depois retirar cena/script |
| `jogador.tscn` / `jogador.gd` | Gameplay 2D ativo | Migrar movimento, visual, animação, colisão e integração de rede para 3D |
| `mapa_tiled_runtime.gd` e assets de bioma 2D | Conteúdo do mapa antigo | Substituir por terreno, biomas, malhas, vegetação e construções 3D |
| `mundo_3d.tscn` | Fundação/protótipo 3D | Evoluir para cena de mundo real com regiões, sistemas e apresentação |
| `interface_*.gd`, `Control`, `CanvasLayer` | Interface 2D | Preservar e adaptar para ler o estado do mundo 3D |
| `rede_multiplayer.gd` e persistência | Híbrido/legado | Fazer posição 3D autoritativa; migrar consumidores; remover protocolo antigo no fim |

## Ordem de execução obrigatória

### Fase A — Tornar o mundo 3D o destino real
- Construir uma cena raiz 3D de mundo que seja a única cena de gameplay.
- Integrar nela o jogador 3D, câmera, controles móveis, HUD e ciclo ambiental.
- Ligar login e criação de personagem a essa cena, mantendo a criação e a prévia visual em 3D.
- Não simplesmente trocar o caminho para o protótipo vazio: primeiro assegurar controles, perfil visual, estado da sessão, desconexão e erros.

### Fase B — Migrar sistemas do mundo
- Portar interações, NPCs, lojas, oficina, coleta, missões, criaturas, mimicos, companheiros, eventos celestes e Serpente do Mundo para atores/espaciais 3D.
- Substituir mapa Tiled por regiões 3D com limites, spawn, streaming e navegação.
- Manter HUD e menus em 2D como interface, sem entidades de gameplay 2D.

### Fase C — Multiplayer e persistência
- Adotar posição XYZ/região como fonte de verdade autoritativa.
- Migrar entrada, spawn, movimento, colisões, fauna, encontros, combate, PvP, Ally, trocas e visitas.
- Preservar migração de dados antigos apenas como importação pontual, nunca como runtime de gameplay.

### Fase D — Remoção
- Desconectar e remover o caminho jogável `mundo_principal.tscn` / `mundo_principal.gd`.
- Remover `jogador.tscn`, `jogador.gd`, mapa Tiled e recursos 2D exclusivos depois de migrar e validar seus sistemas/conteúdo.
- Remover RPCs, adaptadores e persistência 2D depois de migrar todos os consumidores.
- Atualizar testes e pipeline para falhar caso uma cena de gameplay antiga volte a ser referenciada pelo fluxo principal.

## Regra de segurança da migração

Não apagar em lote arquivos 2D antes de identificar dependências e reaproveitar regras de jogo. A meta é apagar o **gameplay** 2D, não perder sistemas, conteúdo, progressão ou dados úteis. UI 2D é permitida. Nenhuma etapa autoriza APK ou publicação em produção.
