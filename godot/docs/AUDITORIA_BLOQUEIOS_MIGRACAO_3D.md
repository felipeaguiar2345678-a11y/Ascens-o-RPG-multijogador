# Auditoria técnica — bloqueios para a migração 3D

**Data:** 2026-12-11  
**Branch auditada:** `reconstrucao-3d`  
**Escopo:** projeto Godot, piloto visual, ponte de atores e singleton de rede.  
**Status:** diagnóstico de código; nenhuma migração de gameplay foi declarada concluída.

## Resultado executivo

O repositório contém cenário e recursos 3D, mas a simulação principal ainda é 2D. O piloto de clareira não pode ser promovido diretamente a mundo final: ele renderiza atores 2D em 3D e usa uma câmera ortográfica fixa. A migração precisa começar pela definição do contrato espacial e pela separação entre estado autoritativo, apresentação e compatibilidade temporária.

## Evidências verificadas

### 1. Projeto ainda inicializa a experiência 2D

Arquivo: `godot/project.godot`

- Cena principal: `res://scenes/conexao_multiplayer.tscn`.
- Descrição do projeto: RPG 2D exclusivamente online.
- Stretch mode: `canvas_items`.

A cena de conexão é apenas um nó raiz `Node2D` com script; não é ainda uma cena principal de mundo 3D jogável.

### 2. Piloto 3D usa projeção ortográfica fixa

Arquivo: `godot/scripts/prototipo_clareira_25d.gd`

- A câmera é criada como `Camera3D`.
- A projeção é `Camera3D.PROJECTION_ORTHOGONAL`.
- O tamanho ortográfico é fixado em `38.0`.
- A posição é fixada em `Vector3(0.0, 23.0, 24.0)`.
- A atualização reposiciona a câmera no mesmo offset e executa `look_at` para o personagem.
- Não foi encontrado nesse arquivo um controlador de entrada para rotação, inclinação ou zoom independentes.

Isso não corresponde à câmera de terceira pessoa de Toram solicitada. Não alterar apenas o offset e chamar isso de câmera Toram.

### 3. Jogador e criaturas do piloto continuam sendo atores 2D

Arquivo: `godot/scripts/prototipo_clareira_25d.gd`

- O jogador de origem é armazenado como `Node2D`.
- O avatar é instanciado como `Node2D` dentro de `SubViewport`.
- Jogadores remotos são recebidos como `Node2D` e convertidos em textura de viewport.
- Criaturas persistentes também partem de origem `Node2D` e viewport.
- O visual 3D recebe a textura do viewport como sprite/placa no mundo.

Arquivo: `godot/scripts/ponte_atores_25d.gd`

- A API de registro recebe `origem_2d: Node2D`.
- A posição é lida como `Vector2`.
- A conversão usa `mundo_2d_para_local_3d`.
- A ponte declara explicitamente que não altera velocidade, colisão, posição de rede nem estado dos atores de origem.

A ponte é apresentação provisória, não física ou simulação 3D.

### 4. Rede continua expondo coordenadas 2D

Arquivo: `godot/scripts/rede_multiplayer.gd`

As interfaces públicas incluem sinais com `posicao: Vector2`, como entrada de jogador e atualização de posição. O singleton também concentra serviços de persistência, ecologia, fauna, criaturas, missões, recursos e estado do mundo.

A migração deve mapear cada consumidor espacial antes de trocar esses contratos. Não substituir em massa `Vector2` por `Vector3`: há muitos dados 2D legítimos (UI, direção planar, mapas, cálculos locais) e o formato persistido precisa de versão e migração explícitas.

## Arquitetura-alvo — sequência segura

1. **Inventário espacial:** classificar cada campo como posição 3D, direção, velocidade, coordenada de mapa/UI, distância/alcance, área ou dado não espacial.
2. **Contrato 3D versionado:** definir e documentar unidades, eixos, origem, orientação, escala, precisão, versão do snapshot e compatibilidade de leitura dos dados antigos.
3. **Servidor autoritativo:** introduzir estado espacial 3D validado no servidor, incluindo posição, orientação, velocidade/estado de movimento e região. Validar limites, colisões e transições de região no servidor.
4. **Migração de persistência:** ler documentos legados sem reinterpretar silenciosamente coordenadas 2D como coordenadas 3D. Migrar com versão, backup lógico e idempotência.
5. **Cliente 3D real:** jogador `CharacterBody3D`, colisões 3D, animação esquelética 3D, navegação e terreno 3D. A autoridade não pode depender do cliente.
6. **Câmera Toram:** `Camera3D` em perspectiva, terceira pessoa, pivô/orbitador com yaw e pitch independentes, zoom, limites configuráveis, suavização, colisão por teste de forma/raio e modo de visualização livre. Os gestos móveis devem ser separados do joystick, alvo, habilidades e HUD.
7. **Entidades compartilhadas:** criaturas e NPCs como entidades 3D reais, com o mesmo modelo/rig/animação no mundo e no combate.
8. **Multiplayer:** interpolação de snapshots, reconciliação de movimento, relevância por região, validação de teleporte e reconexão com estado espacial consistente.
9. **Regressão:** testar inventário, equipamento, combate cooperativo no mundo, fauna, recursos, missões, ciclo celeste, persistência e reconexão.
10. **Retirada do legado:** remover ponte 2D e contratos antigos somente após nenhum fluxo ativo depender deles e todos os testes de regressão passarem.

## Decisões técnicas que não devem ser tomadas às cegas

- Não assumir que o eixo vertical do mundo atual é o eixo Y sem confirmar os modelos, importações, física e navegação.
- Não converter automaticamente cada `Vector2(x, y)` em `Vector3(x, 0, y)` sem classificar o campo.
- Não migrar persistência global em uma única alteração sem compatibilidade entre versões de servidor.
- Não definir FOV, distância, pitch ou sensibilidade como “valores oficiais de Toram”: as referências oficiais consultadas confirmam controles independentes, mas não publicam os números internos.
- Não apagar LODs, fontes Blender, assets legados ou sistemas de domínio durante a migração.

## Critérios de aceite para encerrar a fase de arquitetura

- [ ] Cena principal de mundo 3D, sem ator 2D oculto em SubViewport.
- [ ] Movimento, colisão, altura e orientação 3D autoritativos.
- [ ] Câmera de terceira pessoa em perspectiva, com yaw, pitch e zoom independentes.
- [ ] Colisão da câmera em interiores, árvores, paredes e terreno.
- [ ] Controles móveis sem conflito com joystick e HUD.
- [ ] Dois clientes sincronizados no mesmo mundo 3D.
- [ ] Criatura 3D e combate cooperativo testados no mundo compartilhado.
- [ ] Persistência, reconexão e leitura de dados legados testadas.
- [ ] Regressão dos sistemas de domínio aprovada.

## Limites desta auditoria

Esta alteração registra evidências e sequência de migração. Não implementa ainda movimento 3D, câmera final, protocolo de rede novo ou migração de banco. Não gera APK, não publica produção e não remove arquivos.
