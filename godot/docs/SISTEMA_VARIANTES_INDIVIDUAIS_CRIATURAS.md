# Variantes individuais, mutações e raridade por indivíduo

## Objetivo
Uma espécie não deve ser limitada a um único exemplar visual e estatístico. O catálogo define biologia-base, ecossistema, habitats e identidade da espécie. Cada nascimento ou geração pode receber variante própria, persistente e determinística.

A variante não cria outra espécie. Um lobo arcano raro continua sendo lobo arcano; recebe identidade individual, raridade, mutações, escala, tags visuais e modificadores.

## Camadas independentes
1. Espécie: identidade biológica e conteúdo-base.
2. Raridade da espécie: raridade de descoberta e seleção no catálogo global.
3. Raridade individual: qualidade excepcional daquele exemplar, sem alterar a raridade global da espécie.
4. Mutações: traços adquiridos ou hereditários, com compatibilidade ecológica, grupos de exclusão e efeitos.
5. Evolução persistente: mudanças por sobrevivência, tempo, ambiente, reprodução e encontros.
6. Linhagem: histórico hereditário; somente após gerações e estabilidade comprovadas pode originar espécie emergente.

## Primeira implementação
O módulo sistema_variantes_criaturas.gd implementa geração determinística:
- A semente do servidor produz sempre a mesma variante; salvar ou retransmitir não sorteia novamente.
- Raridade individual ponderada de comum a mítico. Os pesos são ponto inicial de balanceamento, não frequência final garantida.
- Mutações ponderadas e compatíveis com o bioma fornecido.
- Noite, lua cheia e eclipse podem elevar a chance de mutações.
- Até três mutações; grupos como pigmentação, porte e energia evitam combinações contraditórias.
- Cada mutação declara tags visuais, comportamento e modificadores de atributos.
- Aplicação de atributos preserva os valores-base.
- Validação rejeita mutações desconhecidas, repetidas ou grupos incompatíveis.

## Exemplos dentro da mesma espécie
Um lobo arcano pode aparecer comum sem mutação; incomum e melanístico; raro com olhos lunares; épico com cristais arcanos; lendário com traço ancestral; ou com porte miniatura/colossal. Aparência e comportamento variam sem multiplicar espécies no catálogo.

## Expansão do catálogo
- Pigmentação: albino, melanismo, leucismo, camuflagem, manchas e listras.
- Estrutura: chifres, presas, placas, espinhos, caudas, garras, membranas e membros adaptados.
- Sentidos: visão noturna, ecolocalização, percepção arcana e rastreamento térmico.
- Energia: núcleo elemental, cristais, aura lunar e energia de eclipse.
- Adaptação: resistência ao frio, calor, veneno, pressão, água profunda e subterrâneo.
- Porte: miniatura, robusto e colossal; escala deve respeitar rig, colisão e câmera.
- Comportamento: territorial, migratório, cauteloso, oportunista, gregário, noturno ou crepuscular.
- Linhagem: traços hereditários com chance e compatibilidade genética declaradas.

## Regras multiplayer
- O servidor sorteia e persiste semente e resultado uma única vez por indivíduo.
- Clientes recebem a variante pronta; nunca escolhem raridade, mutação, atributos ou drops.
- Raridade individual não multiplica recompensas automaticamente. Drops continuam ligados à anatomia, espécie, partes danificadas, contexto e tabela validada.
- Tags não são aparência pronta: uma mutação visual só é entregue quando houver material, peça de modelo, morph, rig ou animação correspondente.
- Mutações podem trazer custos, vulnerabilidades, necessidades ecológicas e comportamentos, não apenas bônus.
- O mesmo indivíduo mantém identidade ao migrar, entrar em combate, sair do alcance e reaparecer.
- Não gerar um modelo exclusivo para cada combinação. Aplicar modificadores compatíveis aos LODs Original, LOD1 e LOD2, preservando todos.

## Estado e limitações
Geração determinística, raridade ponderada, compatibilidade de bioma, tags, modificadores e validação estão implementados como módulo isolado com teste automatizado.

Ainda não está conectado ao nascimento da população selvagem, ao registro persistente de indivíduos, ao Worker ou ao carregamento GLTF. Raridade individual e mutações ainda não aparecem visualmente no mundo. A integração exige gravar o resultado no registro autoritativo e aplicar tags aos modelos reais, sem alterar a identidade da espécie.


## Como ampliar a variedade sem criar um zoológico artificial de clones

A quantidade de animais não deve depender do número de mutações. O conteúdo é dividido em três escalas independentes:

- **Diversidade de espécies:** novas espécies completas entram no catálogo com anatomia, dieta, predadores, presas, habitat, reprodução, comportamento, rank, raridade global e conjunto de animações. A expansão deve cobrir famílias ecológicas diferentes — herbívoros, pequenos mamíferos, predadores, aves, répteis, anfíbios, insetoides, aquáticos, subterrâneos e criaturas fantásticas — em vez de preencher o mundo com variações de um único tipo.
- **Diversidade dentro da espécie:** cada indivíduo pode combinar morfologia, pigmentação, porte, sentidos, adaptações, comportamento e linhagem. As combinações são filtradas por anatomia e bioma; um animal sem estrutura compatível não recebe chifres, brânquias ou asas só porque uma tabela sorteou essa mutação.
- **Diversidade da população:** idade, sexo biológico quando aplicável, fase de vida, condição corporal, ferimentos, estado reprodutivo, hierarquia do grupo e experiência mudam a aparência e a conduta ao longo do tempo sem transformar cada diferença em uma espécie.

O catálogo de espécies deve ser orientado a dados e não a uma lista fixa codificada no sistema de variantes. Adicionar uma espécie nova deve significar adicionar uma definição validada e associar um modelo/rig compatível, não editar a lógica central de sorteio.

## Famílias de variantes planejadas

1. **Fenótipo:** albino, melanístico, leucístico, padrões de manchas/listras, pelagem sazonal, plumagem iridescente, escamas, carapaça e cicatrizes antigas.
2. **Anatomia compatível:** presas alongadas, chifres ramificados, placas dorsais, cauda especializada, membranas, nadadeiras, garras, crista, membros adaptados e assimetrias naturais.
3. **Adaptação ambiental:** resistência térmica, visão na penumbra, tolerância à pressão, camuflagem local, reserva de gordura, pulmões/brânquias adaptados e proteção contra venenos.
4. **Afinidade fantástica:** cristalização arcana, eletricidade, geada, brasa, sombra, luz lunar e ressonância de eclipse. Cada afinidade deve ter custo, limite e contrajogo ecológico.
5. **Comportamento:** mais territorial, arisco, curioso, oportunista, migratório, social, solitário, protetor de filhotes, necrófago ou caçador de emboscada.
6. **Desenvolvimento:** filhote, jovem, adulto e ancião; crescimento e envelhecimento persistentes, com efeitos visuais e comportamentais proporcionais.
7. **Linhagem:** herança parcial de traços dos progenitores, recombinação controlada e mutações raras. Herança não deve garantir cópia perfeita nem permitir empilhar bônus indefinidamente.

## Raridades e descoberta

A raridade da espécie e a raridade do indivíduo são eixos separados. Uma espécie comum pode produzir um exemplar lendário extremamente raro; uma espécie globalmente mítica não precisa fazer todos os seus indivíduos míticos. A raridade também não será sinônimo de aumento bruto de dano: pode representar aparência, comportamento, história, adaptação ou combinação incomum. Quando houver vantagem de combate, ela deve vir acompanhada de custo, vulnerabilidade ou comportamento que permita contrajogo.

O encontro raro deve ser memorável e legível: silhueta, padrão visual, comportamento, som, nome/insígnia de descoberta e registro no bestiário. Não revelar uma criatura apenas com brilho colorido genérico. A descoberta do primeiro exemplar pode ser global, enquanto a recompensa e o mérito de encontro continuam individuais conforme as regras do jogo.

## Regras para evitar explosão combinatória e perda de desempenho

- Não criar um arquivo GLB novo para cada combinação. Reutilizar o modelo-base, materiais, peças modulares, morph targets e animações compatíveis.
- Cada mutação declara família anatômica, requisitos, exclusões, tags visuais, efeitos de atributos, efeitos de comportamento e custos. O validador verifica compatibilidade antes de aplicar.
- O visual deve funcionar nos três níveis Original, LOD1 e LOD2. Se um detalhe não existir no LOD distante, sua ausência deve ser deliberada e não pode trocar a identidade do indivíduo.
- A escala afeta também colisão, alcance, velocidade, câmera e navegação; nunca apenas o tamanho do mesh.
- A população distante pode ser simulada em lote por habitat. Só indivíduos próximos ou relevantes para jogadores precisam de nós 3D e animação completa.
- A identidade persistente do indivíduo não pode depender do nó visual ou do chunk carregado. Descarregar e recarregar a região não pode sortear outra mutação.
- A raridade não altera automaticamente drop, XP ou chance de equipamento. Recompensas seguem anatomia, partes danificadas, tabela de espécie, contexto e regras antiexploit.

## Integração necessária antes de considerar o sistema concluído

1. **Nascimento autoritativo:** a criação de cada indivíduo recebe ID único e semente gerada pelo servidor; o módulo de variantes é chamado uma única vez no nascimento.
2. **Registro persistente individual:** guardar espécie-base, semente, raridade individual, mutações, linhagem, idade/fase, condição, posição/habitat e versão do esquema. O catálogo de espécies continua separado dos registros dos indivíduos.
3. **População e ecologia:** o nascimento só ocorre quando habitat, alimento, capacidade, estação e compatibilidade reprodutiva permitem. O contador populacional deve corresponder aos indivíduos registrados e às regras de simulação em lote.
4. **Replicação multiplayer:** clientes recebem a identidade e a variante já resolvidas pelo servidor; nunca sorteiam ou recalculam raridade localmente.
5. **Renderização 3D:** mapear tags para materiais, peças, morphs e animações reais. Manter o mesmo indivíduo visualmente reconhecível nos três LODs.
6. **Bestiário e testes:** registrar descobertas, validar persistência após reinício/migração/chunk unload e testar pesos estatísticos, mutações incompatíveis, duplicação de IDs e consistência entre clientes.

### Estado real desta etapa

A geração determinística de variantes continua implementada no módulo isolado. O repositório agora também possui uma primeira integração de persistência individual no catálogo autoritativo do servidor:

- `registrar_nascimento_individuo` recebe espécie existente, ID individual, semente e contexto; resolve a variante uma vez e persiste a variante, atributos base/derivados, bioma, habitat e timestamps.
- `obter_individuo` e `listar_individuos_da_especie` consultam registros individuais sem confundir indivíduos com espécies.
- `registrar_nascimentos_simulados` converte a quantidade de nascimentos de um evento populacional em IDs determinísticos e é idempotente para repetição do mesmo evento.
- Snapshots globais exportam e restauram registros individuais; importação rejeita indivíduos com espécie ausente, variante inválida, estado ou timestamps inconsistentes.
- O teste do catálogo cobre nascimento, duplicação, lotes repetidos, consulta e restauração em outro repositório.

**Integração ecológica concluída nesta etapa:** o caminho efetivamente usado pelos grupos selvagens (`repositorio_grupos_criaturas_servidor.gd`) agora chama `sistema_variantes_criaturas.gd` dentro de `_criar_individuo`, tanto para população inicial quanto para filhotes gerados por `avancar_grupo`. A semente deriva de um hash estável da identidade individual; assim, reconstruir o mesmo indivíduo com o mesmo ID produz a mesma raridade, mutações, tags e atributos. O registro do grupo guarda `variante`, `atributosEspecieBase` e `atributos` finais junto do indivíduo. Os grupos já usam 16 fragmentos globais determinísticos, separados por `grupoId`, em vez de concentrar toda a fauna num único snapshot de 900 KB.

**Integração espacial 3D:** `fauna_espacial_3d.gd` agora consome a variante recebida no snapshot e nas atualizações. A escala relativa é aplicada à âncora Node3D (portanto também ao modelo real quando for anexado como filho), e raridade, mutações, tags visuais e identidade da variante ficam disponíveis como metadados para o renderizador específico da espécie. O teste `teste_fauna_espacial_3d.gd` valida escala e tags. Isso ainda não cria meshes genéricos nem finge que as mutações estão visíveis: os modelos GLTF de cada espécie e os adaptadores anatômicos continuam sendo necessários.

**Limites que permanecem:** a API adicional `registrar_nascimentos_simulados` do catálogo global de indivíduos ainda não é chamada pelo grupo selvagem — ela não deve ser conectada em paralelo sem uma decisão de fonte única de identidade, para evitar duplicar o mesmo nascimento em dois repositórios. Os 16 fragmentos dos grupos ainda precisam de verificação de tamanho por fragmento e integração completa com o Worker/D1. A renderização GLTF das tags, crescimento visual, reprodução hereditária das mutações e bestiário continuam pendentes. Os testes agora verificam variante válida nos indivíduos iniciais e determinismo para uma mesma identidade; o resultado do CI deste commit ainda precisa ser observado.

A integração seguinte deve ligar o tick ecológico ao lote idempotente, depois migrar os indivíduos para armazenamento remoto particionado por região/habitat, preservando identidade entre migrações e reinícios. Não declarar a fauna concluída até que variantes sejam renderizadas nos modelos 3D e testadas em multiplayer.
