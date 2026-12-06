# Renderização compartilhada de criaturas — mapa e combate

## Regra de identidade visual

A criatura encontrada na exploração e a criatura apresentada na batalha devem usar o mesmo componente visual. O combate não deve reconstruir a espécie por meio de uma segunda coleção de silhuetas.

## Componente canônico

- `godot/scripts/criatura_errante_visual.gd` é o componente visual canônico.
- O mapa instancia o componente com interação e rótulo de mundo habilitados.
- O palco de combate instancia o mesmo script por `configurar_visual_combate(dados, escala)`, com interação e rótulo de mundo desabilitados.
- A batalha altera posição e escala do nó; não troca sua anatomia, paleta, mutações ou marcas de liderança.
- A invocação aliada também reutiliza o mesmo componente.

## Dados de aparência

O componente recebe, quando disponíveis:

- `especieId`, `tipoCorpo`/`categoriaCorpo`, ecossistema, bioma e habitat;
- identidade visual, cor-base, cores de mutação e aura;
- mutações, raridade, líder/chefe e anatomia/porte.

A classificação anatômica está centralizada em `obter_familia_visual_dados`. Tanto o mapa quanto o palco consultam essa função, evitando que uma espécie com ID opaco seja classificada de maneira diferente só porque o combate recebeu mais metadados.

## Ciclo de vida no combate

O palco mantém um nó visual por ID de indivíduo. Ele posiciona os nós a cada atualização, remove visuais de inimigos derrotados/ausentes e não cria hitboxes de interação de mundo dentro da arena. A lógica de dano, turnos e recompensas continua autoritativa no servidor.

## Limite atual

A unificação garante consistência entre os dois modos, mas o componente ainda usa desenho procedural 2D simplificado. Isso não equivale à arte final de cada espécie. A evolução futura deve substituir o desenho interno por spritesheets ou modelos 2.5D/3D compartilhados, mantendo o mesmo contrato de dados e o mesmo ID visual nos dois modos.
