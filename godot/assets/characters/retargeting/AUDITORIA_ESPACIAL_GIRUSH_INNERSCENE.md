# Auditoria espacial — Girush × Innerscene

**Execução:** GitHub Actions `48965712519`  
**Commit da auditoria:** `a16ecbd1caa43952ae980a3c0983796048028c62`  
**Blender:** 5.0.1  
**Artefato:** `girush-innerscene-rest-pose-audit`

## Resultado estrutural e espacial

| Rig | Ossos | Malhas | Ações |
|---|---:|---:|---:|
| Girush preparado | 65 | 6 | 5 |
| Innerscene masculina | 163 | 4 | 0 |
| Innerscene feminina | 163 | 5 | 0 |

Os rigs têm Z como eixo vertical e matrizes de transformação mundial da armature identidade. As coordenadas do Girush são centímetro-like; as bases Innerscene usam metros. É obrigatória a conversão de unidades.

Alturas medidas entre o menor ponto ósseo e a ponta do osso `head`:

- Girush: aproximadamente 1,759 m.
- Innerscene masculina: aproximadamente 1,648 m.
- Innerscene feminina: aproximadamente 1,456 m.

Essas alturas são medidas do esqueleto, não da malha renderizada. Os fatores de altura aproximados (0,937 masculino; 0,828 feminino) não devem ser aplicados isoladamente: a posição relativa do quadril e os comprimentos de segmentos diferem entre os rigs. O retargeter precisa alinhar marcos anatômicos e preservar as proporções do destino.

## Correção importante da coluna

A comparação das posições de repouso mostrou que a ordem da coluna no perfil preliminar estava invertida. A cadeia inferior-superior do destino é `spine05 → spine04 → spine03 → spine02 → spine01`, enquanto a cadeia correspondente da fonte é `Spine1 → Spine1.001 → Spine2 → Spine3 → Spine3.002`.

Perfil corrigido:

| Destino Innerscene | Fonte Girush |
|---|---|
| spine05 | Spine1 |
| spine04 | Spine1.001 |
| spine03 | Spine2 |
| spine02 | Spine3 |
| spine01 | Spine3.002 |

São candidatos com ordem espacial corrigida, não mapeamentos finais de rotação. A lacuna entre alguns pontos de repouso e as diferenças de comprimento ainda exigem validação por animação.

## Mãos e dedos

Foram identificadas cinco ramificações de três segmentos em cada mão. `hand002` é o candidato a polegar por nascer junto ao punho e divergir através da palma. `hand005`, `hand009`, `hand012` e `hand015` são os quatro ramos restantes, ordenados por posição lateral. A identidade anatômica final exige teste de pose e deformação.

## Animações disponíveis na fonte

- `stand_free`
- `run`
- `run_armed`
- `PoseLib.001`

As duas bases Innerscene não contêm ações próprias no GLB auditado.

## Limites desta auditoria

A auditoria extraiu hierarquia, pontos de cabeça/ponta, comprimentos, matrizes de repouso, malhas, modificadores de armature, grupos de vértices e ações. Ela **não** prova que a malha de destino deforma corretamente.

Ainda faltam testes de:
- pose neutra e alinhamento de articulações;
- corrida livre e armada;
- elevação de braço, flexão de cotovelo e pronação/supinação;
- flexão de joelho e tornozelo;
- agachamento e deslizamento dos pés;
- empunhadura de uma e duas mãos;
- flexão de cada dedo;
- giro de cabeça e abertura da mandíbula;
- volume de malha, torções e alinhamento de armas.

Os GLBs originais permanecem preservados. Nenhum APK foi gerado e nenhuma publicação de produção foi feita.


## Revisão aprofundada do JSON bruto

A inspeção do artefato confirmou que o inventário contém cinco datablocks de ação, mas `NONE` é uma entrada default de um único frame. Portanto, há quatro entradas nomeadas candidatas a animação: `stand_free`, `run`, `run_armed` e `PoseLib.001`. A PoseLib deve ser tratada como biblioteca de poses até que seja testada como clip reproduzível.

### Diferença de segmentação — braços e pernas

Os comprimentos abaixo são somas das cadeias ósseas medidas no repouso. Não significam que os pontos de articulação estejam perfeitamente alinhados.

| Cadeia | Girush fonte | Innerscene masculino | Innerscene feminino |
|---|---:|---:|---:|
| Braço superior | 26,64 cm | 26,07 cm | 23,31 cm |
| Antebraço | 26,13 cm | 27,48 cm | 21,33 cm |
| Coxa | 44,11 cm | 44,40 cm | 37,23 cm |
| Perna inferior | 44,24 cm | 45,05 cm | 39,35 cm |
| Coluna mapeada | 57,52 cm | 52,33 cm | 46,48 cm |

A soma total de algumas cadeias é próxima, mas a divisão interna dos ossos é diferente. Exemplo: Girush tem `Humerus` + `HumerusRoll`; Innerscene tem `upperarm01` + `upperarm02`. A coxa do Girush é praticamente um único segmento `Femur`, enquanto a Innerscene divide o segmento em `upperleg01` e `upperleg02`. Por isso, o perfil atual registra apenas candidatos hierárquicos; não é correto assumir equivalência um-para-um nem transferir a rotação local diretamente.

O retarget final deve operar por cadeias: resolver os marcos articulares, calcular a transformação relativa à pose de repouso da fonte e distribuir a rotação resultante pelos segmentos correspondentes do destino, sem alterar o comprimento dos ossos de destino.

### Descontinuidades de repouso

- Na fonte, a ponta de `Spine3` fica em Z≈154,67 cm, enquanto a cabeça de `Spine3.002` começa em Z≈157,50 cm: separação aproximada de 2,83 cm.
- Há deslocamento espacial na transição de `Clavicle.L` para `Humerus.L`; a mesma junção deve ser examinada no lado direito.
- O destino possui três ossos de pescoço e um osso de cabeça curto. A fonte não possui uma cadeia de pescoço equivalente e usa um osso de cabeça mais longo.

Esses pontos exigem uma correção de pose de repouso e distribuição de movimento; não devem ser mascarados com escala global.

### Implicação para o Godot

A documentação do Godot 4.7 explica que nomes iguais não bastam: os Bone Rests e a hierarquia também influenciam a transferência de animações. O `RetargetModifier3D` é uma opção nativa, mas a opção de pose global pressupõe comprimentos de ossos correspondentes e pode expandir/encolher ossos quando diferem. Como as cadeias Girush/Innerscene têm segmentações distintas, não vamos ativar um retarget global genérico sem validar as deformações. A implementação deve preservar os rests originais e tratar cadeias incompatíveis explicitamente.

Referências técnicas:
- Documentação oficial: https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/retargeting_3d_skeletons.html
- RetargetModifier3D: https://docs.godotengine.org/en/4.7/classes/class_retargetmodifier3d.html

## Critério para liberar o avatar

A estrutura está aprovada. O avatar não será liberado para o criador de personagens até passar em poses neutras e animações reais nos dois corpos, incluindo cotovelos, joelhos, mãos, dedos, pescoço, arma e volume de malha. Os modelos GLB originais continuam intocados.
