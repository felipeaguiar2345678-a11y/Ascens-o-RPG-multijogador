# Auditoria de direção de flexão das mãos — Girush / Innerscene

Data: 2026-12-12  
Workflow: [48980548186](https://github.com/felipeaguiar2345678-a11y/Ascens-o-RPG-multijogador/actions/runs/48980548186)  
Artefato: `girush-innerscene-palm-flexion` (424 casos; Blender 5.0.1)

## Resultado estrutural

- 424/424 casos executados.
- 106 ossos digitais analisados nos três rigs.
- Zero ossos ausentes.
- 30 ossos / 120 casos no Girush; 38 / 152 na base Innerscene masculina; 38 / 152 na feminina.
- Foram comparadas rotações de ±15° em X e Z locais.

## Padrões observados

- Polegar: melhor candidato geométrico foi X local em todas as cadeias examinadas.
- Girush: os quatro ramos restantes favorecem principalmente Z local; existem diferenças de sinal entre mãos e uma mistura X/Z em articulações do ramo central.
- Innerscene masculino e feminino: os quatro dedos longos apresentam mistura por segmento — metacarpos frequentemente favorecem Z e falanges seguintes X.
- Existem inversões pontuais de sinal entre esquerda e direita, portanto não se deve espelhar uma regra de sinais sem validar a pose.

## Interpretação e limites

A métrica projeta o deslocamento médio ponderado dos vértices na direção de palma estimada a partir das raízes dos dedos e do pulso. Um valor positivo identifica somente um candidato de movimento em direção à palma. A estimativa não valida a orientação anatômica real, a forma do punho, o volume, colisões, contato entre dedos, pegada de armas ou qualidade visual.

**Nenhum eixo ou sinal está aprovado como mapeamento anatômico final.** Não consolidar automaticamente as escolhas de maior pontuação no perfil de retarget.

## Próxima validação obrigatória

1. Gerar poses renderizadas em close-up para ambas as mãos dos três rigs.
2. Comparar mão aberta, flexão individual por articulação, punho fechado e pegada de arma.
3. Inspecionar vistas palmar, dorsal e lateral, verificando volume, cruzamento/colisão de dedos e continuidade das dobras.
4. Só então registrar e testar um mapa por dedo, segmento e lado; manter os metacarpos Innerscene separados das três falanges.
