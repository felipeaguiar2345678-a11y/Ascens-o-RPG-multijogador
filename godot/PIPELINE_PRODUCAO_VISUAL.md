# Pipeline de produção visual — Ascensão do Soberano

**Revisão:** 02/12/2026  
**Projeto-alvo:** Godot 4.7.2 · Android · renderizador Compatibility (GL)

Este documento registra ferramentas externas avaliadas para melhorar a qualidade visual sem sacrificar compatibilidade, desempenho ou a identidade visual do jogo. A escolha de uma ferramenta não significa que um recurso já esteja produzido ou integrado.\n\n> **Diretriz atualizada:** o usuário aprovou a reconstrução como MMORPG 3D. A recomendação antiga de manter exploração 2D/2.5D está superada. O renderer Compatibility é a configuração técnica atual do projeto, não uma decisão de limitar o jogo a 2.5D. O alvo é mundo, personagens, criaturas e combate 3D; comparar renderizadores e medir Android antes de definir a configuração gráfica final.

## Princípios inegociáveis

- Não acelerar etapas em troca de visuais provisórios.
- Não declarar arte pronta com base em mockup, imagem solta ou captura do editor.
- A mesma identidade de personagem, criatura e equipamento precisa aparecer na exploração e no combate.
- Preservar a arquitetura multiplayer e a autoridade do servidor.
- Priorizar ferramentas gratuitas, formatos abertos e recursos com licença verificável.
- Não contratar serviços, comprar plugins ou consumir geração paga sem autorização explícita.
- Construir o jogo como MMORPG 3D; não trocar o renderizador sem prova técnica e medição em Android.

## Ferramentas aprovadas para avaliação

### 1. Blender 5.2 LTS — modelagem, rig e animação

**Uso previsto:** corpos-base, variações raciais, criaturas, edifícios e objetos importantes; rig reutilizável; animações; peças de equipamento separadas e pivôs de encaixe.

**Formato de integração preferencial:** glTF 2.0 binário (.glb), com malhas, materiais, armature e animações organizados. O importador oficial do Godot recomenda glTF 2.0 e aceita .glb.

**Versão de produção escolhida:** Blender 5.2 LTS, em vez de adotar automaticamente a versão estável mais recente. O ramo LTS recebe manutenção prolongada, reduzindo mudanças de ferramenta no meio da produção.

**Aceite do fluxo:** exportar um personagem de teste com rig, animação e ao menos uma peça de equipamento; importar no Godot 4.7.2; conferir orientação, escala, materiais, hierarquia, pivôs e animação.

Fontes:
- https://www.blender.org/download/lts/
- https://www.blender.org/releases/5-2/
- https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html

### 2. Krita 5.3.4 — arte 2D e pintura

**Uso previsto:** concept art, pintura de terreno, vegetação, fachadas, detalhes de bioma, texturas, ícones e elementos de interface. Exportações para o jogo devem preservar transparência e usar dimensões adequadas às telas Android.

**Aceite do fluxo:** criar um conjunto visual coerente para um pequeno trecho do bioma, importar na cena executável e revisar nitidez, recorte, escala, paleta e desempenho.

Fonte:
- https://krita.org/en/download/

### 3. Material Maker — materiais procedurais (opcional)

**Uso previsto:** somente quando materiais PBR ou superfícies procedurais trouxerem ganho visível, como pedra, madeira, metal, solo ou superfícies mágicas. Não será requisito para a arte 2D nem justificativa para aumentar a carga gráfica.

**Aceite do fluxo:** exportar um material simples, testar no renderer atual e comparar qualidade, custo e compatibilidade. Se o ganho for pequeno, o material será produzido diretamente no pipeline de arte 2D.

Fonte:
- https://www.materialmaker.org/

### 4. Phantom Camera — candidato para movimentos de câmera

O addon oferece comportamentos de câmera com suavização e transições entre câmeras, úteis para avaliar a passagem da exploração ao palco de combate.

**Estado:** não instalado como dependência do projeto. Embora a documentação indique suporte a Godot 4.4 ou superior, a página consultada do Asset Store marcava a versão disponível como instável. Primeiro será testado em uma cena isolada, verificando Godot 4.7.2, Android, renderer Compatibility, consumo e comportamento em troca de cena. Se não passar, a transição será feita com recursos nativos do Godot (Camera2D/Camera3D e Tween).

Fontes:
- https://phantom-camera.dev/support/faq
- https://phantom-camera.dev/overview/installation
- https://store.godotengine.org/asset/ramokz/phantom-camera/

## Direção técnica a validar

A hipótese mais promissora para preservar a identidade é produzir personagens e criaturas com uma fonte visual consistente, rig e equipamento modular. Um teste técnico deve verificar se o mesmo personagem pode:

1. aparecer na exploração em visão superior, com direções e animações legíveis;
2. manter corpo, raça, arma e armadura realmente equipados;
3. ser apresentado no combate pela câmera desejada, sem parecer outro modelo;
4. continuar leve e estável no renderer Compatibility em Android.

Esse teste é uma prova de pipeline para o MMORPG 3D completo. Se algum recurso auxiliar usar representação simplificada por desempenho, isso não altera a perspectiva 3D do mundo, dos personagens, das criaturas e do combate.

## Renderização e compatibilidade Android

O projeto permanece em Godot 4.7.2 e Compatibility (GL). A documentação oficial distingue os renderizadores Mobile (Vulkan) e Compatibility (OpenGL ES); o segundo é importante para a faixa de aparelhos Android que não oferece Vulkan adequado.

**Regra:** manter o renderer atual até comparar uma cena representativa nos dois renderizadores e testar exportação, estabilidade, qualidade visual, memória, aquecimento e frame time em aparelho real. Não habilitar recursos avançados indiscriminadamente.

Fontes:
- https://docs.godotengine.org/en/4.7/about/system_requirements.html
- https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html

## Ordem de produção visual

1. Definir direção de arte, paleta, escala, silhuetas e iluminação dos biomas.
2. Validar o pipeline de cenário da Clareira Inicial, Floresta Arcana e composição distante de Aurelia.
3. Validar um personagem com rig, quatro direções, equipamento modular e animações.
4. Produzir o primeiro conjunto de criaturas com identidade e animações próprias.
5. Integrar o palco de combate reutilizando os mesmos personagens, equipamentos e criaturas.
6. Refinar interface, áudio, efeitos e desempenho.
7. Só depois realizar o teste de multiplayer em dois aparelhos e liberar APK externo.

Cada etapa exige integração na cena real, execução no Godot e evidência visual; compilar ou importar um arquivo não é aceite visual.

## Proveniência e custos

- Registrar origem, autor, licença e versão de toda ferramenta, addon e recurso de terceiros.
- Não incorporar conteúdo de licença desconhecida nem imagens encontradas na internet sem autorização de uso.
- Preferir arte original e recursos de licença aberta devidamente conferidos.
- Não realizar compras, assinaturas, contratações ou geração paga sem aprovação explícita.
