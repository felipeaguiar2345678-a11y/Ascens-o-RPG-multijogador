# Contrato de interação espacial 3D

O arquivo `scripts/3d/contrato_interacao_espacial_3d.gd` concentra a regra geométrica mínima para permitir interações no mundo reconstruído.

## Regras

- Jogador e alvo precisam pertencer à mesma região.
- As posições precisam ser `Vector3` finitos.
- O alcance é medido pela distância euclidiana tridimensional, incluindo altura.
- O alcance precisa ser positivo e não pode ultrapassar 12 metros.
- Regiões vazias, coordenadas inválidas e alcances não finitos são rejeitados.

## Segurança e integração

A função não autentica jogadores, não consulta rede e não substitui a validação do servidor. O chamador deve obter a posição do jogador de um snapshot espacial já validado pelo servidor e a posição do alvo de um estado autoritativo. Nunca aceite posição, região ou distância declaradas livremente pelo cliente como prova de proximidade.

A etapa seguinte da migração deve conectar esse contrato ao fluxo de interação autoritativo e aos alvos 3D (NPCs, portas, comerciantes e objetos), com validação adicional de linha de visão quando a interação exigir visibilidade. A interface pode continuar em `CanvasLayer`; a detecção e a regra de alcance pertencem ao mundo 3D.

## Teste

`tests/teste_contrato_interacao_espacial_3d.gd` cobre alcance válido, alcance excedido, regiões diferentes, região vazia, NaN, infinito, alcance nulo e limite máximo.
