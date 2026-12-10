# Primeira área jogável 2.5D — Clareira Inicial e centro de Aurélia

## Escopo ativo

A prioridade aprovada é entregar primeiro um **mini jogo completo, pequeno e realmente jogável**, concentrado somente em:

1. Clareira Inicial, com abrigo, fogueira, recursos e NPCs.
2. Um trecho explorável da Floresta Arcana, com vegetação, criaturas e encontros.
3. A transição selvagem e orgânica até os arredores de Aurélia, sem estrada ou trilha desenhada.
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
- Conexão contínua e orgânica entre Clareira Inicial, Floresta Arcana e Aurélia, sem estradas, trilhas desenhadas, placas ou corredores artificiais. O jogador descobre os locais explorando o terreno.
- Dentro de Aurélia, ruas e praças urbanas fazem parte da arquitetura da cidade; elas não se prolongam como estradas pelo campo.
- A floresta deve conter bosques densos, variações de relevo, clareiras secundárias e pontos de interesse discretos, sem limites artificiais de espécies ou criaturas.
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
3. Completar visualmente a Clareira Inicial e a Floresta Arcana em 2.5D, incluindo relevo, vegetação, água, sombras e pontos de exploração.
4. Integrar visualmente os arredores e a parte central de Aurélia ao mesmo cenário 2.5D contínuo.
5. Validar a região inteira em movimento, com transições sem emendas, escala coerente, oclusão e desempenho Android.
6. Só depois do aceite visual do mapa retomar sistemas de gameplay, combate, NPCs, multiplayer prático e demais frentes.

## Critérios de conclusão da mini versão

A mini versão só será aprovada quando o jogador puder criar conta, criar ou carregar personagem, entrar na Clareira, explorar a floresta, encontrar criaturas, combater, receber recompensas, coletar/fabricar, visitar parte de Aurélia, interagir com outros jogadores e retornar depois sem perder o progresso.

Uma captura estática ou um teste de compilação não substitui o teste de gameplay. A expansão do mapa-múndi só começa depois desse aceite.


## Decisão de execução atual — 2026-12-03

O foco ativo foi restringido pelo jogador ao mapa e à qualidade visual 2.5D. Não abrir frentes paralelas de combate, missões, economia, expansão de criaturas ou outras funcionalidades enquanto a região visual não estiver pronta. Não impor limite de espécies ou criaturas como solução de desempenho; consultar e preservar as especificações já existentes no código.

A conexão entre Clareira Inicial, Floresta Arcana e Aurélia deve ser contínua, mas sem estradas ou trilhas rurais. A orientação é exploração livre: o terreno, a vegetação e os marcos naturais devem sugerir possibilidades sem guiar o jogador por corredores evidentes. A cidade pode manter sua malha urbana própria.

O piloto 2.5D atual é uma amostra isolada e não está integrado à cena jogável. A captura real do commit `45386cc5ff5b8d36fc95af769ba902d8e2343775` mostra a qualidade-base de árvores, sub-bosque, terreno e riacho; a captura da cena principal confirma que o mundo de produção ainda usa a apresentação 2D anterior. A suíte Godot 4.7.2 passou integralmente nesse commit. Portanto, a integração 2.5D e a composição da região completa continuam pendentes; não declarar o mapa concluído por causa do piloto ou da aprovação dos testes.

## Incremento recente do piloto local

- A composição isolada da Clareira Inicial recebeu uma formação rochosa secundária, parcialmente encoberta por samambaias, posicionada fora do acampamento e sem placa, brilho ou trilha de indicação.
- O teste do piloto verifica a presença do marco e sua distância do centro, para preservar a descoberta por exploração.
- Este marco ainda pertence ao piloto 2.5D isolado; não significa que a região completa esteja integrada à cena principal.
- A retirada de estradas e trilhas rurais do mundo 2D foi enviada separadamente e aguarda validação automatizada no commit mais recente.

## Expansão do entorno da Clareira

- O piloto 2.5D passou de 80 para 120 unidades de extensão, com subdivisão proporcional do terreno para preservar o relevo.
- Uma nova camada de árvores é distribuída deterministicamente em manchas orgânicas além do núcleo da clareira. A densidade varia com ruído; os intervalos não formam estradas, trilhas ou linhas artificiais.
- O teste regional verifica a extensão do terreno e a continuidade da mata distante. A mudança amplia o cenário visual do piloto, mas ainda não representa integração à cena principal nem substitui a composição completa da Floresta Arcana e de Aurélia.

## Decisão de escopo — mapa único da mini versão (2026-12-07)

A mini versão terá **um único mapa grande, contínuo e jogável**, limitado às seguintes áreas conectadas:

1. **Aurélia**, incluindo a parte acessível da cidade, muralhas, portões, estabelecimentos e arredores.
2. **Floresta Arcana**, incluindo a Clareira Inicial, bosques, rios, clareiras secundárias, habitats e pontos de exploração.

A Clareira Inicial não será tratada como um mapa separado: ela integra a mesma massa territorial e o mesmo espaço explorável da Floresta Arcana/Aurélia. O primeiro mundo terá somente essas duas grandes regiões terrestres, mas será extenso e incluirá oceano navegável, pequenas ilhas e pontos marítimos de exploração. Ilhas pequenas não contam como novos continentes nem liberam os biomas reservados.

Montanhas Gélidas, Deserto Ancestral, Região das Sombras, Região Central austral, outros continentes e suas artes podem permanecer no repositório como conteúdo reservado à versão final, mas **não podem aparecer como destinos, áreas jogáveis, pontos de mapa ou regiões acessíveis da mini versão**. Não apagar assets ou sistemas reaproveitáveis apenas para ocultá-los do escopo atual.

A geometria e os contratos de persistência já existentes devem ser preservados durante a integração. A implementação deverá separar explicitamente a geografia mundial planejada da geografia ativa da mini versão, para não destruir o planejamento da expansão futura nem permitir que o personagem entre em áreas ainda não entregues.

### Critérios específicos para a integração do mapa único

- A cena efetivamente usada por `mundo_principal.tscn` deve apresentar a área 2.5D regional integrada, não apenas manter o piloto oculto ou uma captura isolada.
- O streaming de terreno deve acompanhar o jogador continuamente entre a Clareira Inicial, a Floresta Arcana e Aurélia, mantendo a mesma posição autoritativa 2D, colisões, atores, criaturas e sincronização multiplayer.
- A borda do espaço jogável deve ser natural e coerente; regiões reservadas não podem ser acessadas por caminhada, teleporte, movimento inválido ou alteração de coordenadas enviada pelo cliente.
- O mapa e o minimapa da mini versão devem mostrar somente Aurélia, Floresta Arcana, Clareira Inicial e elementos naturais pertencentes a essa área.
- O Mar Eterno faz parte do primeiro mundo e deve ser explorável por barcos, com ilhas pequenas, naufrágios, embarcações abandonadas, tesouros e criaturas marinhas. A navegação deve respeitar limites e persistência próprios, sem permitir desembarque em regiões reservadas.
- A integração só será considerada concluída depois de testes de entrada no mundo, deslocamento contínuo, colisões, streaming, sincronização de atores/criaturas, reconexão e desempenho Android.

Esta decisão substitui qualquer interpretação anterior de que os cinco continentes seriam parte da entrega jogável da mini versão. O mapa panorâmico de cinco continentes permanece apenas como material de planejamento e não é o mapa ativo da mini versão.

### Implementação da área ativa — 2026-12-07

A primeira camada de integração do escopo foi aplicada no código:

- A cena regional 2.5D instancia somente as massas de terra de **Floresta Arcana** e **Aurélia**.
- Um **istmo natural** foi adicionado entre as duas costas para formar uma passagem terrestre contínua; ele é terreno, não estrada.
- Clareira Inicial continua dentro do território imperial de Aurélia.
- Montanhas Gélidas, Região das Sombras, Região Central, Deserto Ancestral, arena setentrional e vilas reservadas não são instanciados na apresentação regional da mini versão.
- O mapa principal e a interface de mapa usam a lista de geografia ativa da mini versão.
- A validação autoritativa de movimento terrestre e a verificação de trajetos do servidor passaram a usar a área ativa; personagens com posição persistida em regiões reservadas retornam ao ponto seguro de início ao entrar.
- A geometria completa de cinco continentes permanece preservada para a versão final.

**Validação ainda pendente:** os workflows Godot 4.7.2 e captura visual precisam terminar no commit mais recente. A implementação só será considerada aprovada após o teste de geometria/istmo, movimento terrestre, cena regional e captura real confirmarem que a área é contínua e que nenhum território reservado aparece.


## Decisão geográfica atualizada — primeiro mundo terrestre e marítimo (2026-12-08)

Esta decisão substitui qualquer trecho anterior que adiava toda a navegação marítima para depois da mini versão.

### Limite de regiões terrestres

O primeiro mundo jogável contém exclusivamente duas grandes regiões terrestres conectadas:

- **Clareira Inicial e Floresta Arcana**, formando a grande massa florestal explorável.
- **Aurélia e seus arredores**, formando a segunda grande área terrestre integrada à primeira por terreno natural.

A extensão do primeiro mundo não deve ser reduzida para caber na mini versão. A escala deve permitir exploração prolongada, com variações de relevo, rios, lagos, cavernas, ruínas, bosques densos, clareiras escondidas e pontos de interesse distribuídos organicamente. Extensão não pode significar terreno vazio ou repetição procedural sem identidade.

### Oceano como terceira camada de exploração

O Mar Eterno pertence ao primeiro mundo desde o início, como espaço marítimo explorável e não apenas como borda visual. O escopo marítimo inclui:

- Pequenas ilhas e ilhotas naturais, afastadas em diferentes distâncias da costa; algumas comuns e outras raras.
- Praias, enseadas, recifes, rochedos, cavernas costeiras e ruínas em ilhas.
- Barcos abandonados, navios encalhados, destroços e naufrágios parcialmente submersos.
- Baús, tesouros, recursos e equipamentos escondidos, com recompensas proporcionais ao risco e à raridade do local.
- Criaturas marinhas e encontros perigosos durante a navegação, perto de naufrágios e em áreas marítimas especiais.
- Condições de mar, tempestades, neblina, vento e visibilidade que tornem a viagem diferente em cada ocasião.
- Barcos como meio de deslocamento; o sistema deve permitir descobrir locais sem revelar todos os pontos de interesse antecipadamente.

As ilhas do primeiro mundo são pontos menores de exploração ligados ao Mar Eterno. Não podem ser usadas para introduzir Montanhas Gélidas, Deserto Ancestral, Região das Sombras ou outros biomas continentais reservados.

### Redemoinho e mundos futuros

O grande redemoinho oceânico será uma passagem especial para expansões futuras. Ele não deve ser confundido com uma ilha comum nem com um simples ponto de teleporte exposto desde o início. Sua travessia dará acesso a outros mundos, incluindo Montanhas Gélidas e demais regiões reservadas, somente quando esses conteúdos forem liberados.

Até lá:
- As regiões futuras não aparecem como destinos acessíveis no mapa ou minimapa.
- Não é possível alcançá-las navegando ao redor dos limites do primeiro mundo.
- O oceano do primeiro mundo continua explorável sem abrir passagem para os continentes futuros.
- A geometria mundial reservada e os contratos de coordenadas/persistência permanecem preservados.

### Requisitos técnicos antes de considerar a navegação pronta

1. Separar explicitamente posição terrestre caminhável, posição navegável e desembarque válido; não reutilizar a validação de caminhada como se fosse navegação.
2. Manter barcos, ocupantes, velocidade, estado de navegação e localização persistidos e sincronizados no mundo multiplayer.
3. Garantir que todos os jogadores vejam o mesmo barco, naufrágio, ilha, criatura e evento marítimo.
4. Validar colisão/contorno de ilhas, aproximação da costa, embarque e desembarque sem teleporte ou atravessamento de terra.
5. Fazer streaming regional marítimo para não carregar o oceano inteiro de uma vez, mantendo a escala ampla do mundo.
6. Criar testes para ilhas ativas, áreas de desembarque, bloqueio de continentes futuros, persistência de embarcações e sincronização multiplayer.
7. Confirmar a experiência com capturas reais e teste de navegação dentro do Godot; documentação e testes isolados não equivalem a gameplay concluído.

**Regra final:** o primeiro mundo é grande e contínuo na sua exploração terrestre e marítima, mas contém somente Clareira Inicial/Floresta Arcana e Aurélia como grandes regiões terrestres. Ilhas, naufrágios e oceano enriquecem esse mundo; o redemoinho reserva os outros mundos para o futuro.


## Direção visual de Aurélia e transição pelo portão — 2026-12-09

A cidade inicial deve permanecer compacta nesta etapa, com os oito estabelecimentos físicos já catalogados, praça central e portão principal reconhecível. A referência de câmera e apresentação é Toram Online, preservando materiais, arquitetura e identidade próprios de Ascensão do Soberano.

A câmera externa mantém o enquadramento 2.5D de exploração. Ao atravessar o limite do portão, a câmera aproxima-se gradualmente para apresentar melhor fachadas, NPCs e ruas; continua seguindo o personagem, sem travar o movimento nem converter a cidade em uma arena de combate. A regra usa margem de retorno para evitar alternância rápida quando o jogador permanece junto ao portão.

A primeira camada visual construída para a cidade inclui o arco do portão com folhas abertas, pavimentação de ligação à praça e uma fonte central. Os oito prédios continuam com IDs estáveis e áreas de entrada individuais.

**Limite desta etapa:** a mudança de enquadramento é visual e local, baseada na posição do personagem em relação ao centro urbano. Ela não substitui a validação autoritativa de entrada/saída da cidade nem implementa ainda uma nova instância multiplayer urbana. Essa integração permanece sujeita aos critérios de presença compartilhada e persistência descritos no plano de cidade segura.


## Incremento de densidade gráfica na camada regional de produção — 2026-12-09

- O gerenciador efetivamente usado pela apresentação regional passou a avaliar 72 candidatos por região, em vez de 44.
- A Floresta Arcana agora usa um orçamento visual próprio, escalado pela densidade ecológica: árvores, arbustos, cobertura verde e cogumelos têm limites maiores do que na clareira e nos campos abertos.
- Uma máscara de ruído determinística cria manchas orgânicas de mata, mantendo a composição reproduzível ao descarregar e recarregar regiões.
- O streaming permanece em janela 3×3 de regiões de 24 unidades; isso é apenas a área carregada ao redor do jogador, não o tamanho total do território.
- Testes automatizados específicos foram ampliados para verificar a diferença de densidade entre floresta e clareira e impedir cobertura verde genérica em montanhas.
- **Validação pendente:** a suíte Godot 4.7.2 e as capturas da cena principal/gerenciador regional precisam concluir no branch ativo. Este incremento não aprova o mapa completo nem substitui a inspeção visual e o teste Android.

## Migração total para apresentação 2.5D padrão — 2026-12-10

A partir desta decisão, a apresentação regional 2.5D deixa de ser um piloto opcional e passa a ser a apresentação visual padrão de todo o mundo externo jogável da mini versão. A cena principal deve ativá-la automaticamente ao entrar em uma área externa; o jogador não deve continuar vendo o mapa 2D antigo como apresentação paralela.

### Cobertura visual obrigatória

- Clareira Inicial, incluindo o acampamento e seus arredores.
- Transição contínua da Clareira para a Floresta Arcana, com densidade de vegetação coerente com cada habitat.
- Floresta Arcana completa dentro da região inicial explorável, sem substituir a mata por uma textura plana ou por repetição de objetos.
- Rios, lagos, pântanos, margens, relevo, recursos coletáveis e pontos de interesse seguindo as coordenadas geográficas autoritativas.
- Aurélia, incluindo portão, praça, fachadas e os oito estabelecimentos catalogados, com aproximação gradual da câmera ao entrar na área urbana.
- Personagem local, jogadores remotos, criaturas persistentes e NPCs renderizados em 2.5D, mantendo aparência e posição provenientes dos registros reais do jogo.

### Arquitetura preservada

A mudança é da apresentação, não da autoridade da simulação. O mundo 2D continua responsável por coordenadas, movimento, colisões, interações, combate, rede e persistência. A ponte 2D→3D apenas espelha atores reais; o terreno regional 3D fornece a superfície visual e suas consultas de altura para posicionamento dos modelos. Não criar um segundo jogador, uma segunda fauna, um relógio local ou estado paralelo.

O SubViewport 2.5D ocupa a área de jogo e fica acima do canvas antigo. HUD, joystick, inventário e controles continuam interativos e devem permanecer acima da paisagem visual. Interiores mantêm sua própria cena/apresentação e não podem ser cobertos pela camada externa. Se a inicialização do 2.5D falhar, a entrada no mundo deve apresentar um bloqueio/aviso explícito; não deve voltar silenciosamente à arte 2D como se a migração estivesse concluída.

### Critérios para declarar a migração concluída

1. Cena principal iniciando automaticamente com SubViewport 2.5D visível, câmera 3D ativa e gerenciador regional carregando a janela 3×3 ao redor do jogador.
2. Captura separada da textura interna 2.5D e da imagem final composta com HUD, comprovando que o 2.5D está efetivamente na tela principal.
3. Testes de movimento, teleporte, reconexão, jogadores remotos, NPCs, criaturas persistentes e preservação das coordenadas autoritativas.
4. Inspeção visual real da Clareira, Floresta, água e Aurélia na escala normal de jogo e na escala de cidade.
5. Validação de controles, desempenho e estabilidade em Android.

A ativação automática e o streaming regional já têm cobertura em testes automatizados. Isso, sozinho, não comprova a qualidade visual nem substitui as capturas compostas e o teste no aparelho. Até esses critérios passarem, o trabalho permanece em validação e não se declara a mini versão pronta.
