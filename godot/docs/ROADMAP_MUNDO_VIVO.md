# Roadmap de construção do mundo vivo

Este arquivo é o quadro de execução do plano preservado integralmente em `PLANO_MUNDO_EXPLORAVEL_E_BONITO.md`. Ele registra fatos do repositório, estado das etapas, critérios de aprovação e próximas ações. Atualize o quadro a cada avanço; não marque uma região como concluída só por ter novos objetos ou texturas.

## Direção que não muda

- A imagem enviada pelo jogador é a referência artística e geográfica do mundo.
- O mapa-múndi ilustrado e os cenários exploráveis são entregas diferentes: o primeiro apresenta o mundo; os segundos são áreas realmente jogáveis.
- Adotar uma direção 2.5D de fantasia pintada, preservando o renderizador Compatibility e a legibilidade em Android.
- Não construir pontes terrestres sobre o Mar Eterno. Continentes separados; travessias por barco, com portos, ilhas, encontros e criaturas aquáticas.
- Preservar o multiplayer, a autoridade do servidor, a persistência, os perfis, os equipamentos, o relógio global e a ecologia que já existem.
- Não usar dispersão aleatória ou grandes quantidades de objetos repetidos como substituto de composição artística.
- Qualquer ferramenta paga, serviço externo pago ou API com custo exige explicação de custos e aprovação explícita antes de ser ativada.

## Etapas e estado atual

| Etapa | Escopo | Estado |
|---|---|---|
| 1 | Clareira Inicial | Em desenvolvimento; ainda não aprovada visualmente |
| 2 | Floresta Arcana | Planejada |
| 3 | Império de Aurélia | Planejada |
| 4 | Montanhas Gélidas e Deserto Ancestral | Planejada |
| 5 | Região das Sombras e Região Central | Planejada |
| 6 | Mar Eterno | Planejada; sem pontes entre continentes |
| 7 | Integração, desempenho, multiplayer e Android | Planejada para depois das regiões |

## Etapa 1 — Clareira Inicial

### Já existe no projeto

- Mapa regional Tiled em `godot/maps/clareira_inicial.tmj`.
- Camada de terreno com 341 células ocupadas.
- Camadas autorais da Floresta Arcana: 66 árvores, 23 objetos de sub-bosque e 8 objetos de troncos/rochas.
- Camadas próprias da Clareira Inicial com 7 árvores, 9 objetos de sub-bosque, 3 objetos de troncos/rochas e 4 detalhes de flores/fungos.
- Textura vetorial de solo da clareira ampliada para 1024 × 768.
- Filtro no importador Tiled para restringir a decoração da clareira ao perímetro permitido no Império de Aurélia.
- Testes ampliados para verificar camadas, objetos, limites geográficos e espaço central.
- Textura vetorial do prado retrabalhada para remover anéis concêntricos e bordas escuras; a transição agora usa alpha suave para misturar com o terreno.
- Três abrigos com silhuetas próprias (cabana, abrigo de lona e construção redonda em pedra/palha); as coordenadas e interações originais foram preservadas.
- Estradas redesenhadas para alcançar as bordas oeste e sudeste do prado; não partem mais do centro do acampamento nem cruzam fogueira/abrigos.
- Captura real do commit `d4441ce103c27d2f519942415b18bb014e80e870` concluída com sucesso e revisada; o cenário confirma o solo mais suave, abrigos variados e caminhos fora do centro.
- Captura e suíte automatizada do commit anterior à nova textura foram aprovadas; a nova textura e os três abrigos aguardam a próxima captura e execução da suíte.

### Ainda não aprovada

A captura real do Godot mostrou que a clareira continua com leitura artificial: bordas e manchas do terreno chamam atenção, os abrigos ainda parecem elementos isolados e o caminho não se integra suficientemente à composição. A vegetação periférica precisa formar grupos mais convincentes, com escala, profundidade e transição natural. A área central deve permanecer desobstruída para circulação, fogueira, abrigos e interações.

### Próximas ações, em ordem

1. Revisar a composição do solo e eliminar contornos/gradientes que pareçam anéis geométricos.
2. Harmonizar a borda do prado com o terreno ao redor; nenhuma forma deve parecer um decalque circular sobre o mapa.
3. Redesenhar a trilha como parte do terreno, com largura variável, curvas suaves, bordas gastas e conexão coerente com a estrada para Aurélia.
4. Reorganizar os bosques periféricos em grupos assimétricos com clareiras secundárias, árvores de espécies e alturas variadas e sub-bosque de escala compatível.
5. Revisar os abrigos, fogueira, bancada, placa e elementos de descanso para que pertençam ao mesmo estilo visual.
6. Verificar sobreposição por profundidade, colisões, corredores e pontos de interação; não deslocar as coordenadas autoritativas sem migração planejada.
7. Capturar a cena real de dia, crepúsculo e noite; inspecionar a região em movimento e em diferentes posições de câmera.
8. Rodar os testes da clareira, Tiled, arte, movimento, ecologia e multiplayer. Só aprovar após revisão visual e técnica.

## Critérios obrigatórios para aprovar qualquer região

- [ ] Composição visual coerente em zoom próximo e distante.
- [ ] Terreno, vegetação, objetos e construções usam a mesma direção artística.
- [ ] Transições naturais entre materiais e biomas.
- [ ] Nenhuma repetição evidente, carimbo visual ou dispersão sem intenção.
- [ ] Escala consistente com personagens, criaturas e equipamentos.
- [ ] Profundidade e oclusão corretas quando o jogador passa atrás/à frente de objetos.
- [ ] Colisões, passagens e navegação funcionais; água e falésias bloqueiam o movimento a pé quando apropriado.
- [ ] Pontos de interesse exploráveis, com entradas, recursos, NPCs ou descobertas relevantes.
- [ ] Fauna e recursos correspondem ao habitat e ao ciclo de horário/eventos.
- [ ] Aparência de dia, entardecer, noite e eventos celestes validada por capturas reais.
- [ ] Áudio e atmosfera regional revisados.
- [ ] Desempenho medido em Android; qualidade não deve depender de efeitos impossíveis de manter no aparelho-alvo.
- [ ] Multiplayer e persistência preservados.
- [ ] Suíte automatizada relevante aprovada e captura revisada antes de marcar a etapa concluída.

## Ferramentas e responsabilidades

- **Godot 4.7.2:** cena jogável, TileMapLayer, Terrain Sets, física, navegação, shaders, iluminação, oclusão, partículas e integração multiplayer.
- **Tiled 1.12.2:** composição manual de camadas de terreno, objetos, vegetação, caminhos e pontos de interesse.
- **Blender:** produção de modelos e assets 2.5D/3D, com exportação GLB pelo pipeline já existente em `godot/tools/blender/exportar_glb_ascensao.py`.
- **Krita:** pintura e retoque de texturas e elementos ilustrados.
- **Inkscape:** arte vetorial e materiais de terreno.
- **Python:** ferramentas auxiliares para validar mapas, distribuir dados de forma controlada, gerar relatórios e inspecionar a composição.
- **GitHub Actions:** importação do projeto, testes automatizados e capturas reais do Godot.

Ferramentas não substituem direção de arte. Cada recurso produzido deve ter uso definido, escala coerente, integração no jogo e aprovação visual.

## Validação registrada até agora

- Captura real do mundo, dos biomas e do mapa-múndi concluída com sucesso no workflow `Capturar cena real do mundo` associado ao commit `d4441ce103c27d2f519942415b18bb014e80e870`.
- A suíte completa, a compilação dos scripts, a configuração do Worker (sem publicação), a API de persistência e a validação da imagem Docker padrão passaram no commit `81cdc6d25ec005313b6cf3b6200f92078947bb4a`; a etapa ARM64 ainda estava em andamento. A validação do ajuste final das coordenadas está pendente.
- A captura revelou que o mapa-múndi ainda é uma representação circular simplificada e que a clareira precisa de mais trabalho artístico.
- A suíte completa falhou no teste antigo `teste_filtro_bioma_tiled.gd`, que interpretava camadas novas da clareira como se fossem camadas da floresta. O teste foi corrigido para avaliar somente as camadas `Floresta_Arcana/*`; falta confirmar uma execução posterior bem-sucedida.
- A captura visual anterior é uma referência de diagnóstico, não uma aprovação da etapa 1.

## Regra de progresso

Trabalhar uma melhoria por vez, com calma. Antes de editar, identificar os sistemas afetados. Depois de editar, validar importação, testes e captura real. Corrigir regressões antes de avançar. Não acelerar a conclusão, não substituir a referência artística e não marcar etapas como prontas sem evidência.
