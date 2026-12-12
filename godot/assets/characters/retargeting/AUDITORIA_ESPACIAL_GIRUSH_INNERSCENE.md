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
