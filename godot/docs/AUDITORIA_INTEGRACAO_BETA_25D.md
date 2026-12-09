# Auditoria de integração — Beta 2.5D

**Branch:** `feature/beta-25d-perspectiva-interiores`  
**Base auditada:** `abf3449bcf8c4359e976c5f94a1a9e9046525fe4`  
**Godot:** 4.7.2  
**Estado:** auditoria técnica inicial; nenhum estágio abaixo é declarado concluído apenas por possuir scripts, cenas ou testes.

## Regras de conclusão

Um estágio só pode ser marcado como concluído quando:
1. a implementação funcional existe nos caminhos reais do jogo;
2. está integrada ao fluxo principal, sem caminho paralelo de demonstração;
3. preserva contratos de rede, identidade, posição, persistência e compatibilidade necessários;
4. possui testes automatizados relevantes e resultados registrados;
5. a experiência visual foi inspecionada quando o estágio envolve apresentação;
6. não depende de marcadores geométricos, atores duplicados ou dados simulados para substituir conteúdo final.

Estados usados: **Presente** (há sistema/artefato), **Parcial** (há implementação, mas integração ou conteúdo incompletos), **Pendente** (não encontrado ou não implementado), **Em validação** (execução automatizada em andamento). Presença de teste não prova cobertura completa.

## Roteiro obrigatório de conclusão

| # | Estágio | Evidências / arquivos principais | Estado inicial | Critério de conclusão |
|---|---|---|---|---|
| 1 | Unificar arquitetura 2.5D | `godot/scenes/mundo_principal.tscn`; `godot/scripts/mundo_principal.gd`; `godot/scripts/apresentacao_mundo_25d.gd`; `godot/scripts/prototipo_clareira_25d.gd`; `godot/scripts/ponte_atores_25d.gd` | **Parcial — bloqueador principal** | Mundo, cidade, interiores, jogador, NPCs, criaturas e combate usam uma arquitetura 2.5D integrada no fluxo principal; remover dependência da apresentação antiga como base definitiva sem perder autoridade de simulação, colisões, movimento, rede ou salvamento. |
| 2 | Preservar e converter criação de personagem | `godot/scripts/catalogo_criacao_personagem.gd`; `godot/scripts/avatar_personagem.gd`; `godot/scripts/criacao_personagem.gd` | **Parcial** | Raça, sexo, cabelo, anatomia, rosto, aparência, classe e equipamento persistidos no perfil produzem o modelo 2.5D correspondente; validar todas as opções sem substituir o criador existente por protagonista genérico. |
| 3 | Completar modelos e animações de criaturas | `godot/scripts/gerenciador_criaturas_25d.gd`; `godot/scripts/catalogo_familias_criaturas_25d.gd`; `godot/scripts/criatura_errante_visual.gd`; `godot/scripts/palco_combate_25d.gd`; `godot/assets/criaturas/` | **Pendente / parcial** | Cada espécie tem modelo, anatomia, escala, rig/animações e transformações próprios; o mesmo indivíduo conserva identidade e aparência do mundo ao combate. Marcadores geométricos e fallback 2D não contam como arte final. |
| 4 | Completar ciclo de combate | `godot/scripts/palco_combate.gd`; `godot/scripts/palco_combate_25d.gd`; scripts de combate, habilidades, Suprema, Ally e invocações | **Parcial** | Jogador, aliados, invocações e inimigos aparecem no mesmo palco 2.5D; habilidades, Suprema, poções, ferimentos, derrota, recompensas e cooperação funcionam integrados e persistem corretamente. |
| 5 | Completar Aurélia e Floresta Arcana | `godot/scenes/aurelia_*.tscn`; `godot/scripts/gerenciador_npcs_25d.gd`; `godot/scripts/sistema_estabelecimentos_aurelia.gd`; `godot/scripts/apresentacao_interior_estabelecimento.gd` | **Parcial** | Cidade e floresta jogáveis, com edifícios, interiores, NPCs, serviços, recursos e encontros integrados à mesma arquitetura e à persistência compartilhada. As oito cenas renderizadas precisam de inspeção visual e validação funcional individual. |
| 6 | Conectar progressão e economia | scripts de inventário, equipamentos, oficina, moedas, missões, biblioteca e alquimia | **Parcial** | Inventário, equipamento, fabricação, poções, durabilidade, reparo, seis moedas, missões e biblioteca usam dados consistentes e fluxos jogáveis. Ankhar é moeda ancestral não conversível; não duplicar essa moeda nem tratá-la como ausente. |
| 7 | Fechar persistência do mundo | scripts de rede, D1/Worker, relógio, eventos, ecologia, Jǫrmungandr, Ally e salas cooperativas | **Parcial — infraestrutura já validada em CI** | Estado global consistente entre jogadores e reconexões; relógio, lua, eventos, ecologia, chefe, salas e economia persistem e recuperam corretamente. Dry-run e check da API não substituem testes de sessão real com dois clientes. |
| 8 | Completar exploração marítima | scripts de mapa/oceano e cenas marítimas; procurar/implementar navegação, barcos e redemoinho | **Pendente** | Barcos pilotáveis, viagem pelo Mar Eterno e redemoinho como passagem para novas regiões, sem espalhar continentes no mapa inicial. |
| 9 | Validar mini versão completa | fluxo de entrada, criação, mundo, combate, progressão, salvamento, reconexão e Android | **Pendente** | Dois jogadores entram, exploram Aurélia/Floresta, combatem, evoluem, obtêm itens, salvam, desconectam e reconectam sem perda ou divergência; validar em Android e inspecionar acabamento visual. |
| 10 | Ferramentas e conteúdo externo | pipeline Blender/Godot e fontes de assets | **Contínuo** | Usar ferramentas/ativos externos quando agregarem valor; conferir licença, atribuição, compatibilidade, custo e impacto no desempenho antes da incorporação. Não contratar ferramentas ou comprar ativos sem autorização. |

## Inventário observado na auditoria

- 955 caminhos rastreados no inventário anterior.
- 348 scripts `.gd`, 26 cenas `.tscn`, 202 testes `godot/tests/teste_*.gd`.
- 8 cenas de interiores de Aurélia: alquimia, biblioteca, clínica, estalagem, ferraria, guilda, mercado de armaduras e mercado de armas.
- 100 SVG, 15 PNG, 1 WEBP, 4 GLB/GLTF no inventário anterior; os modelos GLB/GLTF encontrados concentram-se em vegetação/natureza.
- `godot/assets/criaturas/` contém fixture de teste, não o catálogo final de modelos de espécies.
- Há 77 arquivos Kotlin legados no repositório; a prioridade continua sendo Godot/mundo compartilhado, não retomar o APK antigo antes da conclusão.
- A classificação de testes por palavras-chave é apenas um mapa inicial, não uma comprovação de cobertura funcional.

## Achados arquiteturais confirmados

### Mundo e apresentação
- `godot/scenes/mundo_principal.tscn` tem raiz `Node2D`, script `mundo_principal.gd` e instância `apresentacao_mundo_25d.tscn`.
- `mundo_principal.gd` continua como simulação principal 2D e fonte de verdade de movimento/estado no momento.
- A apresentação regional 2.5D **já está conectada ao fluxo exterior**: ao entrar no mundo sem um interior ativo, `mundo_principal.gd` chama `definir_apresentacao_25d_ativa(true, true)`. Portanto, não é correto classificá-la como um protótipo totalmente desconectado.
- `apresentacao_mundo_25d.gd` estende `CanvasLayer`, cria um `SubViewport` e começa oculta; o mundo exterior solicita sua ativação e o componente instancia o piloto 3D sob demanda.
- `prototipo_clareira_25d.gd` fornece o cenário regional 3D e os visuais, mas ainda funciona como camada de apresentação sobre a simulação 2D — não como raiz definitiva que unifica mundo, colisões, movimento, rede e persistência.
- O avatar local existente é reaproveitado em um `SubViewport` e exibido no cenário como `Sprite3D` billboard. Isso preserva o perfil e a aparência já construídos, mas ainda não é um modelo 3D articulado/rigado.
- `ponte_atores_25d.gd` projeta atores 2D autoritativos em visuais 3D e declara que não altera velocidade, colisão, posição de rede ou estado de origem. É uma ponte de migração, não a arquitetura final.
- Os testes de apresentação, ator vivo, streaming e ponte já cobrem partes importantes desse contrato; ainda é necessário ampliar a validação de ciclo completo entre exterior/interior, salvamento/reconexão e ausência de divergência visual após correções autoritativas.

### Personagem
- `catalogo_criacao_personagem.gd` mantém opções e validação por sexo, aparência, raça e classe.
- `avatar_personagem.gd` é um avatar articulado em camadas 2D; a migração deve derivar o modelo 2.5D do mesmo perfil persistido, preservando as opções existentes.

### Criaturas e NPCs
- `gerenciador_criaturas_25d.gd` usa identidade e estado persistentes, mas documenta os modelos geométricos como marcadores temporários.
- `gerenciador_npcs_25d.gd` projeta representantes 3D, mas documenta a cena 2D como autoridade temporária e não cria localmente missões ou serviços.
- `criatura_errante_visual.gd` é visual 2D; a integração de modelo final deve manter identidade entre mundo e combate.

### Biblioteca e alquimia
- `sistema_conhecimento_biblioteca.gd` contém catálogo/pesquisa de livros, mas sua API observada oferece `listar_livros()` e `pesquisar(termo)`; não foi identificada API completa de aprender habilidade, descobrir habilidade de outra classe ou treinar habilidade própria.
- Regras da biblioteca devem ser desenhadas antes de implementar: requisitos, custos, limites, progressão e equilíbrio entre classes. Não converter em loja comum.
- Não foi identificado sistema completo de poções/alquimia; oficina/ferraria não deve ser confundida com fabricação de poções.
- Poções precisam respeitar a regra de no máximo duas de cada tipo por combate e uso ilimitado no mundo.

### Economia
- Seis denominações existentes: Bronzhar, Ferrak, Auréon, Diamyr, Jaderys e Ankhar.
- As cinco primeiras são conversíveis; Ankhar é ancestral e não conversível.

### Exploração marítima
- O inventário anterior não encontrou implementação de navegação real de barcos nem do redemoinho como passagem; oceano visual e serpente oceânica não substituem esses sistemas.

## Validação automatizada de referência

Workflows `Validar projeto Godot`:
- Run `48270323428` (commit `abf3449bcf8c4359e976c5f94a1a9e9046525fe4`): **concluído com sucesso**.
- Run `48274548720` (commit `f61a46d2101f17975923cd0976455940502dd7f0`): **concluído com sucesso**, 21 etapas concluídas.
- Run `48274652822` (commit `c0a03629d0835369fe5d73da3e7963d0d29611e3`): **concluído com sucesso**; artefato de interiores gerado novamente para o commit que contém a inspeção visual.
- Importação do projeto, armas, scripts críticos e todos os testes automatizados passaram.
- As oito cenas de interiores foram renderizadas para artefato de auditoria; isso comprova geração de capturas, não aprovação visual.
- Lease, Wrangler dry-run, API de persistência global, imagem Docker nativa e imagem ARM64 passaram.
- Artefato `interiores-aurelia-abf3449bcf8c4359e976c5f94a1a9e9046525fe4` foi criado e tem retenção de sete dias a partir de 2026-12-09.
- Nenhuma publicação em produção foi executada.

## Próximos passos operacionais

1. Inspecionar as oito capturas do artefato, registrando problemas visuais por interior.
2. Consolidar a matriz de integração do estágio 1: ativação exterior, entrada/saída de interiores, jogador local/remoto, criaturas, streaming regional, coordenadas, colisão, salvamento, reconexão e troca de região.
3. Implementar a próxima fatia arquitetural no fluxo de transição exterior/interior, mantendo uma única fonte de verdade para estado, posição, rede e persistência; não criar um segundo simulador local.
4. Só declarar a arquitetura 2.5D unificada quando o ciclo completo estiver integrado e coberto por testes de regressão; depois converter o perfil de criação para representação 2.5D mais rica, sem perder os dados existentes.
5. Somente depois ampliar modelos finais de criaturas, combate e conteúdo.
6. Atualizar este documento em cada etapa com commit, testes, evidências e bloqueios.

## Restrições de execução

- Não gerar APK nem publicar/deploy em produção sem autorização explícita.
- Não remover nem substituir sistemas existentes sem mapear dependências e preservar compatibilidade.
- Não compactar o mundo: Aurélia e Floresta Arcana são o núcleo inicial; Mar Eterno e redemoinho dão acesso a outras regiões.
- Missões são opcionais e oferecidas por NPCs; não criar quadro obrigatório ou tutorial forçado.
- Manter HUD enxuto, com relógio junto à minimapa e painel Ally somente quando houver Ally ativo.


## Inspeção visual do artefato de interiores — 2026-12-09

**Artefato:** `interiores-aurelia-abf3449bcf8c4359e976c5f94a1a9e9046525fe4`  
**Resultado:** oito PNGs foram baixados e inspecionados visualmente em conjunto. A renderização passou tecnicamente, mas os interiores **não estão aprovados visualmente**.

### Achados observados nas oito capturas

- **Problema comum de composição:** a câmera mostra os ambientes em vista elevada/isométrica muito rígida, com paredes frontais e laterais ocupando grande parte da imagem; o espaço útil e os objetos ficam pequenos.
- **Corte de personagens:** aparecem fragmentos de personagens no limite superior das imagens, indicando enquadramento/posicionamento de atores fora da composição pretendida.
- **Geometria provisória:** paredes, divisórias, balcões, mesas e portas são volumes simples e repetidos. A linguagem visual ainda parece bloco de protótipo, não interior final de fantasia.
- **Baixa densidade de ambientação:** os ambientes têm poucos objetos identificadores, quase nenhum detalhe de uso, iluminação ou decoração específica; há grandes áreas vazias.
- **Identidade funcional pouco legível:** a alquimia tem poucos elementos de laboratório; biblioteca não comunica acervo; clínica não tem conjunto claro de atendimento; ferraria não apresenta forja completa; guilda e mercados não têm ambientação suficiente para distinguir suas atividades sem depender do rótulo.
- **Consistência:** a paleta e a estrutura geral se repetem, mas a repetição de volumes e mobiliário reduz a identidade de cada estabelecimento.

### Pendências visuais por ambiente

| Interior | Problema observado | Trabalho necessário |
|---|---|---|
| Alquimia | Poucos elementos de laboratório e prateleiras; balcões simples | Bancadas alquímicas, frascos, ingredientes, caldeirão/equipamentos, armazenamento e luz temática |
| Biblioteca | Poucos livros e mobiliário; espaço vazio | Estantes com acervo, mesas de leitura, livros/objetos de estudo, iluminação acolhedora e ponto de interação |
| Clínica | Poucos elementos médicos e leitos/atendimento pouco definidos | Macas, armários, instrumentos, plantas medicinais, balcão e zonas de tratamento |
| Estalagem | Mesas/cadeiras e iluminação muito simples; pouco aconchego | Balcão de recepção, mesas, bancos, lareira, quartos/elementos de descanso e iluminação quente |
| Ferraria | Bancadas e blocos não comunicam uma forja completa | Bigorna, fornalha, martelos, tenazes, armas/armaduras em exposição, faíscas e luz de fogo |
| Guilda | Pouca identidade visual e funcional | Balcão de atendimento, mapas, avisos opcionais de missões, troféus, mobiliário e área de reunião |
| Mercado de armaduras | Poucos itens expostos; volumes genéricos | Manequins, suportes, conjuntos de armaduras, escudos, prateleiras e balcão comercial |
| Mercado de armas | Exposição de armas insuficiente e pouco legível | Suportes de armas, espadas, lanças, arcos, vitrines e balcão comercial |

### Critério de reaprovação visual

Cada interior deve ser capturado em resolução de jogo e inspecionado individualmente, com:
1. câmera e enquadramento sem cortes acidentais de NPCs/jogador;
2. arquitetura com materiais, profundidade e acabamento coerentes com o tema;
3. conjunto de objetos que identifique claramente a função do estabelecimento;
4. iluminação e paleta próprias, sem perder unidade com Aurélia;
5. pontos de interação legíveis e posicionados corretamente;
6. circulação livre para o jogador e câmera;
7. validação funcional de entrada, saída e serviço correspondente.

Não corrigir os oito interiores com uma troca global de cor ou apenas mais cubos. A melhoria deve usar modelos/props coerentes, composição, iluminação e identidade por estabelecimento. Reutilização de ativos é aceitável quando não apaga a personalidade de cada espaço.

**Decisão:** manter o estágio 5 como **Parcial**. A captura comprova que as cenas renderizam; a inspeção comprova que ainda exigem trabalho visual significativo.
