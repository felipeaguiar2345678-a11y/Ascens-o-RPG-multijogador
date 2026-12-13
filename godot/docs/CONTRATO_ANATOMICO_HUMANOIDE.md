# Contrato anatômico humanoide — Ascensão do Soberano

**Status:** contrato inicial de integração; ainda não é um rig de produção aprovado.
**Fontes auditadas:** Girush BaseMesh A1 (Blender) e Quaternius Universal Base Characters (GLTF Godot/UE).
**Regra:** preservar os rigs originais. O contrato define papéis sem exigir que os nomes ou a hierarquia de origem sejam reescritos.

## Evidências atuais

| Critério | Girush | Quaternius |
|---|---|---|
| Esqueleto | 65 ossos na armature | 65 juntas no skin humanoide masculino e feminino |
| Corpo | malha de corpo e malha de cabeça separadas | corpo completo em três malhas |
| Mãos | cadeias de ossos com nomes numéricos `hand...` | dedos nomeados por dedo e falange |
| Animações | ações `run`, `run_armed`, `stand_free`, além de outras ações de origem | auditoria atual não encontrou clipes embutidos |
| Ponto de arma | `right_sword_mount` e `right_sword_mount_end` na mão direita | mão direita `hand_r`; socket de arma ainda precisa ser criado/validado |
| Aparência | corpo/rosto/olhos têm mapas identificados; cabelo sem mapa inequívoco no pacote auditado | pacote inclui mapas dedicados para olhos e cabelo |
| Decisão | candidato em auditoria, não aprovado | alternativa técnica preservada, não aprovada visualmente |

## Papéis semânticos obrigatórios

Todo avatar humanoide jogável deverá expor estes papéis, mesmo que a origem use outros nomes:

1. **Root / locomotion root** — deslocamento global do personagem, sem deslocar o centro anatômico do quadril.
2. **Pelvis / hips** — base da anatomia e raiz das pernas.
3. **Spine lower, middle, upper** — cadeia do tronco para inclinação, torção e respiração.
4. **Neck e head** — orientação da cabeça independente do tronco.
5. **Clavicle, upper arm, lower arm, hand** — ambos os lados, com cotovelo e punho articuláveis.
6. **Thumb e quatro dedos** — cadeias independentes suficientes para abrir/fechar a mão e segurar armas.
7. **Thigh, lower leg, foot, toe/ball** — ambos os lados, para caminhada, corrida, salto e apoio.
8. **Face / eyes** — pontos de referência para olhos, sobrancelhas e elementos faciais; não precisam ser ossos deformadores.
9. **Equipment sockets** — mão direita/esquerda, costas, cintura, cabeça e pontos adicionais por classe/raça.

## Mapeamento de origem conhecido

| Papel canônico | Girush | Quaternius |
|---|---|---|
| Root | não há alias canônico aprovado; origem começa em `Sacrum` | `root` |
| Pelvis | `Sacrum` | `pelvis` |
| Spine | `Spine1`, `Spine1.001`, `Spine2`, `Spine3`, `Spine3.002` | `spine_01`, `spine_02`, `spine_03` |
| Head | `head` | `Head` |
| Clavicle L/R | `Clavicle.L/R` | `clavicle_l/r` |
| Upper arm L/R | `Humerus.L/R` e `HumerusRoll.L/R` | `upperarm_l/r` |
| Lower arm L/R | `LowerArm.L/R` e auxiliares `.001` | `lowerarm_l/r` |
| Hand L/R | `hand001.L/R` | `hand_l/r` |
| Thigh L/R | `Femur.L/R` | `thigh_l/r` |
| Lower leg L/R | `Tibia.L/R` e auxiliares `.001` | `calf_l/r` |
| Foot L/R | `Foot.L/R` e auxiliares `.001` | `foot_l/r`, `ball_l/r` |
| Sword socket | `right_sword_mount` sob a mão direita | criar socket derivado de `hand_r` após medir orientação |
| Fingers | `hand002...`, `hand003...` etc.; associação por dedo ainda requer inspeção de pose | `thumb_*`, `index_*`, `middle_*`, `ring_*`, `pinky_*` |

**Atenção:** o mapeamento é semântico e preliminar. Não renomear nem retargetar automaticamente cadeias ambíguas. A associação de falanges Girush deverá ser confirmada com pose de mão aberta/fechada e teste de empunhadura.

## Regras para raças e biotipos

- A escala racial altera proporções por parâmetros controlados, não por deformação arbitrária de toda a armature.
- Manter comprimentos e eixos de articulação coerentes em ombros, cotovelos, quadris, joelhos e tornozelos.
- Gigantes e corpos robustos precisam de variações anatômicas validadas; não apenas escala uniforme.
- Cabeça, cabelo, olhos, roupas, armaduras e armas devem usar pontos de encaixe sem depender de índices de osso.
- Ossos adicionais são extensões opcionais; os papéis obrigatórios devem continuar resolvíveis.

## Critérios de validação antes de aprovar qualquer base

- [ ] Pose neutra e escala verificadas no Godot 4.7.2.
- [ ] 65 ossos originais preservados ou mapeamento equivalente documentado.
- [ ] Caminhada, corrida, corrida armada, giro, agachamento, salto, ataque e dano.
- [ ] Sem colapso de ombro, cotovelo, punho, quadril, joelho, tornozelo ou pescoço.
- [ ] Dedos abrem/fecham e seguram cabo de espada sem atravessar ou flutuar.
- [ ] Arma segue a mão e alterna para bainha sem saltos.
- [ ] Olhos, rosto e cabelo mantêm material e posição durante animações.
- [ ] Roupas e acessórios acompanham o corpo sem clipping grave.
- [ ] Mesma identidade de avatar no criador, mundo e combate.
- [ ] Desempenho e LOD avaliados em hardware móvel.

## Próximas ações

1. Concluir o teste de exportação Girush removendo da cópia de exportação apenas a ação `NONE`, cujas curvas inválidas foram registradas nos logs. O arquivo Blender original não é salvo nem alterado.
2. Ampliar o teste Godot para exigir 65 ossos e clipes essenciais `run`, `run_armed` e `stand_free`.
3. Exportar Quaternius masculino/feminino em uma cena de comparação isolada, inspecionar skin weights, materiais, cabelo e proporções; criar animações de teste separadas se necessário.
4. Construir tabela final de retarget por papel semântico, incluindo dedos e sockets, após inspeção visual das poses.
5. Só então decidir se uma base será adaptada ou se será produzida uma base própria.

Nenhuma base é declarada avatar definitivo por este documento. Não substitui cenas, não altera o fluxo principal e não autoriza remover arquivos ou gerar APK.
