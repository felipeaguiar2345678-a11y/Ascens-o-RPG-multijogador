# Diretriz obrigatória: remoção definitiva da arquitetura de jogo 2D

## Objetivo principal

A prioridade máxima de Ascensão do Soberano é substituir definitivamente a experiência de jogo 2D por um MMORPG 2.5D coerente, com mundo, personagens, criaturas, construções, exploração e combate implementados sobre a arquitetura espacial 3D do Godot.

Não é objetivo manter um jogo 2D com elementos 3D, nem sustentar duas versões jogáveis em paralelo. A versão 2D existente é fonte temporária de regras e sistemas reaproveitáveis, não destino visual ou arquitetural.

## O que deve deixar de existir como gameplay

- Cenas jogáveis 2D e mapas antigos como caminhos alternativos de inicialização.
- Jogador e criaturas representados por `Node2D`, `CharacterBody2D`, `Sprite2D`, `Polygon2D` ou equivalentes como representação final no mundo.
- Movimento, colisão, navegação, câmera e combate baseados em coordenadas 2D para entidades do mundo.
- Conversões permanentes de posição 3D para `Vector2` como fonte de verdade do servidor.
- RPCs, snapshots e persistência 2D como arquitetura final de movimentação.
- Adaptadores de compatibilidade mantidos indefinidamente depois da migração dos consumidores.
- Referências, atalhos, menus ou fluxos que levem o jogador de volta ao mapa/jogo antigo.

## O que pode continuar em 2D

Elementos de interface sobrepostos à tela não são gameplay 2D e podem usar nós `Control` e recursos 2D do Godot: HUD, inventário, mapa de interface, menus, diálogos, barras, ícones e telas de configuração. Esses elementos devem representar o estado do mundo 3D e não simular um mundo 2D.

## Estratégia de substituição sem regressão

1. Mapear cenas, scripts, recursos, testes, fluxos de inicialização e sistemas ainda dependentes da arquitetura 2D.
2. Classificar cada dependência: regra útil a preservar, sistema a reimplementar em 3D, conteúdo a converter ou resíduo 2D a remover.
3. Garantir que a inicialização principal abra diretamente a experiência 2.5D, sem rota jogável para o mapa antigo.
4. Migrar jogador, criaturas, colisões, terreno, navegação, câmera, interações, combate e mundo compartilhado para coordenadas e entidades espaciais 3D.
5. Migrar o servidor para estado espacial 3D autoritativo. Qualquer ponte temporária para dados antigos deve ser isolada, documentada e ter critério explícito de remoção; nunca pode ser fonte de verdade.
6. Migrar persistência, encontros, fauna, comércio, PvP, Ally, visitas e demais consumidores para o novo contrato espacial.
7. Converter ou substituir recursos visuais e cenas antigas; não apagar modelos e dados úteis antes de verificar a conversão.
8. Remover scripts, cenas, assets, RPCs, campos e testes exclusivos do gameplay 2D depois de provar que não há consumidores restantes.
9. Fazer busca automatizada no repositório por classes, tipos, cenas e caminhos legados; revisar cada ocorrência para distinguir UI 2D legítima de gameplay 2D residual.
10. Manter testes de regressão que provem que o jogo inicializa no mundo 2.5D e que nenhum fluxo de gameplay retorna ao mapa 2D.

## Critérios para declarar a remoção concluída

- A cena principal e todos os fluxos de entrada levam ao mundo 2.5D.
- Jogadores e criaturas do mundo são entidades espaciais 3D.
- Movimento, colisão, navegação, combate e sincronização multiplayer são espaciais e autoritativos no servidor.
- Regiões, interiores e transições não dependem de mapas 2D jogáveis.
- Não existe fallback jogável para a experiência 2D antiga.
- Nenhum RPC ou campo legado 2D permanece como fonte de verdade de gameplay.
- As referências 2D restantes foram justificadas como interface, ferramentas de edição ou compatibilidade temporária explicitamente aprovada.
- Os testes e a auditoria estática comprovam a ausência de caminhos de gameplay 2D.

## Regra de execução

Não declarar a migração concluída com base apenas na câmera, no terreno ou no personagem 3D. A conclusão exige a migração integrada do mundo e dos sistemas de gameplay, seguida da remoção comprovada do caminho 2D antigo.

Não gerar APK nem publicar em produção sem autorização explícita.
