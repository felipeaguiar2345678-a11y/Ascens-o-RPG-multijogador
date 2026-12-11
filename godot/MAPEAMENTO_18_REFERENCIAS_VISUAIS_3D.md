# Mapeamento das 18 referências visuais para a biblioteca 3D

**Branch:** `reconstrucao-3d`  
**Data:** 11/12/2026  
**Estado:** correspondências preliminares por função e metadados; nenhum asset aprovado visualmente ou integrado por este documento.

## Objetivo

Registrar as 18 referências visuais enviadas pelo usuário e cruzá-las com os 144 registros do manifesto `assets/catalogos/triagem_funcional_v1.json`. O catálogo original `assets/catalogos/catalago.json` e os arquivos GLB permanecem intactos.

As imagens enviadas são referências de linguagem visual e de função. Não foram copiadas para o repositório por esta etapa. Os nomes abaixo identificam candidatos encontrados no manifesto; a correspondência não substitui a inspeção dos previews e dos GLBs no Godot.

## Resultado do cruzamento

| # | Referência | Candidato no manifesto | Dados úteis encontrados | Situação |
|---:|---|---|---|---|
| 1 | Poço com telhado, guincho e balde | `winch_stone_well` | 2,79 × 1,9588 × 3,31 m; `DrawWater`, `LowerBucket` | Correspondência funcional alta; revisar escala e acabamento |
| 2 | Caldeirão com tampa e líquido verde | `tavern_witches_cauldron` | 0,7652 × 0,7315 × 0,9638 m; `BubbleLoop`, `CloseLid`, `LiftLid`, `HandleSway` | Correspondência funcional alta; item exige revisão manual |
| 3 | Harpa de madeira | `tavern_silverleaf_harp` | 0,925 × 0,308 × 1,3584 m; 19 cordas; `Arpeggio`, `Inspect` | Correspondência funcional alta; item exige revisão manual |
| 4 | Balança de pratos | `tavern_merchants_balance` | 1,244 × 0,52 × 0,8 m; `BalanceSway`, `WeighAndSettle` | Correspondência funcional alta; item exige revisão manual |
| 5 | Tabuleiro de xadrez | `tavern_enchanted_chess` | 0,93 × 0,93 × 0,2906 m; 32 peças; movimentos animados | Correspondência funcional alta; item exige revisão manual |
| 6 | Alaúde | `tavern_court_lute` | 0,4601 × 0,2619 × 1,3951 m; `Inspect`, `Strum` | Correspondência funcional alta; item exige revisão manual |
| 7 | Armário de madeira com portas | `tavern_apothecary_cabinet` | 1,14 × 0,612 × 1,715 m; prateleiras, frascos; `OpenDoors`, `CloseDoors` | Correspondência funcional alta; item exige revisão manual |
| 8 | Roda d'água | `building_riverside_watermill` | 7,766 × 10,37 × 8,26 m; roda overshot, transmissão mecânica; `MillOperate`, `SluiceCycle` | Candidato forte; conferir orientação e integração com água/terreno |
| 9 | Moinho de vento | `hamlet_windmill` | 4,24 × 2,452 × 5,18 m; `Mill`, `Gust` | Correspondência funcional alta |
| 10 | Portão duplo de fortaleza | `geared_fortress_gate` | 3,44 × 1,22 × 3,31 m; `Open`, `Close`, `Crank` | Correspondência funcional alta |
| 11 | Barril com torneira | `fieldcraft_06_tavern_tap_barrel` | 0,494 × 0,537 × 0,5795 m; válvula de bronze; `Pour`, `Close_Tap`, `Drip` | Correspondência funcional alta |
| 12 | Casa de dois pavimentos, pedra e enxaimel | `building_wayfarer_tavern` | 6,98 × 9,2665 × 8,305 m; interiores ocos, escada e pavimento superior; portas/janelas animadas | Candidato de linguagem/formato; não presumir que seja uma residência |
| 13 | Celeiro/edificação rural de madeira | `building_wayfarer_stables` | 9,26 × 8,23 × 5,935 m; três baias, depósito de feno e escada; portões animados | Candidato rural próximo; validar se atende ao uso de celeiro |
| 14 | Ponte de pedra com vão móvel | `building_rivergate_stone_bridge` | 23 × 7,38 × 7,01 m; dois arcos e vão basculante; `BridgeOpen`, `BridgeClose` | Correspondência funcional alta; requer integração de rio e navegação |
| 15 | Capela de pedra com campanário | `building_forest_abbey_chapel` | 7,3 × 10 × 10 m; nave, altar, vitrais, escada e sino; portas e altar animados | Correspondência funcional alta |
| 16 | Entrada de mina escavada | `building_dwarven_mine_gate` | 7,6251 × 6,541 × 6,54 m; túnel, portal, portas, grade, cabos e trilhos | Correspondência funcional alta |
| 17 | Torre de vigia de pedra | `building_border_watchtower` | 6,05 × 6,05 × 9,65 m; escada em espiral, galeria, alçapões e sino | Correspondência funcional alta |
| 18 | Porta de madeira em arco de pedra | `arched_oak_door` | 2,43 × 0,732 × 3,1893 m; dobradiças, tábuas e clips `Open`/`Close` | Correspondência funcional alta |

As dimensões foram transcritas do manifesto. A interpretação de largura/altura/profundidade e a orientação real precisam ser conferidas no importador; não aplicar escala corretiva apenas com base nesses números.

## Separação por área do mundo

### Clareira Inicial e núcleo habitado

Prioridade de inspeção:
- `building_wayfarer_tavern`
- `building_wayfarer_stables`
- `winch_stone_well`
- `fieldcraft_06_tavern_tap_barrel`
- `tavern_apothecary_cabinet`
- `tavern_merchants_balance`
- `tavern_enchanted_chess`
- `tavern_court_lute`
- `tavern_silverleaf_harp`
- `tavern_witches_cauldron`
- `market_wayfarer_stall` (candidato adicional do manifesto)

### Floresta Arcana e marcos narrativos

Prioridade de inspeção:
- `building_forest_abbey_chapel`
- `building_elven_glasshouse`
- `building_moonlit_mausoleum`
- `ancient_oak` (revisão manual obrigatória; o manifesto ainda não confirma a categoria funcional)

### Conexões, fronteiras e exploração

Prioridade de inspeção:
- `building_rivergate_stone_bridge`
- `building_riverside_watermill`
- `hamlet_windmill`
- `building_dwarven_mine_gate`
- `building_border_watchtower`
- `geared_fortress_gate`
- `arched_oak_door`
- `chain_drawbridge` e `fortress_portcullis` como candidatos adicionais, não como substitutos automáticos das referências.

## Curadoria e riscos identificados

1. **Estilo consistente:** as referências usam madeira quente, pedra fria, ferragens escuras e detalhes metálicos discretos. Os materiais devem ser avaliados em conjunto, sob a mesma iluminação e paleta.
2. **Não misturar escala sem teste:** comparar portas, maçanetas, janelas, degraus e objetos com uma escala humana comum. O poço e as construções precisam compartilhar a mesma unidade.
3. **Interiores reais:** a taverna, capela, estábulo, moinho e mina descrevem espaços acessíveis. Validar passagens, escadas, colisões e navegação, não apenas a silhueta externa.
4. **Animações não são automaticamente multiplayer:** portas, guinchos, rodas, pontes, válvulas e sinos precisam de estado autoritativo no servidor, sincronização e tratamento de entrada/saída de jogadores.
5. **Itens marcados para revisão:** caldeirão, harpa, balança, xadrez, alaúde e armário aparecem no manifesto com `revisao_manual=true`. A descrição detalhada é promissora, mas exige inspeção visual e técnica.
6. **Água e máquinas:** roda d'água, comportas e ponte exigem teste com terreno, água, física, colisões e navegação. Não assumir que animação visual já representa uma simulação física.
7. **Licenças e origem:** manter registro da origem e da licença de cada asset, conforme `godot/GUIA_CURADORIA_ASSETS_EXTERNOS.md`. Não comprar, baixar ou redistribuir novos pacotes sem necessidade e autorização.
8. **Desempenho:** medir draw calls, materiais, texturas, memória e frame time no Android. Não reduzir qualidade por antecipação; otimizar apenas com evidência.

## Próxima execução técnica

1. Inspecionar visualmente os 18 previews originais lado a lado com as referências do usuário.
2. Importar em sandbox no projeto Godot os candidatos prioritários: poço, barril, caldeirão, taverna, estábulo, moinho d'água, ponte e capela.
3. Registrar por candidato: escala/orientação/pivô, materiais/texturas, animações, colisões, navegação, problemas visuais e licença.
4. Criar uma cena de teste isolada, sem substituir `run/main_scene`, sem mexer no servidor de produção e sem gerar APK.
5. Só após inspeção aprovar o conjunto visual e ampliar a montagem do trecho de mundo.

## Limites desta etapa

- Não altera o catálogo original nem os GLBs originais.
- Não declara nenhum dos 18 candidatos aprovado.
- Não muda a cena principal, renderer, Worker, D1 ou servidor.
- Não gera APK.
- Não compra assets ou serviços.
