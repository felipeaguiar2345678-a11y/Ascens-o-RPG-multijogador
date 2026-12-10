# Plano de migração — arquitetura 2.5D definitiva

**Data:** 2026-12-10  
**Branch de trabalho:** `feature/projecao-avatar-25d-independente`  
**Etapa:** 1 — unificação da arquitetura 2.5D  
**Estado:** registro geracional compartilhado e primeira projeção independente do protagonista implementados; teste específico de isolamento e sincronização do avatar adicionado; validação Godot 4.7.2 pendente.

## Objetivo

Unificar mundo exterior, Aurélia, interiores, jogador local/remoto, NPCs, criaturas e palco de combate em uma apresentação 2.5D coerente, sem criar uma segunda simulação concorrente. A migração deve preservar identidade, coordenadas, contratos de rede, colisões, autoridade do servidor e persistência.

## Diagnóstico confirmado

1. `scenes/mundo_principal.tscn` ainda tem raiz `Node2D` e instancia `ApresentacaoMundo25D` como `CanvasLayer`.
2. `scripts/mundo_principal.gd` continua sendo a simulação principal 2D: jogador, movimento, interações e estado do mundo permanecem sob sua autoridade.
3. `scripts/apresentacao_mundo_25d.gd` cria um `SubViewport` e instancia sob demanda `prototipo_clareira_25d.tscn`. A apresentação é uma camada visual sobre o mundo atual, não a raiz unificada.
4. `scripts/ponte_atores_25d.gd` converte posições dos atores 2D em posições visuais 3D e anima o deslocamento; declara explicitamente que não altera colisão, velocidade, posição de rede ou estado de origem.
5. `scripts/prototipo_clareira_25d.gd` contém terreno, vegetação, câmera e ambiente 3D, mas seu próprio cabeçalho o define como piloto visual isolado.
6. `scripts/apresentacao_interior_estabelecimento.gd` cria outro `SubViewport` 3D independente, projeta avatares 2D em uma camada 2D e, ao configurar, retira temporariamente o nó `AvatarPersonagem` do jogador. `desmontar()` tenta devolvê-lo ao ator e reativar a câmera 2D.
7. A transição de interiores valida sessão, combate, estabelecimento e proximidade da porta com a posição confirmada. A validação de entrada/saída é um contrato útil a preservar, não deve ser substituída por posição visual da câmera.

## Decisão arquitetural

A arquitetura final deve ter **um único estado de jogo autoritativo** e uma camada de apresentação 2.5D comum, não um simulador 3D paralelo.

- **Autoridade:** servidor/sessão e os sistemas de mundo existentes continuam determinando identidade, posição válida, movimento, colisões, combate, inventário e persistência até que cada responsabilidade seja migrada explicitamente e testada.
- **Representação:** cada entidade do mundo tem uma identidade visual 2.5D ligada ao mesmo ID persistente/rede. A representação nunca cria uma segunda entidade jogável nem inventa estado.
- **Coordenadas:** um único serviço de conversão mundo↔espaço 3D deve ser usado por exterior, interiores, NPCs, criaturas, Ally e combate. Origem, escala, eixo vertical, altura do terreno e política de teleporte precisam ser explícitos.
- **Câmera:** exterior e interior podem usar enquadramentos distintos, mas devem compartilhar regras de foco, escala perceptiva, oclusão, limites e retorno. A troca de ambiente não pode reposicionar o ator autoritativo.
- **Perfil:** aparência 2.5D deriva do perfil persistido de criação de personagem e dos equipamentos atuais; não manter perfis paralelos simplificados para jogador ou NPC.
- **Ciclo de vida:** criar, atualizar, ocultar, trocar de região, desconectar e destruir uma representação deve ser idempotente e não pode remover ou duplicar a entidade autoritativa.
- **Desempenho:** streaming regional, visibilidade e atualização seletiva de SubViewports devem ser medidos no Android; não atualizar cenas fora da câmera sem necessidade.

## Implementação já registrada nesta branch

### Registro geracional de entidades visuais
Foram adicionados `scripts/registro_entidades_visuais_25d.gd` e `tests/teste_registro_entidades_visuais_25d.gd`. O registro mantém referências fracas às origens, ID estável, geração, ambiente e perfil visual. Recusa gerações antigas, não permite que a remoção de uma geração anterior apague a atual e limpa origens destruídas.

A camada `scripts/apresentacao_mundo_25d.gd` passou a usar o registro para jogadores remotos e criaturas persistentes. Os callbacks de saída agora carregam ID da origem e geração; as filas pendentes guardam esses mesmos dados, inclusive enquanto o piloto 3D está oculto. A limpeza periódica também remove o registro correspondente. Registros repetidos do mesmo objeto agora são idempotentes: não incrementam geração nem conectam callbacks duplicados. Uma nova geração é criada apenas quando a origem da entidade realmente muda. O teste `tests/teste_apresentacao_entidades_visuais_25d.gd` cobre snapshots repetidos, reconexão e saída tardia da origem anterior.

### Compartilhamento do registro com interiores\nA apresentação exterior agora expõe a mesma instância do registro, e `mundo_principal.gd` a injeta no controlador de interior antes da configuração. O protagonista local também é registrado no exterior com seu peer; o controlador interior mantém o mesmo ID para o ator local, registra cada avatar remoto usando seu peer e cada NPC usando o ID do estabelecimento. Na saída, o mundo principal reconcilia jogadores remotos e criaturas com suas origens autoritativas e registra novamente o protagonista local antes de reativar a região. A reconciliação cria uma nova geração quando o vínculo exterior foi substituído ou removido no interior, sem reutilizar callbacks antigos. Os registros carregam o ambiente `interior:<id>`, mantêm a geração quando a origem não muda e removem os vínculos ao desmontar ou retirar jogadores remotos. O registro passou a fornecer sequência de geração por identidade, compartilhada também pela apresentação exterior. Se o mesmo peer retorna do interior e o registro exterior já foi removido, a origem autoritativa é registrada novamente com uma geração nova; callbacks antigos não removem o vínculo reaberto. `tests/teste_registro_visual_exterior_interior_25d.gd` verifica ambiente, atualização idempotente, troca de origem, remoção e retorno do peer remoto, do protagonista local e de criaturas ao exterior.\n\n### Projeção independente do protagonista no interior\n`avatar_personagem.gd` agora preserva uma cópia profunda do perfil visual completo e oferece uma API para criar uma segunda instância estritamente visual. A projeção reutiliza o mesmo script de avatar, aparência racial, anatomia, cabelo, expressões, roupas, equipamentos e arma. A sincronização copia orientação, intensidade de movimento, relógio de animação, expressão e estado cosmético do cabelo; a projeção não recebe autoridade, colisão, entrada ou estado de rede.\n\n`apresentacao_interior_estabelecimento.gd` deixou de retirar o `AvatarPersonagem` do jogador. O avatar original continua filho do ator autoritativo e é apenas ocultado enquanto o proxy é exibido no interior. O `CharacterBody2D` permanece visível e ativo, a câmera 2D é suspensa durante o interior e o desmontar remove o proxy e revela novamente o avatar original sem reparenting. A primeira fatia cobre o protagonista local; avatares remotos, NPCs e criaturas ainda precisam convergir para o mesmo contrato. `tests/teste_projecao_avatar_25d.gd` verifica snapshot isolado, instância independente, ausência de colisores, sincronização e parent invariável.\n\n**Limite:** o interior ainda usa `SubViewport` 3D próprio e uma camada 2D para atores; esta entrega elimina o reparenting do protagonista, mas não unifica o palco 3D, a conversão de coordenadas, os remotos, NPCs, criaturas ou combate. Não é a conclusão da etapa 1.

## Fatias de implementação, nesta ordem

### 1. Contrato comum de entidade visual
Definir interface comum para registrar/remover/atualizar ator, identidade estável, perfil visual, posição confirmada, direção, animação, altura e contexto ambiental. Adaptadores atuais passam a implementar o contrato sem alterar a simulação.

### 2. Ciclo de vida exterior ↔ interior
Unificar entrada/saída sob um controlador de apresentação. Preservar validação de proximidade e combate no mundo autoritativo. A troca de cena deve:
- guardar snapshot mínimo de apresentação, não duplicar o estado do jogador;
- manter o mesmo ator, UID, peer e geração de sessão;
- preservar posição confirmada e atualizar apenas o mapeamento visual;
- restaurar câmera, avatar, controles e visibilidade em sucesso, falha e cancelamento;
- impedir que uma saída antiga apague o registro de uma reconexão mais recente.

### 3. Jogadores locais e remotos
Conectar avatar, equipamento, animação e nome à mesma identidade persistida. Testar dois clientes simultâneos no exterior, no mesmo interior, em interiores diferentes e durante reconexão.

### 4. NPCs e criaturas
Migrar NPCs e criaturas para o mesmo contrato de entidade visual. A criatura que aparece no mundo deve manter identidade, espécie, escala, ferimentos e aparência ao entrar no combate. Marcadores geométricos não contam como modelo final.

### 5. Terreno e regiões
Integrar terreno regional, altura, colisões e streaming sem reduzir o mapa. Manter Aurélia e Floresta Arcana como núcleo inicial; Mar Eterno e redemoinho permanecem transição futura para regiões separadas.

### 6. Palco de combate
Usar o mesmo perfil e registro visual do jogador, Ally, invocações e criatura. O combate não deve reconstruir um protagonista genérico nem perder arma, armadura, raça, sexo ou aparência.

## Matriz obrigatória de regressão

| Caso | Resultado obrigatório |
|---|---|
| Entrar no mundo | Uma representação local, sem duplicação 2D/3D visível |
| Ativar/desativar 2.5D | Não altera posição, colisão, rede ou salvamento |
| Entrar/sair de interior | Mesmo UID/peer; posição exterior confirmada preservada |
| Falha ao carregar interior | Jogador e controles restaurados; exterior continua jogável |
| Jogador remoto entra/sai | Registro visual correto, sem apagar reconexão mais nova |
| Troca/streaming regional | Sem corrida falsa, salto visual ou perda de identidade |
| Correção autoritativa/teleporte | Visual acompanha a posição sem animação locomotora falsa |
| NPC e criatura | Mesmo ID e perfil em todos os ambientes |
| Desconectar/reconectar | Nenhum ator órfão ou duplicado; estado recuperado do servidor |
| Combate | Equipamentos e aparência iguais aos do mundo |
| Android | Câmera, escala, controles e desempenho aceitáveis no aparelho |

## Critérios para concluir a etapa 1

A etapa só pode ser marcada como concluída quando:
- mundo, cidade, interiores, atores, criaturas e combate usam o mesmo contrato de apresentação;
- não existe segundo simulador local concorrente;
- entradas, saídas, falhas, reconexões e trocas de região passam nos testes;
- coordenadas, colisões, posição autoritativa e persistência não divergem;
- a experiência visual foi inspecionada em capturas reais e em Android;
- o fluxo principal usa a arquitetura integrada, sem depender de uma cena de demonstração paralela.

## Limites desta atualização

A implementação do registro geracional compartilhado, a proteção contra snapshots repetidos, a integração dos interiores e os testes correspondentes foram gravados nesta branch, mas ainda precisam passar pela suíte Godot 4.7.2. Não declara arquitetura unificada, não aprova os interiores visualmente, não substitui modelos finais de criaturas e não autoriza APK ou publicação em produção. A próxima alteração deve validar a projeção independente do protagonista, cobrir falhas de criação/rollback e então ampliar o contrato para jogadores remotos, NPCs e criaturas antes de unificar o palco de combate.
