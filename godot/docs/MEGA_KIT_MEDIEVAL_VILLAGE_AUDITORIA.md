# Auditoria de entrada — Medieval Village MegaKit (Standard)

## Resultado da inspeção do pacote recebido

- Arquivo: `Medieval Village MegaKit[Standard].zip`.
- Integridade ZIP: aprovada (`testzip` sem erro).
- Arquivos: 936 arquivos (sem contar diretórios).
- Tamanho compactado: 161.003.471 bytes (~153,5 MiB).
- Tamanho descompactado: 174.347.235 bytes (~166,2 MiB).
- Modelos: 176 pares `.gltf` + `.bin` na pasta `glTF/`.
- Texturas: imagens PBR compartilhadas, referenciadas pelos glTFs.
- Formatos alternativos presentes: FBX e OBJ/MTL.
- Licença declarada no pacote: CC0 1.0 Universal.
- Variante: Standard gratuita, que declara conter apenas uma parte dos modelos do pacote completo.

## Estrutura técnica confirmada

A pasta `glTF/` é a opção preferencial para a primeira importação no Godot 4.7.2: cada cena `.gltf` referencia seu `.bin` e as texturas externas por caminhos relativos. A auditoria resolveu **todas as referências externas** (0 referências ausentes nos 176 arquivos). Manter a pasta e seus caminhos relativos intactos é obrigatório.

Não misturar os modelos deste pacote com `FantasyForge`: são bibliotecas distintas. A galeria `galeria_assets_3d.gd` existente aponta para `res://assets/FantasyForge/assets/` e procura IDs que não pertencem a este MegaKit; por isso o resultado 0/18 não prova falha dos arquivos deste ZIP.

## Catálogo dos 176 modelos glTF

### Balcony (4)
`Balcony_Cross_Corner`, `Balcony_Cross_Straight`, `Balcony_Simple_Corner`, `Balcony_Simple_Straight`

### Corner (8)
`Corner_ExteriorWide_Brick`, `Corner_ExteriorWide_Wood`, `Corner_Exterior_Brick`, `Corner_Exterior_TopDown`, `Corner_Exterior_TopOnly`, `Corner_Exterior_Wood`, `Corner_Interior_Big`, `Corner_Interior_Small`

### Door (8)
`Door_1_Flat`, `Door_1_Round`, `Door_2_Flat`, `Door_2_Round`, `Door_4_Flat`, `Door_4_Round`, `Door_8_Flat`, `Door_8_Round`

### DoorFrame (4)
`DoorFrame_Flat_Brick`, `DoorFrame_Flat_WoodDark`, `DoorFrame_Round_Brick`, `DoorFrame_Round_WoodDark`

### Floor (12)
`Floor_Brick`, `Floor_RedBrick`, `Floor_UnevenBrick`, `Floor_WoodDark`, `Floor_WoodDark_Half1`, `Floor_WoodDark_Half2`, `Floor_WoodDark_Half3`, `Floor_WoodDark_OverhangCorner`, `Floor_WoodDark_OverhangCorner2`, `Floor_WoodLight`, `Floor_WoodLight_OverhangCorner`, `Floor_WoodLight_OverhangCorner2`

### HoleCover (5)
`HoleCover_90Angle`, `HoleCover_90Half`, `HoleCover_90Stairs`, `HoleCover_Straight`, `HoleCover_StraightHalf`

### Overhang (20)
`Overhang_Plaster_Corner`, `Overhang_Plaster_Corner_Front`, `Overhang_Plaster_Long`, `Overhang_Plaster_Short`, `Overhang_RoofIncline_Plaster`, `Overhang_RoofIncline_UnevenBricks`, `Overhang_Roof_Plaster`, `Overhang_Roof_UnevenBricks`, `Overhang_Side_Plaster_Long_L`, `Overhang_Side_Plaster_Long_R`, `Overhang_Side_Plaster_Short_L`, `Overhang_Side_Plaster_Short_R`, `Overhang_Side_UnevenBrick_Long_L`, `Overhang_Side_UnevenBrick_Long_R`, `Overhang_Side_UnevenBrick_Short_L`, `Overhang_Side_UnevenBrick_Short_R`, `Overhang_UnevenBrick_Corner`, `Overhang_UnevenBrick_Corner_Front`, `Overhang_UnevenBrick_Long`, `Overhang_UnevenBrick_Short`

### Prop (23)
`Prop_Brick1`, `Prop_Brick2`, `Prop_Brick3`, `Prop_Brick4`, `Prop_Chimney`, `Prop_Chimney2`, `Prop_Crate`, `Prop_ExteriorBorder_Corner`, `Prop_ExteriorBorder_Straight1`, `Prop_ExteriorBorder_Straight2`, `Prop_MetalFence_Ornament`, `Prop_MetalFence_Simple`, `Prop_Support`, `Prop_Vine1`, `Prop_Vine2`, `Prop_Vine4`, `Prop_Vine5`, `Prop_Vine6`, `Prop_Vine9`, `Prop_Wagon`, `Prop_WoodenFence_Extension1`, `Prop_WoodenFence_Extension2`, `Prop_WoodenFence_Single`

### Roof (39)
`Roof_2x4_RoundTile`, `Roof_Dormer_RoundTile`, `Roof_FrontSupports`, `Roof_Front_Brick2`, `Roof_Front_Brick4`, `Roof_Front_Brick4_Half_L`, `Roof_Front_Brick4_Half_R`, `Roof_Front_Brick6`, `Roof_Front_Brick6_Half_L`, `Roof_Front_Brick6_Half_R`, `Roof_Front_Brick8`, `Roof_Front_Brick8_Half_L`, `Roof_Front_Brick8_Half_R`, `Roof_Log`, `Roof_Modular_RoundTiles`, `Roof_RoundTile_2x1`, `Roof_RoundTile_2x1_Long`, `Roof_RoundTiles_4x4`, `Roof_RoundTiles_4x6`, `Roof_RoundTiles_4x8`, `Roof_RoundTiles_6x10`, `Roof_RoundTiles_6x12`, `Roof_RoundTiles_6x14`, `Roof_RoundTiles_6x4`, `Roof_RoundTiles_6x6`, `Roof_RoundTiles_6x8`, `Roof_RoundTiles_8x10`, `Roof_RoundTiles_8x12`, `Roof_RoundTiles_8x14`, `Roof_RoundTiles_8x8`, `Roof_Support2`, `Roof_Tower_RoundTiles`, `Roof_Wooden_2x1`, `Roof_Wooden_2x1_Center`, `Roof_Wooden_2x1_Center_Mirror`, `Roof_Wooden_2x1_Corner`, `Roof_Wooden_2x1_L`, `Roof_Wooden_2x1_Middle`, `Roof_Wooden_2x1_R`

### Stair (4)
`Stair_Interior_Rails`, `Stair_Interior_Simple`, `Stair_Interior_Solid`, `Stair_Interior_SolidExtended`

### Stairs (15)
`Stairs_Exterior_NoFirstStep`, `Stairs_Exterior_Platform`, `Stairs_Exterior_Platform45`, `Stairs_Exterior_Platform45Clean`, `Stairs_Exterior_PlatformU`, `Stairs_Exterior_SidePlatform`, `Stairs_Exterior_Sides`, `Stairs_Exterior_Sides45`, `Stairs_Exterior_SidesU`, `Stairs_Exterior_SingleSide`, `Stairs_Exterior_SingleSideThick`, `Stairs_Exterior_Straight`, `Stairs_Exterior_Straight_Center`, `Stairs_Exterior_Straight_L`, `Stairs_Exterior_Straight_R`

### Wall (20)
`Wall_Arch`, `Wall_BottomCover`, `Wall_Plaster_Door_Flat`, `Wall_Plaster_Door_Round`, `Wall_Plaster_Door_RoundInset`, `Wall_Plaster_Straight`, `Wall_Plaster_Straight_Base`, `Wall_Plaster_Straight_L`, `Wall_Plaster_Straight_R`, `Wall_Plaster_Window_Thin_Round`, `Wall_Plaster_Window_Wide_Flat`, `Wall_Plaster_Window_Wide_Flat2`, `Wall_Plaster_Window_Wide_Round`, `Wall_Plaster_WoodGrid`, `Wall_UnevenBrick_Door_Flat`, `Wall_UnevenBrick_Door_Round`, `Wall_UnevenBrick_Straight`, `Wall_UnevenBrick_Window_Thin_Round`, `Wall_UnevenBrick_Window_Wide_Flat`, `Wall_UnevenBrick_Window_Wide_Round`

### Window (6)
`Window_Roof_Thin`, `Window_Roof_Wide`, `Window_Thin_Flat1`, `Window_Thin_Round1`, `Window_Wide_Flat1`, `Window_Wide_Round1`

### WindowShutters (8)
`WindowShutters_Thin_Flat_Closed`, `WindowShutters_Thin_Flat_Open`, `WindowShutters_Thin_Round_Closed`, `WindowShutters_Thin_Round_Open`, `WindowShutters_Wide_Flat_Closed`, `WindowShutters_Wide_Flat_Open`, `WindowShutters_Wide_Round_Closed`, `WindowShutters_Wide_Round_Open`

## Uso recomendado em Aurélia

O Standard é um **kit modular de construção**, não um conjunto de casas completas prontas. A cidade precisa ser montada combinando paredes, cantos, portas, janelas, pisos, escadas, varandas, telhados, suportes e adereços. O preview do próprio pacote mostra a linguagem visual esperada: madeira escura, alvenaria de pedra, reboco claro e telhados cerâmicos.

### Composição prioritária
1. **Ferreiro:** estrutura de pedra e madeira, entrada ampla, espaço de forja e área de trabalho; os props específicos de forja devem vir de outra biblioteca se não existirem neste Standard.
2. **Estalagem:** usar paredes com janelas, portas, pisos de madeira, varandas e telhado; mobília/interior deve ser complementada por assets próprios.
3. **Curandeiro e biblioteca:** construir volumes menores e distintos, usando janelas e portas coerentes, sinalização e interiores complementares.
4. **Mercadores e residências:** combinar módulos sem repetir exatamente a mesma fachada; variar largura, altura, telhado, janelas e materiais.
5. **Portões e pontos de referência:** avaliar os elementos de portas, escadas, torres e telhados antes de os reservar para muralhas/entrada da cidade.

## Regras de importação e qualidade

- Preservar o ZIP original e todas as variantes FBX, glTF e OBJ; não apagar formatos alternativos.
- Importar primeiro a pasta `glTF/` completa, sem separar os `.gltf`, `.bin` ou texturas referenciadas.
- Não reescalar cada módulo isoladamente sem medir as dimensões; a auditoria de accessors encontrou dimensões muito variadas (componentes decorativos até peças estruturais grandes).
- Conferir materiais PBR, normal maps, roughness/ORM, transparência de vidro, pivôs, orientação, colisões e encaixe entre módulos.
- Criar cenas compostas reutilizáveis por edifício; manter colisões simples e interiores separados quando necessário.
- Fazer LOD/occlusion/instancing apenas depois de validar a aparência original; não substituir o modelo original por LOD inferior sem preservar a fonte.
- Não marcar integração como concluída enquanto os 176 modelos não forem importados e uma amostra de fachadas/edifícios for aberta e validada no Godot.

## Estado de integração

**Auditoria do ZIP:** concluída nesta revisão. **Importação no projeto Godot:** pendente. **Envio dos binários ao repositório:** pendente de um canal de transferência binária compatível; esta auditoria não afirma que os assets já estejam no GitHub.

Fonte da licença e autoria: `License_Standard.txt` incluído no ZIP; modelos creditados a Quaternius; licença declarada CC0 1.0 Universal.
