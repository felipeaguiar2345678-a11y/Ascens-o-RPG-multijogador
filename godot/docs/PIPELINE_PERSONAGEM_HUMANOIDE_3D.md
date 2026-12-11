# Pipeline de personagem humanoide 3D

**Status:** pacote Quaternius Universal Base Characters Standard gratuito baixado, verificado e importado no repositório. As duas bases Superhero (masculina e feminina) passaram pela importação e instanciação headless no Godot 4.7.2. Retarget, inspeção visual, integração no personagem jogável e teste Android continuam pendentes.

## Fontes candidatas verificadas

1. **Quaternius Universal Base Characters** — seis bases humanoides com proporções Superhero, Regular e Teen, masculino e feminino; 20 penteados; rig humanoide e topologia anunciada em cerca de 13 mil triângulos por personagem. A página oficial declara CC0 e compatibilidade com retargeting em motores de jogo.
   - https://quaternius.com/packs/universalbasecharacters.html
2. **Quaternius Universal Animation Library** — mais de 120 animações para rig humanoide universal, incluindo locomoção em oito direções, corrida, nado, rastejo, sentar, morte e emotes. A página oficial declara compatibilidade com Godot, Unity e Unreal e licença CC0.
   - https://quaternius.com/packs/universalanimationlibrary.html
3. **Quaternius Universal Animation Library 2** — biblioteca complementar com mais de 130 animações, incluindo combos corpo a corpo, parkour, pesca e agricultura.
   - https://quaternius.com/packs/universalanimationlibrary2.html

As páginas oficiais consultadas anunciam CC0 e uso comercial. Ao baixar, arquivar a licença e a versão efetivamente obtida; não presumir que a licença de um pacote cubra outros assets ou marcas de terceiros.

## Importação Standard concluída

- Origem do pacote: página oficial do Quaternius (itch.io), opção gratuita Standard; a versão Source paga não foi baixada.
- Integridade do arquivo ZIP: SHA-256 `fdbf1804c90dfc1ea03e992bff7da2dfd1a79318e13270a660180f9308455f40`.
- O ZIP foi obtido por um espelho público que documenta a cópia byte a byte e foi aceito somente após conferência do SHA-256 esperado.
- Conteúdo extraído preservado em `godot/assets/characters/quaternius/universal_base_characters/`; 114 arquivos adicionados ao repositório, incluindo formatos, buffers, texturas e licença.
- Inventário: 18 arquivos glTF, 18 buffers BIN, 48 PNG, 26 FBX e 2 TXT, além do manifesto e relatório de auditoria.
- As duas bases de corpo completo disponíveis no Standard (Superhero masculino e feminino) foram importadas pelo Godot 4.7.2. Cada uma apresentou 65 ossos e três malhas com Skin.
- A auditoria automática detectou dez glTF com rig; isso inclui as duas bases e recursos de cabelo/sobrancelha rigados. O pacote de personagens não contém clipes de animação; as animações permanecem nas bibliotecas UAL1/UAL2 já importadas.
- Teste dedicado: `godot/tests/teste_personagens_base_quaternius.gd`; workflow: `.github/workflows/validar-personagens-base-quaternius.yml`.

A aprovação headless comprova que o Godot consegue importar, instanciar e encontrar os esqueletos/malhas com Skin. Não comprova ainda a aparência final, escala, pose, pesos sem deformação, retarget ou desempenho em Android.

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

## Camada base permanente e vestimenta inicial

O perfil de personagem distingue três níveis de aparência, sem misturá-los ao inventário:

1. `camadaBase`: cobertura discreta permanente (torso e shorts), não removível, não equipável, sem defesa e sem bônus. Existe sob qualquer roupa e impede que a remoção de armaduras exponha o modelo anatômico.
2. `vestimentaInicial`: túnica e calças remendadas, pés descalços, sem defesa e sem bônus. É a roupa externa inicial, não ocupa slots de equipamento.
3. `equipamentos`: slots reais começam vazios. Peças conquistadas passam por cima da roupa ou substituem a parte coberta, conforme o tipo de item.

A camada base agora faz parte do perfil criado e da lista de campos persistidos pelo servidor. A validação rejeita alterações que a tornem removível, equipável ou que lhe atribuam defesa/bônus. A malha 3D específica de roupa íntima e as malhas 3D dos trapos ainda precisam ser produzidas/retargetadas; portanto, as bases anatômicas Innerscene não devem ser exibidas diretamente nem conectadas ao preview 3D até que as duas camadas de cobertura estejam prontas. A UI atual de criação ainda é formulário 2D e não deve ser descrita como preview 3D integrado.
