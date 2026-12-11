# Bibliotecas de animação Quaternius — Standard

**Estado:** arquivos Standard importados no repositório; retarget e integração no personagem ainda pendentes.

## Conteúdo instalado

- Universal Animation Library Standard: 43 clipes.
- Universal Animation Library 2 Standard: 43 clipes complementares.
- Total: 86 clipes (85 nomes distintos; A_TPose aparece nas duas bibliotecas), cada biblioteca com exportação in-place e Root Motion.
- Rig humanoide: 65 juntas nomeadas.
- Mannequin_F.glb: referência de malha/rig feminina incluída no pacote 2; não contém animações próprias.
- Licença: CC0-1.0. Os arquivos de licença e README foram mantidos junto aos assets.

Diretórios:

- godot/assets/animations/quaternius/ual1/
- godot/assets/animations/quaternius/ual2/
- Inventário técnico: godot/assets/animations/quaternius/manifest.json
- Nomes e categorias: godot/assets/animations/quaternius/catalogo_animacoes.json

## Categorias relevantes para o jogo

**Combate com espada:** Sword_Attack, Sword_Regular_A/B/C, Sword_Regular_Combo, Sword_Heavy_Combo, Sword_Block e Sword_Dash.

**Combate corporal:** Punch_Jab, Punch_Cross, Melee_Hook e recuperação do golpe.

**Defesa e reações:** escudo, bloqueio, quebra de escudo, impacto no peito/cabeça e knockback.

**Magia:** entrada, estado de concentração, disparo e saída de magia.

**Movimentação:** caminhada, corrida, sprint, agachamento, salto, natação, rolamento, escalada e deslize.

**Mundo e ofícios:** interação, abrir baú, consumir item, colher, plantar, regar, cortar madeira e reparar.

**Social:** conversa, sentar, gestos e dança.

## Regra de sincronização

A variante **in-place** é a padrão para o movimento normal, porque o servidor controla posição e velocidade. A variante **Root Motion** fica disponível para ações específicas, mas só deve ser ativada quando o deslocamento resultante for validado e replicado pelo servidor. Não executar as duas variantes ao mesmo tempo.

## Limites desta etapa

A auditoria confirmou que cada GLB de animações contém 43 clipes, skin e 65 juntas humanoides. Isso confirma a integridade estrutural e a leitura dos dados glTF; não confirma ainda retarget perfeito, qualidade visual em todos os modelos, nem sincronização em dois clientes.

Próximos passos: importar as cenas no Godot 4.7.2, validar AnimationPlayer, comparar pose e orientação do rig com o humanoide escolhido, configurar AnimationTree e então ligar locomoção, ataques, defesa, dano e morte ao controlador do jogador e ao sistema de combate compartilhado.
