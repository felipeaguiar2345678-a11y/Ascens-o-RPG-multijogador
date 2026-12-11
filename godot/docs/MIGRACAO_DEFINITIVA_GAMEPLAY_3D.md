# Migração definitiva do gameplay para 3D

## Regra de aceite
O jogo não pode trocar para a cena 3D como experiência principal enquanto sistemas essenciais ainda dependerem de coordenadas, nós ou cenas 2D. A interface pode continuar em Control/CanvasLayer; o mundo, personagens, NPCs, criaturas, colisões, interação e combate devem ser espaciais 3D.

## Estado verificado na branch reconstrucao-3d
- `project.godot` inicia por `res://scenes/conexao_multiplayer.tscn`.
- O criador de personagem constrói a prévia do avatar em SubViewport 3D, mas `_entrar_no_mundo_principal()` ainda carrega `res://scenes/mundo_principal.tscn` e exige que a raiz seja Node2D.
- `mundo_principal.tscn` tem raiz Node2D e instancia `apresentacao_mundo_25d.tscn`.
- `mundo_3d.tscn` é uma cena separada e contém terreno procedural, ambiente, vegetação, jogador 3D e âncoras espaciais da fauna; não é a cena de jogo iniciada após a criação do personagem.
- O controlador JogadorMundo3D envia snapshots espaciais, enquanto a rede ainda mantém projeções legadas para consumidores não migrados.
- A integração de interiores 3D possui catálogo e carregador assíncrono, mas as oito cenas internas não existem no repositório e as portas ainda não foram instaladas na cidade 3D.

## Ordem obrigatória
1. **Mundo e jogador:** consolidar escala, navegação, câmera 2.5D, colisão, spawn e streaming regional no mundo 3D.
2. **Perfil e persistência:** manter criação de personagem, atributos, raça, aparência e posição sem conversão de gameplay para Vector2.
3. **Interações:** migrar NPCs, portas, coleta, baús, comerciantes e inventário para coordenadas 3D e validação autoritativa.
4. **Conteúdo:** migrar modelos de criaturas, comportamento, grupos, drops e persistência para cenas 3D.
5. **Combate:** executar combate compartilhado no mundo 3D, sem cenas/telas de batalha separadas.
6. **Cidade e interiores:** construir Aurélia, instalar portas e criar oito cenas internas independentes; cada área é carregada sob demanda.
7. **Corte legado:** alterar a rota pós-criação para a cena 3D somente após os testes integrados; então remover a rota de gameplay 2D, os mapas e adaptadores de gameplay que não tenham mais consumidores.

## Critérios antes do corte
- O fluxo login → criação → mundo termina em uma cena Node3D de jogo.
- Nenhum sistema de gameplay depende de Node2D, Sprite2D, TileMap/TileMapLayer, coordenadas Vector2 ou cenas de batalha 2D.
- UI 2D é permitida se estiver isolada em CanvasLayer/Control e consumir estado de gameplay 3D.
- Jogadores, NPCs, fauna, objetos interativos e combate são sincronizados no servidor por posição/região 3D.
- Entrar/sair de áreas mantém estado e posição; instâncias multiplayer são isoladas corretamente.
- CI executa os testes de migração e testes de regressão completos em Godot 4.7.2.

## Decisão
Não redirecionar o fluxo principal para o protótipo 3D incompleto apenas para remover a aparência 2D. O corte precisa substituir os sistemas e preservar a jogabilidade online, não trocar uma cena funcional por uma demonstração vazia.
