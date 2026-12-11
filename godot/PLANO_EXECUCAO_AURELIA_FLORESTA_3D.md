# Plano de execução — Aurélia e Floresta Arcana em 3D

**Branch:** `reconstrucao-3d`  
**Motor:** Godot 4.7.2  
**Objetivo:** construir a primeira versão jogável completa antes da bateria de testes de gameplay.  
**Estado inicial:** planejamento de execução criado; as etapas abaixo ainda não estão concluídas.

## 1. Resultado obrigatório

Entregar uma única experiência 3D compartilhada em que o jogador possa entrar, criar/recuperar seu personagem, chegar à praça de Aurélia, encontrar outro jogador, usar os serviços centrais, atravessar os portões e explorar a Floresta Arcana. Na floresta, deve encontrar criaturas e recursos, iniciar combates por turnos sem sair do mundo, obter recompensas e retornar à cidade com inventário e progresso persistidos.

A Clareira Inicial será uma subárea do mundo, não o mundo inteiro. A cidade e a floresta não serão cenas desconectadas que reiniciam o personagem; a transição deverá preservar estado, sessão e posição.

## 2. Ordem de construção — não iniciar teste de gameplay antes do conteúdo integrado

### Fase A — inventário e pipeline 3D
- [ ] Auditar os assets efetivamente presentes na branch, identificando formato, licença, escala, pivôs, materiais, rigs e animações.
- [ ] Trazer para o projeto, por fluxo versionado, os assets Fantasy Forge já obtidos e autorizados, mantendo Original, LOD1, LOD2, Blender e previews intactos.
- [ ] Confirmar dependências e caminhos de importação no projeto real; não considerar a galeria isolada prova de integração.
- [ ] Definir escala humana única, origem do mundo, orientação, convenção de pivôs, colisões e política de LOD.
- [ ] Comparar Compatibility e Mobile como perfis candidatos, sem trocar renderer por suposição.

**Saída:** biblioteca 3D disponível e reproduzível no projeto, sem fontes perdidas ou dependências apenas na VPS.

### Fase B — geografia conectada
- [ ] Calibrar a conversão do sistema legado para o espaço 3D: origem, centro, escala, spawn e limites.
- [ ] Construir terreno 3D com relevo, materiais, água, margens, encostas, cavernas/passagens e colisões.
- [ ] Compor a Clareira Inicial e seus arredores sem estradas rurais ou trilhas artificiais.
- [ ] Construir a Floresta Arcana com subáreas reconhecíveis: bosque antigo, clareiras, curso d'água, ruínas, áreas de coleta, zonas raras/noturnas e marco narrativo.
- [ ] Construir Aurélia com muralhas, portões, praça, ruas internas, castelo/silhueta urbana, casas e áreas de serviço.
- [ ] Fazer a transição cidade–floresta sem teleporte de gameplay, sem duplicar mundo e sem quebrar a sessão.
- [ ] Preparar streaming por setores/regiões com pré-carregamento e persistência global.

**Saída:** geografia 3D explorável e contínua, com colisão e navegação coerentes.

### Fase C — Aurélia funcional
- [ ] Praça central e ponto de encontro multiplayer.
- [ ] Ferreiro: visualizar/comparar/equipar, reparar e fabricar receitas suportadas; Tripla Katana consome Wado Ichimonji, Sandai Kitetsu e Enma.
- [ ] Comércio: comprar/vender com moeda e inventário persistentes.
- [ ] Biblioteca: consulta de criaturas, regiões e fenômenos; aprendizado/treino das habilidades conforme sistema de classes existente.
- [ ] NPCs com identidade, rotina, diálogo contextual e missões opcionais; nenhuma missão obrigatória bloqueia a exploração.
- [ ] Interiores essenciais acessíveis por portas reais, começando pelos serviços que fazem parte do ciclo de jogo.
- [ ] Portões e objetos animados com estado autoritativo, não apenas animação local.

**Saída:** cidade onde os serviços realmente funcionam e o jogador tem motivo para retornar.

### Fase D — Floresta viva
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
1. Aurélia e Floresta Arcana visíveis e exploráveis em 3D.
2. Avatar real ligado à criação/recuperação de personagem.
3. Serviços essenciais de Aurélia funcionais.
4. Criaturas, recursos e zonas ecológicas funcionais na floresta.
5. Combate, recompensas e fabricação conectados.
6. Rede e persistência integradas.
7. Controles móveis e HUD funcionais.
8. Evidência visual do jogo em execução; headless/estrutura isolada não basta.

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

