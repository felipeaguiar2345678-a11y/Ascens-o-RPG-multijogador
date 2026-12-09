# Setorização ecológica e pontos de interesse — território inicial

Atualizado em 8 de dezembro de 2026. Este documento define a próxima camada de composição do território ativo. Não altera coordenadas persistentes, polígonos autoritativos, territórios de fauna ou dados do servidor.

## Regra inviolável: aparência não determina nascimento

Cada ponto do mapa possui duas classificações independentes:

1. **Visual:** zona de composição, paleta, densidade e modelos de vegetação.
2. **Ecológica:** `ecossistemaId`, `bioma`, `habitat`, terreno/água e perigo. Esta é a classificação que controla catálogo de espécies, territórios, encontros e nascimento de indivíduos.

A fauna só pode aparecer quando `SistemaAmbientesMundo.contexto_corresponde_a_especie(contexto, especie)` aprovar o ecossistema e o bioma exatos e o habitat de origem ou um habitat alternativo declarado pela própria espécie. A zona visual nunca é usada como permissão de spawn.

Não criar espécies artificiais nem atribuir espécies a novos habitats automaticamente para preencher setores. Se uma nova identidade ecológica for introduzida no futuro, primeiro mapear as espécies existentes, definir explicitamente as espécies compatíveis e testar o nascimento individual nas bordas e no interior do habitat.

## Setores da primeira área

| Setor visual | Ecologia herdada | Composição ambiental |
|---|---|---|
| Campos costeiros | contexto ecológico do ponto | gramíneas baixas, arbustos resistentes, afloramentos e vistas para o litoral |
| Clareiras ocidentais | floresta arcana / bosque / floresta | clareiras irregulares, flores, troncos, cogumelos e árvores espaçadas |
| Bosques altos | floresta arcana / bosque / floresta | copas mais densas, raízes, rochas cobertas e sub-bosque |
| Colinas do istmo | contexto ecológico do ponto | elevações suaves, afloramentos, vegetação de transição e mirantes |
| Campos imperiais | central / planície / planície | campos abertos, manchas de árvores, pedras e ruínas distantes |
| Vale imperial | contexto ecológico do ponto | relevo mais baixo, vegetação de vale e linhas de visão longas |
| Vale ribeirinho | contexto ecológico do ponto; água continua sendo rio | margens úmidas e vegetação ripária sem deslocar o leito nem mudar o habitat aquático |

A tabela visual não substitui a consulta do contexto real. Setores atravessados por rios, lagos, pântanos, cidade ou limites de continente devem usar a classificação específica do ponto, mesmo que visualmente pertençam ao vale ou campo.

## Candidatos de pontos de interesse

As posições abaixo são referências iniciais no sistema de coordenadas do mundo. Antes de instanciar qualquer conteúdo, o código deve validar `Geometria.posicao_na_mini_versao(posicao)`, `Geometria.dentro_do_limite_circular(posicao)` e obter o contexto ecológico. Posição inválida, água, terra reservada ou incompatibilidade de habitat cancela a colocação; não deslocar o ponto silenciosamente para um local arbitrário.

| ID de planejamento | Posição candidata | Conteúdo | Regra ecológica |
|---|---:|---|---|
| clareira_ocidental_ruinas | (400, 900) | ruínas pequenas tomadas pela vegetação | não alterar floresta arcana / bosque / floresta |
| bosque_alto_observatorio | (700, 900) | mirante natural e vestígios de observação | mesma ecologia florestal; não criar spawn no piso de construção |
| istmo_marco_antigo | (960, 1240) | marco de pedra e vista para as duas costas | validar contexto do ponto; manter faixa de circulação |
| aurelia_arredores_fazenda | (1100, 1460) | fazenda/terreno cultivado fora da área urbana | validar ecologia do ponto antes de povoar |
| campos_imperiais_ruinas | (1240, 1540) | ruínas baixas e local de descoberta | central / planície / planície, conforme contexto atual; afastado do leito para caber a estrutura |
| margem_rio_acampamento | (1450, 1250) | acampamento abandonado próximo à margem | o leito permanece rio; a posição antiga (1430, 1220) coincide com o traçado do rio e foi descartada |
| vale_ribeirinho_caverna | (1400, 1400) | entrada de caverna em encosta seca | nunca colocar entrada dentro do polígono aquático; a posição antiga (1320, 1350) coincide com o traçado do rio e foi descartada |

Esses são candidatos de composição, não objetos já colocados no jogo. Coordenadas de estruturas devem ser refinadas após inspeção da costa, relevo e malha 2.5D. A posição final precisa estar em terra ativa, com espaço para colisão e passagem.

## Distribuição e distância

- Não concentrar todos os pontos ao redor do spawn ou da cidade.
- Usar agrupamentos pequenos e espaçados, com áreas naturais vazias entre eles.
- Grandes marcos devem ser reconhecíveis à distância; descobertas menores só aparecem ao se aproximar.
- Preservar linhas de visão, áreas de descanso e rotas naturais sem criar estradas obrigatórias.
- Ruínas, acampamentos e cavernas não devem ocupar o mesmo espaço de territórios reprodutivos ou recursos persistentes.
- Nenhum ponto de interesse deve bloquear rio, costa, rota de NPC, passagem de criaturas ou navegação.
- A distribuição final deve ser determinística por ID e região, para que todos os jogadores vejam o mesmo mundo.

## Contrato de compatibilidade da fauna

Para cada ponto candidato e para cada amostra de terreno criada:
1. Obter o contexto real por `obter_contexto(posicao)`.
2. Confirmar que a posição pertence à terra ativa e não está em água/terra reservada.
3. Obter espécies apenas pelo trio ecológico retornado pelo contexto.
4. Aplicar `contexto_corresponde_a_especie` para a espécie e para cada ponto de nascimento.
5. Em bordas de biomas, validar cada indivíduo separadamente; o contexto do centro do território não autoriza todos os pontos do raio.
6. Se não existir espécie compatível no catálogo, o setor continua válido e sem spawn daquela espécie. Não relaxar filtros para preencher a área.

## Critérios de aceite

- [ ] Cada setor visual preserva uma classificação ecológica explícita e testada.
- [ ] Uma espécie de floresta é aceita em amostras florestais e rejeitada nos campos; o inverso também é testado.
- [ ] Rios, lagos e pântanos não recebem fauna terrestre por causa da decoração visual.
- [ ] Cada ponto de interesse é validado contra terra ativa, costa, água, colisão e ecologia antes de ser instanciado.
- [ ] Nenhum ponto de interesse altera coordenadas persistentes, geografia autoritativa ou territórios da fauna.
- [ ] A distribuição pode ser percorrida em longas distâncias sem telas de carregamento.
- [ ] Capturas e testes em movimento confirmam os setores; imagens estáticas isoladas não aprovam a exploração.

**Status:** especificação e validador geométrico implementados. Os sete candidatos são verificados no centro e no perímetro, com margem de segurança contra costa/água e distância mínima entre estruturas. O teste automatizado confirma a rejeição da antiga posição da caverna sobre o rio e de posições em continentes reservados. A instanciação física das estruturas, colisões com a malha 2.5D e validação visual em movimento continuam pendentes; este documento não declara o território expandido como concluído.
