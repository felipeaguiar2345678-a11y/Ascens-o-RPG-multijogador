# Relatório de importação dos GLBs no Godot 4.7.2

**Data da execução:** 11/12/2026  
**Branch:** `reconstrucao-3d`  
**Versão do motor:** `4.7.2.stable.official.ed1daf0bf`  
**Ambiente:** projeto temporário em `/tmp`, usando os assets externos da VPS.

## Resultado

**APROVADO — 6/6 modelos importados.**

| Modelo | Malhas | Superfícies | Materiais | Texturas detectadas | Esqueletos | Animações |
|---|---:|---:|---:|---:|---:|---|
| `building_wayfarer_tavern` | 116 | 116 | 116 | 404 | 0 | DoorClose, DoorOpen, RoofInspect, ShuttersClose, ShuttersOpen, SignWind |
| `ancient_oak` | 27 | 27 | 27 | 108 | 0 | Gust, Wind |
| `neural_09_wayfarer_merchant` | 3 | 3 | 3 | 7 | 1 | Idle, Offer, Walk, Welcome |
| `ashen_direwolf` | 11 | 11 | 11 | 26 | 1 | Howl, Idle, Run, Walk |
| `weapons_01_royal_longsword` | 6 | 6 | 6 | 20 | 0 | Attack, Inspect |
| `relic_moonwell_portal` | 12 | 12 | 12 | 12 | 0 | Activate, Deactivate, PortalIdle |

## Método

O executor `godot/tools/smoke_test_glb_godot.py` copiou os seis arquivos para um projeto Godot descartável, executou a importação oficial e depois carregou cada cena para verificar malhas, superfícies, materiais, texturas, AnimationPlayer, nomes de animação e esqueletos esperados.

Os arquivos de origem e o projeto principal não foram modificados pelo teste.

## Validação contínua

A execução GitHub Actions **48698370213**, no commit `ce3715b7c1d99fa0a832e827fe6836403c66ea0d`, terminou com conclusão `success`. Ela validou o projeto, a fundação 3D, testes automatizados, persistência e builds do servidor x86/ARM64. Essa execução de CI não importou os seis GLBs externos; a importação deles foi feita separadamente na VPS.

## Limitações e próximos critérios de aceite

Este resultado comprova importação e estrutura básica, não qualidade final. Permanecem pendentes:

- inspeção visual dos seis modelos e de seus materiais;
- reprodução e avaliação das animações, incluindo deformação dos esqueletos;
- escala, orientação, pivôs, colisões e navegação;
- medições de memória, GPU, frame time, aquecimento e estabilidade em Android;
- integração na cena 3D do mundo, sem substituir prematuramente a cena principal.

A soma de geometria da biblioteca não representa a geometria simultaneamente ativa em uma cena. A taverna, com 116 malhas, deve ser avaliada com atenção para possível otimização que preserve a qualidade.
