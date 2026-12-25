param(
    [switch]$Simular
)

$ErrorActionPreference = "Stop"
$raiz = $PSScriptRoot
$projeto = Join-Path $raiz "project.godot"
$origem = Join-Path $raiz "Atualizacao\arquivos"

if (-not (Test-Path -LiteralPath $projeto -PathType Leaf)) {
    Write-Host "ERRO: project.godot nao foi encontrado." -ForegroundColor Red
    Write-Host "Extraia este atualizador na raiz do projeto AscensaoDoSoberano3D."
    Read-Host "Pressione Enter para sair"
    exit 1
}
if (-not (Test-Path -LiteralPath $origem -PathType Container)) {
    Write-Host "ERRO: pasta Atualizacao\arquivos nao encontrada." -ForegroundColor Red
    Read-Host "Pressione Enter para sair"
    exit 1
}

$arquivos = @(Get-ChildItem -LiteralPath $origem -File -Recurse)
if ($arquivos.Count -eq 0) {
    Write-Host "Nenhum arquivo de atualizacao encontrado." -ForegroundColor Yellow
    Write-Host "Coloque os arquivos novos dentro de Atualizacao\arquivos, mantendo suas pastas."
    Read-Host "Pressione Enter para sair"
    exit 0
}

$agora = Get-Date -Format "yyyyMMdd_HHmmss"
$backup = Join-Path $raiz "Backups\Atualizacao_$agora"
$logDir = Join-Path $raiz "logs"
$log = Join-Path $logDir "atualizador_$agora.txt"

Write-Host ""
Write-Host "ATUALIZADOR - ASCENSAO DO SOBERANO 3D" -ForegroundColor Cyan
Write-Host "Projeto: $raiz"
Write-Host "Arquivos encontrados: $($arquivos.Count)"
Write-Host ""

foreach ($arquivo in $arquivos) {
    $relativo = $arquivo.FullName.Substring($origem.Length).TrimStart('\','/')
    $destino = Join-Path $raiz $relativo
    if (-not $destino.StartsWith($raiz, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Caminho inseguro detectado: $relativo"
    }
    if (Test-Path -LiteralPath $destino -PathType Leaf) {
        Write-Host "[SUBSTITUI] $relativo" -ForegroundColor Yellow
    } else {
        Write-Host "[NOVO]      $relativo" -ForegroundColor Green
    }
}

if ($Simular) {
    Write-Host "`nSIMULACAO: nenhum arquivo foi alterado." -ForegroundColor Cyan
    exit 0
}

Write-Host ""
Write-Host "Antes de substituir, arquivos existentes serao copiados para:"
Write-Host $backup
$confirmacao = Read-Host "Digite APLICAR para continuar"
if ($confirmacao -cne "APLICAR") {
    Write-Host "Cancelado. Nenhum arquivo foi alterado." -ForegroundColor Yellow
    exit 0
}

New-Item -ItemType Directory -Force -Path $backup | Out-Null
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
$registro = New-Object System.Collections.Generic.List[string]
$registro.Add("Atualizacao: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
$registro.Add("Projeto: $raiz")

foreach ($arquivo in $arquivos) {
    $relativo = $arquivo.FullName.Substring($origem.Length).TrimStart('\','/')
    $destino = Join-Path $raiz $relativo
    $pastaDestino = Split-Path -Parent $destino
    New-Item -ItemType Directory -Force -Path $pastaDestino | Out-Null

    if (Test-Path -LiteralPath $destino -PathType Leaf) {
        $copiaBackup = Join-Path $backup $relativo
        $pastaBackup = Split-Path -Parent $copiaBackup
        New-Item -ItemType Directory -Force -Path $pastaBackup | Out-Null
        Copy-Item -LiteralPath $destino -Destination $copiaBackup
        $registro.Add("BACKUP: $relativo")
    }

    Copy-Item -LiteralPath $arquivo.FullName -Destination $destino -Force
    $registro.Add("APLICADO: $relativo")
}

$registro | Set-Content -LiteralPath $log -Encoding UTF8
Write-Host ""
Write-Host "Atualizacao aplicada com sucesso." -ForegroundColor Green
Write-Host "Backup: $backup"
Write-Host "Registro: $log"
Write-Host "Os arquivos antigos nao incluidos na atualizacao foram preservados."
Read-Host "Pressione Enter para fechar"
