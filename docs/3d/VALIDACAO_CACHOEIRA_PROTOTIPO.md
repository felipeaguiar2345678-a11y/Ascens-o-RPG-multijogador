# Validação — primeira cachoeira da Clareira

**Branch:** `feature/clareira-plato-cachoeiras`  
**Estado:** implementação enviada para validação local no Godot; ainda não declarada testada.

## O que entrou nesta etapa

- Novo script `projetos/AscensaoDoSoberano3D/scripts/3d/geografia_plato_clareira_3d.gd`.
- Integração explícita no horizonte em `horizonte_clareira_3d.gd`.
- Uma cortina de água de prova no lado norte, com um véu secundário.
- Malhas procedurais leves, sem texturas externas, sem colisões e sem navegação.
- A altura superior da queda consulta a mesma função de altimetria usada pelo horizonte.

## Como atualizar a cópia local

A partir da pasta extraída do pacote, abrir PowerShell e executar:

```powershell
$branch = "feature/clareira-plato-cachoeiras"
$repo = Get-ChildItem $env:TEMP -Directory -Filter "AscensaoDoSoberano3D-git-*" |
    Sort-Object LastWriteTime -Descending |
    Select-Object -First 1

if (-not $repo) { throw "Clone temporario do publicador nao encontrado." }

git -C $repo.FullName fetch origin $branch
if ($LASTEXITCODE -ne 0) { throw "Falha ao buscar a branch." }

git -C $repo.FullName checkout $branch
if ($LASTEXITCODE -ne 0) { throw "Falha ao selecionar a branch." }

git -C $repo.FullName pull --ff-only origin $branch
if ($LASTEXITCODE -ne 0) { throw "Falha ao atualizar o clone." }

$origem = Join-Path $repo.FullName "projetos/AscensaoDoSoberano3D"
$destino = Join-Path $PWD "AscensaoDoSoberano3D"

if (-not (Test-Path (Join-Path $destino "project.godot"))) {
    throw "Abra o PowerShell na pasta do pacote que contem AscensaoDoSoberano3D."
}

$arquivos = @(
    "scripts/3d/geografia_plato_clareira_3d.gd",
    "scripts/3d/horizonte_clareira_3d.gd"
)

foreach ($arquivo in $arquivos) {
    $fonte = Join-Path $origem $arquivo
    $alvo = Join-Path $destino $arquivo
    $pasta = Split-Path $alvo -Parent
    New-Item -ItemType Directory -Force -Path $pasta | Out-Null
    Copy-Item -LiteralPath $fonte -Destination $alvo -Force
}

Write-Host "Scripts atualizados. Abra o projeto no Godot 4.7.2." -ForegroundColor Green
```

O script copia somente os dois arquivos alterados para a pasta extraída do pacote. Não substitui cenas, assets, configurações ou outros scripts.

## Verificação no Godot 4.7.2

1. Abrir `project.godot` no projeto atualizado.
2. Aguardar a importação e verificar a aba **Output** e **Debugger**.
3. Executar a cena principal normalmente.
4. Observar a vista norte da Clareira: a cortina deve surgir fora da borda jogável, centrada aproximadamente no lado norte.
5. Girar a câmera para confirmar que a malha não desaparece por causa de culling.
6. Caminhar até a borda norte: a colisão existente deve continuar bloqueando o personagem.
7. Confirmar que o terreno, spawn, riacho, vegetação e dimensão explorável continuam iguais.

## Critérios para aprovar ou corrigir

- Nenhum erro de parser ou recurso ausente.
- Cachoeira visível, sem cobrir a superfície caminhável.
- Topo da água acompanha a altimetria da borda.
- A queda não altera o movimento nem as colisões.
- Transparência aceitável no renderizador Mobile/Compatibility.
- Sem queda perceptível de desempenho.

## Limite desta entrega

Esta é uma prova geométrica estática. Ainda não inclui animação de fluxo, espuma de impacto, nuvens inferiores, escarpa rochosa completa ou as outras três laterais. Esses elementos só entram depois de revisar uma captura real do Godot.
