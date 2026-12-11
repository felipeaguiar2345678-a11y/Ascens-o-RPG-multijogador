# Plano de execução — Aurélia primeiro, Floresta Arcana depois

**Branch:** `reconstrucao-3d`  
**Motor:** Godot 4.7.2  
**Objetivo:** construir Aurélia como primeira área definitiva e funcional do MMORPG; somente depois iniciar a construção da Floresta Arcana. A bateria de testes de gameplay acontece após as duas áreas e os sistemas compartilhados estarem integrados.  
**Estado inicial:** planejamento de execução criado; as etapas abaixo ainda não estão concluídas.

## 1. Resultado obrigatório

Entregar primeiro Aurélia como cidade 3D definitiva, viva, explorável e funcional: o jogador entra, cria/recupera seu personagem, chega à praça, encontra outros jogadores, utiliza os serviços, explora ruas e interiores e interage com NPCs. A cidade deve nascer sobre uma arquitetura que permita sua expansão para o mundo aberto. Só depois de Aurélia atingir seu portão de conclusão começa a construção da Floresta Arcana, conectada à cidade e integrada ao mesmo mundo compartilhado.

A Clareira Inicial será uma subárea futura da região externa, não o mundo inteiro. Aurélia será construída primeiro; a ligação física e técnica com a floresta será preparada sem antecipar a produção da floresta. Cidade e áreas externas não poderão reiniciar personagem, sessão ou progresso.

## 2. Ordem obrigatória — cidade antes da floresta; gameplay final só depois da integração

### Fase A — inventário e pipeline 3D
- [ ] Auditar os assets efetivamente presentes na branch, identificando formato, licença, escala, pivôs, materiais, rigs e animações.
- [ ] Trazer para o projeto, por fluxo versionado, os assets Fantasy Forge já obtidos e autorizados, mantendo Original, LOD1, LOD2, Blender e previews intactos.
- [ ] Confirmar dependências e caminhos de importação no projeto real; não considerar a galeria isolada prova de integração.
- [ ] Definir escala humana única, origem do mundo, orientação, convenção de pivôs, colisões e política de LOD.
- [ ] Comparar Compatibility e Mobile como perfis candidatos, sem trocar renderer por suposição.

**Saída:** biblioteca 3D disponível e reproduzível no projeto, sem fontes perdidas ou dependências apenas na VPS.

### Fase B — Aurélia: construção física e identidade da cidade (primeira entrega de mundo)
- [ ] Calibrar escala humana, origem, orientação, coordenadas, spawn e limites da área urbana.
- [ ] Definir planta urbana própria inspirada na sensação de escala e exploração de cidades de MMORPG como Toram, sem copiar mapas ou construções.
- [ ] Construir terreno urbano 3D, relevo, fundações, muros, muralhas, portões, praça central, ruas, vielas, escadarias e silhueta do castelo.
- [ ] Construir fachadas e edifícios com identidade arquitetônica consistente, variação visual e escala realista; nada de fachadas planas usadas como substituto de edifícios.
- [ ] Planejar circulação de jogadores, pontos de encontro, áreas de descanso, mirantes, fontes, iluminação e marcos de navegação.
- [ ] Construir a borda da cidade e reservar a conexão geográfica para a futura região externa, sem iniciar a produção da Floresta Arcana.
- [ ] Preparar setores urbanos, colisões, navegação e streaming sem quebrar a continuidade do mundo.

**Saída:** Aurélia fisicamente construída em 3D, com identidade visual própria, escala coerente e espaço urbano explorável.



### Fase D — Floresta Arcana (só depois do Portão de Aurélia)
- [ ] Iniciar esta fase somente após a construção física e funcional de Aurélia e seu portão de conclusão.
- [ ] Construir a geografia 3D conectada a Aurélia: terreno com relevo, água, margens, encostas, cavernas/passagens e colisões.
- [ ] Compor a Clareira Inicial e seus arredores sem estradas rurais ou trilhas artificiais.
- [ ] Construir a Floresta Arcana com subáreas reconhecíveis: bosque antigo, clareiras, curso d'água, ruínas, áreas de coleta, zonas raras/noturnas e marco narrativo.
- [ ] Fazer a transição cidade–floresta sem teleporte de gameplay, sem duplicar mundo e sem quebrar a sessão.
- [ ] Preparar streaming por setores/regiões com pré-carregamento e persistência global.
- [ ] Definir zonas ecológicas no servidor por espécie, habitat, nível, densidade, horário, clima, fase lunar, respawn e persistência.
- [ ] Instanciar criaturas com modelos 3D, rigs, animações, colisões e estados de IA; o mesmo modelo/identidade deve ser usado no mundo e no combate.
- [ ] Integrar criaturas comuns, raras, variantes, elites e encontros extraordinários, sem confundir raridade com dificuldade.
- [ ] Integrar rastros, sons, pistas ambientais, coleta de ervas, fungos e materiais.
- [ ] Compartilhar a mesma entidade de criatura/recurso entre jogadores próximos.
- [ ] Preservar a possibilidade de encontros raros ou perigosos na área inicial, sem transformar toda a área em zona de morte inevitável.

**Saída:** Floresta Arcana conectada a Aurélia, com exploração ecológica que produz encontros, recursos e descobertas persistentes.
- [ ] Definir zonas ecológicas no servidor por espécie, habitat, nível, densidade, horário, clima, fase lunar, respawn e persistência.
- [ ] Instanciar criaturas com modelos 3D, rigs, animações, colisões e estados de IA; o mesmo modelo/identidade deve ser usado no mundo e no combate.
- [ ] Integrar criaturas comuns, raras, variantes, elites e encontros extraordinários, sem confundir raridade com dificuldade.
- [ ] Integrar rastros, sons, pistas ambientais, coleta de ervas, fungos e materiais.
- [ ] Compartilhar a mesma entidade de criatura/recurso entre jogadores próximos.
- [ ] Preservar a possibilidade de encontros raros ou perigosos na área inicial, sem transformar toda a área em zona de morte inevitável.

**Saída:** exploração ecológica que produz encontros, recursos e descobertas persistentes.

### Fase E — personagem e ciclo de progressão
- [ ] Integrar avatar humanoide 3D ao fluxo real de criação/recuperação do personagem.
- [ ] Aplicar raça, sexo, cabelo, anatomia, rosto, altura e aparência persistidos.
- [ ] Personagem nasce sem armadura/equipamento valioso; roupa inicial simples/íntima conforme decisão já aprovada.
- [ ] Integrar animações de repouso, andar/correr, virar, interação, ataque, habilidade, dano e derrota.
- [ ] Exibir armas e equipamentos equipados no mesmo avatar, com encaixes e escalas corretos.
- [ ] Implementar joystick touch, controle independente de câmera, interação contextual e HUD móvel.

**Saída:** personagem persistente e controlável em 3D, sem cápsula como visual final.

### Fase F — combate e recompensas no mundo
- [ ] Combate por turnos no local do encontro, sem arena separada, congelamento do mundo ou teleporte.
- [ ] Câmera adaptativa ao porte da criatura e ao número de participantes.
- [ ] Sincronizar turnos, alvos, ações, animações, efeitos, dano, defesa, vitória/derrota e reconexão.
- [ ] NPCs, criaturas não participantes e jogadores externos continuam suas atividades.
- [ ] Aplicar elegibilidade de recompensa: mínimo de 10% do HP máximo da criatura por jogador.
- [ ] Exibir um baú compartilhado visualmente por morte, com raridade compartilhada; rolagem e recompensas individuais por jogador elegível.
- [ ] Integrar drops de Mímico com as armas existentes do catálogo; Tripla Katana não é drop e é produzida no ferreiro consumindo as três espadas componentes.

**Saída:** ciclo de combate e loot jogável, autoritativo e cooperativo.

### Fase G — rede, persistência e reconexão
- [ ] Integrar o protocolo espacial 3D com o servidor sem aceitar posição/velocidade arbitrária do cliente.
- [ ] Autoridade de movimento, colisão, região, combate, inventário, recompensas e economia no servidor.
- [ ] Sincronizar aparência, equipamento, posição, animação, criaturas, recursos, NPCs e ciclo global.
- [ ] Reconciliar estado após troca de setor/região, queda de conexão e reconexão.
- [ ] Persistir perfil e progresso no backend existente; não criar banco paralelo.
- [ ] Confirmar que duas pessoas compartilham a mesma instância lógica do mundo.

**Saída:** mundo persistente compartilhado sem duplicação de entidades ou recompensas.

## 3. Portão para iniciar a bateria de testes

Não iniciar a bateria de gameplay/teste com dois jogadores até todas as saídas A–G estarem integradas em uma build de desenvolvimento. Antes disso, podem ocorrer verificações pontuais de importação/compilação necessárias para construir, mas não serão apresentadas como teste de jogo completo.

O portão exige:
1. Aurélia construída, visível e explorável em 3D.
2. Avatar real ligado à criação/recuperação de personagem.
3. Serviços essenciais e interiores de Aurélia funcionais.
4. Portão de Aurélia concluído e aprovado antes de iniciar a Floresta Arcana.
5. Floresta Arcana construída, conectada e explorável em 3D, com criaturas, recursos e zonas ecológicas funcionais.
6. Combate, recompensas e fabricação conectados.
7. Rede e persistência integradas.
8. Controles móveis e HUD funcionais.
9. Evidência visual do jogo em execução; headless/estrutura isolada não basta.

## 4. Estado conhecido ao abrir este plano

- A cena `godot/scenes/3d/mundo_3d.tscn` ainda é um protótipo de 80 × 80 m, com terreno procedural simples, vegetação Quaternius instanciada e jogador sem malha visual final.
- O script atual cria uma clareira genérica; não instancia Aurélia, Floresta Arcana, construções, interiores, NPCs ou criaturas.
- O controlador 3D ainda usa ações `ui_left/right/up/down` e compatibilidade de rede via `Vector2`; o protocolo espacial 3D ainda não é a autoridade do servidor.
- A branch contém assets de bioma em SVG/WebP e natureza Quaternius; SVGs de cenário não devem ser usados como substitutos 2D de construções 3D finais.
- A pasta `godot/assets/FantasyForge` não aparece no inventário de diretórios desta branch. Os pacotes Fantasy Forge auditados anteriormente precisam ser integrados/versionados no projeto antes que cenas possam referenciá-los. A ausência no repositório não significa que os originais devam ser apagados da VPS.
- O escopo funcional de Aurélia e Floresta Arcana já está descrito em `ESCOPO_VERSAO_JOGAVEL_AURELIA_FLORESTA.md`; este plano organiza sua execução na direção 3D vigente.

## 5. Restrições

- Trabalhar apenas na branch `reconstrucao-3d`.
- Não alterar produção, Worker, D1 ou servidor publicado.
- Não trocar `run/main_scene` antes da integração e do aceite.
- Não gerar ou publicar APK.
- Não comprar assets/serviços.
- Não excluir nem sobrescrever Original, LOD1, LOD2, Blender ou previews.
- Não declarar uma fase concluída apenas porque seu documento, protótipo ou teste estrutural existe.


## 6. Política de produção — sem protótipos descartáveis

A exigência do projeto é produzir conteúdo próximo da qualidade final desde a primeira região. Isso não significa prometer ausência absoluta de bugs; significa reduzir retrabalho estrutural, evitar conteúdo falso-final e corrigir problemas na origem.

### 6.1 O que é proibido como entrega de conteúdo
- Não substituir cidade, floresta, personagens, criaturas ou interiores por primitivas, cápsulas, sprites planos, placeholders, maquetes ou terreno procedural genérico.
- Não aprovar uma área por screenshot promocional, galeria de assets, cena sandbox ou mockup.
- Não criar uma "versão temporária" que precise ser descartada para chegar ao jogo final.
- Não multiplicar árvores/edifícios repetidos sem composição artística, variação de escala/silhueta, materiais e distribuição coerente.
- Não chamar uma coleção de modelos importados de mundo construído.

### 6.2 Padrão de produção desde o primeiro ativo
Cada ativo que entrar no mundo deve ser tratado como candidato a permanecer no jogo final:
- proveniência e licença registradas;
- escala, orientação, pivô, materiais, texturas e rig verificados;
- LODs/otimizações derivados sem destruir a fonte;
- colisão e navegação compatíveis com a geometria;
- animações e estados de interação quando necessários;
- orçamento de memória e desempenho para Android;
- integração com iluminação, clima, áudio e identidade visual do bioma;
- identificação estável para streaming, persistência e multiplayer.

Ativos externos de qualidade insuficiente não entram no cenário final só para preencher espaço. Devem ser substituídos por arte original ou outro ativo aprovado, sem apagar as fontes já preservadas.

### 6.3 Definição de pronto de cada área
Aurélia e cada subárea da Floresta Arcana só serão consideradas concluídas quando tiverem:
1. direção de arte própria e composição ambiental final;
2. geometria 3D e materiais coerentes em todas as distâncias relevantes;
3. iluminação diurna/noturna, atmosfera e áudio ambiental;
4. colisões, navegação, limites e transições validados;
5. pontos de interesse, objetos interativos e conteúdo real;
6. NPCs/criaturas/recursos conectados ao domínio de jogo;
7. streaming e persistência compatíveis com o mundo compartilhado;
8. desempenho medido no hardware-alvo e qualidade escalável;
9. revisão visual em execução, não apenas no editor.

### 6.4 Como trabalhar sem antecipar a bateria final
A construção deve ocorrer por fatias de produção completas e reaproveitáveis, não por protótipos descartáveis. Cada fatia pode receber verificações técnicas internas necessárias para evitar acumular defeitos, mas não será apresentada como teste de gameplay/aceite final. A bateria de gameplay com dois jogadores começa somente quando o conjunto integrado estiver construído.

### 6.5 Estratégia de redução de erros
- Fazer auditoria de dependências e contratos antes de substituir sistemas existentes.
- Manter fronteiras claras entre apresentação, domínio, rede e persistência.
- Fazer alterações pequenas e revisáveis, com rollback por commit.
- Usar validações automatizadas durante a construção para detectar regressões cedo, sem confundi-las com o aceite final.
- Não migrar coordenadas, protocolo, banco ou cena principal sem plano de compatibilidade e caminho de retorno.
- Registrar explicitamente o que está implementado, integrado, validado em execução e ainda pendente.



## 7. Direção detalhada da primeira entrega — Aurélia

A ordem vigente é cidade primeiro, floresta depois. A especificação de produção da cidade está em `docs/AURELIA_CIDADE_3D_PRODUCAO.md`. Ela define a organização urbana, a direção arquitetônica, os interiores, os marcos existentes, o pipeline de ativos e o portão de conclusão.

Auditoria da branch realizada em 2026-12-11:
- foram encontrados modelos 3D de personagens e natureza, mas nenhum edifício arquitetônico 3D em `godot/assets`;
- as artes de casas, castelo, muralhas, portão, torre e mercado existentes são SVGs conceituais e não contam como arquitetura final;
- a cena 3D disponível continua sendo a clareira procedural de 80 × 80 m;
- a cena panorâmica regional é isolada e não representa cidade jogável;
- Fantasy Forge ainda não está versionado nesta branch.

A biblioteca gratuita a avaliar primeiro é o trecho gratuito do Quaternius Medieval Village MegaKit, complementado pelo Medieval Village Pack. A licença CC0 e a disponibilidade de formatos 3D estão descritas nas páginas oficiais, mas a quantidade exata de arquivos gratuitos precisa ser conferida no download. Não comprar a versão paga e não presumir que todo o catálogo esteja liberado gratuitamente.

**Próxima entrega de produção:** obter e auditar os arquivos arquitetônicos gratuitos, preservar os originais e então começar a montagem dos setores definitivos de Aurélia. Não iniciar a Floresta Arcana até Aurélia passar seu portão de conclusão.
