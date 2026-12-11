# Fatia visual 3D — bancada de inspeção do cenário inicial

**Cena isolada:** `res://scenes/3d/fatia_visual_cenario_3d.tscn`  
**Script:** `res://scripts/3d/fatia_visual_cenario_3d.gd`  
**Motor:** Godot 4.7.2

Esta bancada instancia quatro GLBs originais para inspeção: Taverna Wayfarer, Carvalho antigo, Portal Moonwell e Lobo das cinzas. Ela usa céu procedural, iluminação direcional, sombras, câmera e colisão de piso. Quando disponíveis, as animações representativas dos modelos são reproduzidas.

**Importante:** é uma bancada técnica isolada. Não é o mapa definitivo, não é a cena principal e não comprova que o mundo 3D jogável esteja pronto.

## Estado dos assets na VPS

Os quatro GLBs usados nesta bancada estão copiados para dentro do projeto Godot:

`godot/assets/FantasyForge/assets/<id>/<id>.glb`

Os arquivos-fonte Blender correspondentes foram preservados fora da pasta importada do projeto, em:

`/opt/ascensao-3d/_originais_blend/`

Não recrie o antigo link simbólico como etapa obrigatória. A cópia local é o arranjo atualmente validado na VPS. Preserve os GLBs e os originais Blender; não apague nem substitua os arquivos-fonte durante a curadoria.

Para reimportar os recursos no editor/headless:

```bash
cd /opt/ascensao-3d
/opt/tools/godot-4.7.2/godot --headless --editor --path godot --quit
```

## Abrir no editor

Abra `scenes/3d/fatia_visual_cenario_3d.tscn` e execute a cena atual (F6). O script imprime quantos dos quatro GLBs foram carregados.

## Captura de referência validada

Em 11/12/2026, a cena foi executada no VPS com Godot 4.7.2, Xvfb e renderização Mesa llvmpipe. O log informou:

`FATIA VISUAL 3D: 4/4 modelos reais carregados.`

Foi gerada uma captura PNG de 1600 × 900 em `/tmp/ascensao-fatia-visual.png`. Isso comprova que a cena pôde ser renderizada nesse ambiente de software. **Não** comprova desempenho Android, qualidade final, colisões individuais, navegação ou integração multiplayer.

## Avaliação visual da captura

A captura mostrou:
- A taverna é reconhecível e tem detalhes próprios, mas está isolada e sem contexto de vila.
- O portal aparece separado dos elementos de cenário; escala e integração ainda precisam de revisão.
- O lobo ocupa uma área pequena no enquadramento e precisa de revisão de escala/câmera.
- O terreno é uma superfície plana de inspeção, sem relevo, caminhos, vegetação ou transições naturais.
- O fundo e a composição ainda têm aparência de bancada, não de região explorável.
- Iluminação e sombras estão funcionando, mas a composição precisa de ajuste para leitura do espaço jogável.

Esses pontos são observações da captura, não mudanças já implementadas.

## Próxima etapa de produção

Evoluir a bancada para um pequeno trecho de cenário natural da Clareira Inicial, sem declarar esse trecho como mapa definitivo:

1. Criar terreno com relevo suave e silhueta orgânica, em vez de uma placa retangular.
2. Construir um caminho legível que conecte a área da taverna ao portal e continue para fora do enquadramento.
3. Compor vegetação em camadas e grupos com variação de escala/rotação; evitar distribuição aleatória que pareça ruído.
4. Integrar a taverna ao espaço com área de chegada, iluminação local e elementos externos coerentes.
5. Reposicionar e enquadrar o portal como ponto de interesse do mundo, não como objeto solto.
6. Revisar escala e enquadramento do lobo para permitir inspeção de sua silhueta sem torná-lo artificialmente gigante.
7. Recalibrar câmera, céu, luz ambiente e sombras; manter legibilidade em telas móveis.
8. Medir quantidade de malhas, materiais, texturas, draw calls aproximados, memória e frame time antes de aumentar a densidade de objetos.

### Critérios de aceite da próxima etapa

- A área deve parecer parte de um mundo contínuo, não uma ilha/plataforma isolada.
- Os elementos devem ter escala e orientação coerentes entre si.
- O caminho deve ser visualmente contínuo e legível.
- Vegetação e relevo não podem bloquear portas, acessos ou futuras rotas de navegação.
- A cena deve abrir e executar no Godot 4.7.2 sem erros.
- Captura visual nova deve ser inspecionada antes de aprovar a arte.
- Ainda será necessário testar no Android real; llvmpipe no VPS não substitui esse teste.

## Limitações ainda não validadas

- Aparência dos materiais e texturas em aparelho Android.
- Orientação, pivôs e escala física final dos modelos.
- Qualidade e sincronização das animações.
- Colisões individuais dos objetos, acessos e navegação — a bancada fornece apenas piso físico.
- Desempenho, memória, aquecimento e estabilidade em aparelhos reais.
