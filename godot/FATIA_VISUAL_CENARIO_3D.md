# Fatia visual 3D — cenário inicial

**Cena isolada:** `res://scenes/3d/fatia_visual_cenario_3d.tscn`  
**Script:** `res://scripts/3d/fatia_visual_cenario_3d.gd`

Esta bancada instancia quatro GLBs originais lado a lado em um terreno de inspeção: Taverna Wayfarer, Carvalho antigo, Portal Moonwell e Lobo das cinzas. Ela usa iluminação, céu, sombras, câmera e colisão de piso. Quando os recursos estão disponíveis, tenta reproduzir uma animação representativa de cada modelo.

A bancada não altera a cena principal, não substitui os arquivos originais e não deve ser confundida com o mapa definitivo.

## Preparar os assets na VPS

Confirme que está no shell remoto e que o link simbólico foi criado:

```bash
mkdir -p /opt/ascensao-3d/godot/assets/FantasyForge
ln -sfn /opt/ascensao/_imports/fantasy_forge/extracted/FantasyForge/assets /opt/ascensao-3d/godot/assets/FantasyForge/assets
cd /opt/ascensao-3d
/opt/tools/godot-4.7.2/godot --headless --editor --path godot --quit
```

## Abrir

No editor Godot, abra `scenes/3d/fatia_visual_cenario_3d.tscn` e execute a cena atual (F6). O script imprime quantos dos quatro GLBs foram encontrados. Se informar zero, confira o link e a importação antes de avaliar a cena.

## O que ainda precisa de inspeção

- Aparência dos materiais e texturas sob iluminação real.
- Orientação, pivôs e escala relativa dos quatro modelos.
- Se as animações selecionadas reproduzem corretamente.
- Colisões próprias dos objetos, acessos e navegação — a bancada fornece apenas piso físico.
- Desempenho no aparelho Android, incluindo memória, frame time, GPU e aquecimento.

A taverna é um asset relativamente complexo; não adicionar múltiplas instâncias nem declarar o perfil Android aprovado antes de medir.
