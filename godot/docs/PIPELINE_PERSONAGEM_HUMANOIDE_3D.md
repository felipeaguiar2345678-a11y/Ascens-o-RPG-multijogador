# Pipeline de personagem humanoide 3D

**Status:** preparação técnica; nenhum modelo humanoide externo foi importado ou declarado integrado.

## Fontes candidatas verificadas

1. **Quaternius Universal Base Characters** — seis bases humanoides com proporções Superhero, Regular e Teen, masculino e feminino; 20 penteados; rig humanoide e topologia anunciada em cerca de 13 mil triângulos por personagem. A página oficial declara CC0 e compatibilidade com retargeting em motores de jogo.
   - https://quaternius.com/packs/universalbasecharacters.html
2. **Quaternius Universal Animation Library** — mais de 120 animações para rig humanoide universal, incluindo locomoção em oito direções, corrida, nado, rastejo, sentar, morte e emotes. A página oficial declara compatibilidade com Godot, Unity e Unreal e licença CC0.
   - https://quaternius.com/packs/universalanimationlibrary.html
3. **Quaternius Universal Animation Library 2** — biblioteca complementar com mais de 130 animações, incluindo combos corpo a corpo, parkour, pesca e agricultura.
   - https://quaternius.com/packs/universalanimationlibrary2.html

As páginas oficiais consultadas anunciam CC0 e uso comercial. Ao baixar, arquivar a licença e a versão efetivamente obtida; não presumir que a licença de um pacote cubra outros assets ou marcas de terceiros.

## Auditoria automatizada

Ferramenta: `godot/tools/auditar_modelos_humanoides_3d.py`

- Lê glTF JSON e GLB 2.0 sem extrair ou modificar os arquivos.
- Conta malhas, skins/esqueletos e animações.
- Lista nomes das animações e das juntas referenciadas pelos skins.
- Detecta grupos de juntas humanoides por nomes comuns (pelve, coluna, cabeça, braços e pernas).
- Produz relatório JSON e pode falhar com `--exigir-humanoide` quando não encontrar candidato.

A detecção é apenas uma triagem. Um candidato só será aceito após conferir hierarquia, pesos de skinning, escala/unidades, pose de repouso, orientação dos ossos, retarget das animações e aparência no Godot 4.7.2.

## Integração prevista

1. Importar uma base regular masculina e feminina para validar o pipeline, mantendo os arquivos originais.
2. Verificar a compatibilidade do esqueleto com a Universal Animation Library.
3. Retargetar idle, caminhada, corrida, giro, salto, queda, ataque, defesa, dano e morte.
4. Preparar pontos de encaixe para cabelo, rosto, mãos, armas, armaduras e acessórios.
5. Manter proporções raciais como parâmetros de escala/rig, sem deformar a hierarquia de forma destrutiva.
6. Usar o mesmo recurso visual e rig no mundo compartilhado e nas sequências de combate.
7. Só então conectar o modelo ao `VisualRoot` de `jogador_mundo_3d.tscn` e testar dois clientes.

## Critérios de aceite

- [ ] Modelo tem skin e hierarquia de ossos válidas.
- [ ] Animações são reproduzidas sem torções ou deslocamento indevido.
- [ ] Pés não atravessam o terreno em idle e locomoção.
- [ ] Rotação do personagem acompanha o movimento relativo à câmera.
- [ ] Cabelo, roupas e equipamentos aceitam anexos independentes.
- [ ] Alturas raciais e proporções são configuráveis.
- [ ] Modelo mantém desempenho aceitável em Android.
- [ ] Mesmo rig e aparência são usados no mundo e no combate.
