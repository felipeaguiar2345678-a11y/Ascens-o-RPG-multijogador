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
