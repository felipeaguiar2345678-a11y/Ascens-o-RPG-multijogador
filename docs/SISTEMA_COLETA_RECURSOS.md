# Coleta de recursos do mundo

A coleta do jogador é independente da ecologia da fauna. Os estoques de vegetação, biomassa, detritos e carcaças usados pela cadeia alimentar não são itens de inventário e não são consumidos por jogadores.

## Distribuição contextual

Os pontos de coleta são gerados deterministicamente a partir de uma grade mundial com deslocamento pseudoaleatório estável. Cada candidato consulta o contexto geográfico autoritativo de `SistemaAmbientesMundo` e a geometria dos continentes; recursos terrestres não são criados em água, áreas urbanas, canais oceânicos ou perto demais da costa.

A mesma semente por célula produz os mesmos IDs, posições e variações visuais em servidor e clientes. O desenho usa pequenas variações de escala e tonalidade para evitar uma repetição visual rígida. Isso permite que o cliente desenhe e identifique o recurso próximo sem escolher posição, bioma, recompensa ou quantidade. O servidor continua validando sessão, combate, posição, bioma, distância, recuperação e persistência do inventário.

## Materiais e fabricação

A distribuição atual usa somente materiais já existentes no inventário e nas receitas: Madeira Arcana, Erva Lunar e Cogumelo Arcano. A lista pode crescer quando novos materiais forem cadastrados no catálogo de itens e nas receitas. Materiais especiais e de maior raridade continuam vindo principalmente dos drops autoritativos das criaturas.

## Recuperação

O tempo de recuperação continua individual por ponto e por jogador, armazenado em `coletaRecursos` no perfil. Os recursos ambientais usados pela fauna permanecem no repositório ecológico global e não compartilham estoque, cooldown ou itemId com a coleta do jogador.
