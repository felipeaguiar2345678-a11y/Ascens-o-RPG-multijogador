# Decisão arquitetural — mundo 3D e câmera de Toram Online

**Data:** 2026-12-11  
**Branch:** `reconstrucao-3d`  
**Status:** direção aprovada; implementação e validação ainda pendentes.

## 1. Decisão definitiva

Ascensão do Soberano será um MMORPG de mundo integralmente 3D. A câmera de exploração deverá reproduzir o comportamento e a experiência de câmera de Toram Online, conforme solicitado pelo responsável pelo projeto.

**Não interpretar “câmera de Toram” como câmera isométrica, câmera fixa elevada, câmera top-down ou câmera ortográfica.** A referência é a câmera de jogo em terceira pessoa de Toram: acompanha o personagem no mundo 3D, com controle independente de rotação, inclinação e zoom.

A câmera não limita o movimento do personagem a um plano. O personagem, criaturas, NPCs, construções, interiores, terreno, água e demais elementos de gameplay são entidades/ambientes 3D reais.

## 2. Comportamento da câmera a reproduzir

- Câmera de terceira pessoa acompanhando o personagem durante a exploração.
- Enquadramento e distância de seguimento equivalentes à experiência normal de Toram Online; não inventar uma câmera isométrica.
- Rotação horizontal controlada pelo jogador.
- Inclinação vertical ajustável.
- Zoom ajustável independentemente da rotação.
- Sensibilidades configuráveis para rotação, inclinação e zoom.
- Modo de visualização livre, quando ativado, para mover o ângulo sem deslocar o personagem.
- Colisão/ajuste de distância para evitar que a câmera atravesse paredes, terreno e construções.
- Em combate, permitir enquadrar o alvo sem retirar o controle da câmera do jogador.
- Em criaturas gigantes, permitir afastamento suficiente para manter personagem, criatura e ataques legíveis, sem alterar a identidade básica da câmera.

## 3. Controles móveis

No Android, implementar gestos de toque para rotação, inclinação e zoom, respeitando áreas de interação distintas do joystick, botões de habilidade, alvo e HUD. Não permitir que um gesto de câmera acione movimento ou combate acidentalmente.

As sensibilidades e inversões de eixo devem ser configuráveis. Os controles finais devem ser validados em dispositivo real, com uma mão e duas mãos, orientação e proporções de tela suportadas pelo jogo.

## 4. Referência oficial consultada

A documentação oficial de Toram Online confirma:
- Guia de controles para PC/Steam: rotação da câmera por arrastar com o botão direito.
- Configurações do sistema: sensibilidades independentes de Pan, Tilt e Zoom.
- View Mode: permite mover o ângulo da tela enquanto o personagem permanece parado.

Fontes:
- https://en.toram.jp/information/detail/?information_id=6891
- https://en.toram.jp/information/detail/?information_id=11442
- https://en.toram.jp/information/detail/?information_id=10058

Essas fontes confirmam os controles e recursos citados; os valores internos exatos de distância, FOV, inclinação, suavização e limites de câmera não são publicados nesses guias. Portanto, não inventar números como se fossem dados oficiais. A correspondência visual deverá ser calibrada por comparação de capturas e gameplay de referência fornecidos/observados.

## 5. Situação técnica encontrada no repositório

A auditoria do branch identificou uma base legada ainda 2D:
- projeto principal Godot com cena e gameplay baseados em `Node2D`/`Vector2`;
- posições e validações espaciais do servidor baseadas em coordenadas 2D;
- piloto visual 3D isolado, com `Node3D` e câmera própria;
- ponte de apresentação que converte atores 2D em visuais 3D.

Logo, a captura do piloto não comprova que a simulação ou o multiplayer já sejam 3D. A ponte visual 2D→3D é provisória e não deve ser considerada arquitetura final.

## 6. Plano de migração

1. Mapear todos os consumidores de coordenadas, movimento, alcance, colisão, navegação, spawn e persistência.
2. Definir contrato espacial 3D versionado: unidades, eixos, orientação, origem e serialização.
3. Migrar estado espacial autoritativo e persistência do servidor, com compatibilidade/migração explícita dos dados antigos.
4. Migrar movimento, física, colisões e navegação para 3D.
5. Criar jogador 3D jogável e câmera de terceira pessoa com os comportamentos definidos acima.
6. Validar uma criatura 3D e um ciclo de combate no próprio mundo.
7. Migrar NPCs, coleta, recursos, construções e interiores.
8. Integrar sincronização multiplayer 3D, interpolação, reconciliação, relevância e reconexão.
9. Implantar streaming regional e validar em Android.
10. Remover a ponte e os caminhos 2D somente quando nenhum sistema ativo depender deles e os testes de regressão passarem.

Preservar os sistemas de domínio já existentes (perfis, inventário, equipamentos, durabilidade, classes, habilidades, missões, economia, ecologia, ciclo celeste, combate cooperativo e persistência). Adaptar suas dependências espaciais sem reescrever regras de negócio desnecessariamente.

## 7. Critérios de aceite

- Cena principal jogável integralmente 3D, sem mundo 2D escondido atrás de um SubViewport.
- Jogador com movimentação, orientação, colisão e altura 3D autoritativas.
- Câmera de terceira pessoa com rotação, inclinação e zoom independentes.
- Gestos móveis sem conflito com joystick e HUD.
- Câmera com colisão e enquadramento legível em interiores, florestas e combates contra chefes grandes.
- Dois clientes reais compartilhando o mesmo espaço 3D e combate sincronizado.
- Persistência e reconexão preservando posição e estado.
- Testes automatizados e testes práticos em Android aprovados.

## 8. Proteção dos assets e limites

Preservar os arquivos Original, LOD1, LOD2, fontes Blender e demais assets Fantasy Forge. Não apagar modelos por avaliação visual preliminar. O catálogo é inventário, não aprovação automática.

Esta decisão não autoriza publicação de produção nem geração de APK. Nenhum sistema, asset ou arquivo legado deve ser removido antes da substituição funcional e dos testes correspondentes. Serviços pagos ou APIs pagas exigem aprovação explícita.

## 9. Precedência

Este documento é a referência de direção para a arquitetura final. Substitui a classificação anterior de “2.5D” como arquitetura de destino e qualquer interpretação de “câmera elevada” como câmera fixa/isométrica. Nomes antigos de scripts e documentos podem permanecer temporariamente por compatibilidade histórica, mas não definem a arquitetura aprovada.
