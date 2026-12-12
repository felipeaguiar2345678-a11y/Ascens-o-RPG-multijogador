# Roupas MakeHuman — fontes originais preservadas

## Pacotes e licenças de origem

### Pacotes publicados como CC0
- pants01_cc0.zip: https://files.makehumancommunity.org/asset_packs/pants01/pants01_cc0.zip
- shirts01_cc0.zip: https://files.makehumancommunity.org/asset_packs/shirts01/shirts01_cc0.zip

### Pacotes publicados como CC-BY
- underwear02_cc0.zip: https://files.makehumancommunity.org/asset_packs/underwear02/underwear02_cc0.zip (o nome do arquivo contém `cc0`, mas o catálogo oficial classifica Underwear 02 como CC-BY)
- underwear03_cc-by.zip: https://files.makehumancommunity.org/asset_packs/underwear03/underwear03_cc-by.zip
- pants03_ccby.zip: https://files.makehumancommunity.org/asset_packs/pants03/pants03_ccby.zip

Catálogos oficiais: https://static.makehumancommunity.org/assets/assetpacks/pants01.html, https://static.makehumancommunity.org/assets/assetpacks/shirts01.html e https://www.makehumancommunity.org/assets/assetpacks/underwear02.html, https://www.makehumancommunity.org/assets/assetpacks/underwear03.html e https://www.makehumancommunity.org/assets/assetpacks/pants03.html.

**Atenção: a licença do pacote não substitui a licença declarada por cada asset.** Sempre conferir o campo `license` do manifesto JSON e os comentários do arquivo `.mhclo` antes de usar cada peça. Por exemplo, `punkduck_sport_briefs` declara **CC BY 3.0**, autor **punkduck**, e o próprio manifesto descreve a peça como roupa íntima para personagens femininas. Portanto, ela não é uma cueca masculina e não pode ser tratada como CC0 só porque o ZIP de origem tem `cc0` no nome.

Os assets CC-BY exigem atribuição aos autores originais. Preservar autoria, avisos de licença, metadados e origem; incluir os créditos correspondentes no jogo antes de qualquer distribuição. Não remover avisos nem relicenciar os arquivos.

## Preservação e integração

Conteúdo original preservado em `_source/` (ZIPs ou partes reconstruíveis, listagens e hashes) e nas pastas extraídas. Os ZIPs grandes são armazenados em partes; `ORIGINAL_ARCHIVES_SHA256.txt` registra o hash do arquivo original. A automação validou a reconstrução do arquivo dividido.

Arquivos MakeHuman não são, por si só, roupas prontas para Godot. Ajuste ao corpo, pesos de skinning, rig, escala, materiais e exportação GLB precisam ser auditados antes de qualquer exibição no jogo. Não aplicar peças às bases Innerscene sem validar o rig e a anatomia correspondente.
