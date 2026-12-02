# Pipeline Blender → Godot — Ascensão do Soberano

Este diretório contém ferramentas de produção, não arte pronta. O primeiro utilitário valida e exporta uma seleção do Blender em GLB.

## Preparação no Blender

1. Instale/abra Blender 5.2 LTS.
2. Modele o recurso com escala, origem, pivôs, nomes e materiais organizados.
3. Para personagens e criaturas, inclua o armature e vincule todas as malhas ao rig.
4. Selecione apenas os objetos que pertencem ao recurso.
5. Nas propriedades customizadas da cena, defina:
   - `ascensao_tipo`: `personagens`, `criaturas`, `armas` ou `cenario`
   - `ascensao_id`: identificador estável em minúsculas, números e underscore (ex.: `aventureiro_base`)
6. Execute `exportar_glb_ascensao.py` no Text Editor.

## Saída

O script grava o modelo em `godot/assets/modelos/<tipo>/<id>.glb` e um manifesto JSON ao lado. Personagens e criaturas sem rig vinculado são rejeitados. O script não inventa malhas, texturas ou animações.

## Checklist obrigatório no Godot

- [ ] GLB importado sem erros.
- [ ] Escala, orientação e origem conferidas.
- [ ] Rig e animações aparecem corretamente.
- [ ] Materiais e texturas não perderam cor ou transparência.
- [ ] Equipamentos encaixam nos pontos corretos e não atravessam o corpo.
- [ ] O mesmo recurso pode ser apresentado no mundo e no combate.
- [ ] Renderização testada no perfil Compatibility e no Android de referência.
- [ ] Captura de gameplay guardada como evidência.

Não marcar um recurso como final apenas porque o GLB foi exportado.
