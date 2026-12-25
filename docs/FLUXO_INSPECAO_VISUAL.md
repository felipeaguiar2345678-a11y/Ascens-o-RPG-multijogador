# Fluxo de inspeção visual automatizada

## Objetivo
Gerar uma captura PNG real da cena 3D do Godot no Windows e disponibilizá-la para análise pelo ChatGPT sem gravação manual de tela.

## Pré-requisitos
- Clone local do repositório com a branch `feature/clareira-plato-cachoeiras`.
- Projeto Godot em `C:\Users\user\Documents\AscensaoDoSoberano3D`.
- Executável em `C:\Users\user\Desktop\Godot_v4.7-stable_win64.exe`.
- Git autenticado para enviar a captura.

## Execução
Na raiz do clone local do repositório, execute:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
git fetch origin feature/clareira-plato-cachoeiras
git checkout feature/clareira-plato-cachoeiras
git pull --ff-only origin feature/clareira-plato-cachoeiras
.\tools\capturar_clareira_godot.ps1
```

O script abre `res://scenes/3d/mundo_3d.tscn` em uma janela de 1600×900, aguarda a estabilização, captura a janela, reabre o PNG para verificar dimensões e diversidade básica de pixels, calcula SHA-256 e envia a imagem para a branch isolada `capturas/clareira-inicial`.

## Resultado esperado
- Arquivo local: `_capturas/clareira-atual.png` na raiz do clone.
- Arquivo remoto: `_capturas/clareira-atual.png` na branch `capturas/clareira-inicial`.
- A branch de desenvolvimento não recebe commits de captura.

## Recuperação para análise
Depois do envio, o agente coordenador deve buscar o arquivo PNG da branch `capturas/clareira-inicial` em formato base64, decodificá-lo como imagem e inspecionar a cena. Não usar apenas o nome do arquivo como evidência: confirmar que o conteúdo é uma imagem válida.

## Limitações conhecidas
- A captura usa a tela visível do Windows (`CopyFromScreen`); o Godot precisa estar visível e não coberto por outra janela.
- O teste de cores é uma verificação simples contra imagens vazias, não uma avaliação de qualidade artística.
- A primeira versão captura um único enquadramento. Capturas de múltiplos ângulos e comparações lado a lado serão uma etapa posterior.
- O script ainda precisa ser executado no Windows do usuário; até esse teste, o fluxo não deve ser considerado operacional.
