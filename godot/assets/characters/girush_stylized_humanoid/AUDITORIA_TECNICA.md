# Auditoria técnica — Girush YW

- Blender: 5.0.1
- Cena: Scene
- Objetos: 8
- Malhas: 3381 vértices, 7321 arestas, 3951 polígonos
- Armatures: 1
- Ações de animação: 6
- Imagens: 7

## Objetos

### Armature (ARMATURE)
- Dimensões: [167.23236, 106.0387, 175.08487]; escala: [1.0, 1.0, 1.0]; pai: None

### baseMesh1_A1.001 (MESH)
- Dimensões: [19.8133, 20.59928, 22.7524]; escala: [1.0, 1.0, 1.0]; pai: Armature
- Geometria: 367 vértices / 379 polígonos
- UV: UVMap
- Grupos de vértices: 65
- Modificadores: MIRROR, ARMATURE, ARMATURE
- Materiais: head

### body.001 (MESH)
- Dimensões: [168.15501, 24.33987, 169.08522]; escala: [1.0, 1.0, 1.0]; pai: Armature
- Geometria: 2232 vértices / 2610 polígonos
- UV: UVMap
- Grupos de vértices: 68
- Modificadores: DISPLACE, ARMATURE
- Materiais: body

### Camera (CAMERA)
- Dimensões: [0.0, 0.0, 0.0]; escala: [1.0, 1.0, 1.0]; pai: None

### eye.L (MESH)
- Dimensões: [3.3645, 2.30249, 3.37886]; escala: [1.0, 1.0, 1.0]; pai: Armature
- Geometria: 154 vértices / 289 polígonos
- UV: UVMap
- Grupos de vértices: 65
- Modificadores: ARMATURE
- Materiais: mat_eye

### eye.R (MESH)
- Dimensões: [3.3645, 2.30249, 3.37886]; escala: [1.0, 1.0, 1.0]; pai: Armature
- Geometria: 154 vértices / 289 polígonos
- UV: UVMap
- Grupos de vértices: 65
- Modificadores: ARMATURE
- Materiais: Material.000

### hair (MESH)
- Dimensões: [27.09752, 29.84422, 29.22183]; escala: [1.0, 1.0, 1.0]; pai: Armature
- Geometria: 474 vértices / 384 polígonos
- UV: UVMap, UVMap.001
- Grupos de vértices: 65
- Modificadores: ARMATURE, TRIANGULATE, ARMATURE
- Materiais: mat_hair

### Lamp (LIGHT)
- Dimensões: [0.0, 0.0, 0.0]; escala: [1.0, 1.0, 1.0]; pai: None

## Esqueletos

- **Armature**: 65 ossos
  - Sacrum, Spine1, Spine1.001, Spine2, Spine3, Spine3.002, head, eye.L, eye.R, Clavicle.L, Humerus.L, HumerusRoll.L, LowerArm.L, LowerArm.L.001, hand001.L, hand005.L, hand007.L, hand008.L, hand009.L, hand010.L, hand011.L, hand012.L, hand013.L, hand014.L, hand015.L, hand016.L, hand017.L, hand002.L, hand003.L, hand004.L, Clavicle.R, Humerus.R, HumerusRoll.R, LowerArm.R, LowerArm.R.001, hand001.R, hand005.R, hand007.R, hand008.R, hand009.R, hand010.R, hand011.R, hand012.R, hand013.R, hand014.R, hand015.R, hand016.R, hand017.R, hand002.R, hand003.R, hand004.R, right_sword_mount, right_sword_mount_end, Sacrum.001, Femur.L, Tibia.L, Tibia.L.001, Foot.L, Foot.L.001, Femur.R, Tibia.R, Tibia.R.001, Foot.R, Foot.R.001, genitalia

## Animações

- -.008: frames [0.0, 0.0], curvas None
- NONE: frames [1.0, 1.0], curvas None
- PoseLib.001: frames [4.0, 10.0], curvas None
- run: frames [1.0, 30.0], curvas None
- run_armed: frames [0.0, 30.0], curvas None
- stand_free: frames [1.0, 20.0], curvas None

## Texturas/imagens

- baseMesh_A1_body.png: [2048, 2048] px; empacotada=False; caminho=//baseMesh_A1_body.png
- baseMesh_A1_face.png.001: [1024, 1024] px; empacotada=False; caminho=//baseMesh_A1_face.png
- black_eye.png: [512, 512] px; empacotada=False; caminho=//black_eye.png
- black_eye.png.001: [0, 0] px; empacotada=False; caminho=//../black_eye.png
- body_paint: [2048, 2048] px; empacotada=False; caminho=//baseMesh_A1_body_paint.png
- displacemap.png: [2048, 2048] px; empacotada=False; caminho=//baseMesh_A1_body_paint.png
- head: [1024, 1024] px; empacotada=False; caminho=//baseMesh_A1_face.png

## Limites desta auditoria

Este relatório descreve a estrutura interna do arquivo Blender. Não comprova qualidade visual final, deformação correta em movimento, compatibilidade de retarget, nem adequação como avatar final. Esses pontos exigem inspeção visual, testes de pose/animação e importação no Godot.
