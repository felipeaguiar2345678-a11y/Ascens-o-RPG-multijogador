# Padrão técnico de qualidade máxima — MMORPG 3D Ascensão do Soberano

**Versão-alvo:** Godot 4.7.2.  
**Documento complementar:** `ARQUITETURA_RECONSTRUCAO_3D.md`.  
**Escopo:** cliente 3D mobile, mundo persistente e multiplayer autoritativo.

Este padrão substitui as diretrizes antigas que tratavam a apresentação 2D/2.5D como destino. Os mecanismos antigos podem ser reutilizados; cenas, avatares, câmera, mundo, interface e gameplay visual serão reconstruídos em 3D.

## Princípio de qualidade

Qualidade máxima significa fidelidade visual, legibilidade, estabilidade e desempenho medido. Não significa ativar indiscriminadamente todos os efeitos. Nenhuma primitiva, cápsula de colisão, plano colorido, mockup ou captura do editor conta como arte final ou prova de integração.

## 1. Renderização e plataforma

- Comparar Godot Compatibility e Mobile em aparelhos Android reais usando a mesma cena de benchmark.
- Não exigir Forward+ no Android.
- Selecionar renderer com base em compatibilidade, frame time, memória, temperatura, consumo, sombras, transparência e qualidade.
- Criar perfis Econômico, Equilibrado e Alto; os perfis mudam somente apresentação, nunca regras ou resultados de gameplay.
- Medir CPU/GPU, draw calls, overdraw, memória de vídeo, texturas, partículas, luzes e sombras.
- Evitar recursos de renderização caros sem ganho visual comprovado no aparelho-alvo.

## 2. Pipeline de modelos e materiais

- Padronizar escala, unidades, orientação, pivôs, nomes, esqueletos, rigs e convenções de animação.
- Preservar modelos originais e gerar versões otimizadas/LODs sem sobrescrever a fonte.
- Auditar licença, integridade, texturas, materiais, animações e dependências antes de importar.
- Usar compressão de textura adequada a Android e evitar duplicação de materiais/atlas.
- Criar colisões simples e estáveis separadas da malha visual.
- Usar instancing/MultiMesh para vegetação e objetos repetidos quando apropriado.
- Não importar bibliotecas enormes de ativos sem avaliar tamanho, custo e estratégia de armazenamento.

## 3. Mundo 3D e streaming

- Dividir o mundo em regiões/setores com carregamento e descarregamento por proximidade.
- Separar terreno, decoração, colisões, navegação, iluminação, áudio e entidades interativas.
- Construir biomas com paleta, relevo, vegetação, rochas, água, trilhas, construções e pontos de interesse próprios.
- Usar materiais e shaders para terreno, água, vento, clima e efeitos mágicos sem comprometer leitura.
- Usar occlusion culling, LOD, visibilidade e pooling conforme medições.
- Manter conteúdo determinístico quando os clientes precisam apresentar o mesmo mundo.
- Validar limites do mundo, escala, centro, spawn, colisões e navegação contra coordenadas persistidas.

## 4. Personagens e animação

- Avatar deve ter malha 3D real, rig funcional, esqueleto e materiais coerentes.
- Aparência, raça, anatomia e equipamentos devem refletir o perfil confirmado pelo servidor.
- Integrar AnimationTree/AnimationPlayer com estados de repouso, locomoção, interação, ataque, dano, defesa e derrota.
- Usar retargeting e bibliotecas de animação quando compatíveis; revisar deformação, pés, mãos e pivôs.
- Criaturas e NPCs precisam de silhuetas distintas, animações próprias e escala coerente.
- A cápsula do CharacterBody3D é colisão, nunca representação visual.

## 5. Câmera e controles móveis

- Câmera terceira pessoa com rotação por toque, inclinação e zoom.
- Evitar atravessar paredes e obstáculos; usar spring arm/colisão de câmera ou solução equivalente validada.
- Joystick virtual e gestos de câmera devem ter áreas de toque independentes.
- UI e controles respeitam safe areas, diferentes proporções e orientação do aparelho.
- Controles têm resposta imediata e feedback visual/tátil discreto.
- Movimento deve ser orientado pela câmera e validado pelo servidor; prever apenas visualmente e reconciliar com posição confirmada.

## 6. Multiplayer e autoridade

- Servidor é autoridade para sessão, movimento, combate, inventário, drops, moedas, eventos e persistência.
- Cliente não pode declarar dano, recompensa, aparência privada, nível ou estado autoritativo.
- Replicar somente dados necessários, com limites de frequência e payload.
- Interpolar entidades remotas; suavizar correções sem esconder divergência persistente.
- Usar snapshots e reconstrução de estado após reconexão.
- Efeitos preditivos são cosméticos; resultado só é exibido como confirmado após resposta do servidor.
- Testar latência, perda, reconexão, concorrência e dois ou mais clientes reais.

## 7. Combate no mundo aberto

- Combate por turnos ocorre no mesmo espaço 3D em que o encontro aconteceu.
- Não trocar para arena, não teletransportar e não congelar o mundo.
- Jogadores externos continuam se movendo e podem observar; NPCs e criaturas não participantes continuam suas rotinas.
- Separar domínio de combate, sincronização, animações, efeitos e interface.
- Animar somente ações confirmadas; feedback visual não altera cálculos ou sorteios do servidor.
- Aliados entram segundo regras autoritativas e veem o mesmo estado de combate.

## 8. Interface e acessibilidade

- HUD compacto, português, hierarquia visual clara e informação contextual.
- Evitar painéis persistentes sem conteúdo relevante e texto que cubra o mundo.
- Inventário, atributos, diálogos, minimapa, relógio, grupo, combate e menus seguem um tema visual consistente.
- Usar Control/Container, âncoras, safe areas, navegação por toque e escalonamento tipográfico.
- Feedback de dano, estado, interação e recompensa deve ser claro sem excesso de efeitos.

## 9. Áudio e atmosfera

- Ambiência por bioma, período do dia e evento celeste.
- Áudio posicional para passos, água, vento, criaturas, NPCs e combate.
- Usar buses, atenuação, limites de vozes simultâneas e controle por categoria.
- Evitar sobreposição e áudio contínuo de objetos distantes/invisíveis.

## 10. Validação e aceite

- Importar e carregar cenas no Godot 4.7.2 sem erros.
- Testar cenas, scripts, colisões, animações, navegação, interação e controles.
- Capturas automatizadas detectam regressões, mas não substituem revisão visual humana.
- Medir em aparelhos reais: frame time, FPS, memória, carregamento, aquecimento e consumo.
- Testar sessões prolongadas e multiplayer com dois ou mais clientes.
- Não declarar uma etapa concluída por compilar ou por passar um teste isolado.
- APK de distribuição só após aceite visual e funcional e autorização explícita.

## Estado

Este documento define critérios; não certifica funcionalidades. O status real e os bloqueios estão em `PLANO_RECONSTRUCAO_VISUAL.md` e `ARQUITETURA_RECONSTRUCAO_3D.md`.
