# Clareira Inicial — platô suspenso e cachoeiras

**Status:** planejamento técnico aprovado para implementação incremental  
**Base:** `reconstrucao-3d-base-2026-12-25`  
**Área explorável:** 80 × 80 metros — invariável  
**Engine:** Godot 4.7.2, renderizador Mobile/Compatibility

## Objetivo visual

Transformar a Clareira Inicial em um platô natural elevado, com quedas d'água monumentais nos quatro lados, nuvens abaixo do nível jogável e montanhas distantes visíveis além do vazio. A geografia deve explicar visualmente o limite da região, sem paredes artificiais aparentes e sem bloquear o horizonte com uma muralha de árvores.

As quatro bordas não devem ser cópias simétricas: variar recortes rochosos, largura e altura das quedas, interrupções por saliências, véus de névoa e trechos parcialmente ocultos pelas nuvens.

## Auditoria da base publicada

A branch de reconstrução contém uma separação útil que deve ser preservada:

- `scripts/3d/mundo_3d.gd` constrói o conteúdo jogável, terreno, vegetação, identidade ambiental, jogador e horizonte.
- `scripts/3d/modelo_terreno_clareira_3d.gd` é a fonte determinística da altimetria.
- `scripts/3d/horizonte_clareira_3d.gd` constrói o cenário decorativo externo, sem navegação nem colisão de terreno.
- `scripts/3d/regiao_externa_3d.gd` encapsula a região e instancia o conteúdo.
- `scenes/3d/regioes/clareira_inicial.tscn` aponta para a cena do mundo.

O horizonte atual já possui:
- terreno decorativo de transição que se estende 36 m além dos 80 × 80 m;
- faixa de floresta externa com distribuição irregular;
- camadas de colinas, cordilheira próxima, montanhas distantes e espigões;
- limites físicos invisíveis alinhados aos quatro lados da área jogável.

O mundo principal chama `_criar_horizonte()` depois de criar terreno e vegetação. O horizonte recebe callbacks de altura/cor e o material do terreno. Isso permite adicionar a nova geografia sem reescrever a geração central.

## Regras que não podem regredir

1. Não alterar a dimensão jogável de 80 × 80 m.
2. Não deslocar o spawn nem mudar o fluxo principal/cena inicial.
3. Não remover nem reposicionar as colisões de limite sem teste de movimento; elas são a proteção física contra sair da região.
4. Não substituir o terreno, a textura de solo, o riacho ou a vegetação já aprovados.
5. Não transformar as cachoeiras em quatro planos retos idênticos.
6. Não ocultar todas as montanhas: a leitura de profundidade precisa continuar aberta.
7. Não adicionar colisão ou navegação ao cenário externo.
8. Preservar o renderizador Mobile/Compatibility e evitar dependência de shaders caros.

## Arquitetura proposta

Implementar a nova geografia como uma camada independente do horizonte, preferencialmente em um script dedicado, por exemplo `geografia_plato_clareira_3d.gd`, instanciado pelo próprio `HorizonteClareira3D`.

A camada será composta por módulos separados:

### 1. Anel rochoso / escarpas

- Construir uma borda irregular que acompanha o perímetro externo do platô.
- Usar segmentos de malha com variação determinística de altura, avanço/recuo e largura.
- Criar saliências e recortes para que a borda pareça geológica, não uma caixa.
- Manter a superfície superior conectada visualmente ao terreno atual.
- Descer a face rochosa abaixo do nível da camada de nuvens.

### 2. Cortinas de água

- Criar várias quedas por lado, com larguras e intervalos diferentes.
- Usar malhas verticais subdivididas para permitir ondulação e variação visual.
- Aplicar material translúcido moderado, com tons frios e alpha controlado; evitar transparência excessiva no Compatibility.
- Separar água principal, véus menores e névoa de impacto em nós distintos.
- Não criar uma cortina contínua opaca que esconda as montanhas.

### 3. Nuvens abaixo do platô

- Criar bancos de nuvens em alturas inferiores à borda, em volumes largos e descontínuos.
- Usar malhas suaves e materiais leves, sem depender de volumetria pesada.
- Deixar aberturas entre bancos para revelar a queda d'água e a profundidade.
- Manter nuvens abaixo da superfície jogável para não cobrir o personagem nem o terreno.

### 4. Montanhas distantes

- Reaproveitar as camadas existentes como base.
- Reposicionar/ajustar a composição somente depois de avaliar a vista no jogo.
- Preservar silhuetas variadas e atmosfera de distância; evitar uma linha uniforme de picos.

## Ordem de implementação

1. Criar a camada de escarpas e validar continuidade visual com o terreno existente.
2. Adicionar uma primeira queda d'água de referência em um único lado para avaliar escala, material e leitura na câmera real.
3. Replicar a lógica com parâmetros próprios nos outros três lados, evitando simetria.
4. Adicionar bancos de nuvens inferiores e névoa localizada.
5. Ajustar a composição das montanhas distantes.
6. Validar os quatro lados, as colisões e o enquadramento com a câmera de terceira pessoa.

## Critérios de aceite

- A região continua medindo exatamente 80 × 80 m de área explorável.
- O jogador não consegue atravessar a borda nem cair do platô.
- O cenário externo não interfere com movimento, fauna, rede ou streaming dos chunks.
- As quatro quedas são visualmente distintas e a borda não parece uma parede quadrada.
- As nuvens aparecem abaixo do platô e não encobrem o terreno jogável.
- Montanhas continuam visíveis em pelo menos parte importante do horizonte.
- O desempenho permanece adequado ao renderizador Mobile.
- A cena abre e roda no Godot 4.7.2 sem erros novos.

## Próxima ação técnica

Implementar primeiro a escarpa e uma única cachoeira de prova em branch isolada. Não integrar todas as quatro quedas nem alterar a cena principal até validar a primeira versão no Godot e revisar uma captura de tela do jogo.
