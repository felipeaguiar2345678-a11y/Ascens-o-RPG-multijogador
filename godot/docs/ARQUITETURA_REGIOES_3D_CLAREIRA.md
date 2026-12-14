# Arquitetura de regiões 3D — Ascensão do Soberano

## Decisão de produto

O mundo jogável será dividido em regiões independentes, carregadas sob demanda. A referência é o modelo de áreas regionais de Toram Online, não a reprodução de seu mapa ou identidade visual.

Ordem de produção:
1. **Clareira Inicial** — primeira região 3D completa e jogável.
2. **Floresta Arcana** — cena própria, carregada ao atravessar uma transição natural.
3. **Aurélia** — cena própria, com a cidade e seus acessos/interiores.

Não criar uma única cena contínua com as três regiões. Apenas a região ativa deve permanecer carregada como cenário externo. O estado persistente do jogador e do mundo fica fora das cenas regionais.

## Câmera e leitura espacial obrigatórias

A câmera de jogo é terceira pessoa em perspectiva, atrás e um pouco acima do personagem, com controle livre de rotação e zoom. Não usar câmera ortográfica, visão superior, isométrica ou diorama.

A implementação atual em `scripts/3d/camera_3d.gd` já usa `Camera3D.projection = 0` (perspectiva), distância inicial de 6 m, inclinação inicial de -0,22 rad, rotação por mouse/toque, zoom por roda/pinça, suavização e raycast para evitar atravessar obstáculos. A cena do jogador usa `Camera3D` como filha de `CameraRig`. Esses são fundamentos existentes, não prova de que o enquadramento foi validado em aparelho.

Requisitos de validação visual:
- personagem em escala humana, ocupando proporção natural do quadro;
- horizonte e profundidade visíveis durante a exploração;
- câmera atrás do personagem, sem enquadramento superior;
- rotação livre no toque direito e movimento independente no lado esquerdo;
- colisão de câmera em troncos, rochas, paredes e folhagem densa;
- folhagem/copa não pode esconder o personagem por longos períodos;
- FOV e distância precisam ser avaliados em tela de celular.

## Estado auditado no branch reconstrucao-3d

### Já existe
- `scenes/3d/mundo_3d.tscn` e `scripts/3d/mundo_3d.gd`.
- Terreno procedural com ruído, malha e colisão HeightMap.
- Streaming de chunks de terreno em grade 20 × 20 m, com vizinhança ativa.
- Ambiente, luz solar e vento animando instâncias de vegetação.
- Controlador `CharacterBody3D`, avatar visual, controles móveis e snapshots espaciais.
- Contrato de snapshot com `region_id`, posição XYZ, rotação, velocidade e estado no chão.
- Gerenciador autoload para carregamento assíncrono de interiores.
- Câmera em perspectiva de terceira pessoa em `scripts/3d/camera_3d.gd`.

### Limitações confirmadas
- `mundo_3d.gd` declara uma área de 80 × 80 m e quatro por quatro chunks possíveis.
- A distribuição procedural foi ampliada para tentar 54 árvores, 112 arbustos e 520 pontos de grama, além de samambaias, trevos, flores silvestres, cogumelos e pedras em MultiMesh. Os alvos são tentativas de geração, não garantias de quantidade: o relevo, as distâncias e os limites podem descartar pontos. A densidade e a presença das camadas extras agora são verificadas pelo teste de terreno.
- `gerenciador_areas_3d.gd` conhece oito interiores e a cena externa genérica; não possui catálogo nem fluxo de transição entre Clareira, Floresta e Aurélia.
- O jogador transmite snapshots XYZ, mas o próprio controlador ainda documenta projeção/compatibilidade com consumidores legados Vector2 no servidor.
- A cena 3D continua separada da cena principal de conexão em `project.godot`. A migração do fluxo principal ainda não foi demonstrada.
- A validação de snapshots no servidor usa o catálogo regional, mas a confirmação autoritativa de mudança de região ainda não existe. Isso bloqueia a ativação segura de Floresta Arcana/Aurélia até a implementação de RPC de transição e persistência de `region_id`.
- Foi criado `scripts/3d/catalogo_regioes_3d.gd`: no momento, somente `clareira_inicial` está ativa, com limites locais 0..80 m e altura -8..24 m. Floresta Arcana e Aurélia permanecem ausentes/inativas até terem cenas e limites próprios.
- A validação de snapshots no servidor agora consulta o catálogo usando o ID do último snapshot confirmado. O ID recebido do cliente precisa coincidir com esse ID; portanto, mudar `region_id` num pacote de movimento não efetua transição.
- O snapshot confirmado mantém o ID regional autorizado em vez de reescrever sempre `clareira_inicial` no ponto de publicação.
- Foi adicionado `tests/teste_catalogo_regioes_3d.gd` para verificar catálogo, regiões inativas e rejeição de tentativa de troca de ID por snapshot. O teste ainda precisa ser executado no Godot.
- O workflow `validar-godot.yml` agora monitora a branch `clareira-3d-regioes`, também roda em pull requests para `reconstrucao-3d` e executa testes específicos do catálogo e da cena regional. A execução remota ainda precisa concluir para confirmar a compilação e os testes.
- A nova cena `scenes/3d/regioes/clareira_inicial.tscn` é um invólucro regional que instancia o conteúdo 3D existente e atribui o ID correto ao jogador. Ela não amplia o terreno nem transforma o protótipo 80 × 80 em cenário final.
- A posição legada padrão é convertida por `AdaptadorCoordenadas3D`; não se deve reinterpretar nem apagar coordenadas persistidas sem um adaptador explícito de região.
- A captura antiga que exige câmera ortográfica está obsoleta para esta direção e não pode aprovar a Clareira.

## Contrato de cada região

Cada região externa deverá ter uma cena própria e um identificador estável:
- `clareira_inicial`
- `floresta_arcana`
- `aurelia`

Cada cena deve declarar:
- ID e versão do layout;
- ponto(s) de entrada e saída com identificadores estáveis;
- posição local de spawn e orientação inicial;
- limites jogáveis e volumes de transição;
- terreno visual e colisão correspondentes;
- ambiente, iluminação, áudio e regras climáticas;
- vegetação/objetos com colisões e LOD/instancing apropriados;
- pontos de interesse e interações;
- pontos de ancoragem para fauna e jogadores remotos;
- limites de streaming e orçamento de desempenho para Android.

As cenas regionais não devem guardar inventário, equipamento, atributos, missões ou progresso como estado exclusivo da cena. Esses dados pertencem ao estado persistente do jogador/servidor.

## Fluxo de transição regional

**Estado de implementação:** fluxo especificado, ainda não habilitado. O catálogo atual só permite `clareira_inicial`; não disparar troca de cena regional até a RPC autoritativa, a validação de destino e a persistência de região estarem implementadas e testadas.

1. O jogador entra no volume/portal de saída.
2. O cliente envia uma solicitação de mudança com região de origem, destino, ponto de entrada e identificador da transição.
3. O servidor valida se a transição é permitida e responde com confirmação/negação. O cliente não pode mudar `region_id` por conta própria.
4. Após confirmação, salvar snapshot XYZ, rotação, perfil visual e estado transitório necessário.
5. Carregar a PackedScene de destino em thread e exibir estado de carregamento sem deixar o jogador cair em cena vazia.
6. Trocar a cena externa, descarregando a anterior.
7. Instanciar/restaurar o jogador no ponto de entrada, aplicar perfil/equipamento e restaurar estado visual.
8. Reassociar controles móveis, câmera, fauna e jogadores remotos à nova região.
9. Publicar a nova região/posição para o servidor e aguardar o estado autoritativo.
10. Em falha, cancelar a troca e manter ou restaurar a região de origem.

A troca não deve avançar o relógio do mundo por si só. A estalagem continua sendo a única fonte dos buffs já definidos, sem avançar o tempo do servidor.

## Coordenadas e compatibilidade

Cada região usa coordenadas locais XYZ. O servidor deve identificar o jogador por região + posição local, não interpretar coordenadas locais de duas cenas como se fossem o mesmo plano global.

Enquanto os consumidores legados Vector2 existirem:
- manter os campos antigos sem sobrescrevê-los com coordenadas locais;
- criar uma tabela explícita de transformação por região, com versão;
- não inferir a região apenas pela posição;
- rejeitar snapshots de regiões desconhecidas ou transições não confirmadas;
- migrar persistência por etapas, com leitura compatível e escrita versionada.

## Escopo da Clareira Inicial — definição de “completa”

A Clareira não será aprovada apenas porque o terreno procedural aparece. Deve conter:
- relevo natural amplo, com áreas planas para jogar e bordas de terreno orgânicas;
- solo com variação visual coerente (grama, terra úmida, folhas, pedras e raízes), sem padrão repetitivo óbvio;
- agrupamentos de árvores com espécies, alturas, copas e espaçamento variados;
- arbustos, samambaias, flores, cogumelos, capim e pequenas plantas em densidade natural;
- riacho/água com margens, leito e colisões/limites coerentes, se incluído no layout aprovado;
- troncos caídos, rochas, clareiras menores e marcos naturais;
- acampamento/ponto inicial com objetos interativos e leitura visual clara;
- colisões físicas para terreno e objetos sólidos, sem bloquear indevidamente vegetação fina;
- fauna com pontos de surgimento coerentes e ancorados ao relevo;
- iluminação diurna, céu, sombras, vento, áudio ambiente e variações de clima;
- personagem, controles móveis, câmera e HUD funcionais;
- desempenho medido em Android, inclusive streaming e memória;
- transições de entrada/saída preparadas para a futura Floresta, sem carregar a Floresta inteira junto.

## Portões de aprovação

A Clareira só é considerada concluída quando todos forem demonstrados:
1. cena regional própria, carregável sem depender do mapa 2D como cenário;
2. execução dentro do projeto Godot 4.7.2, não apenas render externo;
3. personagem 3D controlável com câmera em perspectiva de terceira pessoa;
4. colisão de terreno e obstáculos validada;
5. vegetação e objetos com densidade/variedade de cenário final, não os atuais números de protótipo;
6. controles móveis e câmera validados em aparelho;
7. streaming sem buracos, travamentos graves ou chunks ausentes;
8. persistência e sincronização de região testadas com servidor;
9. transição de saída/retorno sem perder perfil, inventário ou posição;
10. captura de jogo em perspectiva ao nível do personagem, acompanhada de relatório de testes.

## Não fazer

- Não usar o mapa Tiled antigo como cenário visual final.
- Não transformar a Clareira em mapa de cima, isométrico ou tabuleiro.
- Não juntar as três regiões numa única cena externa gigante.
- Não montar prédios modulares por suposição de pivô/eixo sem inspeção de módulos e prova de encaixe.
- Não apagar versões originais, LODs ou fontes dos assets.
- Não declarar integração, teste em Android, teste de servidor ou conclusão sem execução e evidência correspondentes.
