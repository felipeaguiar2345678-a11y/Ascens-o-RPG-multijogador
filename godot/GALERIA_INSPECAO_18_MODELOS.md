# Galeria de inspeção dos 18 modelos das referências

**Cena isolada:** `res://scenes/3d/galeria_assets_3d.tscn`  
**Script:** `res://scripts/3d/galeria_assets_3d.gd`

Esta galeria é uma bancada técnica para comparar os 18 modelos reais lado a lado. Não altera a cena principal, não substitui a montagem do mundo e não cria modelos substitutos. Quando um GLB não está disponível, a cena registra o ID ausente e continua carregando os demais.

## Vincular a biblioteca extraída na VPS

Os originais estão em:

`/opt/ascensao/_imports/fantasy_forge/extracted/FantasyForge/assets`

No shell da VPS, depois de confirmar que está na máquina remota, crie o ponto de montagem sem copiar nem modificar os arquivos originais:

```bash
mkdir -p /opt/ascensao-3d/godot/assets/FantasyForge
ln -sfn /opt/ascensao/_imports/fantasy_forge/extracted/FantasyForge/assets /opt/ascensao-3d/godot/assets/FantasyForge/assets
```

Depois, importe os GLBs pelo Godot 4.7.2:

```bash
cd /opt/ascensao-3d
/opt/tools/godot-4.7.2/godot --headless --editor --path godot --quit
```

## Abrir a galeria

No editor Godot, abra `scenes/3d/galeria_assets_3d.tscn` e execute a cena atual (F6). A galeria organiza os modelos em uma grade neutra, com escala de visualização normalizada para facilitar a comparação. Essa normalização é exclusiva da bancada: não define escala final no mundo.

## Critérios da inspeção seguinte

- Conferir orientação e pivôs, principalmente portões, portas, moinhos e roda d'água.
- Reproduzir animações reais e verificar ciclos, dobradiças e mecanismos.
- Conferir colisões e acesso a interiores separadamente.
- Registrar quais modelos precisam de ajuste no Blender.
- Só depois distribuir os objetos nas áreas finais da Clareira, Floresta Arcana e caminho para Aurélia.

A cena não está ligada à inicialização do jogo nem ao servidor multiplayer. Os GLBs não são copiados para o Git: a biblioteca original continua preservada fora do worktree.
