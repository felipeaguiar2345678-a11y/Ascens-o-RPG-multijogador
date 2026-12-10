# Revisão independente — mapa 2.5D de Aurélia

Este documento prepara uma revisão externa por um segundo modelo de IA (Claude ou outro revisor com acesso ao repositório). A revisão é consultiva: não autoriza alterações diretas na branch principal nem mudanças fora do escopo.

## Estado de referência

- Branch de trabalho: `feature/sincronizacao-altura-atores-25d`
- Commit-base: `3dd9b9380c4f59e4bff717bb5f520a86f4ec5a71`
- Engine: Godot 4.7.2, renderer Compatibility (GL).
- Documento normativo: `godot/docs/DIRETRIZ_FINALIZACAO_MAPA_25D.md`.
- Arquivo central: `godot/scripts/gerenciador_regioes_terreno_25d.gd`.
- Shader da água: `godot/shaders/agua_regional_25d.gdshader`.
- Cidade: `godot/scripts/cidade_aurelia_25d.gd`.

## Objetivo da revisão

Faça uma revisão técnica e visual independente do mapa 2.5D da região inicial (Clareira Inicial, Floresta Arcana, transições naturais e Aurélia). Procure causas concretas para os defeitos visíveis nas capturas reais do Godot: margens de água uniformes/angulares, transições de bioma ainda perceptíveis, composição da vegetação pouco intencional e cidade com escala/arquitetura insuficientes.

Não assuma que uma sugestão é válida apenas por parecer moderna. Confira APIs reais do Godot 4.7.2 e compatibilidade com o renderer Compatibility.

## Restrições inegociáveis

1. Não mexa em combate, missões, economia, classes, criaturas, multiplayer adicional, menus ou outros continentes.
2. Não altere a geografia autoritativa 2D, IDs persistentes, servidor, D1, regras ecológicas ou coordenadas compartilhadas.
3. Não reduza a extensão do mundo nem transforme a região em uma área compacta.
4. Não use o cenário antigo como fallback visual. Após autenticação, o mundo 2.5D deve ser o único mundo renderizado.
5. Não adicione dependências, assets pagos, serviços externos ou plugins pagos.
6. Não substitua os modelos existentes por primitivas genéricas ou cápsulas como solução final.
7. Não altere arquivos diretamente na branch de trabalho. Entregue recomendações e, se implementação for solicitada, trabalhe em branch separada e apresente diff para revisão.
8. Não afirme que algo foi testado sem executar o teste e apresentar o resultado.

## Pontos técnicos para investigar

### Terreno e biomas
- Avalie a grade de alturas e a amostragem ecológica por vértice em `gerenciador_regioes_terreno_25d.gd`.
- Verifique se a interpolação de cores entre vértices realmente suaviza as fronteiras e se há descontinuidade nas bordas entre regiões carregadas.
- Procure uma abordagem robusta de mistura de biomas que não gere manchas retangulares e não exija custo excessivo no Android.
- Avalie normais, triangulação, continuidade de altura e colisão entre regiões vizinhas.

### Água e margens
- Investigue a malha atual de água, que classifica células por amostra central em uma grade de 96×96.
- Explique por que isso produz margens quadriculadas/angulares e proponha uma solução concreta (por exemplo, contorno por marching squares, máscara de distância/shoreline ou triangulação adaptativa), adequada ao Godot 4.7.2.
- Considere rios estreitos, lagos e regiões que cruzam fronteiras de streaming.
- Preserve a classificação ecológica e as coordenadas autoritativas.
- Água deve ter margem integrada ao terreno, profundidade visual, variação sutil e animação compatível com Android; não crie espuma decorativa aleatória que esconda a geometria.

### Vegetação e composição
- Analise a distribuição determinística atual e os limites de densidade por região.
- Sugira composição em agrupamentos naturais, clareiras secundárias, bordas de mata, variação de altura/silhueta e espécies existentes.
- Evite padrões repetitivos, preenchimento aleatório uniforme e trilhas desenhadas.

### Aurélia
- Avalie `cidade_aurelia_25d.gd`: hoje a cidade é construída principalmente com BoxMesh/CylinderMesh e um pequeno conjunto de estabelecimentos.
- Proponha um plano de arquitetura urbana de escala convincente: muralhas contínuas, portões, torres, ruas, praça, quarteirões e marcos visuais.
- Identifique assets existentes que possam ser reutilizados antes de sugerir novos modelos.
- Não alegue que a cidade está concluída apenas porque existem muralhas e edifícios básicos.

### Desempenho e integração
- Avalie custo de geração de malha, consultas ecológicas, instâncias de vegetação, sombras e animação por frame.
- Considere streaming regional, colisões, oclusão e renderer Compatibility.
- Proponha medições reproduzíveis em Android de entrada e médio porte; não invente metas sem medir baseline.

## Formato obrigatório da resposta

1. **Achados confirmados** — com caminhos e funções/linhas específicas.
2. **Problemas prováveis** — separados do que foi comprovado.
3. **Prioridades P0/P1/P2** — impacto visual/técnico e risco.
4. **Plano incremental** — mudanças pequenas, verificáveis e com rollback.
5. **Propostas de código** — somente quando houver contexto suficiente; explique APIs e custo.
6. **Testes necessários** — automação, capturas e percurso contínuo.
7. **O que NÃO deve ser alterado** — para preservar o escopo.

Se tiver acesso a executar Godot, capture a Clareira, Floresta e Aurélia com a mesma câmera e condições da captura-base. Compare antes/depois. Se não tiver execução, declare explicitamente essa limitação e não simule resultados.

## Regra de integração

A revisão externa não é automaticamente aceita. A equipe principal (ChatGPT + usuário) fará triagem, aplicará apenas mudanças compatíveis em commits pequenos e exigirá CI e capturas reais antes de aceitar melhorias visuais.
