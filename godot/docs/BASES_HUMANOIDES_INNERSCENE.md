# Bases humanoides neutras — Innerscene

## Arquivos instalados

- `base_masculina.glb`
- `base_feminina.glb`

Origem: Innerscene 3D Parts Library, adaptadas de MakeHuman CC0 assets.
Licença declarada pela origem: CC0 1.0 Universal (domínio público).
Os arquivos originais foram preservados sem alteração.

## Características verificadas na importação

| Propriedade | Masculina | Feminina |
|---|---:|---:|
| Tamanho | 4.498.248 bytes | 4.497.424 bytes |
| Nós glTF | 166 | 166 |
| Malhas | 2 | 2 |
| Esqueletos | 1 | 1 |
| Ossos/juntas | 163 | 163 |
| Triângulos aproximados (fonte) | 109 mil | 109 mil |

Os GLBs usam metros, têm pose A, skin weights e malha anatômica neutra.
Consulte `manifest.json` e `SHA256SUMS.txt` para hashes e dados completos.

## Regra de uso em Ascensão do Soberano

Estas são bases anatômicas de desenvolvimento, sem cabelo ou vestimenta. **Não podem ser exibidas diretamente no jogo.** A camada visual inicial deve cobrir o corpo com a túnica e as calças de trapos definidas pelo projeto. A vestimenta deve ser uma malha 3D separada, ajustada à anatomia, sem defesa nem bônus de equipamento.

Armaduras, botas, armas e acessórios permanecem ausentes até serem obtidos pelo jogador. Não substituir nem apagar os modelos Quaternius já importados; ambos os conjuntos ficam preservados como fontes alternativas para comparação e retargeting.

## Próxima validação

- Importação e instanciação no Godot 4.7.2.
- Retargeting das bibliotecas UAL1/UAL2 para o rig de 163 ossos.
- Modelagem e skinning das peças 3D de trapos.
- Revisão visual em tela de celular e ajuste de LOD/otimização.
- Só então ligar a base ao criador e ao personagem do mundo.
