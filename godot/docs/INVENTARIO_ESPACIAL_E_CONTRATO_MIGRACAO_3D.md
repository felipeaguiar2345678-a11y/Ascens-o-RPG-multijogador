# Inventário espacial e contrato de migração 3D

**Data:** 2026-12-11  
**Branch:** `reconstrucao-3d`  
**Status:** análise dos contratos atuais; proposta de migração, sem alteração do protocolo ativo.

## 1. Evidências concretas

### Jogador local — `godot/scripts/jogador.gd`

- Herda de `CharacterBody2D`.
- Usa velocidade planar em `Vector2`, direção virtual em `Vector2` e `Input.get_vector`.
- Faz antecipação de destino e chama `SistemaColisoes.trajeto_valido`.
- Envia `global_position` ao singleton de rede a cada 0,1 s quando conectado.
- Calcula velocidade efetiva a partir dos atributos/equipamentos e do modificador racial.

**Implicação:** converter o nó para `CharacterBody3D` exige preservar a fórmula de atributos e o contrato de entrada móvel, mas substituir movimento, colisão, orientação, animação e envio de posição por equivalentes 3D.

### Validação autoritativa — `godot/scripts/sistema_validacao_movimento.gd`

- Recebe posição anterior e solicitada como `Vector2`.
- Valida finitude, limites retangulares, limite circular opcional e exigência de terra.
- Limita crédito temporal a 250 ms.
- Aplica multiplicador de tolerância 1,35 e tolerância fixa de 5 pixels.
- Valida deslocamento máximo com base na velocidade autorizada.

**Implicação:** o conceito antiteleporte deve permanecer, mas a validação 3D precisa considerar deslocamento tridimensional, velocidade permitida, queda/altura, inclinações, teleporte autorizado e transição entre regiões. A tolerância não deve ser copiada cegamente em unidades 3D.

### Colisões do mundo — `godot/scripts/sistema_colisoes_mundo.gd`

- O mundo tem limites 2D de 2400 × 2400.
- A validação amostra o trajeto em passos de 5 pixels.
- Obstáculos incluem árvores, abrigos, fogueira, placa, rochas, estruturas, construções de Aurélia e guarda.
- Destruição temporária de objetos e proteção de Aurélia alteram as colisões.
- Geometria de continente e limite circular são consultados por funções separadas.

**Implicação:** a regra de jogo (o que bloqueia, o que pode ser destruído, o que é protegido e quando recupera) deve ser separada das coordenadas e da representação física. Na arquitetura 3D, colisores/terreno serão a representação espacial; regras de destruição e proteção continuarão como dados do servidor.

### Rede — `godot/scripts/rede_multiplayer.gd`

- Sinais públicos de entrada e atualização de jogador expõem `Vector2`.
- O singleton agrega rede, estado de jogadores, persistência e vários serviços de mundo.
- A migração deve ser incremental para não quebrar sistemas não espaciais que também vivem nesse singleton.

**Implicação:** introduzir um contrato 3D versionado e adaptadores temporários, em vez de mudar todos os sinais e todos os consumidores de uma só vez.

## 2. Classificação dos dados

| Dado atual | Classificação | Tratamento |
|---|---|---|
| Posição do jogador no mundo | Espacial | Migrar para posição 3D autoritativa |
| Velocidade e direção de movimento | Espacial/movimento | Definir velocidade 3D e orientação |
| Direção do joystick | Entrada planar | Converter em direção relativa à câmera |
| Coordenada de minimapa | Cartográfica/UI | Manter projeção 2D derivada do mundo 3D |
| Posição de spawn de criatura | Espacial | Migrar com região e altura de apoio |
| Centro/raio de destruição | Regra espacial | Preservar dado lógico; consultar geometria 3D |
| Raio de proteção de Aurélia | Regra de gameplay | Preservar sem assumir círculo plano como colisão física |
| Distância de ataque/interação | Alcance | Definir distância 3D ou distância horizontal por regra explícita |
| Coordenada de inventário/HUD | UI | Não migrar para Vector3 |
| Relógio, raridade, atributos e drops | Não espacial | Não alterar por causa da migração 3D |

## 3. Contrato 3D proposto

A proposta abaixo é um contrato de projeto, ainda não um formato ativo de rede.

- **Posição:** `Vector3` em unidades de mundo Godot.
- **Orientação:** rotação completa do ator, com convenção de frente documentada e serialização estável.
- **Velocidade:** vetor 3D ou velocidade planar + componente vertical claramente separadas; escolher conforme o modelo de movimento final.
- **Região:** identificador estável da região carregada.
- **Apoio:** estado de chão/queda e informação necessária para validar transições verticais.
- **Revisão:** versão do schema espacial e revisão do snapshot.
- **Autoridade:** servidor valida e publica o estado; cliente envia intenção/entrada ou pedido de movimento, nunca posição irrestrita como verdade.
- **Compatibilidade:** leitores antigos e novos coexistem durante migração controlada; dados 2D antigos não são interpretados automaticamente como altura zero sem regra de conversão aprovada.

### Convenção de eixos a fechar antes da implementação

A convenção Godot usual é X/Z no plano do chão e Y na vertical, mas o projeto precisa confirmar isso com os modelos Fantasy Forge, importação GLB, rig, navegação, terreno e controles. Não gravar dados persistentes até essa decisão estar documentada e testada.

## 4. Sequência técnica segura

1. Catalogar todos os sinais, RPCs, snapshots e documentos persistidos que carregam posições.
2. Marcar cada campo como posição, direção, velocidade, alcance, coordenada de UI ou dado não espacial.
3. Aprovar unidades, eixos, escala e orientação com uma cena de teste contendo personagem, terreno, prédio e criatura.
4. Criar schema espacial v2 e validadores puros, com testes de finitude, limites, velocidade, queda, colisão e teleporte autorizado.
5. Implementar servidor v2 em paralelo, sem desligar imediatamente o caminho legado.
6. Criar adaptador de compatibilidade com conversões explícitas e logs para cada caminho legado.
7. Implementar jogador 3D e controles relativos à câmera.
8. Integrar snapshots, interpolação, reconciliação e relevância por região.
9. Validar com dois clientes, reconexão e persistência.
10. Retirar caminho 2D apenas depois da matriz de regressão passar.

## 5. Testes mínimos antes de substituir o movimento

- Vetores com NaN/infinito rejeitados.
- Limites de mundo e bordas regionais.
- Velocidade máxima e tentativa de teleporte.
- Movimento diagonal sem ganho indevido de velocidade.
- Subida/descida, queda e terreno irregular.
- Colisão em árvores, edifícios, rochas e objetos destrutíveis.
- Destruição temporária e restauração do obstáculo.
- Entrada por joystick e teclado com a câmera rotacionada.
- Rotação do personagem para a direção de movimento/ação.
- Dois clientes vendo posições e animações coerentes.
- Reconexão recuperando a posição correta.
- Dados legados lidos sem corrupção ou deslocamento inesperado.

## 6. O que não foi alterado

Nenhum script de movimento, colisão, rede ou persistência foi substituído nesta etapa. Não há protocolo 3D ativo ainda. Não foram gerados APKs, não houve publicação em produção e nenhum asset foi removido.

## 7. Primeiro validador geométrico 3D — scaffold isolado

Foi adicionado `godot/scripts/sistema_validacao_movimento_3d.gd`, com teste em `godot/tests/teste_validacao_movimento_3d.gd`.

O validador isolado:
- exige snapshot válido no contrato espacial v1;
- confere região autorizada e limites tridimensionais explícitos;
- rejeita tempo inválido, vetores não finitos e limites invertidos;
- limita crédito temporal a 250 ms;
- verifica deslocamento horizontal e vertical separadamente;
- verifica velocidade horizontal e vertical declaradas.

**Limite deliberado:** este componente ainda não está conectado ao RPC nem à simulação do servidor. Ele não valida colisão, apoio real no terreno, navegação, aceleração física, teleporte administrativo nem autoridade da velocidade declarada pelo cliente. Portanto, é uma camada geométrica testável, não um sistema antitrapaça pronto para produção. A integração exige que a velocidade permitida e o estado anterior venham do servidor, e que colisões/terreno sejam consultados na simulação autoritativa.
