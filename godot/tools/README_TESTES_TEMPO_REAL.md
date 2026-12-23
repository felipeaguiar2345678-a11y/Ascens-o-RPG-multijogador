# Testes Godot em tempo real (Windows)

Este monitor observa arquivos `.gd` em `godot/scripts` e `godot/tests`.
Quando um arquivo é criado, alterado ou removido, aguarda o intervalo de debounce
e executa a suíte local de testes compatíveis com `--script`.

## Pré-requisitos

- Windows com PowerShell 5.1 ou PowerShell 7.
- Godot 4.7.2 instalado.
- Repositório clonado e atualizado localmente.

## Como iniciar

Abra o PowerShell na raiz do repositório e execute:

```powershell
powershell -ExecutionPolicy Bypass -File .\godot\tools\monitorar_testes_tempo_real.ps1
```

Se o executável não estiver no PATH, informe o caminho completo:

```powershell
powershell -ExecutionPolicy Bypass -File .\godot\tools\monitorar_testes_tempo_real.ps1 -Godot "C:\Caminho\Godot_v4.7.2-stable_win64.exe"
```

O projeto é detectado automaticamente a partir da localização do próprio script.
Para encerrar o monitor, pressione `Ctrl+C`.

## Comportamento e limites

- O monitor não faz `git pull`, `git push`, não altera arquivos e não publica nada.
- Ele só executa testes depois de detectar uma alteração local; não faz uma execução
  inicial automática.
- Cada alteração dispara novamente a suíte de testes `teste_*.gd` compatível com
  execução por script, seguindo as exclusões documentadas no workflow de CI.
- Testes que dependem de cenas específicas continuam cobertos pelo GitHub Actions.
- O Godot Editor normalmente detecta arquivos externos salvos no disco. Se estiver
  aberto e não atualizar a árvore de arquivos imediatamente, use **Project > Reload
  Current Project** ou reabra o projeto; o monitor de testes é independente do editor.

## Fluxo recomendado

1. Atualize a cópia local com GitHub Desktop ou `git pull` quando não houver alterações
   locais pendentes.
2. Abra o projeto `godot/project.godot` no Godot.
3. Inicie o monitor em um terminal separado.
4. Edite e salve scripts; os testes serão executados automaticamente.
5. Envie suas alterações ao GitHub para a validação completa na nuvem.

Não configure sincronização remota automática enquanto estiver editando: isso pode
substituir arquivos locais ou gerar conflitos.
