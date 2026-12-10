# Arquitetura da reconstrução 3D — Ascensão do Soberano

**Estado:** arquitetura em consolidação; implementação ainda inicial.  
**Branch de trabalho:** `reconstrucao-3d`.  
**Motor-alvo:** Godot 4.7.2.  
**Regra de segurança:** nenhuma alteração neste plano autoriza deploy, alteração do servidor de produção, migração de dados ou publicação de APK.

## 1. Decisão central

O produto final é um MMORPG 3D de mundo aberto, persistente e compartilhado. A apresentação 2D/2.5D existente não é a arquitetura visual de destino. Código antigo será tratado como fonte de regras, contratos, dados e sistemas que mereçam reaproveitamento; cenas, HUD, câmera, personagens, criaturas, geografia e apresentação serão reconstruídos em 3D.

Esta decisão prevalece sobre documentos antigos que descrevam exploração solo separada, aventura espacial sem mapa ou 2.5D como destino final. Tais arquivos continuam como histórico e referência de mecanismos, não como especificação visual vigente.

## 2. Princípios que não podem ser quebrados

1. **Mundo realmente contínuo:** caminhar, explorar, encontrar criaturas, interagir e combater no mesmo espaço 3D. Não trocar para uma arena ou tela isolada ao iniciar combate.
2. **Mundo compartilhado:** jogadores, NPCs, criaturas, clima, ciclo celeste, eventos e chefe mundial observam o mesmo estado autoritativo.
3. **Servidor autoritativo:** cliente solicita ações e apresenta resultados; servidor valida movimento, combate, inventário, recompensas, economia, eventos e persistência.
4. **Compatibilidade incremental:** preservar temporariamente contratos de rede comprovadamente úteis, incluindo coordenadas `Vector2`, enquanto o cliente 3D converte posições por um adaptador explícito. Não alterar protocolo ou banco sem auditoria e plano de migração.
5. **Arte integrada:** nenhum bloco, cápsula, plano colorido, ícone genérico ou imagem promocional pode ser confundido com personagem, cenário ou conteúdo final.
6. **Android como plataforma real:** qualidade escalável, controles por toque, safe areas, carregamento por região, orçamento de memória e testes em aparelhos reais.
7. **Sem regressão de produção:** trabalhar nesta branch; não trocar a cena principal de produção, não alterar `main`, não publicar servidor e não distribuir APK até aceite explícito.

## 3. Camadas de arquitetura

### Cliente 3D
- Apresentação: mundo, terreno, materiais, iluminação, céu, água, vegetação, construções, partículas e áudio.
- Entidades: jogador local, jogadores remotos, NPCs, criaturas, invocações, recursos e chefes.
- Controles: movimento por toque/joystick virtual, câmera de terceira pessoa, interação contextual e acessibilidade.
- Interface: HUD compacto, inventário, atributos, diálogos, mapa/minimapa, grupos, combate e feedback.
- Adaptadores: conversão de coordenadas e tradução entre eventos de rede e estados visuais.

### Domínio e sincronização
- Regras de gameplay não devem morar em scripts de apresentação.
- Cada entidade visual recebe estado validado e mantém interpolação local sem se tornar autoridade.
- Ações preditivas são apenas cosméticas; dano, drops, moedas e resultados dependem da confirmação do servidor.
- Reconexão deve reconstruir a apresentação a partir de snapshots autoritativos.

### Servidor e persistência
- Manter a autoridade existente enquanto seus contratos forem compatíveis e seguros.
- Reutilizar sistemas de perfil, sessões, ecologia, criaturas, combate, missões, equipamentos, recursos, economia, eventos, Ally e chefe mundial após auditoria individual.
- D1/Worker e mecanismos de lease permanecem fora do escopo de mudanças desta branch, salvo autorização separada.

## 4. Coordenadas e escala

O contrato legado usa um plano de coordenadas de mundo de aproximadamente 2400 × 2400 unidades. A primeira adaptação usa 30 unidades legadas por metro 3D:

- X legado → X 3D.
- Y legado → Z 3D.
- altura física → Y 3D.
- velocidade legada → velocidade em metros por segundo pela mesma escala.

O adaptador é a única fronteira permitida para conversão. Não espalhar divisões por 30 em scripts de entidades. Antes de ampliar o mapa, validar limites, centro, spawn, colisões, navegação e posições persistidas. O valor `CENTRO_MUNDO` ainda não está integrado ao cálculo atual e precisa ser resolvido em uma etapa de calibração, sem deslocar silenciosamente personagens existentes.

## 5. Mundo, streaming e conteúdo

- Construir regiões modulares com limites, biomas, pontos de interesse, navegação e colisões coerentes.
- Separar terreno, materiais, decoração, colisões, áudio ambiente e objetos interativos.
- Carregar e descarregar setores por proximidade; não manter o mundo inteiro e todos os objetos ativos.
- Usar sementes determinísticas para conteúdo ecológico que precise coincidir entre clientes.
- Criaturas e NPCs têm estados de atividade, habitat, percepção, deslocamento e animação independentes da câmera.
- Aurelia, Clareira Inicial e Floresta Arcana devem ser reconhecíveis pela composição e não por placas ou texto excessivo.

## 6. Personagens, criaturas e recursos 3D

- Definir escala humana, pivôs, rigs, esqueleto, retargeting e convenção de animações.
- Importar modelos licenciados e compatíveis com o pipeline; preservar originais e produzir LODs otimizados, colisões simples e materiais móveis.
- Avatar precisa mostrar corpo, equipamento e animações coerentes; cápsula de colisão nunca é representação visual.
- Criaturas precisam de idle, locomoção, ataque, reação, dano, morte e variações ambientais.
- Usar AnimationTree/AnimationPlayer, Skeleton3D, MultiMesh, occlusion/visibility e instancing quando medidos e adequados.
- Validar escala, materiais, transparência, sombras, rig, animações e custo de GPU em Android.

## 7. Combate no próprio mundo

O combate é por turnos, mas a cena do mundo não é substituída nem congelada. O encontro cria uma camada de estado e interface sobre o espaço atual. Participantes executam ações sincronizadas; aliados podem entrar segundo regras do servidor. Jogadores externos podem continuar circulando e assistir. NPCs e criaturas não participantes continuam suas rotinas. Efeitos e animações comunicam ações confirmadas sem bloquear o mundo.

A interface deve distinguir claramente turno, alvo, ação, tempo de resposta, aliado, dano, defesa e resultado. A lógica de combate permanece separada da câmera, dos efeitos e dos painéis.

## 8. Renderização e desempenho

A decisão entre Compatibility e Mobile não será tomada por preferência ou por ligar todos os efeitos. Criar uma cena de benchmark representativa e comparar renderers em dispositivos Android reais. Medir frame time, memória, draw calls, luzes, sombras, transparência, partículas, temperatura e consumo.

Usar qualidade escalável (Econômico, Equilibrado e Alto), com limites explícitos para distância, sombras, efeitos e densidade. Forward+ não será requisito para Android. Texturas, meshes, LODs, compressão e carregamento devem ser dimensionados para o pacote móvel.

## 9. Estado auditado em 10/12/2026

### Confirmado no GitHub
- Branch `reconstrucao-3d` criada a partir da linha principal de trabalho.
- Cinco arquivos de base 3D presentes: adaptador de coordenadas, câmera, controlador do jogador, script do mundo e cena do mundo.
- A cena 3D **não** é a cena principal do projeto.
- `project.godot` ainda declara renderer Compatibility, resolução lógica 640×360, stretch `canvas_items` e cena principal 2D `conexao_multiplayer.tscn`.
- O jogador 3D possui cápsula física, mas ainda não possui malha visual.
- O mundo usa um plano verde simples; ainda não há geografia, biomas, vegetação, cidade, criaturas, áudio, UI ou streaming 3D integrado.
- O controlador usa ações `ui_left/right/up/down`; ainda falta um joystick virtual funcional para celular.
- A câmera aceita arraste de toque, mas ainda não há arbitragem de gestos com joystick e interface.
- O adaptador converte posição e velocidade, mas `CENTRO_MUNDO` não participa do cálculo.
- O cliente envia posição pela API existente; a validação de autoridade, colisão e reconciliação precisa ser testada no cenário 3D.

### Não comprovado
- Execução visual da cena 3D em aparelho Android.
- Sincronização de dois clientes 3D.
- Carregamento de perfil, aparência e equipamentos no avatar 3D.
- Importação e integração de modelos/rigs/animações no mundo 3D.
- Combate por turnos no espaço compartilhado 3D.
- Benchmark dos renderers Mobile e Compatibility.

## 10. Portões de qualidade

1. **Fundação executável:** cena 3D carrega, câmera e controles funcionam, colisão e escala estão calibradas.
2. **Vertical slice visual:** personagem final, terreno, vegetação, iluminação, água e um conjunto de criaturas integrados; nenhuma primitiva substitui arte.
3. **Gameplay:** interações, NPCs, criaturas, combate no mundo, HUD e áudio funcionando.
4. **Multiplayer:** dois clientes, interpolação, reconexão, eventos compartilhados e combate sincronizado.
5. **Android:** perfil de qualidade, estabilidade térmica, memória, desempenho e teste prolongado em dispositivo.
6. **Aceite:** evidência visual real e checklist funcional aprovado antes de trocar a cena principal ou gerar APK para usuário.

**Status geral: reconstrução iniciada; nenhum portão de qualidade foi declarado concluído.**
