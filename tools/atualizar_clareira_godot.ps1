[CmdletBinding()]
param(
    [string]$ProjetoPrincipal = "C:\Users\user\Documents\AscensaoDoSoberano3D"
)

$ErrorActionPreference = "Stop"
$Branch = "feature/clareira-plato-cachoeiras"
$Repositorio = Split-Path -Parent $PSScriptRoot
$ArquivoRelativo = "projetos/AscensaoDoSoberano3D/scripts/3d/geografia_plato_clareira_3d.gd"
$Origem = Join-Path $Repositorio $ArquivoRelativo
$Destino = Join-Path $ProjetoPrincipal "scripts/3d/geografia_plato_clareira_3d.gd"
$ProjetoGodot = Join-Path $ProjetoPrincipal "project.godot"

if (-not (Test-Path (Join-Path $Repositorio ".git"))) {
    throw "Este atualizador precisa estar dentro do clone Git do repositorio."
}
if (-not (Test-Path $ProjetoGodot)) {
    throw "Projeto principal nao encontrado em: $ProjetoGodot. Informe -ProjetoPrincipal com a pasta correta."
}

Write-Host "Atualizando branch $Branch..." -ForegroundColor Cyan
git -C $Repositorio fetch origin $Branch
if ($LASTEXITCODE -ne 0) { throw "Falha no fetch do GitHub." }

git -C $Repositorio checkout $Branch
if ($LASTEXITCODE -ne 0) { throw "Falha ao selecionar a branch $Branch." }

git -C $Repositorio pull --ff-only origin $Branch
if ($LASTEXITCODE -ne 0) { throw "Falha no pull. Nenhum arquivo foi copiado." }

if (-not (Test-Path $Origem)) {
    throw "Arquivo de origem nao encontrado: $Origem"
}

$PastaDestino = Split-Path -Parent $Destino
if (-not (Test-Path $PastaDestino)) {
    throw "Pasta scripts/3d nao encontrada no projeto principal: $PastaDestino"
}

Copy-Item -LiteralPath $Origem -Destination $Destino -Force

$HashOrigem = (Get-FileHash -LiteralPath $Origem -Algorithm SHA256).Hash
$HashDestino = (Get-FileHash -LiteralPath $Destino -Algorithm SHA256).Hash
if ($HashOrigem -ne $HashDestino) {
    throw "Falha na verificacao SHA256. Confira os arquivos antes de executar o jogo."
}

Write-Host ""
Write-Host "ATUALIZACAO CONCLUIDA E VERIFICADA!" -ForegroundColor Green
Write-Host "Projeto Godot: $ProjetoGodot"
Write-Host "Arquivo: $Destino"
Write-Host "SHA256: $HashDestino"
Write-Host ""
Write-Host "Abra exatamente o project.godot acima no Godot 4.7.2."
