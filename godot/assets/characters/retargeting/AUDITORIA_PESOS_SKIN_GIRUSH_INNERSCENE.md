# Auditoria de cobertura e normalização dos pesos — Girush / Innerscene

**Data:** 2026-12-12  
**Workflow:** [Auditar rest pose dos rigs Girush e Innerscene](https://github.com/felipeaguiar2345678-a11y/Ascens-o-RPG-multijogador/actions/runs/48966827721)  
**Artefato:** `girush-innerscene-rig-audits` (artifact ID `16613840987`)  
**Ferramenta:** Blender 5.0.1  
**Escopo:** leitura das malhas e dos grupos de vértices; nenhuma malha, peso, armature ou asset original foi alterado.

## Resultado quantitativo

| Rig / malha | Vértices | Sem peso | Soma mínima por vértice | Soma máxima | Fora de 1 ± 1% | Máx. influências |
|---|---:|---:|---:|---:|---:|---:|
| Girush — baseMesh1_A1.001 | 367 | 0 | 1,000000 | 1,000000 | 0 | 2 |
| Girush — body.001 | 2.716 | 0 | 1,000000 | 1,000000 | 0 | 4 |
| Girush — eye.L | 154 | 0 | 1,000000 | 1,000000 | 0 | 1 |
| Girush — eye.R | 154 | 0 | 1,000000 | 1,000000 | 0 | 1 |
| Girush — hair | 483 | 0 | 1,000000 | 1,000000 | 0 | 2 |
| Innerscene masculina — base_male_body | 71.695 | 0 | 1,000000 | 1,000000 | 0 | 4 |
| Innerscene masculina — high-poly | 1.076 | 0 | 1,000000 | 1,000000 | 0 | 3 |
| Innerscene feminina — base_female_body | 71.695 | 0 | 1,000000 | 1,000000 | 0 | 4 |
| Innerscene feminina — high-poly | 1.076 | 0 | 1,000000 | 1,000000 | 0 | 3 |

**Totais:** 9 malhas skinned auditadas; 149.416 vértices somados entre as instâncias auditadas; zero vértices sem influência; zero vértices com soma de pesos fora da tolerância; nenhum grupo ponderado sem osso correspondente. Os totais masculino e feminino são apresentados separadamente porque são duas bases distintas, não uma única malha compartilhada.

## Interpretação

1. A cobertura de skinning está íntegra: todos os vértices das nove malhas possuem pelo menos uma influência.
2. A soma dos pesos por vértice está normalizada nos dados importados: mínimo e máximo registrados são 1,0 em todas as malhas.
3. O limite de até quatro influências por vértice no corpo principal é compatível com o limite usual de quatro influências que será adotado no pipeline em tempo real; isso não prova, por si só, que as influências estejam atribuídas aos ossos anatomicamente corretos.
4. A malha auxiliar `baseMesh1_A1.001` usa predominantemente o grupo `head`, com influência pequena de `eye.L`; a soma por vértice permanece 1,0. Isso é um dado de cobertura, não uma validação visual dos olhos.
5. Os nomes dos grupos ponderados correspondem a ossos existentes nos respectivos rigs. Isso elimina grupos órfãos, mas não comprova correspondência entre ossos Girush e MakeHuman.

## O que esta auditoria NÃO comprova

- Não executa animações nem avalia deformação.
- Não valida centros articulares, torções, colapsos de volume, deslizamento dos pés ou alinhamento das mãos com armas.
- Não valida a conversão de unidades (Girush em escala centímetro-like e Innerscene em metros), nem o alinhamento entre rest poses.
- Não autoriza copiar rotações locais diretamente entre os rigs.
- Não autoriza alterar ou normalizar novamente os pesos: eles já estão normalizados nos dados medidos.

## Próxima etapa técnica

Construir um protótipo isolado de retarget por cadeias, usando conversão de unidade explícita e deltas relativos à rest pose. A distribuição do movimento precisa considerar cadeias completas (por exemplo, dois segmentos de braço no destino), preservar proporções individuais das bases masculina e feminina e manter os assets de origem imutáveis. Validar primeiro em cena/teste derivado com poses neutras e movimentos controlados; só depois executar `stand_free`, `run` e `run_armed` e os testes anatômicos definidos no perfil.

**Status:** cobertura e normalização dos pesos aprovadas; retarget e deformação em movimento ainda não aprovados.
