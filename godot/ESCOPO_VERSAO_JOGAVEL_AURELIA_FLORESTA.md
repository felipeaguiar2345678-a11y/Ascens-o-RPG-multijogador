# Escopo da primeira versão jogável — Aurélia e Floresta Arcana

**Projeto:** Ascensão do Soberano  
**Branch de trabalho:** `reconstrucao-3d`  
**Motor-alvo:** Godot 4.7.2  
**Objetivo:** entregar uma primeira versão 3D integrada, persistente e multiplayer para teste real entre dois jogadores.  
**Status:** escopo aprovado para orientar implementação; não significa que os sistemas já estejam implementados.

## 1. Resultado que esta versão precisa entregar

A primeira versão jogável será formada por Aurélia e Floresta Arcana, conectadas em um único mundo compartilhado. Os dois jogadores devem conseguir entrar, se encontrar, explorar, interagir com a cidade, sair para a floresta, enfrentar criaturas em cooperação, coletar recursos, progredir e retornar depois sem perder personagem ou equipamentos.

Esta não é uma demo descartável. Terreno, streaming, ecossistemas, personagens, combate, interface e rede devem usar arquitetura expansível para receber as próximas regiões sem reconstrução estrutural.

## 2. Limites desta entrega

### Incluído
- Aurélia como cidade inicial funcional e ponto social.
- Floresta Arcana como primeira região selvagem explorável.
- Transição contínua/natural entre cidade e floresta.
- Personagens 3D visíveis, aparência e equipamento representados, locomoção e animações essenciais.
- Câmera de exploração em terceira pessoa e controles móveis.
- Criaturas com presença no mundo, territórios, comportamento, encontros e recompensas.
- Combate por turnos no próprio espaço do mundo, com câmera cinematográfica adaptativa.
- Habilidades, Suprema, itens de combate, alvos, efeitos e cooperação.
- Multiplayer entre dois clientes, estado autoritativo no servidor e persistência.
- NPCs, comércio, ferreiro, biblioteca, interações e missões opcionais.
- Coleta de recursos e fabricação/consumo de itens essenciais.
- Ciclo compartilhado de dia/noite e condições ambientais que já possam ser integradas com segurança.

### Não é requisito para o primeiro teste
- Continente inteiro e todos os biomas conceituais.
- Mar Eterno, redemoinho e regiões futuras.
- Todos os interiores de Aurélia ou todas as linhas de missões.
- Balanceamento final de todas as classes, equipamentos e probabilidades.
- Eventos de grande escala e capacidade máxima do servidor como critério deste teste de dois jogadores.

Não criar conteúdo provisório com aparência final falsa. O recorte é menor em quantidade de regiões, não em qualidade de construção.

## 3. Aurélia — serviços e ciclo de jogo

A cidade deve permitir que os jogadores se preparem e tenham motivos funcionais para retornar.

| Local/sistema | Função obrigatória na primeira versão |
|---|---|
| Praça central | Ponto de chegada, encontro e organização do grupo. |
| Ferreiro | Consultar equipamento, equipar/comparar itens e executar as melhorias/reparos que o sistema existente suportar após auditoria. |
| Comércio | Comprar e vender itens essenciais, com inventário e moeda persistentes. |
| Biblioteca | Consultar informações descobertas sobre criaturas, regiões e fenômenos; conteúdo pode crescer depois. |
| NPCs | Diálogo contextual e missões opcionais oferecidas diretamente pelos personagens. |
| Portões e caminhos | Conectar a cidade à Floresta Arcana sem teleporte para uma arena. |
| Residências/castelo/interiores | Construção urbana coerente; priorizar espaços usados por serviços e progressão, expandindo os demais depois. |

Fluxo esperado: entrar no mundo → encontrar o amigo → preparar equipamentos/itens → conversar com NPC ou partir diretamente → explorar a floresta → combater/coletar → retornar e negociar/preparar-se novamente.

Nenhuma missão introdutória obrigatória deve bloquear a exploração. Missões são opcionais e entregues por NPCs.

## 4. Floresta Arcana — estrutura ecológica

A floresta será dividida em subáreas reconhecíveis, conectadas por trilhas, clareiras, ruínas, cursos d'água e passagens naturais. Cada subárea define habitat, vegetação, espécies, densidade, limites, respawn e condições ambientais.

Tipos de zona:
- **Comum:** criaturas frequentes, adequadas ao território, com variantes possíveis.
- **Rara:** encontro menos frequente, sem pressupor que toda criatura rara seja forte.
- **Elite:** território de ameaça elevada, pensado para preparação ou cooperação.
- **Chefe:** encontro especial, oculto ou anunciado conforme o contexto.
- **Noturna:** espécies ou variantes ativadas/alteradas por horário e condições.
- **Secreta:** descoberta por exploração, pistas e condições específicas.

Criaturas não surgem em pontos aleatórios sem relação com o ambiente. Respeitar território, distância de segurança de serviços/zonas sociais, limite simultâneo, grupos, respawn e autoridade do servidor. Jogadores próximos devem observar a mesma entidade, sem duplicação independente por cliente.

A floresta deve conter recursos coletáveis, incluindo ervas e cogumelos úteis para fabricação/uso de consumíveis, além de materiais para progressão. Os recursos seguem regras de disponibilidade e persistência no servidor.

### Encontros surpreendentes
A área inicial não é zona de segurança absoluta. Criaturas raras, variantes perigosas, elites e chefes podem ser encontrados em locais iniciais, mas precisam de sinais de risco e possibilidade de retirada/observação. Pistas podem incluir sons, rastros, vegetação alterada, restos, mudanças ambientais e sinais visuais.

Raridade e dificuldade são variáveis separadas. Um encontro raro pode ser fraco; uma variante comum pode ser perigosa; um chefe pode exigir grupo e estratégia.

**Probabilidades:** 65/20/9/4/2 permanece apenas como exemplo documental. Antes de virar configuração de produção, definir unidade de sorteio, intervalo, modificadores, anti-repetição, limites por região e persistência; executar simulações e testes de balanceamento.

## 5. Combate — regras e apresentação

### 5.1 Enquadramento
- Câmera em terceira pessoa, posicionada atrás e em diagonal ao grupo, olhando para o inimigo.
- Personagens em primeiro plano e criatura à frente, com cenário real do encontro visível.
- Distância, altura e campo de visão ajustados suavemente pelo porte físico e extensão do inimigo.
- Criatura pequena: câmera próxima, com leitura de personagem, alvo e animação.
- Criatura grande: câmera recua para manter corpo, grupo e área de ação no enquadramento.
- Chefe colossal: câmera recua e pode elevar o ângulo; o monstro pode ocupar parte do cenário, sem cortar os participantes ou ocultar ataques importantes.
- Em grupo, enquadrar todos os participantes ativos e o alvo principal, priorizando legibilidade.
- Evitar atravessar paredes/terreno, cortes abruptos, zoom brusco e obstrução por cenário.
- Animações especiais podem usar ajustes temporários de câmera, retornando suavemente ao enquadramento de combate.

O enquadramento é inspirado nas referências visuais fornecidas pelo usuário: grupo em primeiro plano, inimigo à frente e afastamento proporcional ao tamanho da criatura. Não copiar HUD, personagens ou conteúdo protegido dessas referências.

### 5.2 Combate no mundo aberto
- O encontro começa no local da criatura; não carregar arena separada nem teleportar participantes.
- A câmera e a interface entram em modo de combate sem trocar a cena do mundo.
- Jogadores não participantes, NPCs e outras criaturas continuam ativos; terceiros podem observar e circular sem serem incorporados automaticamente ao combate.
- O terreno, obstáculos e espaço disponível permanecem relevantes.
- Participantes e aliados veem ações, animações, efeitos, dano e estado do encontro sincronizados.

### 5.3 Turnos e ações
- Seleção de alvo e ação por turno.
- Ataques básicos, habilidades da classe, defesa/ações táticas e Suprema.
- Efeitos visuais e animações associados à ação real, sem antecipar resultado não confirmado pelo servidor.
- Itens de cura e mana integrados ao inventário; respeitar o limite existente/projetado de no máximo duas utilizações de cada tipo por combate.
- Aliados podem participar conforme convite/proximidade e regras autoritativas.
- Ações, ordem dos turnos, dano, consumo, vitória/derrota e recompensas são validados pelo servidor.
- Desconexão, morte, abandono, alvo derrotado e reconexão devem ter regras determinísticas e testadas.

### 5.4 Identidade de classes
Manter as classes existentes do projeto — Espadachim, Mago, Invocador e Gigante — e auditar suas habilidades atuais antes de migrar. A primeira versão deve permitir reconhecer visualmente classe, arma, equipamento e habilidades. Não impor bloqueios absolutos de arma por classe; aplicar as regras de atributos já definidas no projeto (arma de outra classe com atributos reduzidos) após confirmar contrato atual.

## 6. Personagens, câmera e controles móveis

- Avatar 3D com aparência, raça e equipamento persistentes; não aceitar cápsula de colisão como representação visual final.
- Animações essenciais: repouso, caminhar/correr, virar, interação, ataque, habilidade, receber dano e derrota.
- Câmera de exploração em terceira pessoa com rotação por toque, inclinação, zoom e prevenção de obstáculos.
- Joystick virtual e área independente para controlar câmera; gestos não podem conflitar.
- Interação contextual para NPCs, serviços, recursos e portões.
- HUD em português, compacto e legível, sem painéis enormes ou informações redundantes.
- Layout adaptado a diferentes telas Android e áreas seguras.

## 7. Multiplayer e persistência

Critério principal do teste: dois jogadores reais conectados simultaneamente no mesmo mundo.

- Ambos entram no mesmo mundo e se veem com posição, aparência, equipamento e animações coerentes.
- Convite/entrada em grupo e participação cooperativa em combate.
- Criaturas e recursos próximos compartilhados, sem cópias divergentes.
- Dia/noite e eventos aplicáveis compartilhados.
- Troca de região preserva identidade, inventário, equipamentos e progresso.
- Sair e entrar novamente restaura personagem e progresso persistidos.
- Reconexão e perda temporária de rede não duplicam personagens, criaturas, itens ou recompensas.
- D1 e Worker existentes permanecem fonte de persistência autoritativa conforme contrato auditado; não criar banco paralelo.
- Não alterar servidor de produção para acelerar esta etapa.

## 8. Conteúdo mínimo para considerar o teste útil

O teste entre amigos só começa quando todos os itens críticos abaixo forem demonstrados:
1. Dois clientes entram no mesmo mundo persistente.
2. Ambos aparecem corretamente e podem se encontrar em Aurélia.
3. Serviços centrais da cidade executam suas funções.
4. A transição para a floresta funciona sem perder sessão.
5. Personagens e criaturas têm modelos/animações 3D integrados.
6. Há criaturas comuns, ao menos uma variante ou encontro raro e um encontro de alta ameaça configurado para teste controlado.
7. O combate por turnos funciona no mundo aberto com câmera adaptativa.
8. Os dois jogadores conseguem participar da mesma luta e veem o mesmo resultado.
9. Itens, recursos, recompensas e equipamentos são persistidos corretamente.
10. Sair e retornar não perde nem duplica progresso.
11. Controles e desempenho são avaliados em Android real.
12. Há evidência de gameplay real e checklist de falhas conhecido.

Um chefe extraordinário pode ser incluído como encontro opcional de risco, mas não deve bloquear o progresso básico nem ser tratado como conteúdo já balanceado.

## 9. Pipeline de arte e preservação de assets

- Auditar os modelos Fantasy Forge e demais recursos existentes antes de selecionar o conjunto inicial.
- Preservar Original, LOD1, LOD2 e fontes Blender; nunca sobrescrever os arquivos-fonte.
- Importar cópias/derivados otimizados para o projeto Godot.
- Validar escala, pivôs, materiais, rig, animações, colisões, navegação e custo real em Android.
- Usar LOD, instanciamento, visibilidade, pooling e streaming conforme medições.
- Não afirmar que metadados do asset comprovam funcionamento no jogo.

## 10. Sequência de implementação e portões

1. **Auditoria e integração:** mapear contratos de rede, dados, mecânicas existentes e biblioteca de assets.
2. **Pipeline 3D:** escala, renderizador, importação, avatar, animações e perfis Android.
3. **Mundo jogável:** terreno, trilhas, cidade, floresta, colisões, navegação e transição.
4. **Conteúdo:** NPCs, serviços, criaturas, IA, recursos, zonas de spawn e pistas ambientais.
5. **Combate:** enquadramento adaptativo, turnos, ações, efeitos e cooperação no mundo.
6. **Rede/persistência:** dois clientes, autoridade, sincronização, reconexão e D1.
7. **Teste Android com dois jogadores:** evidência visual, medições, correções e aceite.

Cada etapa precisa de teste automatizado quando aplicável e evidência real. Não marcar concluído por documentação, cena isolada ou teste headless apenas.

## 11. Fora dos limites de autorização

Este escopo não autoriza:
- merge na branch principal;
- troca da cena principal da versão de produção;
- deploy, reinício ou alteração do servidor de produção;
- geração/publicação de APK de distribuição;
- exclusão ou sobrescrita de assets originais;
- contratação de serviços ou consumo de recursos pagos.

Essas ações exigem autorização explícita separada.

## 12. Expansão após o teste

Depois que Aurélia e Floresta Arcana forem aprovadas por teste real, ampliar o mesmo mundo com Campos da Aurora, Pântano Velado, Terras Altas, Campos Dourados, Picos Gelados, Costa Esmeralda e Cavernas Antigas, conectando-as pelo streaming regional. Mar Eterno e redemoinho ficam reservados para expansão posterior. A arquitetura do primeiro recorte deve permitir essas adições sem descartar sistemas ou conteúdo aprovado.
