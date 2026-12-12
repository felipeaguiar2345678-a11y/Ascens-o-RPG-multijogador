# Avaliação de bases estilizadas para personagens

**Atualizado:** 2026-12-11  
**Objetivo:** selecionar uma base que aproxime o jogo da direção anime-fantasy registrada em `DIRECAO_ARTISTICA_PERSONAGENS.md`, sem sacrificar personalização, animação e desempenho móvel.

## Resumo da avaliação

| Candidato | Estilo | Rig / formato | Licença informada | Decisão |
|---|---|---|---|---|
| Quaternius Universal Base Characters | Estilizado genérico/cartoon, menos próximo das referências | GLTF/FBX, bases masculinas e femininas com Skin; 65 ossos | CC0 conforme pacote/documentação | Preservar como alternativa técnica; não aprovar como estilo final |
| Girush — Base Rigged Stylized Humanoid Character (YW) | Anime-inspired, corpo esguio, rosto simples | 7Z; anúncio informa rig esquelético; formato interno, hierarquia e pesos ainda não inspecionados | CC0 declarado na página OpenGameArt | **Primeiro candidato a baixar e auditar** |
| Mint — modelos anime GLB | Visual anime forte e variado | Os modelos examinados são estáticos, sem esqueleto, skin weights ou animações | CC0 declarado por modelo | Usar apenas como referência visual/estudo de materiais; não usar como avatar jogável sem rigging completo |
| VRoid Studio | Anime estilizado; cabelo e rosto personalizáveis | Exporta VRM; exige pipeline de conversão/integração | Termos pixiv, não CC0; itens de terceiros têm condições próprias | Não usar como gerador ou fonte da ferramenta de criação do jogo sem análise/licença específica |
| Blender Studio Rain | Personagem estilizado de produção, mas não anime da referência | Arquivo Blender com rig facial e corporal avançado | CC-BY, atribuição exigida | Referência técnica de rig/expressões, não primeira escolha visual |

## Evidências e restrições

### Girush — candidato prioritário

A página OpenGameArt descreve o arquivo `basemesh_a1_human_yw_by_girush.7z` (4,6 MB) como uma base humanoide masculina, esguia, anime-inspired, texturizada e rigada, para jogos e RPGs. A página declara CC0 e permite modificação e uso comercial.

Fonte: https://opengameart.org/content/base-rigged-stylized-humanoid-character-yw

**Não aprovado ainda.** É necessário baixar o arquivo original, verificar o conteúdo, abrir no Blender, inspecionar armature, nomes/hierarquia de ossos, skin weights, pose de repouso, topologia, UVs, materiais, escala e licença incluída. A página descreve uma base masculina; uma versão feminina não foi confirmada.

### Mint — modelos anime

A coleção declara modelos estilizados CC0, mas o modelo individual examinado (`Anime Ronin Swordsman` e `Anime Boxer Character`) é explicitamente estático e sem rig, skin weights ou clipes. O Ronin é uma boa referência visual para roupa em camadas, manto, faixa, sandálias e katana; não é uma base jogável pronta.

Fontes:
- https://mint.gg/free-3d-models/collection/anime-and-chibi-characters/stylized
- https://mint.gg/free-3d-models/anime-ronin-swordsman
- https://mint.gg/free-3d-models/anime-boxer-character

### VRoid Studio

VRoid exporta modelos em VRM e permite reduzir polígonos, materiais e ossos. Contudo, os assets fornecidos por pixiv não são CC0 e itens com cláusulas especiais mantêm restrições. As diretrizes também dizem que criar uma aplicação que gere/produza modelos 3D, avatares ou itens compostos por malhas/texturas deformadas ou combinadas criadas no VRoid exige licença separada. Por isso, não adotar VRoid como base automática para o criador procedural/multiplayer sem autorização específica.

Fontes:
- https://vroid.com/en/studio/guidelines
- https://vroid.pixiv.help/hc/en-us/articles/15760756822297-I-want-to-learn-more-about-the-VRM-export-feature

### Blender Studio Rain

Rain oferece rig avançado e controles faciais/IK-FK, mas a licença é CC-BY e requer crédito: `Rain Rig (CC) Blender Foundation | studio.blender.org`. É útil como referência de qualidade de rig e expressões, porém sua estética não é a correspondência principal.

Fonte: https://studio.blender.org/characters/rain/v3/

## Plano de auditoria do primeiro candidato

1. Baixar o arquivo original do Girush e arquivar a licença e a URL de origem.
2. Extrair sem alterar o original e inventariar todos os arquivos.
3. Abrir em Blender instalado no runner ou ambiente de build.
4. Inspecionar armature, pesos, pose, topologia, UV, materiais e dimensões.
5. Exportar uma cópia GLB de teste e importar no Godot 4.7.2.
6. Testar animações UAL1/UAL2, incluindo idle, caminhada, corrida, ataque e dano.
7. Avaliar deformações de cotovelos, ombros, joelhos, mãos, pescoço e face.
8. Verificar se é viável criar base feminina e biotipos robustos/fortes sem deformações ruins.
9. Criar LODs e medir custo em hardware móvel.
10. Só aprovar depois de comparação visual lado a lado com as referências do usuário.

## Decisão de produção

- Não substituir ainda `avatar_personagem_3d.gd` nem as bases atuais.
- Não apagar MakeHuman, Innerscene ou Quaternius; preservar todas as fontes e qualidades.
- Não usar modelos estáticos Mint como personagem multiplayer sem retopologia/rigging/skin weights e animações.
- Não usar VRoid como fundamento do criador de personagens sem resolver os termos de licenciamento.
- Próxima ação técnica: obter e auditar a base Girush; se não passar, produzir uma base própria estilizada em Blender a partir de uma base CC0 adequada.
