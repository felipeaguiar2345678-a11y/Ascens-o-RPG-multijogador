# Catálogo global de criaturas geradas

## Objetivo
O catálogo recebe criaturas completas fornecidas por um gerador confiável. As espécies não são uma lista artesanal e não são inventadas pelo cliente. A versão Godot consulta o catálogo persistente e, quando um jogador descobre um habitat com menos de três espécies compatíveis, agenda geração controlada pelo host usando o cache global do Worker.

## Contrato do gerador Cloudflare

- O adaptador converte a raridade da espécie e de cada drop para os identificadores minúsculos aceitos pelo catálogo Godot (`comum` a `divino`), removendo acentos quando necessário.
- As habilidades textuais originais são preservadas em `habilidadesTexto` e convertidas em registros `{id, nome}` para o formato do jogo.
- Os drops convertem `chancePercentual` para a faixa decimal `chance` (0 a 1) e preservam identificador, nome e quantidades.
- `cloudflare/tests/creature-godot-adapter.test.mjs` cobre o mapeamento de raridades e o contrato de saída; `.github/workflows/validar-cloudflare.yml` executa verificação de sintaxe e testes a cada alteração do Worker.
- A adaptação de formato não cria `ecologia.populacao` nem `ecologia.territorio`; uma espécie só ganha grupo selvagem se esses dados forem fornecidos e validados explicitamente.

## Registro e validação
- Arquivo de desenvolvimento: `user://dados/criaturas_online.json`, com cópia `.bak` e gravação temporária.
- Cada criatura precisa de ID único, nome, descrição, rank E–SSS, raridade, nível, atributos de combate, experiência, perigo, ecossistema, bioma, habitat, habilidades e tabela de drops válida.
- IDs duplicados são recusados; dados inválidos não entram no catálogo.
- Cada registro guarda campos de versão, descoberta global e total de derrotas.

## Descoberta e histórico global
- A primeira descoberta registra o UID do primeiro descobridor e o horário.
- Cada jogador conta apenas uma vez no total de descobertas de uma criatura.
- Derrotas são contabilizadas individualmente e no total global.
- O primeiro derrotador e o horário da primeira derrota também são preservados.
- O catálogo pode listar criaturas por ecossistema e recuperar estatísticas globais.

## Segurança e limites
- O repositório é uma classe de armazenamento para uso no processo servidor; não cria RPC público para o cliente.
- O servidor deve validar a origem dos dados antes de chamar `registrar_criatura_gerada`.
- O arquivo local é adequado somente ao desenvolvimento em um servidor com disco persistente. Ainda não é banco distribuído nem persistência em nuvem.
- O servidor Godot chama a rota protegida de geração somente a partir do gatilho interno de descoberta de habitat, com lease ativa e contexto calculado no servidor. Clientes não podem solicitar geração nem escolher ecossistema, bioma, perigo ou coordenadas.
- Não houve chamada de API paga nem geração de imagem nesta etapa.

## Integração com a sessão multiplayer
- O registro no catálogo e a criação de grupos são operações separadas: o servidor só tenta criar grupo quando a espécie declara `ecologia.populacao` e `ecologia.territorio` válidos, e o território corresponde ao ambiente real. Após o registro confiável de uma espécie com esses dados, o servidor recarrega a fauna e publica o snapshot atualizado aos clientes conectados.
- `RedeMultiplayer.registrar_criatura_gerada_servidor` só aceita chamadas no processo servidor.
- Ao iniciar um combate, o servidor recupera a criatura pelo ID no catálogo; se ainda não estiver registrada, tenta registrar os dados recebidos da lógica interna confiável.
- O estado de combate usa os atributos da cópia persistida, e não um pacote de atributos enviado pelo cliente.
- O início do encontro registra a descoberta para o UID autenticado.
- A aproximação de até 72 unidades de um indivíduo vivo de grupo selvagem agora agenda uma verificação assíncrona pelo host, limitada a uma consulta por peer a cada 750 ms. O combate usa até três indivíduos reais do mesmo grupo; o servidor confirma habitat, distância, vida, sessão e intervalo entre encontros antes de iniciar. A verificação é desacoplada do RPC de movimento.
- Uma vitória confirmada registra a derrota global e individual antes de conceder os drops.
- `RedeMultiplayer.tentar_iniciar_encontro_servidor` é a porta interna para a lógica confiável do mundo: recebe o ecossistema, bioma, perigo e autorização de chefe calculados no servidor, consulta o catálogo, seleciona uma criatura e inicia o combate. Não é RPC e não aceita chamadas de clientes.
- O método exige jogador autenticado, personagem criado, presença no mundo, ausência de combate ativo e intervalo mínimo de 30 segundos entre encontros iniciados para o mesmo jogador.
- O classificador de mundo já deriva ecossistema, bioma e habitat a partir das coordenadas validadas no servidor. A chamada de encontro por exploração ainda não é automática: falta conectar o gatilho de exploração a esta porta interna.

## Integração segura com a geração do Worker

- O Worker já disponibiliza `POST /api/server/creatures/generate`, autenticado com a credencial privada do servidor e os cabeçalhos da lease global ativa.
- O host Godot agora possui `RepositorioMundoRemoto.gerar_criatura_ia`, que envia ecossistema, bioma, habitat, slot de variação, rank máximo, perigo e autorização de chefe calculados no servidor.
- O timeout desta rota é de até 65 segundos, respeitando a geração do modelo e evitando o timeout genérico de 20 segundos usado pelas operações de persistência.
- A resposta só é aceita se trouxer ID, anatomia, ecologia e tabela de drops e passar pela validação integral do catálogo Godot. O servidor também confere ecossistema, bioma, habitat e tipo de encontro antes de permitir o registro.
- O Worker faz cache global por contexto ecológico e slot de variação. Espécies já prontas são reutilizadas; chamadas simultâneas em geração recebem estado de processamento; a IA só é acionada quando o cache não possui espécie pronta.
- O novo teste `teste_cliente_geracao_criaturas_worker.gd` verifica montagem do contrato e rejeição de solicitações/respostas inválidas.
- **Estado da integração:** `RedeMultiplayer._registrar_visita_local_confirmada` observa a posição validada do jogador e aciona a política de descoberta. `SistemaDescobertaFauna` compara o catálogo do habitat com o mínimo de três espécies e recusa contexto incompleto ou urbano. Se houver déficit, um Timer desacopla a geração assíncrona do RPC de movimento; o host impede chamadas concorrentes por habitat e aplica intervalo de 15 minutos entre tentativas. O orquestrador sequencial interrompe na primeira falha. Os testes `teste_orquestrador_geracao_fauna.gd` e `teste_disparo_fauna_por_descoberta.gd` cobrem geração sequencial e a política de descoberta.
- Nenhuma solicitação real foi enviada ao Worker nesta etapa; portanto, não houve consumo do orçamento de IA.

## Seleção de encontros
- `SistemaSelecaoEncontros` seleciona somente criaturas que já existem no catálogo.
- A seleção exige correspondência de ecossistema e bioma e habitat exatos; habitats alternativos só são aceitos quando declarados em `ecologia.habitatsAlternativos`. Também não ultrapassa o nível de perigo informado pelo servidor.
- Chefes ficam excluídos por padrão e só entram quando a lógica confiável autoriza explicitamente.
- A raridade determina o peso relativo da seleção: criaturas comuns são mais frequentes; raridades superiores são progressivamente mais difíceis de selecionar.
- A semente é fornecida pelo servidor para permitir testes reproduzíveis.
- Este componente não determina a posição do jogador nem cria criaturas. O contexto de zona é calculado pela lógica do mundo no servidor. A seleção só funciona quando já existem criaturas registradas que correspondam ao ecossistema, bioma e habitat solicitado (ou a uma exceção declarada).




## Reaproveitamento do catálogo por habitat

- Antes de selecionar um encontro, o servidor consulta `RepositorioCriaturas.listar_criaturas_do_habitat` pelo ecossistema, bioma e habitat da posição validada do jogador.
- A consulta devolve as espécies persistidas que pertencem àquela zona e as que declararam explicitamente aquele habitat como alternativo.
- O sistema de seleção recebe essa lista já filtrada e faz a escolha determinística pela semente do servidor, perigo, rank/raridade, chefe e período do mundo.
- O mesmo registro e ID de espécie são reutilizados em encontros futuros. A ficha não é gerada novamente a cada aparição; descoberta, derrotas e evolução continuam ligadas ao registro global.
- Se não houver espécie registrada compatível, o seletor de encontros não inventa uma criatura genérica nem chama a IA durante a seleção. A descoberta do habitat pode ter iniciado geração controlada em paralelo; até que as fichas sejam validadas e persistidas, o encontro continua sem espécie compatível.

## Criaturas sobreviventes e evolução persistente

- Quando o jogador perde um combate, o servidor registra a vitória da criatura sobre aquele UID. A criatura continua registrada e não é apagada ao terminar a batalha.
- Cada registro mantém quantidade de vitórias sobre jogadores, lista de jogadores derrotados, data inicial da vida persistente, dias de evolução, atributos-base e mutações.
- A evolução temporal é calculada pelo tempo real decorrido, inclusive entre sessões: +2% nos atributos por dia, limitado a 30% por tempo.
- Cada vitória sobre jogador acrescenta progresso evolutivo de 0,5%, limitado a 20%.
- A cada cinco vitórias sobre jogadores ou sete dias de sobrevivência, a criatura pode desenvolver uma mutação. O limite atual é de três mutações por criatura.
- Mutações alteram um atributo específico e recebem nomes próprios, como Carapaça reforçada, Olhos arcanos e Membros predatórios. O cálculo sempre parte dos atributos-base, evitando crescimento multiplicativo sem controle.
- O servidor aplica a evolução ao recuperar a criatura do catálogo ou listar criaturas do ecossistema.
- **Limite desta etapa:** a persistência e a evolução estão implementadas no catálogo do servidor, mas a entidade ainda não caminha fisicamente pelo mapa nem tem posição de mundo sincronizada. Isso depende do sistema de entidades persistentes, zonas e navegação do mundo, que será conectado depois. O registro atual é armazenamento local de desenvolvimento, não persistência distribuída em nuvem.


## Criaturas errantes no mundo compartilhado

- Quando uma criatura derrota um jogador, o servidor registra sua posição validada no mundo no momento da derrota, junto de uma origem e um alvo inicial de caminhada.
- O servidor mantém a lista das criaturas sobreviventes em memória e atualiza sua caminhada em intervalos de um segundo.
- A criatura vaga em torno da região em que venceu, com raio limitado a 220 unidades e velocidade de 24 unidades por segundo. Não atravessa os limites gerais do mapa.
- Posições e destinos são gravados em lote no catálogo local a cada cinco segundos, evitando uma gravação individual por criatura.
- Ao entrar no mundo, cada cliente recebe a lista das criaturas persistentes. Depois, recebe atualizações de posição emitidas pelo servidor.
- A tela de mundo cria marcadores provisórios com nome, indicação de chefe e mutação. A aparência ainda não é o sprite definitivo.
- O servidor é a autoridade da posição; clientes não enviam nem escolhem posições dessas criaturas.
- **Limite atual:** a caminhada usa uma área circular simples ao redor do local da vitória. Ainda não considera colisões, estradas, obstáculos, regiões ecológicas ou navegação por terreno. O sistema atual só movimenta criaturas que já derrotaram pelo menos um jogador. A persistência segue local ao servidor de desenvolvimento.


## Núcleo de comportamento de criaturas

O módulo `godot/scripts/sistema_comportamento_criaturas.gd` decide entre vagar, fugir, caçar, buscar habitat e defender território a partir de sinais fornecidos pelo servidor. Mutações de ataque, defesa, agilidade e vida influenciam os limiares e a velocidade. A função não inicia combate nem cria presas, invasores ou habitats.

**Limite atual:** o mundo ainda precisa fornecer dados reais de presas, invasores, força relativa e adequação de habitat. Até esses sistemas existirem, a movimentação errante permanece no comportamento simples já implementado; este módulo é o núcleo de decisão testado, não uma simulação ecológica completa.


## Comportamento ligado à presença de jogadores

A simulação do servidor agora consulta jogadores autenticados próximos (até 180 unidades) e compara uma pontuação aproximada de força com a criatura. Criaturas mais fortes podem perseguir; criaturas em desvantagem fogem. A velocidade de perseguição/fuga recebe o modificador retornado pelo sistema de comportamento. O estado é salvo junto das posições e enviado aos clientes, cujo marcador exibe um símbolo correspondente.

A pontuação é uma heurística inicial baseada em nível, atributos e recursos, não uma previsão perfeita do resultado de combate. Perseguição não inicia combate automaticamente; não há ainda dados de presas não-jogadoras, disputa real de território, navegação por habitat, colisões ou caminhos. Os estados de habitat e território continuam aguardando dados reais do mundo.


## Relações ecológicas e interação entre criaturas

O módulo `godot/scripts/sistema_ecologia_criaturas.gd` aceita relações explícitas no campo opcional `ecologia` de cada criatura:
- `especiesPresas`: IDs de espécies que a criatura caça.
- `especiesPredadoras`: IDs de espécies que podem caçá-la.
- `territorio`: centro (`x`, `y`) e raio do território declarado.

O cadastro valida os campos, limita listas e dimensões e rejeita IDs duplicados. A ausência de relações significa neutralidade; dieta e hostilidade nunca são inferidas pelo nome, aparência ou rank.

O servidor agora procura criaturas persistentes próximas no mesmo ecossistema. Quando encontra uma relação declarada, uma criatura predadora suficientemente forte pode perseguir a presa; uma criatura reconhecida como presa pode fugir. Uma criatura territorial pode aproximar-se de um invasor dentro de seu território para defendê-lo. Os alvos e posições são calculados pelo servidor.

**Limites atuais:** a interação ocorre somente entre criaturas já persistentes no mundo (atualmente, as que derrotaram pelo menos um jogador). A perseguição não causa dano nem morte entre criaturas e não altera populações; não há ainda geração de população selvagem, cadeia alimentar com consumo, disputa territorial com resultado ou migração entre habitats. Essas etapas exigem dados e regras próprios antes de simular consequências. As posições ainda usam o mapa provisório e não navegam por obstáculos.


## Base de reprodução e equilíbrio de populações

O módulo `godot/scripts/sistema_populacao_criaturas.gd` introduz a simulação matemática para populações de espécies já registradas. A configuração é opcional e declarada no campo `ecologia.populacao`:
- `quantidadeInicial`: quantidade inicial conhecida.
- `minima` e `maxima`: limites populacionais rígidos.
- `nascimentosPorDia` e `mortesPorDia`: taxas declaradas por dia de simulação.

O estado guarda a quantidade atual, horário da última simulação, frações acumuladas de nascimentos/mortes e totais históricos. A simulação usa o tempo real transcorrido, acumula taxas fracionárias, respeita os limites mínimo/máximo e recusa relógio retrocedido ou índice de alimento fora de 0..1. A disponibilidade de alimento é um dado explícito: sem alimento, não há nascimentos; o módulo não inventa dieta nem presume que uma presa esteja disponível.

**Limite desta etapa:** o simulador e sua validação estão implementados e testados como núcleo isolado, mas ainda não criam indivíduos no mapa, não persistem estados populacionais no catálogo e não conectam nascimentos/mortes à perseguição entre criaturas. Nenhuma população é iniciada automaticamente: cada espécie precisa declarar seus próprios parâmetros. Ainda não há consumo de presas, cadeia alimentar, migração ou morte por fome. Isso evita que o mundo invente ecologia sem dados confiáveis.


## Nascimento raro de líderes natos

- Cada nascimento tem exatamente 1% de chance de gerar um filhote com o traço persistente `liderNato`.
- O traço é sorteado uma única vez no nascimento; salvar, carregar ou avançar o relógio não sorteia novamente.
- Líderes natos recebem 25% a mais em todos os atributos de combate registrados (vida, ataque, defesa, mana, agilidade e poder mágico).
- Um líder nato só pode assumir o grupo depois de amadurecer. Entre candidatos adultos elegíveis, o líder nato tem prioridade; se não houver um, vale a seleção normal pelo maior poder.
- O bônus não é rank, promoção por combate ou garantia de liderança enquanto o indivíduo ainda é filhote.

## Recompensas de líderes natos

- Ao serem derrotados por jogadores, líderes natos dobram a chance final de cada item da tabela de drops (respeitando o limite de 100%) e aumentam em 50% as quantidades sorteadas.
- A recompensa continua respeitando raridade, partes corporais danificadas/intactas e a tabela criada para aquela espécie; nenhum item é garantido se sua chance continuar abaixo de 100%.
- Se morrerem na cadeia alimentar, deixam uma carcaça com 50% mais biomassa disponível para espécies necrófagas que tenham declarado aquela espécie na dieta.
- A decomposição diária também aumenta na mesma proporção, mantendo a janela de disponibilidade e evitando uma carcaça artificialmente eterna.
- As recompensas carregam a marca origemLiderNato para identificação.

## Liderança natural por grupo

O módulo `godot/scripts/sistema_lideres_criaturas.gd` define regras isoladas para líderes naturais de grupos já existentes:
- Cada grupo tem seu próprio `grupoId` e `especieId`; a mesma espécie pode ter vários grupos e vários líderes.
- O grupo só recebe líder quando atinge `populacaoMinimaParaLider` e possui indivíduos vivos elegíveis.
- O indivíduo com maior soma de atributos declarados assume a liderança; empates são resolvidos pelo ID para manter resultado determinístico.
- Atributos de combate do líder recebem um multiplicador limitado entre 1,15 e 1,35.
- Equipamentos adicionais são escolhidos somente entre IDs existentes em `SistemaEquipamentos.CATALOGO`; não são criados itens falsos.
- A tabela de drops da própria criatura pode receber multiplicador limitado de até 2x. Isso melhora chances declaradas, mas não garante itens raros ou lendários.
- Quando o líder morre, a função de sucessão marca o indivíduo como morto e escolhe o sobrevivente elegível mais forte. O bônus do sucessor é limitado a 1,20x.

**Limite desta etapa:** o núcleo e os testes estão separados do catálogo e da simulação de população. O jogo ainda não persiste indivíduos selvagens nem grupos populacionais, então não existe liderança ativa no mapa. A integração só deve ocorrer quando o servidor tiver IDs de grupos, indivíduos vivos, equipamentos e posições persistidos; não se deve inventar indivíduos para preencher o grupo. Liderança não é rank, não é promoção por combate e não transforma automaticamente todo líder em chefe mundial.


## Grupos e indivíduos selvagens persistidos

O módulo `godot/scripts/repositorio_grupos_criaturas_servidor.gd` cria grupos somente a partir de uma criatura já registrada no catálogo global e que declare `ecologia.populacao` e `ecologia.territorio` válidos. Cada indivíduo recebe ID próprio, cópia dos atributos-base da espécie, estado vivo/morto e posição dentro do território declarado. O grupo persiste sua população, relógio ecológico, sequência de IDs e líder atual em arquivo JSON local do servidor.

Ao avançar a simulação, nascimentos geram novos indivíduos e mortes naturais marcam indivíduos existentes como mortos; a contagem viva acompanha o estado populacional. Se o líder morrer, a regra de sucessão escolhe outro indivíduo vivo elegível. O grupo pode ter equipamentos adicionais de liderança apenas se os IDs estiverem no catálogo atual.

**Limites desta etapa:** os grupos já podem ser criados, atualizados e persistidos por código do servidor, mas ainda não estão ligados à rotina de mundo/posicionamento multiplayer nem aparecem como criaturas selvagens na tela dos jogadores. A persistência continua local ao servidor de desenvolvimento, sem banco distribuído ou hospedagem pública. O alimento continua sendo uma entrada explícita do mundo; o repositório não inventa presas ou disponibilidade de recursos.


## Grupos selvagens no mundo multiplayer

- Ao iniciar o servidor, grupos salvos são restaurados; novas populações só são criadas para espécies catalogadas que declaram população e território.
- A criação inicial tem limites de 64 grupos, 80 indivíduos por grupo e 2.000 indivíduos vivos no total. Espécies sem configuração ecológica explícita não são instanciadas.
- O servidor movimenta os indivíduos em intervalos controlados, mantém todos dentro do território declarado e aproxima membros dispersos do centro do grupo.
- O líder natural recebe comportamento de proteção do grupo e destaque visual próprio. A liderança não é promoção de rank nem depende de derrotar chefes.
- Clientes recebem os indivíduos e suas posições por replicação multiplayer; o cliente não escolhe posições nem altera o estado de vida.
- A persistência de movimento é feita no repositório local do servidor. Ainda não equivale a armazenamento distribuído/cloud.
- Esta etapa implementa presença, coesão e movimento dos grupos. Caça com dano real entre espécies, mortes por combate ecológico e proteção com combate efetivo ainda precisam de um sistema próprio antes de serem considerados implementados.


## Combate ecológico entre grupos

- A caça só ocorre quando o catálogo declara explicitamente a relação predador-presa; espécies neutras não se atacam.
- O servidor procura indivíduos vivos de grupos do mesmo ecossistema e só resolve ataques quando estão próximos.
- Dano usa ataque/agilidade do indivíduo contra defesa e vida da presa, com variação controlada pelo servidor.
- Se o líder da presa estiver próximo do membro ameaçado, ele protege o membro reduzindo o dano recebido. A defesa ainda não é uma animação de interceptação física.
- A vida individual é persistida. Ao chegar a zero, o indivíduo é marcado como morto, a população é atualizada e pode ocorrer sucessão natural da liderança.
- Mortos permanecem registrados e recebem marca visual; não voltam a ser alvos nem se movimentam.
- Este combate ecológico não cria drops nem itens de inventário. A morte gera uma carcaça ecológica persistida no indivíduo; a primeira refeição dos predadores participantes e o consumo necrófago seguem regras separadas e dietas declaradas.


## Recursos ambientais e dieta declarada

O módulo `godot/scripts/sistema_recursos_ecologicos.gd` estabelece fontes ambientais finitas, configuradas explicitamente em cada ecologia:
- Cada fonte declara ID, estoque inicial, capacidade máxima e recuperação por dia.
- A fonte lista quais IDs de espécies podem consumi-la; não há inferência de dieta por nome, aparência ou rank.
- Cada espécie consumidora declara demanda diária por indivíduo. O processamento recupera o estoque pelo tempo transcorrido, desconta a demanda dos indivíduos vivos e calcula disponibilidade de 0..1.
- O consumo direto recusa espécies não autorizadas, estoque insuficiente, quantidades inválidas e IDs duplicados.
- A simulação limita o número de fontes e o intervalo máximo de tempo processado.

**Limite desta etapa:** o núcleo de recursos e suas regras estão implementados e testados isoladamente. Ainda não está conectado ao relógio dos grupos selvagens, à reprodução, ao consumo visual no mundo nem à morte por fome. Não afirmar que os animais já estão se alimentando em tempo real até essa integração ser concluída. A próxima etapa liga o estoque compartilhado às populações e aos ciclos do servidor.


## Alimentação compartilhada e competição por recursos

- `ecologia.recursosAmbientais` declara fontes finitas, estoque inicial, capacidade, recuperação diária, consumo por indivíduo e IDs de espécies autorizadas.
- O servidor consolida fontes de mesmo ID. Fontes repetidas precisam ter capacidade, estoque inicial, recuperação e demanda iguais; as listas de consumidores são combinadas sem autorizar espécies implicitamente.
- Um repositório ambiental separado persiste o estoque compartilhado em `user://dados/recursos_ecologicos.json`.
- A cada ciclo controlado de 60 segundos, o servidor calcula a demanda conjunta de todos os grupos vivos e divide a oferta disponível entre as espécies consumidoras. O consumo é descontado uma vez do estoque compartilhado, não uma vez por grupo.
- A disponibilidade calculada por espécie é enviada ao simulador populacional. Ela afeta nascimentos e mortalidade gradual por fome; espécies sem fonte declarada não consomem esse estoque.
- O estoque é recuperado pelo tempo real transcorrido e permanece limitado à capacidade. O servidor não inventa alimentos nem presume dieta por nome, aparência ou classe.

**Limites atuais:** o sistema usa taxas ecológicas declaradas e competição proporcional; ainda não simula animação de alimentação, deslocamento até plantas ou coleta visual. A primeira refeição dos predadores após um abate é registrada separadamente e ainda não entra no índice alimentar populacional. A persistência continua local ao servidor de desenvolvimento, não é banco distribuído ou nuvem. A consolidação exige que fontes com o mesmo ID mantenham parâmetros físicos idênticos.

## Ajuda alimentar entre grupos aliados

No ciclo ecológico, um grupo com disponibilidade alimentar de pelo menos 0,80 pode ceder até 0,15 ponto do seu índice a um grupo aliado com índice de até 0,25. Ambos precisam ter confiança recíproca mínima de 0,50, pertencer ao mesmo ecossistema e possuir territórios próximos. Cada grupo participa de no máximo uma transferência por ciclo e cada par respeita intervalo de seis horas.

A transferência redistribui o índice alimentar já calculado para aquele ciclo: o valor retirado do doador é exatamente o valor recebido pelo necessitado, sem criar estoque ou duplicar unidades. A simulação de disponibilidade é aplicada por grupo antes da reprodução e mortalidade.

**Proteção de recuperação:** no ciclo em que recebe ajuda efetiva, o grupo receptor também reduz em 25% a mortalidade calculada por fome. A proteção não se aplica ao doador, não elimina a fome e não aumenta artificialmente os nascimentos. O cálculo fracionário de mortes continua acumulado para ciclos seguintes.

**Cuidado parental:** indivíduos recém-nascidos entram na fase de filhote e amadurecem após sete dias por padrão; cada espécie pode declarar `ecologia.idadeMaturidadeDias` (de 1 a 3.650). Indivíduos que já compõem a população inicial são considerados adultos. Adultos vivos cuidam de até quatro filhotes cada. A cobertura de cuidadores reduz em até 50% o risco de mortalidade por fome dos filhotes; o efeito é ponderado pela proporção de filhotes na população e combinado com a proteção de ajuda aliada, sem ultrapassar 62,5% de proteção total. A idade e a fase de vida ficam persistidas por indivíduo.

**Limite atual:** o cuidado é uma regra ecológica abstrata de sobrevivência, sem animação, vínculo pai/mãe individual ou transporte de alimento ao filhote. Não há ainda mortalidade de fome individualizada por idade; a proteção é aplicada ao índice de mortalidade populacional e ponderada pela quantidade de filhotes. A ajuda altera somente a disponibilidade alimentar usada na simulação populacional; o intervalo de seis horas fica em memória durante a sessão do servidor. O simulador ainda não acompanha idade individual, portanto essa proteção é populacional e não um bônus exclusivo para filhotes.

## Carcaças persistentes e alimentação necrófaga

- Quando um indivíduo morre por combate ecológico ou mortalidade natural, o servidor registra uma carcaça no próprio indivíduo morto, com espécie de origem, quantidade, posição, horário e taxa de decomposição.
- A quantidade inicial deriva da vida máxima da criatura (50% por padrão). A espécie pode declarar `ecologia.carcaca.unidades` e `ecologia.carcaca.decomposicaoPorDia` para ajustar esses valores.
- Uma espécie só consome carcaças das espécies listadas em `ecologia.especiesNecrófagas`; também precisa declarar `ecologia.consumoCarcacaPorIndividuoDia` maior que zero. Não há dieta presumida.
- A cada ciclo ecológico, o servidor considera apenas carcaças e necrófagos do mesmo ecossistema, aplica decomposição pelo tempo real, distribui a demanda entre as carcaças acessíveis e desconta o consumo do estoque persistido.
- A oferta de carcaça entra no índice alimentar da espécie necrófaga, afetando o simulador populacional junto dos recursos ambientais.
- Se não houver carcaças disponíveis, a disponibilidade dessa fonte alimentar é zero. Carcaças esgotadas não voltam a fornecer alimento.
- O teste automatizado verifica criação na morte, decomposição, competição, persistência e falta de alimento após o esgotamento.
- Depois de um abate ecológico confirmado, os participantes vivos da caçada podem fazer uma primeira refeição da carcaça. O predador precisa declarar a presa em `ecologia.especiesPresas` e uma taxa positiva em `ecologia.consumoCarcacaPorIndividuoDia`; sem essas declarações, não há consumo presumido.
- Só participam indivíduos da caçada que estejam a até 180 unidades da carcaça. A porção inicial individual equivale a um sexto da demanda diária declarada, limitada ao estoque restante.
- A liderança do grupo define a primeira prioridade; agressividade e coragem ordenam os demais em caso de disputa. Indivíduos com vida igual ou inferior a 55% e filhotes evitam a disputa e não consomem nessa primeira refeição.
- A refeição é idempotente por grupo predador e indivíduo abatido: repetir o mesmo evento não desconta a carcaça duas vezes. Quantidade restante e estado de alimentação individual são persistidos junto dos grupos.

- Se o grupo receber um alerta ecológico válido enquanto indivíduos estiverem comendo, a refeição é interrompida individualmente. Filhotes e feridos recuam; indivíduos adultos com coragem e agressividade elevadas podem assumir postura de defesa, desde que não tenham prudência muito alta; indivíduos cautelosos tendem a recuar em vez de defender a carcaça; os demais permanecem vigilantes.
- A reação registra grupo de ameaça, tipo, horário e postura por indivíduo, e o estado de recuo usa o mesmo identificador de movimento já consumido pela formação de fuga do grupo.
- A cada ciclo de carcaças, o servidor procura grupos de dieta compatível no mesmo ecossistema e a até 180 unidades do recurso. O grupo que fez a primeira refeição passa a ser o dominante; um rival suficientemente forte, agressivo, corajoso e pouco prudente pode tomar a posse lógica da carcaça. O grupo derrotado recua e o rival assume estado de alimentação. A disputa registra resultado, força relativa, participantes e horário, com intervalo mínimo de 60 segundos para evitar alternância instável.
**Limites atuais:** a disputa já altera posse e estados persistentes, mas ainda não anima a aproximação, a intimidação, a defesa ou a mastigação, nem inicia combate físico entre os grupos. A retomada automática da refeição após o perigo e a aprendizagem temperamental com vitórias/derrotas ainda não estão integradas. A primeira refeição também ainda não altera o índice alimentar populacional do predador. A carcaça é um recurso ecológico persistido no servidor de desenvolvimento; não é persistência distribuída em nuvem.

## Migração de grupos por escassez alimentar

- Cada espécie pode declarar até 16 destinos alternativos em `ecologia.rotasMigracao`, com ID, ecossistema, bioma, habitat e território (centro e raio).
- O servidor conta ciclos consecutivos com disponibilidade alimentar igual ou inferior a 0,25. Após três ciclos, tenta migrar o grupo inteiro.
- A migração tenta destinos declarados e verifica territórios ocupados no mesmo ecossistema. Se encontrar um residente, os representantes se enfrentam em duelo individual: líder vivo contra líder vivo; se um grupo não tiver líder vivo, seu integrante vivo mais forte assume a representação. O cálculo considera atributos, vida atual e equipamentos cadastrados; o defensor recebe 15% de vantagem defensiva por conhecer o território.
- Se um representante cair, o próximo integrante vivo mais forte daquele grupo pode assumir o duelo. O combate é resolvido pelo servidor com turnos determinísticos e dano persistido, sem exigir relação predador-presa.
- Depois do duelo, todos os integrantes vivos do grupo vencedor recebem +20% de moral (multiplicador individual e do grupo, limitado a 2,0). A moral aumenta o ataque do grupo e reforça a defesa dos integrantes em combates ecológicos posteriores; também influencia o dano no confronto territorial coletivo.
- A IA do grupo derrotado avalia sobreviventes, poder restante, saúde média e moral. Ela pode aceitar a derrota e recuar ou continuar com todos os integrantes vivos em um confronto coletivo. O confronto coletivo resolve ataques por rodadas, registra baixas e atualiza a liderança por sucessão.
- Se o invasor vencer e houver espaço seguro, o residente recua para uma área livre próxima, preservando as posições relativas dos indivíduos, e o migrante ocupa o destino. Se o defensor prevalecer, o migrante permanece onde estava. Se não houver espaço seguro para o recuo, a migração não ocupa o destino.
- Resultado, representantes, turnos do duelo, decisão da IA, rodadas coletivas e bônus de moral ficam registrados nos dois grupos. O histórico mantém até 20 disputas recentes por grupo.
- Todos os indivíduos do grupo migrante mantêm suas posições relativas ao centro antigo, são reposicionados dentro do novo raio e recebem estado de mundo de migração.
- Ecossistema, bioma, habitat, território e histórico de migração são persistidos. O grupo tem intervalo mínimo de 24 horas entre migrações.
- Quando a disponibilidade alimentar se recupera acima do limite de escassez, o contador de ciclos é zerado.
- O teste automatizado verifica os três ciclos, a mudança de habitat, a permanência dos indivíduos dentro do novo território e a persistência após reabrir o repositório.

**Limites atuais:** a escolha percorre a lista de destinos declarada pela espécie e usa o primeiro destino válido e desocupado; ainda não calcula caminhos físicos, perigos do trajeto, distância percorrida ou animação de deslocamento. A transferência de território é uma atualização autoritativa do servidor. A persistência segue local ao servidor de desenvolvimento.


## Personalidade e memória social dos grupos

- Cada grupo recebe uma personalidade estável e reproduzível, com tendências de agressividade, sociabilidade, territorialidade e coragem. São tendências comportamentais, não atributos de combate.
- Grupos começam neutros entre si. Uma disputa territorial registra rivalidade e guarda o resultado, horário e histórico da relação nos dois lados.
- O ciclo do servidor pode gerar encontros pacíficos automaticamente quando dois grupos do mesmo ecossistema têm territórios próximos (distância entre centros até a soma dos raios + 60 unidades). A sociabilidade de cada grupo influencia a chance do encontro, limitada a 10%–35% por hora.
- Grupos rivais não geram cooperação automática. Depois de qualquer interação social, há intervalo mínimo de seis horas antes de outro encontro automático entre o mesmo par.
- Interações cooperativas repetidas aumentam confiança e podem estabelecer o estado de aliado; conflitos repetidos aumentam rivalidade. Cada relação guarda contagem, última interação e até 20 eventos; o histórico geral mantém até 50 eventos.
- O registro valida que ambos os grupos existam e pertençam ao mesmo ecossistema. Espécie, aparência ou proximidade isoladamente não criam aliança.
- **Defesa cooperativa:** quando um grupo sob ataque por predador declarado possui um aliado com confiança mínima de 0,50 no mesmo ecossistema, um integrante vivo desse aliado a até 42 unidades do alvo pode intervir. A intervenção reduz em 25% o dano daquele ataque; o servidor escolhe o protetor mais próximo. Grupos neutros, rivais, mortos ou de outro ecossistema não ajudam. A regra não cria dano de contra-ataque nem transfere recursos.

**Limite atual:** a cooperação ainda não transfere recursos, cura membros ou inicia combate ofensivo conjunto; a intervenção é uma proteção defensiva abstrata, sem animação de interceptação física.


## Identidade visual dos líderes dos grupos selvagens

- Todo líder ativo recebe uma identidade cosmética própria, mesmo quando não é líder nato.
- A identidade combina padrão corporal, marca distintiva e adereço natural, escolhidos de forma determinística a partir do grupo e do indivíduo. Assim, o visual não muda aleatoriamente a cada atualização.
- Todo líder recebe uma aura visível com tipo de efeito, cor, partículas e intensidade.
- Líderes natos preservam os atributos especiais e recebem aura mais intensa e maior escala de efeito; a aura não concede bônus ocultos de combate.
- A lista de indivíduos enviada aos clientes identifica o líder, informa o título e inclui os dados de identidade visual e aura.
- Líderes antigos sem esses dados recebem uma identidade estável calculada ao montar a lista visual, sem exigir recriação do grupo.
- **Limite atual:** o servidor já entrega os dados cosméticos aos clientes; o desenho efetivo dos padrões, adereços e partículas depende do renderizador de criaturas, que deverá consumir os campos `identidadeVisual` e `auraLider`.


### Renderização no mundo

O marcador `criatura_errante_visual.gd` agora consome `identidadeVisual` e `auraLider`:
- aura circular animada com pulsação, arcos e partículas, usando cor, estilo, intensidade e escala enviados pelo servidor;
- marcas, padrões e adornos são desenhados sobre a silhueta do indivíduo;
- o rótulo exibe o título de líder;
- quando ocorre sucessão, a atualização do grupo troca a identidade visual e a aura do novo líder; quem deixa a liderança perde a aura.
- o visual não altera atributos nem concede bônus de combate.


### Aparência das mutações evolutivas

As criaturas errantes persistentes já recebem as mutações registradas na evolução e as representam visualmente: carapaça reforçada, olhos arcanos, membros predatórios, chifres de guerra, coração vital e núcleo místico têm detalhes próprios. A representação é cosmética e acompanha os dados persistidos; não cria mutações novas no cliente nem altera os bônus de atributos já calculados pelo servidor.


## Atualização visual geral — primeira etapa

- `tema_visual.gd` define a identidade compartilhada de fantasia: painéis de pedra escura, bordas douradas, campos e botões com estados visuais e barras de progresso.
- Login, criação de personagem, inventário/equipamentos e combate usam o tema comum.
- O mapa recebe leitura de biomas por formas e detalhes próprios: floresta com copas em camadas, cordilheira nevada, dunas e pântanos com água e juncos. As posições e regras de mundo permanecem intactas.
- `palco_combate.gd` adiciona uma arena 2D ilustrada com herói, inimigo, chefe, cenário, movimento sutil e pulso visual ao receber novos eventos do combate. O servidor continua sendo a autoridade das ações, dano e resultados.
- Teste automatizado `teste_visual_completo.gd` verifica o tema e a configuração do palco.
- Esta é a fundação visual; não representa ainda a conclusão de todas as animações, sprites finais, efeitos específicos por habilidade, cenários internos e áudio. Essas etapas seguem em sequência.


## Habitat como regra de geração e presença no mundo

O habitat é agora um dado obrigatório e canônico no contrato entre o gerador e o jogo. A rota do Worker aceita o campo `habitat`; chamadas antigas que não o enviam recebem um padrão derivado do par ecossistema/bioma. Quando o chamador informa um habitat, o Worker valida se ele pertence àquela região antes de reservar orçamento e pedir a geração. A resposta também precisa devolver exatamente o habitat solicitado.

| Ecossistema | Biomas/zonas reconhecidos | Habitats |
|---|---|---|
| Montanhas Geladas | Cordilheira | altitude |
| Floresta Arcana | Bosque | floresta |
| Império | Aurelia | urbano |
| Central | Planície, lago de água doce, rio | planicie, agua_doce, rio |
| Sombras | Pântano | lama, agua_pantanosa |
| Deserto Ancestral | Dunas | areia |
| Mar Eterno | Oceano | mar_aberto |

O classificador do mundo calcula o habitat pela posição real do servidor. Assim, uma criatura aquática não aparece numa planície só porque compartilha o ecossistema `central`; ela precisa corresponder ao habitat da zona, ou declarar esse habitat em `ecologia.habitatsAlternativos`. A caça entre dois habitats diferentes também exige declaração explícita do predador em `ecologia.habitatsPredacao`.

Espécies que tenham destinos ecológicos alternativos ainda precisam declarar a rota de migração completa (ecossistema, bioma, habitat e território). A declaração de habitat alternativo permite a presença numa zona compatível; não altera sozinha território, dieta, população ou caminho de migração.

**Limite honesto da integração:** o Worker pode gerar uma ficha de criatura com habitat validado, e o servidor Godot sabe filtrar e catalogar fichas já confiáveis. A chamada automática do Worker pelo servidor Godot e a geração/cache de arte individual ainda não estão conectadas nesta etapa. Nenhuma chamada paga de geração de criatura ou imagem foi feita nesta atualização.


## Cache global e idempotência da geração de espécies

A rota de geração recebe um `variationSlot` estável (padrão `base`). O cache D1 usa SHA-256 do ecossistema, bioma, habitat, slot, rank máximo, perigo e autorização de chefe. Repetições da mesma combinação devolvem exatamente a espécie já persistida, inclusive o mesmo ID, sem consumir outra reserva de IA. Para solicitar uma espécie diferente no mesmo habitat, o chamador precisa usar outro slot estável, como `fauna_001`, `fauna_002` e assim por diante.

A reserva tem trava temporária de 90 segundos. Duas solicitações concorrentes para a mesma combinação não podem iniciar duas gerações pagas; a segunda recebe HTTP 202 e pode consultar novamente. Se o processo cair antes da gravação, a trava expira e uma tentativa posterior pode recuperar a reserva. Só o dono atual da trava pode concluir ou liberar a geração. Quando a chamada externa à IA já começou, timeout, resposta inválida ou falha ao persistir não libera a trava imediatamente: o TTL é preservado para evitar uma segunda cobrança causada por repetição imediata. Falhas anteriores à chamada externa (por exemplo, orçamento indisponível) liberam a reserva na hora.

O cache é global em D1 e fica separado do catálogo completo `creatures`, que o servidor Godot já sincroniza pelo snapshot global e revisão CAS. Quando a espécie for importada e registrada no catálogo Godot, as ocorrências no mundo e nos encontros reutilizam essa ficha.

**Migração necessária antes de habilitar a rota:** aplicar `cloudflare/migrations/0004_generated_creature_cache.sql` no D1. O endpoint `/health` passa a exigir essa tabela para declarar a persistência pronta. Esta alteração de código não executa migration, deploy nem geração paga.


## Compatibilidade do retorno do Worker com o catálogo Godot

A resposta da rota de geração agora preserva os campos originais do Worker e também entrega os campos canônicos esperados pelo catálogo Godot:
- `ecosystemId` também é exposto como `ecossistemaId`;
- habilidades textuais são preservadas em `habilidadesTexto` e convertidas em registros com IDs estáveis no campo `habilidades`;
- `drops` também é convertido para `tabelaDrops`, com raridade normalizada e chance percentual convertida para intervalo de 0 a 1;
- os caminhos visuais vazios são expostos como `iconePath` e `detalhePath`.

Essa adaptação resolve a incompatibilidade estrutural entre a ficha JSON do Worker e o validador do catálogo. Ela **não** inventa `ecologia.populacao` nem `ecologia.territorio`: a espécie pode ser catalogada e selecionada para encontros, mas só terá grupo selvagem quando dados ecológicos completos e território compatível forem fornecidos e validados pelo servidor. O host dedicado agora possui um caminho interno para chamar o Worker e registrar a espécie no catálogo global, confirmando a gravação por revisão CAS. Esse caminho não é RPC e exige a lease ativa do host. A seleção automática de biomas/slots para povoamento contínuo ainda depende de uma política ecológica explícita; portanto, esta ponte não cria grupos selvagens por conta própria.


## Ponte segura do host dedicado para geração

A rota interna `POST /api/server/creatures/generate` reutiliza validação, cache D1, trava idempotente e orçamento mensal da geração pública, mas não aceita autenticação Firebase de jogador. Ela exige `WORLD_STORAGE_TOKEN`, `X-World-Server-ID` e `X-World-Lease-Token`, e confirma no D1 que a lease pertence ao host e ainda não expirou. O token de armazenamento nunca é enviado aos clientes.

No Godot, `RepositorioMundoRemoto.gerar_criatura_servidor()` chama essa rota apenas com lease ativa. `RedeMultiplayer.solicitar_geracao_criatura_servidor()` registra a resposta pelo repositório de criaturas e confirma o catálogo global usando CAS. Falhas de autenticação, lease, geração, validação ou persistência não são tratadas como sucesso. Repetir a mesma combinação de contexto e `variationSlot` é idempotente também no catálogo Godot: o mesmo ID e os mesmos dados-base são aceitos como já registrados; uma colisão com dados diferentes é bloqueada. A repetição também reavalia a criação do grupo selvagem declarado, permitindo nova tentativa após limites temporários sem duplicar grupos.

A função é um ponto interno do servidor, não uma RPC nem um agendador de população. Nenhum bioma, habitat, quantidade inicial ou território é inventado. A criação de grupos selvagens continua condicionada aos dados ecológicos explícitos e aos limites do mundo.


## Limites seguros para criação de grupos selvagens

- A criação de um grupo aceita um limite opcional de indivíduos disponíveis, calculado pelo servidor antes da persistência.
- A população inicial inteira é comparada com esse limite antes de criar indivíduos ou gravar o arquivo. Se não houver vagas suficientes, a operação falha sem deixar um grupo parcial ou órfão.
- Ao carregar a fauna, o servidor calcula as vagas restantes no limite global e passa esse valor ao repositório; também respeita o teto individual por grupo.
- O teste `teste_grupos_criaturas.gd` cobre tanto ausência total de vagas quanto capacidade insuficiente, confirma que nenhum grupo é persistido nesses casos e verifica a criação quando há exatamente vagas suficientes.


## Populações de espécies por ecossistema

O plano de fauna não cria inimigos genéricos nem troca apenas o nome de uma espécie. `SistemaVariacoesEcossistema` define slots estáveis por ecossistema, cada um com papel ecológico solicitado. A floresta, por exemplo, recebe perfis herbívoro, predador, insetoide, arborícola, noturno, necrófago e elite; o mar recebe perfis pelágico, recifal, predador, abissal, noturno, necrófago e elite. Os demais ecossistemas possuem seus próprios conjuntos de perfis.

`SistemaGeracaoFaunaEcossistema.gerar_populacao()` executa o plano sequencialmente pelo método confiável do host `RedeMultiplayer.solicitar_geracao_criatura_servidor()`. Cada slot é uma chave distinta no cache D1, portanto a mesma população pode ser solicitada novamente sem gerar outra espécie nem consumir nova reserva de IA. A execução para na primeira falha para não produzir uma rajada de chamadas quando a lease, o orçamento ou o serviço estiver indisponível.

O Worker recebe o slot como contrato semântico e exige que o papel altere anatomia, comportamento, ataques e materiais. Os drops continuam sujeitos às regras de diversidade, famílias canônicas e teto de raridade do rank.

Este orquestrador é uma ferramenta interna do servidor: não é executado automaticamente na inicialização e não inventa território, quantidade populacional ou spawn. A integração com distribuição física no mapa deve continuar condicionada aos dados ecológicos e territoriais explicitamente validados, evitando colocar espécies aquáticas em terra ou criar populações sem capacidade de habitat.


## Ecologia populacional gerada e validada

A ficha da criatura agora recebe `ecologia.papelEcologico`, `ecologia.dieta` e `ecologia.populacao` gerados pela IA. O servidor valida a coerência básica entre papel e dieta, limita a população inicial e a capacidade máxima (até 24 indivíduos por grupo), e restringe as taxas diárias de nascimento e mortalidade.

A IA não pode inventar coordenadas, territórios, rotas, recursos ou IDs de espécies que ainda não existem. Esses campos permanecem vazios na ficha inicial. Isso é intencional: depois que o catálogo de espécies estiver completo, o servidor relacionará predadores e presas usando IDs reais e atribuirá territórios a partir de posições verificadas por `SistemaAmbientesMundo.obter_contexto()`. Sem território atribuído, `RepositorioGruposCriaturasServidor` continua recusando criar um grupo selvagem. Portanto, ter uma população declarada não significa que ela já foi espalhada no mapa.


A validação de território e de rotas migratórias acompanha o mapa atual de coordenadas **2400×2400** (versão 2). A extensão sul do mundo não pode ser rejeitada pelos limites antigos do retângulo 2400×1600. O repositório de grupos e o validador ecológico agora aceitam coordenadas até 2400 em ambos os eixos, mantendo a rejeição de pontos fora do mapa.


## Atribuição autoritativa de territórios

Na inicialização do servidor, depois de recuperar catálogo, fauna e grupos globais, o alocador `SistemaAlocacaoTerritoriosEcologicos` procura um território para cada espécie populacional ainda sem território. A escolha é determinística por ID da espécie e usa `SistemaAmbientesMundo.obter_contexto()`: o centro e oito pontos do perímetro precisam pertencer ao ecossistema, bioma e habitat declarados pela espécie.

- Territórios gerados têm raio controlado e não podem sobrepor territórios já reservados; uma margem adicional mantém espaço entre grupos.
- A alocação respeita o limite global de grupos e os limites circulares reais do mapa 2400×2400.
- O repositório de criaturas aceita somente atribuição feita pelo servidor, valida o contexto geográfico e persiste a ficha atualizada.
- Após qualquer atribuição, o catálogo completo é confirmado no D1 sob a lease global antes de criar os grupos selvagens.
- Se não houver espaço válido, a espécie permanece catalogada sem grupo. Não é colocada em terreno incompatível nem recebe coordenadas inventadas.

O teste `teste_alocacao_territorios_ecologicos.gd` cobre território na região austral, compatibilidade com o classificador de terreno, limites do raio e prevenção de sobreposição.

## Rede alimentar e fontes naturais por habitat

A IA declara apenas o papel ecológico e a dieta da espécie. Ela não escolhe IDs de presas, predadores ou consumidores, e os campos de relações e recursos permanecem vazios na resposta gerada.

Depois de carregar o catálogo global, o servidor reconstrói a rede usando somente IDs já persistidos:
- Predadores declarados como carnívoros recebem até oito presas compatíveis do mesmo ecossistema e habitat
- A presa precisa ter rank igual ou inferior ao predador; espécies não podem caçar a si próprias
- A relação é gravada nos dois lados (especiesPresas e especiesPredadoras) para consultas consistentes
- A ordem é determinística por rank e ID, permitindo repetir a reconstrução sem resultados aleatórios

O servidor também cria estoques ambientais compartilhados por habitat a partir da dieta declarada:
- Dietas vegetais e onívoras consomem flora nativa
- Dietas de recursos aquáticos consomem biomassa aquática
- Dietas detritívoras consomem matéria orgânica
- Dietas necrófagas consomem carcaças naturais

Cada fonte possui capacidade, estoque inicial, recuperação diária e consumo por indivíduo. O repositório une os consumidores pelo ID da fonte e impede que espécies sem autorização consumam o estoque. O catálogo aceita até 256 pools distintos, e cada pool mantém seu próprio timestamp de recuperação para que um estoque não herde tempo de outro. Esses estoques são recursos ecológicos abstratos do habitat; ainda não representam objetos de coleta posicionados visualmente no mapa.

A reconstrução ocorre antes do carregamento dos grupos selvagens. Se houver mudança, o catálogo é sincronizado com D1 antes de o servidor liberar o mundo para os jogadores. Falha de validação ou persistência bloqueia a inicialização para evitar ecologias divergentes.


## Geração acionada pela descoberta de habitat — 2026-12-06

A geração controlada agora está conectada à exploração real do mundo. Depois que o servidor aceita uma posição de jogador, `RedeMultiplayer` consulta `SistemaAmbientesMundo.obter_contexto()` e avalia o catálogo exato de ecossistema, bioma e habitat.

- O limite operacional atual é de três espécies compatíveis por habitat. Catálogos que já atingiram esse mínimo não geram novas chamadas.
- Habitats urbanos são excluídos do povoamento selvagem. Contextos incompletos também são recusados.
- Lagos e rios com perigo-base zero podem receber fauna aquática: o gerador recebe o piso técnico de perigo 1, sem alterar o perigo de encontro calculado pelo mundo.
- O pedido é agendado por Timer e executado fora do RPC de movimento, para que o tempo de resposta da IA não paralise a movimentação.
- Uma chave global por ecossistema/bioma/habitat bloqueia concorrência duplicada. Cada peer mantém o último habitat descoberto e evita reconsultar o catálogo a cada pacote de movimento; a verificação é renovada no máximo uma vez a cada 15 minutos, permitindo nova tentativa após lease indisponível ou falha transitória. O intervalo global também impede solicitações concorrentes; espécies já registradas e slots idempotentes são reaproveitados.
- O host precisa manter a lease global ativa. A resposta passa pela validação de anatomia, ecologia, drops e catálogo, e a persistência global é confirmada antes de a geração ser considerada concluída.
- Depois do registro, `RedeMultiplayer._atribuir_territorios_pendentes_fauna` executa novamente o alocador do servidor para espécies com população declarada e território vazio. Se encontrar uma área compatível sem sobreposição, persiste o território, cria o grupo selvagem e publica os indivíduos aos clientes; se não houver espaço, mantém a espécie catalogada sem spawn incompatível. Isso também reavalia espécies pendentes quando o mesmo slot idempotente é recuperado. A aplicação da alocação fica enfileirada no loop principal e ocorre entre ciclos de simulação, evitando alterar o cache de grupos enquanto a população está sendo percorrida.
- A descoberta não gera em massa no boot e não consome orçamento de IA enquanto o jogador não explorar um habitat com catálogo insuficiente. Nenhuma chamada real foi feita ao Worker durante esta implementação.

A política pura `SistemaDescobertaFauna` é testada isoladamente para catálogo vazio, parcial, suficiente, contexto incompleto e cidade. O teste `teste_geracao_fauna_aloca_territorio.gd` verifica o caminho espécie sem território → alocação geográfica → grupo selvagem persistido. A validação completa do projeto também executa os testes existentes de origem dos drops, inventário e fabricação na Ferraria.


## Formação de combate dos grupos selvagens

A formação de combate é opcional e pertence à espécie, dentro de `ecologia.formacaoCombate`. Quando o campo não existe, a espécie entra em combate como indivíduo solitário, mesmo que sua população persistente tenha vários membros. O sistema não presume que todo grupo populacional luta junto.

Exemplo de matilha:

```json
{
  "ecologia": {
    "formacaoCombate": {
      "tipo": "matilha",
      "minimo": 2,
      "maximo": 5
    }
  }
}
```

Tipos sociais aceitos: `dupla`, `matilha`, `bando`, `patrulha`, `colonia`, `enxame`, `cardume`, `manada`, `tropa` e `alcateia`. O mínimo deve ser pelo menos 2; o máximo não pode exceder 10. A população disponível, indivíduos vivos e presentes no mesmo habitat, reservas de encontro e o limite técnico também restringem a quantidade real.

O servidor seleciona indivíduos persistidos, preservando identidade, atributos, mutações, forma atual, anatomia, posição e liderança. A seleção é determinística para o mesmo grupo e conjunto local de indivíduos. A formação não cria cópias nem inventa mutações. A mesma regra é usada nos encontros solo e cooperativos; os dados individuais seguem até o estado de combate e a resolução de recompensas.
