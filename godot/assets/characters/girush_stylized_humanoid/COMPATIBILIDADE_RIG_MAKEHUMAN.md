# Compatibilidade de rig — Girush YW x MakeHuman HM08

## Resultado da comparação de nomes

- Girush YW: 65 ossos.
- MakeHuman HM08: 163 ossos.
- Correspondências exatas: 3 (`head`, `eye.L`, `eye.R`).
- Correspondências ignorando maiúsculas/minúsculas: 7 (as três anteriores, `Clavicle.L/R`, `Foot.L/R`).

## Decisão técnica

A base Girush **não pode substituir diretamente** as bases masculina e feminina Innerscene/MakeHuman do jogo. O esqueleto tem hierarquia e nomes diferentes, além de não conter vários ossos necessários ao rig atual, como dedos completos, mandíbula, ossos faciais e segmentos adicionais dos membros.

A exportação GLB do Girush deve ser tratada como uma prova isolada de importação e avaliação visual, não como novo avatar de produção.

## Caminho recomendado

1. Preservar as duas bases Innerscene/MakeHuman com 163 ossos como compatibilidade atual do criador e do jogador.
2. Usar o Girush como referência de proporções, silhueta, rosto, cabelo e materiais.
3. Se a aparência Girush for aprovada, transferir/retopologizar a geometria para o rig de 163 ossos ou construir um mapeamento de retarget completo e validado.
4. Validar poses de dedos, ombros, cotovelos, quadril, joelhos, tornozelos, mandíbula e olhos.
5. Só depois produzir variantes masculina e feminina, roupas e acessórios skinned no rig comum.

## Limites

A comparação por nomes não prova compatibilidade espacial nem de deformação. Mesmo os sete nomes coincidentes podem ter orientação, posição, escala, parentagem ou rest pose diferentes. É obrigatório comparar transforms e testar deformações antes de retarget ou transferência de pesos.

O arquivo original Girush e as bases Innerscene permanecem preservados.
