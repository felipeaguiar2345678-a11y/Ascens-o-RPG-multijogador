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
