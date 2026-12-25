[CmdletBinding()]
param(
    [string]$ProjetoPrincipal = "C:\Users\user\Documents\AscensaoDoSoberano3D"
)

$ErrorActionPreference = "Stop"
$Branch = "fix/clareira-cachoeira-na-borda"
$Repositorio = Split-Path -Parent $PSScriptRoot
$ArquivosRelativos = @(
    "projetos/AscensaoDoSoberano3D/scripts/3d/geografia_plato_clareira_3d.gd",
    "projetos/AscensaoDoSoberano3D/scripts/3d/horizonte_clareira_3d.gd",
    "projetos/AscensaoDoSoberano3D/scripts/3d/mundo_3d.gd",
    "tools/validar_clareira_godot.ps1",
    "projetos/AscensaoDoSoberano3D/tools/inspecionar_clareira.gd"
)
$Arquivos = @(
    @{ Relativo = $ArquivosRelativos[0]; Destino = (Join-Path $ProjetoPrincipal "scripts/3d/geografia_plato_clareira_3d.gd") },
    @{ Relativo = $ArquivosRelativos[1]; Destino = (Join-Path $ProjetoPrincipal "scripts/3d/horizonte_clareira_3d.gd") },
    @{ Relativo = $ArquivosRelativos[2]; Destino = (Join-Path $ProjetoPrincipal "scripts/3d/mundo_3d.gd") },
    @{ Relativo = $ArquivosRelativos[3]; Destino = (Join-Path $ProjetoPrincipal "tools/validar_clareira_godot.ps1") },
    @{ Relativo = $ArquivosRelativos[4]; Destino = (Join-Path $ProjetoPrincipal "tools/inspecionar_clareira.gd") }
)
$ProjetoGodot = Join-Path $ProjetoPrincipal "project.godot"
$ReferenciaRemota = "refs/remotes/origin/$Branch"
$Refspec = "+refs/heads/" + $Branch + ":" + $ReferenciaRemota

if (-not (Test-Path (Join-Path $Repositorio ".git"))) { throw "Raiz Git nao encontrada em: $Repositorio" }
if (-not (Test-Path $ProjetoGodot)) { throw "Projeto principal nao encontrado em: $ProjetoGodot. Informe -ProjetoPrincipal com a pasta correta." }

Write-Host "Atualizando branch $Branch..." -ForegroundColor Cyan

# Busca explicitamente a branch remota e grava a referencia local origin/...
& git -C $Repositorio fetch --no-tags origin $Refspec
if ($LASTEXITCODE -ne 0) { throw "Falha ao buscar a branch no GitHub." }

# Confirma que a referencia remota foi realmente criada/atualizada.
& git -C $Repositorio rev-parse --verify "$ReferenciaRemota^{commit}" *> $null
if ($LASTEXITCODE -ne 0) { throw "A referencia remota $ReferenciaRemota nao foi criada pelo fetch." }

# Recria a branch local diretamente a partir da referencia remota.
& git -C $Repositorio checkout -B $Branch $ReferenciaRemota
if ($LASTEXITCODE -ne 0) { throw "Falha ao criar/atualizar a branch local $Branch." }

# O rastreamento upstream nao e necessario: o fetch usa refspec explicito,
# e o checkout acima usa diretamente refs/remotes/origin/$Branch.
# Isso tambem evita falhas em clones com referencias remotas nao convencionais.

foreach ($Arquivo in $Arquivos) {
    $Origem = Join-Path $Repositorio $Arquivo.Relativo
    $Destino = $Arquivo.Destino
    if (-not (Test-Path $Origem)) { throw "Arquivo de origem nao encontrado: $Origem" }
    $PastaDestino = Split-Path -Parent $Destino
    if (-not (Test-Path $PastaDestino)) { New-Item -ItemType Directory -Path $PastaDestino -Force | Out-Null }

    Copy-Item -LiteralPath $Origem -Destination $Destino -Force
    $HashOrigem = (Get-FileHash -LiteralPath $Origem -Algorithm SHA256).Hash
    $HashDestino = (Get-FileHash -LiteralPath $Destino -Algorithm SHA256).Hash
    if ($HashOrigem -ne $HashDestino) { throw "Falha na verificacao SHA256 para $Destino." }

    Write-Host "Verificado: $Destino" -ForegroundColor Green
    Write-Host "SHA256: $HashDestino"
}

Write-Host ""
Write-Host "ATUALIZACAO CONCLUIDA E VERIFICADA!" -ForegroundColor Green
Write-Host "Projeto Godot: $ProjetoGodot"
Write-Host "Arquivos atualizados: $($Arquivos.Count)"
Write-Host ""
Write-Host "Abra exatamente o project.godot acima no Godot 4.7.2."
