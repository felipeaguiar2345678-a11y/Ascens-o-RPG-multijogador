# Primeira área jogável 2.5D — Clareira Inicial e centro de Aurélia

## Escopo ativo

A prioridade aprovada é entregar primeiro um **mini jogo completo, pequeno e realmente jogável**, concentrado somente em:

1. Clareira Inicial, com abrigo, fogueira, recursos e NPCs.
2. Um trecho explorável da Floresta Arcana, com vegetação, criaturas e encontros.
3. A estrada e a aproximação até Aurélia.
4. Uma parte central acessível da cidade, com construções, comércio e NPCs.

A capital de Aurélia deve ser o marco visual da região, mas não é necessário construir agora todo o Império, todas as regiões do mapa-múndi nem os demais continentes.

## O que fica fora desta entrega

- Montanhas Gélidas completas.
- Deserto Ancestral completo.
- Região das Sombras completa.
- Região Central e vulcão completos.
- Novos continentes ou expansão do mapa-múndi.
- Navegação pelo Mar Eterno, barcos, ataques marítimos e criaturas aquáticas.

Essas regiões permanecem no planejamento mundial e serão expandidas depois que a mini versão estiver completa e aprovada.

## Referências de coordenadas já existentes

As referências do mundo autoritativo devem ser preservadas:

- Centro do mundo: `(1200, 1200)`.
- Capital de Aurélia: `(1260, 1010)`.
- Clareira Inicial: `(1190, 1520)`.
- Spawn atualmente usado por `mundo_principal.gd`: `(1190, 1400)`.
- O mapa Tiled jogável continua em `maps/clareira_inicial.tmj`.

As posições acima são referências para composição e integração; não mover o spawn, colisões, perfis persistidos nem limites de gameplay apenas para acomodar arte.

## Direção visual da primeira área

- Câmera superior inclinada, com sensação 2.5D, profundidade, volume e escala coerente entre personagem, árvores, construções e criaturas.
- Clareira central legível, com área livre para movimentação e interações; vegetação mais densa na borda, sem bloquear a exploração livre.
- Floresta organizada em bosques naturais, com espécies, copas, arbustos, samambaias, raízes, flores, pedras e troncos.
- Conexões naturais entre clareira, floresta e Aurélia, sem estradas ou trilhas desenhadas; rios com margens visíveis e travessias coerentes.
- Aurélia deve ser reconhecível: muralhas, portão, torres, telhados, ruas e ao menos um trecho de cidade que o jogador possa visitar.
- NPCs, comércio, recursos e locais interativos precisam estar ligados a sistemas reais, não apenas desenhados no cenário.
- Dia/noite, iluminação e sombras devem seguir o relógio compartilhado.
- Nenhum retângulo, polígono genérico, mockup ou imagem promocional pode ser contado como cenário final.

## Integração técnica

A simulação autoritativa permanece em coordenadas 2D 2400 × 2400 e no servidor. A camada 2.5D deve usar as mesmas posições para representar jogador, aliados, criaturas, recursos e construções. Física, colisões, validação de movimento, combate, persistência e multiplayer não podem divergir da representação visual.

A cena panorâmica `scenes/mapa_regional_aurelia_25d.tscn` é, por enquanto, um estudo isolado de apresentação e composição regional. Ela **não é a área jogável**, não substitui `mundo_principal.tscn` e sua expansão para cinco territórios fica pausada até que a mini versão esteja integrada.

## Ordem de execução

1. Corrigir e testar a entrada: autenticação, criação/recuperação do personagem e transição visível até o mundo.
2. Garantir que o mundo principal realmente inicialize: jogador, avatar, câmera, mapa Tiled, HUD e inventário.
3. Finalizar a Clareira Inicial e o trecho de Floresta Arcana com qualidade visual consistente.
4. Integrar Aurélia acessível, com portão, ruas, construções, NPCs e comércio inicial.
5. Integrar criaturas, habitats, recursos, coleta, fabricação, itens e progressão nesta área.
6. Fechar o ciclo completo do combate: encontro, transição, turno, quatro habilidades, Suprema, vitória/derrota e recompensas.
7. Validar dois clientes reais no mesmo espaço, incluindo presença, movimento, encontros, combate e persistência após reconexão.
8. Revisar HUD, toque/joystick, desempenho e estabilidade em Android.

## Critérios de conclusão da mini versão

A mini versão só será aprovada quando o jogador puder criar conta, criar ou carregar personagem, entrar na Clareira, explorar a floresta, encontrar criaturas, combater, receber recompensas, coletar/fabricar, visitar parte de Aurélia, interagir com outros jogadores e retornar depois sem perder o progresso.

Uma captura estática ou um teste de compilação não substitui o teste de gameplay. A expansão do mapa-múndi só começa depois desse aceite.
