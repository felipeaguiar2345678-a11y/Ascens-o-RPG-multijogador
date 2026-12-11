# Fatia visual 3D — bancada de inspeção do cenário inicial

**Cena isolada:** `res://scenes/3d/fatia_visual_cenario_3d.tscn`  
**Script:** `res://scripts/3d/fatia_visual_cenario_3d.gd`  
**Motor:** Godot 4.7.2

Esta bancada instancia quatro GLBs originais para inspeção: Taverna Wayfarer, Carvalho antigo, Portal Moonwell e Lobo das cinzas. Ela não altera a cena principal e não é o mapa definitivo.

## Estado validado antes da etapa de terreno

Em 11/12/2026, a versão anterior da bancada foi executada no VPS com Godot 4.7.2, Xvfb e Mesa llvmpipe. O log informou `FATIA VISUAL 3D: 4/4 modelos reais carregados.` Foi gerada uma captura PNG de 1600 × 900 em `/tmp/ascensao-fatia-visual.png`.

A captura mostrou os quatro modelos numa plataforma plana, com fundo vazio e composição de bancada. Isso confirmou carregamento e renderização por software, não qualidade final, desempenho Android ou integração jogável.

## Estado atual no repositório

A versão seguinte do script foi registrada no commit `8faea3a79ca8fc5e1e1cfba06595944ec63f256f` da branch `reconstrucao-3d`. Ela substitui o PlaneMesh plano por uma malha de terreno procedural com relevo suave, cria uma trilha de terra entre a área da taverna e a direção do portal, adiciona pedras de baixo custo visual, cria colisão trimesh para o terreno e ajusta a altura dos quatro modelos ao relevo.

**Atenção:** esta implementação ainda precisa ser importada/atualizada na VPS, compilada pelo Godot, executada e capturada novamente. Não há ainda confirmação visual ou de execução desta nova versão. A captura antiga não representa o novo terreno.

## Assets e arquivos-fonte

Os quatro GLBs usados na bancada estão copiados para dentro do projeto Godot:

`godot/assets/FantasyForge/assets/<id>/<id>.glb`

Os arquivos-fonte Blender correspondentes foram preservados em:

`/opt/ascensao-3d/_originais_blend/`

Não recrie o antigo link simbólico como etapa obrigatória. Preserve os GLBs e os originais Blender.

## Atualizar e validar na VPS

Depois de atualizar a branch no worktree:

```bash
cd /opt/ascensao-3d
git pull --ff-only origin reconstrucao-3d
/opt/tools/godot-4.7.2/godot --headless --editor --path godot --quit
/opt/tools/godot-4.7.2/godot --headless --path godot --check-only --script res://scripts/3d/fatia_visual_cenario_3d.gd
/opt/tools/godot-4.7.2/godot --headless --path godot res://scenes/3d/fatia_visual_cenario_3d.tscn --quit-after 3
```

Se a compilação e execução headless passarem, repetir a captura via Xvfb com o script `res://tools/capturar_fatia_visual.gd` e inspecionar a nova imagem.

## Próxima inspeção visual

- Verificar se o relevo é suave e não cria ondulações artificiais sob portas ou objetos.
- Verificar se a trilha está visível, conectada e não flutua sobre o solo.
- Verificar normais, iluminação e sombras do terreno/caminho.
- Confirmar que a colisão trimesh acompanha o relevo.
- Avaliar se as pedras parecem naturais e não bloqueiam os acessos.
- Reposicionar ou ajustar câmera se os modelos ficarem pequenos demais.
- Testar no Android real antes de aprovar densidade, iluminação e desempenho.

## Limitações ainda não resolvidas

- A bancada continua sem vegetação arbórea distribuída, arbustos e camadas de folhagem.
- O terreno é procedural de protótipo e precisa de direção artística e revisão visual.
- O caminho é uma faixa geométrica simples, não um sistema final de estrada/trilha.
- As pedras são primitivas provisórias para composição, não assets finais.
- A bancada fornece colisão do terreno, mas não colisões individuais completas nem navegação.
- A cena não está integrada ao mundo persistente, ao personagem jogável ou ao multiplayer.
- A execução llvmpipe no VPS não substitui benchmark Android.
