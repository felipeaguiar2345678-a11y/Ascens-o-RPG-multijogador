# Próxima fatia vertical 3D — cenário e integração de assets

**Branch:** `reconstrucao-3d`  
**Data:** 11/12/2026  
**Estado:** plano técnico de integração; não declara assets ou cenário aprovados.

## Objetivo

Sair da fundação 3D isolada e chegar a um trecho pequeno, executável e visualmente inspecionável do mundo 3D, sem substituir a cena principal antiga nem tocar na produção multiplayer. O primeiro trecho deve provar o pipeline completo: GLB original → importação Godot → escala e pivôs → materiais/animações → colisões/navegação → cena de cenário → teste no Android.

## Estado verificado

- A cena 3D atual é `res://scenes/3d/mundo_3d.tscn`, ainda composta por terreno plano, iluminação/ambiente e jogador sem malha visual definitiva.
- A cena principal configurada continua `res://scenes/conexao_multiplayer.tscn`. Não trocar até existir uma fatia 3D aprovada.
- Os seis GLBs do smoke test foram importados em projeto temporário no Godot 4.7.2. Isso não prova integração no projeto real, inspeção visual ou desempenho Android.
- O pacote `assets/referencias_construcoes/Screenshots.7z` contém oito capturas. As imagens foram extraídas na VPS para inspeção, mas ainda não foram visualmente avaliadas nesta etapa.
- O manifesto `assets/catalogos/triagem_funcional_v1.json` é triagem, não aprovação de produção. Os assets originais e fontes devem permanecer intactos.

## Candidatos de biblioteca para a primeira fatia

Os candidatos abaixo foram escolhidos por função descrita no manifesto e não por aprovação artística final. As referências arquitetônicas do usuário ainda precisam ser vistas antes de fechar linguagem, paleta e implantação.

| Região/função a provar | Candidatos | Verificações específicas |
|---|---|---|
| Clareira / ponto habitado | `building_wayfarer_tavern`, `market_wayfarer_stall`, `winch_stone_well`, `building_wayfarer_stables` | Escala humana, acessos, interiores, escadas, colisões, oclusão e custo de materiais |
| Vegetação marcante | `ancient_oak` | Folhas, materiais, animações Wind/Gust, pivô, colisão e LOD; manifesto ainda marca revisão manual |
| Floresta Arcana / marco narrativo | `building_forest_abbey_chapel`, `building_elven_glasshouse`, `building_moonlit_mausoleum` | Coerência de estilo após análise das referências; portas, interiores, transparência e animações |
| Travessia e conexão | `building_rivergate_stone_bridge`, `chain_drawbridge` | Encaixe de terreno, navegação, colisão móvel, sincronização e custo das animações |
| Defesa/limite de região | `building_border_watchtower`, `geared_fortress_gate`, `fortress_portcullis` | Escala, percurso interno, estados de abertura e colisões |
| Atividade e vida de cenário | `building_riverside_watermill`, `building_riverside_boathouse`, `hamlet_windmill` | Animação contínua, dependências ambientais, custo e legibilidade à distância |

A taverna Wayfarer merece atenção especial: o relatório registrou 116 malhas, 116 superfícies e 404 texturas detectadas no importador. Não combinar várias instâncias na primeira cena antes de medir custo e identificar oportunidades de LOD/instancing sem perda visual.

## Sequência de implementação

1. **Inspeção visual:** examinar as oito capturas do usuário e comparar com previews/GLBs da biblioteca. Não inferir estilo a partir do nome do arquivo.
2. **Amostra de importação no projeto real:** criar uma cena sandbox isolada e importar somente 3–5 candidatos complementares. Preservar GLBs e previews originais.
3. **Validação de cada asset:** escala, orientação, pivô, materiais/texturas, animações, colisões, acessibilidade física e licença/origem.
4. **Montagem do trecho:** terreno com relevo e trilhas, composição de cenário, vegetação e construções. Não usar cubos/cápsulas como substitutos visuais finais.
5. **Jogador:** integrar modelo humanoide com rig e animações, câmera, controles touch e encaixes de equipamento.
6. **Interação e mundo:** portas/objetos interativos com autoridade de servidor; clientes recebem estados sincronizados.
7. **Perfil gráfico:** comparar Compatibility e Mobile em cena representativa; medir frame time, memória, draw calls, sombras, temperatura e estabilidade no aparelho Android.
8. **Aceite:** registrar evidência da cena executando, testes automatizados e limitações restantes. Só então avaliar se a fatia pode virar a entrada de teste do jogo.

## Critérios de aceite da fatia vertical

- [ ] Cena sandbox 3D abre e executa no Godot 4.7.2.
- [ ] Pelo menos uma construção e uma vegetação reais estão integradas a partir dos GLBs originais.
- [ ] Materiais e texturas estão visualmente corretos.
- [ ] Escala, orientação, pivôs e colisões foram conferidos.
- [ ] Um personagem 3D com rig/animações substitui a cápsula visual.
- [ ] Controles touch e câmera são utilizáveis no Android.
- [ ] Navegação e colisões não bloqueiam acessos ou escadas.
- [ ] Perfil Compatibility vs Mobile foi medido no aparelho real.
- [ ] Nenhuma mudança na cena principal ou produção foi feita sem aprovação explícita.

## Fora do escopo desta etapa

- Trocar a cena principal do jogo.
- Alterar servidor, Worker, D1 ou produção multiplayer.
- Gerar APK para distribuição.
- Declarar a arte final de Aurélia ou da Floresta Arcana antes de analisar as referências.
- Comprar assets, plugins ou serviços.
