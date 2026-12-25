[CmdletBinding()]
param(
    [string]$ProjetoPrincipal = "C:/Users/user/Documents/AscensaoDoSoberano3D",
    [string]$GodotExe = ""
)

$ErrorActionPreference = "Stop"
$Cena = "res://scenes/3d/mundo_3d.tscn"

if (-not (Test-Path (Join-Path $ProjetoPrincipal "project.godot"))) {
    throw "Projeto Godot nao encontrado: $ProjetoPrincipal"
}

if ([string]::IsNullOrWhiteSpace($GodotExe)) {
    $cmd = Get-Command godot, godot4 -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { $GodotExe = $cmd.Source }
}
if ([string]::IsNullOrWhiteSpace($GodotExe)) {
    $candidatos = @(
        "$env:ProgramFiles/Godot/Godot_v4.7.2-stable_win64_console.exe",
        "$env:ProgramFiles/Godot/Godot_v4.7.2-stable_win64.exe",
        "$env:LOCALAPPDATA/Programs/Godot/Godot_v4.7.2-stable_win64_console.exe",
        "$env:LOCALAPPDATA/Programs/Godot/Godot_v4.7.2-stable_win64.exe"
    )
    $GodotExe = $candidatos | Where-Object { Test-Path $_ } | Select-Object -First 1
}
if ([string]::IsNullOrWhiteSpace($GodotExe) -or -not (Test-Path $GodotExe)) {
    throw "Godot nao localizado. Informe -GodotExe com o caminho do executavel Godot 4.7.2."
}

$PastaRelatorios = Join-Path $ProjetoPrincipal "_relatorios"
New-Item -ItemType Directory -Path $PastaRelatorios -Force | Out-Null
$Data = Get-Date -Format "yyyyMMdd-HHmmss"
$Log = Join-Path $PastaRelatorios "clareira-$Data-godot.log"
$Relatorio = Join-Path $PastaRelatorios "clareira-$Data-relatorio.txt"

Write-Host "Executavel: $GodotExe" -ForegroundColor Cyan
Write-Host "Cena isolada: $Cena" -ForegroundColor Cyan
Write-Host "A cena principal e o project.godot nao serao alterados." -ForegroundColor Yellow

$Argumentos = @("--headless", "--path", $ProjetoPrincipal, "--scene", $Cena, "--quit-after", "120", "--log-file", $Log)
$Processo = Start-Process -FilePath $GodotExe -ArgumentList $Argumentos -WorkingDirectory $ProjetoPrincipal -Wait -PassThru -NoNewWindow
$Conteudo = ""
if (Test-Path $Log) { $Conteudo = Get-Content -LiteralPath $Log -Raw }

$Erros = [regex]::Matches($Conteudo, '(?im)(SCRIPT ERROR|Parse Error|ERROR:|Failed to load)')
$CenaCarregada = $Conteudo -match [regex]::Escape("mundo_3d.tscn")
$Resultado = @(
    "ASCENSAO DO SOBERANO 3D - VALIDACAO DA CLAREIRA",
    "Data: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')",
    "Projeto: $ProjetoPrincipal",
    "Executavel: $GodotExe",
    "Cena: $Cena",
    "Codigo de saida: $($Processo.ExitCode)",
    "Referencia da cena no log: $CenaCarregada",
    "Ocorrencias de erro detectadas: $($Erros.Count)",
    "Log: $Log",
    "",
    "Este teste executa a cena em modo headless. Ele nao confirma a qualidade visual nem altera a cena principal."
)
Set-Content -LiteralPath $Relatorio -Value $Resultado -Encoding utf8

if ($Processo.ExitCode -ne 0 -or $Erros.Count -gt 0) {
    Write-Host "VALIDACAO COM ERROS. Abra os arquivos abaixo:" -ForegroundColor Red
    Write-Host $Log
    Write-Host $Relatorio
    exit 1
}
Write-Host "EXECUCAO HEADLESS FINALIZADA. Revise o log e o relatorio:" -ForegroundColor Green
Write-Host $Log
Write-Host $Relatorio
