# Migração definitiva do mundo para 2.5D

## Decisão de produto e arquitetura

O mapa 2.5D regional de Aurélia é o único mundo visual de exploração do jogo. A apresentação 2D antiga não poderá permanecer como camada, alternativa, fallback visual, mapa oculto ou cena paralela depois da conclusão. A cena de conexão multiplayer continua sendo a porta de entrada do jogo; esta decisão não altera login, criação de personagem ou conexão com o servidor.

A migração deve preservar os dados e as regras autoritativas existentes. Isso não significa preservar o renderizador antigo. Sistemas de jogo que hoje dependem de nós 2D precisam ser desacoplados e adaptados para o mundo 2.5D; componentes exclusivamente visuais antigos devem ser removidos ao final.

## Auditoria do estado atual

### 1. A cena principal ainda é 2D

- `godot/project.godot` inicia em `res://scenes/conexao_multiplayer.tscn`.
- `godot/scenes/mundo_principal.tscn` instancia um nó raiz `Node2D` com `mundo_principal.gd`.
- A cena regional 2.5D não é a cena principal. Ela é instanciada por `apresentacao_mundo_25d.tscn`, dentro de um `CanvasLayer` e de um `SubViewport`.
- `apresentacao_mundo_25d.gd` começa oculta (`iniciar_oculta = true`) e só cria o piloto quando a apresentação é ativada.
- Se a câmera 3D não estiver disponível, o componente esconde a apresentação e deixa o mundo 2D como visual de segurança.

Conclusão: a arquitetura atual é uma apresentação 3D opcional sobre o mundo 2D, não a substituição do mundo.

### 2. O movimento continua pertencendo ao personagem 2D

`godot/scripts/jogador.gd` estende `CharacterBody2D`. Seu `_physics_process` lê o teclado/joystick, calcula `velocity`, consulta `SistemaColisoes.trajeto_valido`, executa `move_and_slide()` e envia `global_position` ao servidor a cada 0,1 segundo.

O piloto 2.5D não recebe o comando de movimento. Ele observa o `Node2D` autoritativo e atualiza o avatar 3D. Portanto, o personagem mostrado em 3D é atualmente uma representação visual acompanhada, e não o ator que explora fisicamente o cenário.

### 3. A ponte atual é unidirecional

- `ponte_coordenadas_25d.gd` converte posição 2D do mundo para coordenadas locais X/Z e oferece a conversão inversa.
- `ponte_atores_25d.gd` lê `origem_2d.global_position`, calcula a posição 3D, consulta a altura do terreno e move apenas o nó visual.
- O próprio script documenta que não altera velocidade, colisão, posição de rede nem estado dos atores de origem.
- O piloto sincroniza o avatar e a câmera no `_process`, inclusive após teleporte e atualizações recebidas por outros sistemas.

A conversão matemática é uma base reutilizável, mas não constitui ainda uma arquitetura de movimento 3D autoritativo.

### 4. O terreno regional já possui streaming e colisão próprios

`gerenciador_regioes_terreno_25d.gd` transforma a posição 2D em coordenadas locais e carrega uma vizinhança de regiões 3D. Cada região cria malha de relevo, `HeightMapShape3D`, superfície de água, vegetação e, quando aplicável, a composição de Aurélia.

A implementação atual usa regiões de 24 unidades, grade de 24 subdivisões e raio de carregamento 1 (uma vizinhança 3×3). A atualização é chamada pelo piloto a partir da posição do ator 2D externo. A colisão regional é criada na camada 2 e o próprio código afirma que o movimento 2D e o servidor continuam autoritativos.

Isso prova que há uma base de terreno 3D com colisão física, mas ainda não prova que o jogador colide e se movimenta nela. O movimento 2D não consulta essas formas 3D.

### 5. A migração dos sistemas de jogo ainda está incompleta

`mundo_principal.gd` continua sendo um controlador `Node2D` extenso e concentra criação e interação de NPCs, criaturas, recursos, estruturas, lojas, interiores, descanso, placas, abrigos, multiplayer e interfaces. O personagem, jogadores remotos e criaturas são atualmente encaminhados à apresentação 2.5D como origens 2D.

O sistema `sistema_colisoes_mundo.gd` também valida trajetos em coordenadas 2D, amostrando a geometria antiga e obstáculos descritos nesse plano. Não se deve desligar esse sistema antes de existir uma validação equivalente no mundo novo para limites, terreno, obstáculos, estruturas destrutíveis e áreas protegidas.

### 6. Os testes atuais validam a ponte, não a substituição

Existem testes de conversão/altura e de sincronização de ator vivo, incluindo:
- `teste_ponte_atores_25d.gd`
- `teste_integracao_ator_vivo_25d.gd`
- `teste_renderizacao_piloto_subviewport_25d.gd`
- `teste_apresentacao_mundo_25d.gd`

Eles verificam a representação visual 3D, os atores remotos, as criaturas, a câmera, a conversão inversa e a suspensão do SubViewport. Entretanto, `teste_apresentacao_mundo_25d.gd` também exige explicitamente que a apresentação comece oculta e que a cena principal contenha a camada 2.5D oculta. Esse contrato de teste representa a arquitetura provisória atual e terá de ser substituído quando o 2.5D assumir a cena principal.

O workflow `.github/workflows/validar-godot.yml` executa os testes `godot/tests/teste_*.gd` e deve continuar sendo a barreira obrigatória de regressão durante toda a migração.

## Plano de execução obrigatório

### Etapa A — Movimento e coordenadas autoritativos no 2.5D

1. Criar um ator de exploração 3D real, com `CharacterBody3D`, controlador de entrada e câmera 3D ativa.
2. Fazer o movimento físico consultar o terreno e obstáculos do mundo 3D, incluindo as colisões regionais; não basta mover um `Node3D` visual.
3. Definir uma única transformação oficial entre coordenadas físicas 3D e coordenadas persistidas no servidor. A origem, escala, eixo vertical e arredondamento devem ser centralizados, documentados e cobertos por testes.
4. Adaptar o envio e recebimento de posição multiplayer para converter entre o estado 3D de exploração e o formato de coordenadas persistido atualmente. O servidor continua autoritativo; o cliente não pode inventar posição confirmada.
5. Garantir que teleporte, knockback, reconexão, carregamento de perfil e reaparecimento atualizem o ator 3D e a posição persistida sem saltos ou dupla aplicação.
6. Manter testes de ida e volta, limites do mundo, fronteiras regionais, altura, terreno inclinado, bloqueios, teleporte e divergência entre previsão local e confirmação do servidor.

**Critério de saída:** o personagem realmente anda, para, colide e é acompanhado pela câmera no terreno 2.5D; a posição persistida e a posição multiplayer continuam corretas sem depender do movimento do `CharacterBody2D` antigo.

### Etapa B — Jogadores remotos e criaturas

1. Substituir a origem 2D dos jogadores remotos por estados de rede convertidos para atores 3D.
2. Preservar aparência, raça, equipamento, animação, vida e remoção de jogadores.
3. Migrar criaturas persistentes para entidades 3D que leem e atualizam o estado ecológico autoritativo, incluindo espécie, mutação, liderança, morte, posição e comportamento.
4. Remover os SubViewports de avatar 2D usados apenas como ponte visual quando os modelos/animações definitivos 3D estiverem prontos.
5. Testar entrada/saída de jogador, reconexão, snapshots atrasados, criatura morta, criatura removida e atualização de perfil.

**Critério de saída:** nenhuma entidade visível no mundo de exploração depende de um nó visual 2D para existir ou se posicionar.

### Etapa C — Interações, NPCs, recursos e construções

Migrar para coordenadas e colisões do mundo 3D:
- NPCs e diálogos;
- mercadores, lojas, ferreiro, clínicas e interiores;
- coleta de árvores, ervas, fungos, pedras e recursos;
- fogueira, descanso, abrigos, placas e pontos de interesse;
- criaturas, chefes e interações de domesticação;
- entradas e saídas de construções.

As regras de negócio, inventário, missões, recompensas e persistência devem ser reaproveitadas sempre que forem independentes de apresentação. Não duplicar regras em uma segunda implementação só para contornar dependências de nós 2D.

**Critério de saída:** o jogador consegue explorar a região e usar os serviços essenciais sem precisar que o mapa antigo ou seus nós de colisão estejam ativos.

### Etapa D — Substituição da cena principal

Somente depois das etapas anteriores:
1. Transformar o mundo de exploração em uma cena 3D/2.5D principal, preservando a entrada pelo fluxo de conexão multiplayer.
2. Remover o `CanvasLayer` de apresentação, o `SubViewport` que servia de overlay e o modo de ativação opcional.
3. Remover o fallback visual para o mapa antigo. Falha de carregamento do novo mundo deve produzir erro explícito e impedir entrada no mundo, nunca revelar o mapa antigo silenciosamente.
4. Migrar HUD, minimapa, relógio, indicadores, inventário e controles para a nova cena, preservando o estilo aprovado e evitando poluição visual.
5. Excluir as cenas, texturas e scripts exclusivamente visuais do mapa antigo quando não houver mais dependências. Não apagar regras de jogo, dados de mundo ou persistência que ainda sejam necessárias.
6. Atualizar testes para exigir que o mundo 2.5D seja a única cena de exploração e que nenhuma referência visual ao mapa antigo seja carregada.

**Critério de saída:** ao entrar no mundo após o login, existe apenas o cenário 2.5D. Não há mapa 2D atrás, por baixo, oculto, como fallback ou como segunda opção.

### Etapa E — Validação de qualidade e desempenho

- Percorrer continuamente Clareira Inicial, Floresta Arcana, transição e Aurélia.
- Confirmar que o terreno não apresenta emendas, buracos, bordas artificiais, saltos de altura ou regiões vazias durante o streaming.
- Validar rios, margens, elevações, vegetação, construções, oclusão, sombras e transições atmosféricas.
- Medir desempenho em Android com carregamento regional, jogadores remotos e criaturas simultâneas.
- Validar sessões multiplayer com entrada, movimento, combate, teleporte, reconexão e persistência.
- Capturar imagens diretamente do jogo executado no Godot; imagens conceituais não contam como prova de integração.

## Regras de segurança da migração

- Não ativar o overlay como se fosse substituição concluída.
- Não apagar o mapa antigo antes de migrar as funções que ainda dependem dele.
- Não manter o mapa antigo como fallback visual no produto final.
- Não mudar o formato persistido no servidor sem migração e compatibilidade testadas.
- Não implantar servidor, publicar Worker ou gerar APK sem autorização explícita.
- Não declarar uma etapa concluída apenas porque a cena carrega ou porque os atores aparecem. A etapa só termina quando movimento, colisão, interação, rede e persistência correspondentes passam nos testes.

## Próxima fatia técnica

A próxima implementação deve ser a fundação de movimento 3D autoritativo e a conversão de coordenadas de rede. Antes de conectar o controle ao novo ator, mapear todas as chamadas de `enviar_posicao_jogador`, recebimento de snapshots, validação de movimento e teleporte. Essa fatia deve incluir testes próprios e não deve simplesmente fazer o `CharacterBody2D` continuar andando fora da tela.


## Registro de implementação — primeira fatia do controlador 3D

Foi criado `godot/scripts/jogador_exploracao_25d.gd` como controlador físico isolado, sem substituir ainda o personagem conectado ao servidor.

O novo controlador:
- estende `CharacterBody3D` e usa `move_and_slide()` para deslocamento físico no plano X/Z;
- cria uma cápsula física no próprio corpo;
- usa camada 1 para o personagem e máscara 2 para consultar o piso regional;
- recebe direção virtual `Vector2`, compatível com a forma de entrada usada pelo joystick atual;
- converte a velocidade de referência de pixels por segundo para unidades 3D usando a escala configurada;
- converte a posição persistida `Vector2` para a posição local/global 3D e oferece a conversão inversa;
- aceita atualização da altura do terreno sem alterar as coordenadas persistidas X/Y;
- permite bloquear o controle sem destruir o estado físico.

Foi criado `godot/tests/teste_controlador_movimento_25d.gd` para verificar o tipo físico, cápsula, camadas de colisão, conversão de coordenadas, velocidade, deslocamento no plano, bloqueio de controle e atualização de altura.

### Limite deliberado desta fatia

O novo controlador ainda não foi conectado à cena principal nem à RPC de movimento. O servidor continua recebendo `Vector2`, validando a velocidade e os obstáculos pela geometria autoritativa existente. Não seria seguro enviar coordenadas 3D ao protocolo atual sem migrar também as validações, teletransportes, snapshots e estados de interior.

O teste foi adicionado à suíte automática do workflow, mas o resultado do GitHub Actions ainda precisa ser consultado após o commit. Portanto, esta implementação está registrada como código criado, não como teste aprovado nem como substituição de produção.

## Registro de implementação — vento na vegetação regional

A auditoria confirmou uma diferença importante entre o piloto da Clareira e o streaming regional: o piloto já animava copas de árvores por pivôs próprios e aplicava vento à vegetação baixa, mas os modelos instanciados pelo gerenciador de regiões eram estáticos.

Foi adicionada uma camada de vento ao `gerenciador_regioes_terreno_25d.gd`:
- árvores regionais recebem oscilação lenta e de baixa amplitude;
- arbustos recebem movimento um pouco mais perceptível;
- grama, samambaias e cobertura verde recebem maior flexibilidade;
- pedras e cogumelos permanecem imóveis;
- cada planta recebe fase espacial própria para evitar movimento sincronizado;
- registros de pivôs são descartados quando a região é descarregada, evitando referências órfãs no streaming.

O movimento é apenas visual: não altera colisões, posição persistida, ecologia ou autoridade do servidor. A animação já existente de copas no piloto da Clareira foi preservada, sem substituição.

Foi criado `godot/tests/teste_vento_vegetacao_regional_25d.gd` para verificar intensidades por categoria, oscilação temporal, amplitude limitada, imobilidade de objetos rígidos e limpeza de referências. **O teste foi adicionado, mas ainda não há resultado de execução confirmado pelo GitHub Actions.** Esta fatia não significa que animais estejam migrados para modelos 3D nem que o mundo 2.5D já seja a cena principal.

## Registro de implementação — preservação dos estados visuais das criaturas

A revisão da ponte de criaturas encontrou um risco de perda visual: o proxy 2.5D recebia nome, espécie, mutações e alguns indicadores, mas não copiava todos os dados usados pelo desenho da criatura. Isso podia apagar diferenças de anatomia, porte, ecossistema, voo e movimento na representação 2.5D.

A sincronização agora inclui, quando a propriedade existe tanto na origem quanto no proxy:
- tipo corporal, porte e ecossistema;
- estado anatômico das partes;
- estado e perfil de voo, altitude e ataque aéreo;
- queda e impacto visual;
- alvo, velocidade, direção, arranque, frenagem, inclinação de curva, deslizamento e impacto no solo;
- além da identidade, espécie, mutações, comportamento, liderança e aura já transportados.

A cópia é protegida por inspeção das propriedades disponíveis nos dois nós; não tenta definir propriedades inexistentes. A entidade original continua sendo a única origem de verdade e o servidor continua controlando posição e comportamento.

Foi ampliado `teste_apresentacao_mundo_25d.gd` para verificar porte, tipo corporal, ecossistema, anatomia e vetor de movimento após a sincronização.

**Limite que permanece:** a criatura 2.5D ainda é desenhada pelo proxy 2D numa textura apresentada por `Sprite3D` billboard. Esta alteração preserva os dados e a aparência atual; não equivale à migração para modelos 3D articulados. O próximo trabalho é produzir/adaptar modelos 3D por família anatômica e ligar suas animações aos mesmos estados autoritativos, sem descartar a representação existente antes da substituição validada.
