# Guia de curadoria e aprimoramento de assets externos

**Projeto:** Ascensão do Soberano  
**Branch:** `reconstrucao-3d`  
**Revisão:** 10/12/2026  
**Objetivo:** ampliar a biblioteca visual sem comprometer identidade artística, qualidade técnica, Android ou direitos de uso.

## 1. Princípio de produção

A biblioteca Fantasy Forge é uma base de trabalho, não um limite nem um catálogo de conteúdo aprovado. Cada recurso poderá ser:

1. **Aproveitado:** está tecnicamente e visualmente adequado.
2. **Aprimorado:** manter a estrutura útil e reformular materiais, texturas, iluminação, geometria, rig, animações ou detalhes.
3. **Combinado:** integrar componentes de diferentes fontes em uma criação original, respeitando as licenças.
4. **Reconstruído:** usar o asset como referência estrutural e refazer partes importantes no Blender.
5. **Substituído:** buscar outra base ou produzir do zero quando a qualidade, licença ou estrutura não compensar.

Não apagar nem sobrescrever originais, fontes Blender, LODs ou previews. Derivados devem ficar em pastas próprias e registrar o vínculo com a origem.

## 2. Fontes para pesquisa

As páginas abaixo são pontos de partida. A licença deve ser confirmada na página do item e no arquivo de licença que acompanha o download.

| Fonte | Uso principal | Política/licença a conferir |
|---|---|---|
| [Kenney](https://kenney.nl/assets) | Kits de cidade, props, natureza, interface e áudio | A documentação oficial informa CC0 para os assets de jogo; preservar o arquivo de licença do pacote. |
| [Quaternius](https://quaternius.com/assets.html) | Personagens, criaturas, ambientes modulares e animações | Cada kit informa CC0 ou QAL. QAL permite uso comercial e modificações, mas proíbe redistribuir o asset isoladamente. |
| [Poly Haven](https://polyhaven.com/) | Texturas PBR, HDRIs, modelos 3D e iluminação | A biblioteca declara CC0. Excelente para materiais e iluminação; verificar resolução e custo de memória. |
| [ambientCG](https://ambientcg.com/) | Materiais PBR e texturas de superfície | Confirmar CC0 e a licença incluída no pacote baixado. |
| [Fab](https://www.fab.com/) | Modelos e pacotes profissionais, gratuitos ou pagos | Distinguir CC-BY de Fab Standard; conferir a licença e o preço de cada item. Não comprar sem autorização explícita. |
| [Sketchfab](https://sketchfab.com/) | Descoberta e inspeção de modelos específicos | Licença é definida por modelo; verificar permissões de uso comercial, modificação e atribuição. |
| [3D Valley](https://3dvalley.com/library) | Índice de descoberta de modelos, texturas, HDRIs e animações | É agregador: seguir o link para a origem e confirmar a licença primária de cada asset. |

### Referências oficiais de licença consultadas

- Kenney — https://kenney.nl/support
- Quaternius — https://quaternius.com/license.html
- Quaternius FAQ — https://quaternius.com/faq.html
- Poly Haven — https://polyhaven.com/license
- Fab — https://www.fab.com/eula

**Atenção:** gratuito para baixar não significa automaticamente livre para incluir no jogo. Não importar conteúdo sem origem e licença rastreáveis. CC0, CC-BY e QAL não são a mesma licença. Para CC-BY, registrar a atribuição exigida. Para QAL, não distribuir os modelos como pacote avulso.

## 3. Formato e pipeline

O formato de integração preferencial é **glTF 2.0 / GLB**, que transporta malhas, materiais, hierarquia, rigs e animações. A documentação oficial do Godot 4.7 recomenda glTF 2.0 e aceita `.glb` e `.gltf`.

- Documentação: https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html
- Preservar `.blend` como fonte editável quando disponível.
- OBJ pode servir para geometria simples, mas não é adequado como formato principal para rigs, pivôs e animações.
- FBX deve ser testado com o importador suportado pelo Godot; não assumir que todos os arquivos exportam da mesma maneira.

## 4. Ficha de aprovação obrigatória

Cada asset selecionado para produção deve registrar:

- ID, nome, autor/criador e página original.
- Licença exata, versão e cópia do arquivo de licença.
- Arquivo original, formato, hash e data de aquisição.
- Dimensões, escala, orientação, pivô e unidades.
- Malhas, materiais, UVs, texturas e resolução.
- Rig, esqueleto, animações, FPS e compatibilidade de retarget.
- Colisão, navegação e interatividade necessárias.
- LODs disponíveis e política de troca por distância.
- Transformações e melhorias feitas no Blender.
- Cena Godot onde foi integrado e resultado da importação.
- Medições Android: memória, frame time, draw calls, sombras e aquecimento.
- Evidência de gameplay, não apenas preview ou captura do editor.

## 5. Critérios de qualidade artística

A aprovação não é baseada apenas na quantidade de polígonos ou no realismo isolado. Avaliar:

1. Silhueta e leitura à distância.
2. Proporções e anatomia.
3. Coerência de materiais e resposta à luz.
4. Texturas, UVs, detalhes e ausência de artefatos.
5. Rig, deformações e animações naturais.
6. Coerência com o estilo de Aurélia, Floresta Arcana e demais biomas.
7. Possibilidade de aprimoramento sem custo técnico desproporcional.
8. Desempenho aceitável no Android.

Modelos de estilos diferentes não devem ser misturados sem adaptação de materiais, paleta, proporções e iluminação.

## 6. Regras de aprimoramento

- Geometria defeituosa: limpar topologia, corrigir normais, reconstruir partes ou retopologizar.
- Texturas fracas: repintar, criar mapas PBR e revisar UVs; não aumentar resolução sem ganho visível.
- Materiais incoerentes: padronizar roughness, metallic, normal e transparência.
- Personagens: validar proporções, pesos, rig, retarget, expressões e pontos de encaixe de equipamento.
- Criaturas: preservar anatomia e identidade próprias; preparar idle, locomoção, ataque, reação e derrota.
- Construções: conferir escala humana, portas, interiores, escadas, colisões e áreas realmente acessíveis.
- Vegetação: revisar densidade, pivôs, vento, transparência, LOD e instanciamento.
- Objetos interativos: separar peças móveis, pivôs, animações e colisões.

## 7. Estratégia para a primeira área

Priorizar um conjunto visual coeso para:

- Clareira Inicial: terreno, abrigo, fogueira, recursos e vegetação.
- Floresta Arcana: árvores de portes distintos, sub-bosque, raízes, pedras, cogumelos, água, trilhas e ruínas.
- Caminho para Aurélia: transição de densidade e arquitetura.
- Aurélia: muralhas, portões, ruas, praça, mercado, ferreiro, biblioteca, residências e interiores necessários.
- Primeiro conjunto de personagens e criaturas: mesma identidade visual entre exploração e combate.

A geografia final será original. Jogos existentes podem servir para estudar fluxo, leitura espacial e ritmo de exploração, não para copiar mapas ou conteúdo protegido.

## 8. Ordem de execução

1. Classificar os 144 assets da biblioteca existente.
2. Inspecionar os 77 itens marcados para revisão no manifesto de triagem.
3. Selecionar uma amostra representativa: construção, vegetação, prop, personagem, criatura e arma.
4. Auditar os GLBs, texturas, rigs, animações, dimensões e LODs.
5. Importar a amostra no Godot 4.7.2 e registrar problemas reais.
6. Aprimorar um conjunto pequeno e coerente no Blender.
7. Comparar renderers e medir a cena em Android.
8. Só então ampliar a produção e procurar recursos externos para lacunas comprovadas.

## 9. Relação com o manifesto de triagem

O arquivo `assets/catalogos/triagem_funcional_v1.json` é uma camada complementar ao catálogo original `assets/catalogos/catalago.json`. Ele não declara nenhum asset pronto para produção. A revisão visual e técnica é obrigatória antes de aprovar cada item.

## 10. Limites de autorização

- Não comprar assets, plugins, assinaturas ou serviços.
- Não iniciar geração paga.
- Não redistribuir arquivos-fonte de terceiros fora dos termos da licença.
- Não substituir os originais Fantasy Forge.
- Não mudar servidor de produção, banco, cena principal ou gerar APK de distribuição nesta etapa.


## 11. Pesquisa aplicada — pacote visual para a Clareira Inicial (11/12/2026)

Esta seção registra candidatos pesquisados em páginas primárias. A seleção não significa que os arquivos já foram baixados, importados ou aprovados visualmente no projeto.

### Candidato prioritário: Quaternius — Stylized Nature MegaKit

- Página oficial: https://quaternius.com/packs/stylizednaturemegakit
- Página de download: https://quaternius.itch.io/stylized-nature-megakit
- O pacote completo anuncia 116 modelos: 40 árvores, 35 plantas/flores, 27 rochas e outros elementos naturais. **Atenção: o ZIP Standard gratuito é uma seleção parcial, não os 116 modelos completos.** A listagem pública da versão Standard identifica 68 modelos; confirmar o inventário real após baixar o ZIP.
- Modelos texturizados; variações de folhas.
- Formatos FBX, OBJ, Blend e glTF.
- Licença indicada pelo criador: CC0.
- A versão Standard aparece como download de preço livre (99 MB); a versão Pro (172 MB) requer pagamento mínimo de US$ 9,99 e Source (684 MB), US$ 14,99 na página consultada. A Source inclui projetos de engine/shaders e fontes Blender, mas não é requisito para começar.
- A página do criador informa implementação Source para Godot, Unity URP e Unreal; a página de itch lista Godot 4.2.2 como versão usada na Source. Isso não garante compatibilidade integral com Godot 4.7.2: testar importação e shaders.

**Decisão:** começar avaliando a versão Standard gratuita, sem compra. Inspecionar a lista de arquivos e selecionar árvores, arbustos, flores, plantas rasteiras e rochas que combinem com a FantasyForge. Não importar os 116 modelos indiscriminadamente.

### Material de chão: Poly Haven — Forest Floor

- Página: https://polyhaven.com/a/forest_floor
- Textura PBR de chão de floresta com terra, lama, folhas e galhos.
- Mapas publicados: diffuse, AO, roughness, displacement e normal.
- Resoluções listadas de 1K, 2K, 4K e 8K.
- Licença indicada na página: CC0.
- O pacote completo listado é grande; começar com 2K ou 1K para avaliar memória e nitidez no Android.

**Decisão:** candidato para o material de chão e/ou variação de bordas, não usar automaticamente em toda a área. A direção estilizada da FantasyForge precisa ser comparada antes de misturar materiais realistas.

### Biblioteca auxiliar: Kenney — Nature Kit

- Página: https://kenney.nl/assets/nature-kit
- 330 arquivos listados na página.
- Categoria 3D, tags natureza/árvore/rocha/folhagem.
- Licença indicada: CC0; suporte oficial Kenney confirma uso comercial e ausência de exigência de atribuição para assets CC0.
- Estilo e densidade visual precisam ser comparados com a Quaternius e FantasyForge; usar apenas se complementar sem parecer uma coleção de kits incompatíveis.

### Plano de aquisição e integração

1. Baixar a versão Standard da Quaternius a partir da página oficial, sem pagar nem aceitar Source/Pro.
2. Guardar ZIP original, licença, URL de origem, data e hash; não editar o arquivo original.
3. Extrair em diretório de triagem fora da pasta final de produção.
4. Inventariar nomes, formatos, dimensões, polígonos, materiais, texturas e duplicatas.
5. Criar galeria local de previews e uma shortlist com árvores de silhuetas diferentes, arbustos, plantas rasteiras, flores, rochas e troncos.
6. Importar uma amostra pequena no projeto de teste Godot 4.7.2, validar materiais, transparência, orientação, escala, LOD e renderizador Compatibility.
7. Comparar com os quatro modelos FantasyForge atuais. Se houver conflito de estilo, ajustar materiais/paleta ou descartar o asset.
8. Montar um trecho de floresta com composição por camadas: árvores de fundo, árvores médias, sub-bosque, plantas baixas, raízes/rochas e clareiras de leitura.
9. Usar MultiMesh para repetição de meshes adequados (grama/plantas/folhagem) e dividir por setores de visibilidade; não usar um único MultiMesh gigantesco para o mapa todo, pois não há culling individual por instância.
10. Só aprovar depois de captura visual, teste de navegação/colisão e benchmark em Android.

### Critério de integração

- Os assets externos são matéria-prima para uma composição original, não uma floresta pronta.
- Não gerar árvores proceduralmente para substituir os modelos pesquisados; usar a geometria dos modelos selecionados.
- Procedural pode continuar para relevo, distribuição controlada, colisão e ferramentas de posicionamento.
- A trilha final deve usar material e bordas naturais integrados ao chão; a faixa laranja atual é provisória e deve ser removida/substituída.
- Não apagar pedras/objetos da FantasyForge sem registrar a decisão; reposicionar ou substituir quando a direção artística pedir.
- Não alterar a cena principal nem a arquitetura multiplayer nesta fase.

### Referências técnicas

- Godot 4.7 MultiMeshInstance3D: https://docs.godotengine.org/en/4.7/classes/class_multimeshinstance3d.html
- Godot 4.7 MultiMesh e limitações de culling: https://docs.godotengine.org/en/4.7/tutorials/performance/using_multimesh.html


### Retificação de inventário — Standard versus pacote completo

A página do criador descreve o conteúdo do MegaKit completo (116 modelos), mas o download Standard gratuito não deve ser anunciado como contendo todos eles. A listagem pública da versão Standard informa 68 modelos. Portanto:
- Não planejar produção assumindo 40 árvores + 35 plantas/flores + 27 rochas no ZIP Standard.
- Após receber o ZIP, contar e catalogar os arquivos reais; registrar quantidade por categoria e formatos efetivamente presentes.
- Só identificar um modelo como parte da Standard se ele estiver no inventário extraído.
- Não pagar pela versão Pro/Source sem autorização explícita.
Referências consultadas em 11/12/2026: página do criador e itch.io, além da listagem pública da versão Standard no OpenGameArt.


## 12. Recebimento e inventário real — Quaternius Standard (11/12/2026)

O arquivo `Stylized Nature MegaKit[Standard].zip` foi recebido e inspecionado diretamente. Não é apenas uma confirmação da página de download.

- Tamanho do ZIP original: 104,088,529 bytes.
- SHA-256: `298f6732b872e4cf7b30e6e7abf9641c7f6dc6b326df37ac089533ed7e3d58c9`.
- Licença incluída: `License_Standard.txt`, CC0 1.0 Universal.
- Criador indicado: Quaternius.
- Modelos glTF 2.0: 68, cada um com .bin associado e referências de textura locais.
- O ZIP contém formatos alternativos FBX/OBJ duplicados; para integração Godot foi preparada uma cópia reduzida usando glTF e licença, sem alterar o ZIP original.
- Contagem conferida: 10 árvores Common/Twisted, 5 pinheiros, 5 árvores mortas, 24 arbustos/plantas/flores/gramíneas/cogumelos/pétalas e 24 pedras/seixos/peças de trilha.

### Curadoria inicial para a Clareira Inicial

- Base de copa: CommonTree e Pine; avaliar TwistedTree como silhueta de destaque.
- Sub-bosque: Bush, Fern, Grass, Flower, Clover, Plant e Mushroom, com densidade controlada.
- Bordas e trilha: Rock_Medium, Pebble e RockPath.
- DeadTree reservado a áreas específicas, não à clareira principal por padrão.

### Pacote de integração preparado

Foi gerada uma cópia de trabalho com 68 glTFs, buffers, texturas referenciadas e licença, além de catálogo JSON e relatório de triagem. O ZIP original permanece preservado fora do projeto. A cópia glTF ainda precisa ser transferida para o VPS/projeto e importada no Godot 4.7.2; nenhum modelo foi declarado aprovado em runtime nesta etapa.

Validações realizadas nesta sessão: 68 arquivos glTF parseados como JSON; 68 modelos encontrados; URI de buffer/textura local e sem caminho externo suspeito; licença presente. Isso não substitui importação Godot, inspeção de materiais/transparência nem benchmark Android.
