# Plano de reconstrução do MMORPG 3D — Ascensão do Soberano

**Documento vigente:** consultar também `ARQUITETURA_RECONSTRUCAO_3D.md`.  
**Branch:** `reconstrucao-3d`. **Motor:** Godot 4.7.2.

Este plano substitui a antiga sequência de reconstrução 2D/2.5D. A versão antiga permanece no histórico Git, mas não define a apresentação final. A reconstrução é um MMORPG 3D contínuo, compartilhado e persistente.

## Regras de aceite

- Nenhum placeholder geométrico pode ser apresentado como arte final.
- A cena 3D precisa ser parte do jogo integrado, não uma demonstração isolada.
- Combate acontece no espaço atual do mundo, sem teleporte para arena nem congelamento dos demais jogadores/NPCs/criaturas.
- Servidor continua autoritativo para estado, ações, recompensas e persistência.
- Cada etapa exige integração, testes automatizados e evidência visual real.
- Não trocar a cena principal, alterar produção ou gerar APK de distribuição antes do aceite explícito.
- Não contratar serviços pagos nem consumir geração paga sem autorização.

## Etapa 0 — Fundação técnica 3D

- [x] Criar branch isolada `reconstrucao-3d`.
- [x] Criar adaptador inicial de coordenadas legadas para 3D.
- [x] Criar câmera inicial de terceira pessoa com rotação por toque e zoom.
- [x] Criar controlador inicial de personagem 3D ligado ao contrato de posição existente.
- [x] Criar cena inicial de mundo 3D.
- [x] Documentar arquitetura, limites conhecidos e portões de qualidade.
- [x] Adicionar teste de cena 3D ao pipeline de validação da branch.
- [ ] Executar e aprovar o pipeline completo de CI.
- [ ] Validar escala, origem, spawn, colisões e limites do mundo.
- [ ] Criar controles mobile com joystick virtual e arbitragem de gestos.
- [ ] Integrar malha de personagem final; cápsula é apenas colisão.

**Estado:** fundação inicial presente; etapa ainda não aprovada. O plano/céu/iluminação atuais são apenas estrutura técnica, não cenário final.

## Etapa 1 — Pipeline de arte e renderização

- [ ] Auditar modelos, licenças, rigs, esqueletos, animações, texturas e LODs.
- [ ] Definir padrão de escala, unidades, pivôs, nomes, materiais e importação.
- [ ] Preparar pipeline de conversão e otimização sem descartar arquivos originais.
- [ ] Comparar renderers Compatibility e Mobile em aparelhos Android reais.
- [ ] Definir orçamento de memória, texturas, draw calls, luzes, sombras e partículas.
- [ ] Criar perfis de qualidade Econômico, Equilibrado e Alto.

**Aceite:** modelos e materiais importados corretamente, animações reproduzíveis e benchmark documentado.

## Etapa 2 — Mundo contínuo e biomas

- [ ] Construir terreno modular com relevo, materiais, trilhas e transições naturais.
- [ ] Construir Clareira Inicial e Floresta Arcana com vegetação, rochas, água e pontos de interesse.
- [ ] Construir Aurelia com arquitetura, interiores necessários, iluminação e escala coerentes.
- [ ] Integrar céu, ciclo dia/noite, clima, fenômenos lunares e áudio ambiental.
- [ ] Implementar colisões, navegação e streaming por regiões.
- [ ] Reproduzir no cliente as entidades e estados recebidos do servidor.

**Aceite:** exploração contínua em gameplay, sem áreas vazias ou primitivas usadas como substitutas de conteúdo.

## Etapa 3 — Personagem, equipamentos e criaturas

- [ ] Integrar avatar 3D com anatomia, raça, aparência e equipamentos.
- [ ] Integrar rigs e animações de repouso, locomoção, salto se aplicável, interação, ataque, dano e derrota.
- [ ] Integrar criaturas do primeiro bioma com IA visual, locomoção, combate e reações.
- [ ] Integrar NPCs, recursos, invocações e chefe mundial.
- [ ] Implementar LODs, pooling e distância de visibilidade sem perda de leitura.

**Aceite:** personagem e criaturas reconhecíveis e animados no mundo real, com equipamento visível.

## Etapa 4 — Controles, câmera e interface

- [ ] Câmera terceira pessoa com rotação, inclinação, zoom e obstáculos sem atravessar paredes.
- [ ] Joystick virtual com zonas de toque independentes da câmera.
- [ ] Interação contextual e controles adaptados a telas móveis.
- [ ] HUD compacto, minimapa, relógio, inventário, atributos, Ally e diálogos em português.
- [ ] Safe areas, acessibilidade e escalonamento para diferentes proporções.

**Aceite:** sessão móvel confortável, sem gestos conflitantes, texto excessivo ou painéis provisórios.

## Etapa 5 — Combate no mundo vivo

- [ ] Integrar encontros sem trocar de cena ou mover participantes para arena.
- [ ] Sincronizar turnos, alvos, ações, habilidades, Suprema, efeitos e resultado.
- [ ] Permitir participação de aliados conforme regras autoritativas.
- [ ] Manter NPCs, criaturas e jogadores externos ativos e capazes de observar.
- [ ] Reutilizar a mesma identidade visual de personagem e criatura dentro e fora do combate.

**Aceite:** combate completo em espaço aberto, sincronizado em dois clientes e sem congelar o mundo.

## Etapa 6 — Multiplayer, persistência e conteúdo

- [ ] Adaptar perfil, presença e movimento remoto ao cliente 3D.
- [ ] Implementar interpolação, snapshots, reconexão e tratamento de latência.
- [ ] Validar Ally, troca, PvP, missões opcionais, recursos, fabricação e economia.
- [ ] Validar relógio, eventos, lua e chefe mundial compartilhados.
- [ ] Confirmar persistência ao desconectar e retornar.

**Aceite:** dois ou mais clientes no mesmo mundo persistente com estado consistente.

## Etapa 7 — Qualidade Android e liberação

- [ ] Testar em aparelho real por sessão prolongada.
- [ ] Medir FPS/frame time, memória, carregamento, aquecimento e consumo.
- [ ] Verificar estabilidade de rede, reconexão, perda de pacotes e recuperação.
- [ ] Revisar captura de gameplay e checklist visual/funcional.
- [ ] Gerar APK somente após aceite e autorização.

**Aceite:** evidência visual real e checklist funcional aprovado; nenhum teste isolado substitui a validação no dispositivo.

## Estado geral

**Reconstrução iniciada, não concluída.** A fundação 3D existe na branch de trabalho. Não há aceite de mundo final, avatar final, criaturas integradas, combate no mundo 3D, multiplayer 3D completo ou desempenho Android comprovado.


## Etapa 2A — Continente regional, biomas e ecossistemas (diretriz obrigatória)

- [ ] Projetar grafo geográfico de regiões e transições naturais, sem fechar dimensões antes de estudo de escala.
- [ ] Planejar Aurélia e Floresta Arcana como núcleo inicial e o continente amplo com Campos da Aurora, Pântano Velado, Terras Altas, Campos Dourados, Picos Gelados, Costa Esmeralda e Cavernas Antigas.
- [ ] Reservar Mar Eterno e grande redemoinho para expansão futura.
- [ ] Definir identidade de relevo, vegetação, arquitetura, materiais, iluminação, clima, áudio e fauna por região.
- [ ] Implementar streaming de setores/regiões com pré-carregamento de transições, LOD, instanciamento, visibilidade, pooling e limites de entidades.
- [ ] Garantir que streaming não divida o mundo multiplayer: jogadores podem estar em regiões diferentes, com relógio, eventos e chefes compartilhados.
- [ ] Definir zonas de spawn comum, rara, elite, chefe, noturna e secreta com habitat, espécies, densidade, distribuição, respawn, clima, lua, horário e regras territoriais.
- [ ] Implementar persistência e autoridade de criaturas/recursos sem duplicação entre clientes.
- [ ] Projetar pistas ambientais e encontros surpresa, sem tornar a região inicial absolutamente segura.
- [ ] Manter raridade separada de dificuldade.
- [ ] Auditar e integrar Fantasy Forge preservando Original, LOD1, LOD2 e fontes Blender.
- [ ] Medir importação, colisões, navegação, animações e custo dos modelos no Android.

**Regra de balanceamento:** 65/20/9/4/2 é somente uma distribuição ilustrativa registrada no relatório. Não implementar como regra final até definir unidade de sorteio, frequência, modificadores, anti-repetição e teste de balanceamento.

**Aceite:** duas regiões conectadas por transição natural, streaming sem quebra de sessão, ecossistema sincronizado entre clientes e conteúdo 3D com LOD validado. O aceite do continente completo será progressivo e documentado.



## Primeira versão jogável — Aurélia + Floresta Arcana

Escopo funcional detalhado: `ESCOPO_VERSAO_JOGAVEL_AURELIA_FLORESTA.md`.

O primeiro marco de produto é um recorte vertical integrado para dois jogadores, não uma demonstração isolada. Ele inclui cidade funcional, floresta com ecossistema, personagens e criaturas 3D, combate cooperativo por turnos no mundo aberto, persistência e teste em Android.

### Câmera de combate adaptativa (diretriz visual)

- Perspectiva de terceira pessoa atrás/diagonal do grupo, com inimigo à frente.
- Distância, altura e campo de visão ajustados suavemente pela dimensão física do inimigo e pelo espaço disponível.
- Criaturas pequenas permitem enquadramento próximo; criaturas grandes exigem recuo; chefes colossais permitem recuo e elevação adicionais.
- O enquadramento considera o grupo inteiro e o alvo, evita cortes de personagens/ataques e não atravessa obstáculos.
- Movimentos cinematográficos temporários devem retornar suavemente ao enquadramento principal.
- A câmera muda para o modo de combate no próprio local do encontro. Não há arena separada, teleporte ou congelamento do mundo.

### Portões de aceite do primeiro teste com amigo

- [ ] Dois clientes entram no mesmo mundo e se veem corretamente.
- [ ] Aurélia oferece praça, ferreiro, comércio, biblioteca e NPCs funcionais.
- [ ] A Floresta Arcana é conectada por caminho natural e tem criaturas, recursos e zonas ecológicas.
- [ ] Personagens, equipamentos e criaturas têm representação 3D e animações integradas.
- [ ] Combate por turnos funciona no mundo aberto com câmera adaptativa.
- [ ] Dois jogadores participam da mesma luta e recebem estado/recompensas coerentes.
- [ ] Persistência sobrevive a desconexão e retorno, sem duplicação.
- [ ] Controles, estabilidade e desempenho são verificados em Android real.
- [ ] Capturas/evidências de gameplay real e lista de problemas são registradas.

**Regra:** só iniciar o teste de aceitação entre amigos quando os itens críticos estiverem demonstrados. Documentação e testes headless não substituem gameplay real.


## Pesquisa de mapas e biblioteca de assets

Antes de fechar a planta da cidade ou o desenho da floresta, seguir o inventário e método documentados em `PESQUISA_REFERENCIAS_MAPAS_E_ASSETS.md`. Toram Online é referência de estudo de conexões, subáreas, portais, distribuição de NPCs/criaturas e ritmo de exploração; o mapa final de Ascensão será original. A biblioteca Fantasy Forge (Original, LOD1, LOD2 e fontes Blender) deve ser preservada e auditada antes da seleção de modelos.
