# Laboratório 3D — personagem e câmera de terceira pessoa

## Objetivo

Cena de validação isolada para sair do piloto de apresentação 2.5D e testar um personagem com corpo, colisão, gravidade e movimentação reais em 3D, acompanhado por uma câmera em perspectiva de terceira pessoa.

## Arquivos

- `scenes/laboratorio_controle_camera_3d.tscn`
- `scripts/laboratorio_controle_camera_3d.gd`

A cena não é a cena principal do projeto e não altera o protocolo de rede, o salvamento, a movimentação 2D existente ou os sistemas de produção.

## Controles do laboratório

- Teclado: WASD ou setas para movimentar.
- Mouse: botão direito pressionado + arrasto para orbitar a câmera.
- Roda do mouse: aproximar/afastar.
- Tela sensível ao toque: metade esquerda para movimentar; metade direita para orbitar.
- A câmera usa projeção em perspectiva e consulta de colisão para não atravessar os obstáculos do cenário.

## O que já é exercitado

- `CharacterBody3D`, `CapsuleShape3D` e `move_and_slide()`.
- Gravidade e contato com piso.
- Rampa inclinada, patamar elevado e degraus para avaliar transição de altura e colisão.
- Movimento horizontal relativo à orientação da câmera.
- Rotação gradual do personagem na direção do deslocamento.
- Órbita horizontal e inclinação vertical da câmera.
- Zoom por roda do mouse.
- Correção de distância da câmera por raycast.
- Entrada básica por toque separando movimento e rotação em lados diferentes da tela.

## Limites conhecidos desta etapa

- O personagem ainda é uma cápsula provisória, não o modelo final nem o criador de personagem.
- Não há animações, terreno irregular, navegação, combate ou multiplayer nesta cena.
- O laboratório ainda não prova sincronização autoritativa 3D, persistência, reconexão ou compatibilidade de dados antigos.
- A distância, o campo de visão e a sensibilidade são parâmetros iniciais ajustáveis, não valores alegadamente extraídos do Toram Online. O alvo é reproduzir o comportamento de câmera de terceira pessoa e depois ajustar o enquadramento por comparação visual.
- O gesto móvel aqui é uma base de teste, não substitui a integração com o joystick/HUD definitivo.

## Validação pendente

Abrir a cena com Godot 4.7.2, executar em desktop e Android, verificar movimento em todas as direções, diagonais, rotação, órbita, inclinação, zoom, obstáculos e colisão da câmera. Só depois integrar o controlador validado ao mundo e migrar a autoridade espacial para 3D.

## Segurança da migração

Não trocar `run/main_scene`, não remover o piloto antigo, não alterar dados persistidos, não publicar em produção e não gerar APK nesta etapa.
