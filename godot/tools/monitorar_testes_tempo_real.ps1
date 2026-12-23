param(
    [string]$Godot = "godot",
    [string]$ProjectPath = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path,
    [int]$DebounceSeconds = 2,
    [int]$PollMilliseconds = 1000
)

$ErrorActionPreference = "Stop"
$ProjectPath = (Resolve-Path $ProjectPath).Path
$WatchPaths = @(
    (Join-Path $ProjectPath "scripts"),
    (Join-Path $ProjectPath "tests")
) | Where-Object { Test-Path $_ }

if ($WatchPaths.Count -eq 0) {
    throw "Não encontrei as pastas scripts ou tests em: $ProjectPath"
}

$GodotCommand = Get-Command $Godot -ErrorAction SilentlyContinue
if (-not $GodotCommand -and -not (Test-Path $Godot)) {
    throw "Godot não encontrado. Passe -Godot com o caminho do executável ou adicione-o ao PATH."
}

function Get-TestSnapshot {
    $snapshot = @{}
    foreach ($root in $WatchPaths) {
        Get-ChildItem -LiteralPath $root -Filter "*.gd" -File -Recurse |
            Where-Object { $_.FullName -notmatch '[\\/]\.godot[\\/]' } |
            ForEach-Object {
                $snapshot[$_.FullName] = "$($_.Length):$($_.LastWriteTimeUtc.Ticks)"
            }
    }
    return $snapshot
}

function Invoke-GodotTests {
    Write-Host ""
    Write-Host "==================================================" -ForegroundColor Cyan
    Write-Host "ASCENSÃO — TESTES AUTOMÁTICOS" -ForegroundColor Cyan
    Write-Host "Projeto: $ProjectPath"
    Write-Host "Início:  $(Get-Date -Format 'HH:mm:ss')"
    Write-Host "==================================================" -ForegroundColor Cyan

    $failed = $false
    $tests = Get-ChildItem -LiteralPath (Join-Path $ProjectPath "tests") -Filter "teste_*.gd" -File |
        Sort-Object Name

    if (-not $tests) {
        Write-Host "Nenhum teste teste_*.gd encontrado." -ForegroundColor Red
        return $false
    }

    foreach ($test in $tests) {
        if ($test.Name -in @("teste_lease_renovacao.gd", "teste_camera_piloto_clareira_3d.gd")) {
            continue
        }

        Write-Host "Executando $($test.Name)..." -ForegroundColor Yellow
        $relative = "res://tests/$($test.Name)"
        $output = & $Godot --headless --path $ProjectPath --script $relative 2>&1
        $exitCode = $LASTEXITCODE
        $output | ForEach-Object { Write-Host "$_" }

        $joined = ($output | Out-String)
        if ($exitCode -ne 0 -or $joined -match 'SCRIPT ERROR:|Parse Error:|Compile Error:|ERROR: Failed to (load|create|instantiate)') {
            Write-Host "FALHOU: $($test.Name)" -ForegroundColor Red
            $failed = $true
            break
        }
        Write-Host "OK: $($test.Name)" -ForegroundColor Green
    }

    if (-not $failed) {
        Write-Host "SUÍTE CONCLUÍDA: testes compatíveis com --script passaram." -ForegroundColor Green
    } else {
        Write-Host "SUÍTE INTERROMPIDA: corrija o primeiro erro acima." -ForegroundColor Red
    }
    return (-not $failed)
}

Write-Host "Monitorando alterações .gd em:" -ForegroundColor Cyan
$WatchPaths | ForEach-Object { Write-Host " - $_" }
Write-Host "Salve um script para disparar a suíte. Ctrl+C encerra."
Write-Host "A primeira execução acontece somente após uma alteração."

$previous = Get-TestSnapshot
$pendingSince = $null

while ($true) {
    Start-Sleep -Milliseconds $PollMilliseconds
    $current = Get-TestSnapshot
    $changed = $false

    if ($previous.Count -ne $current.Count) {
        $changed = $true
    } else {
        foreach ($key in $current.Keys) {
            if (-not $previous.ContainsKey($key) -or $previous[$key] -ne $current[$key]) {
                $changed = $true
                break
            }
        }
    }

    if ($changed) {
        $previous = $current
        $pendingSince = Get-Date
        Write-Host "Alteração detectada; aguardando o salvamento terminar..." -ForegroundColor DarkCyan
        continue
    }

    if ($null -ne $pendingSince -and ((Get-Date) - $pendingSince).TotalSeconds -ge $DebounceSeconds) {
        $pendingSince = $null
        Invoke-GodotTests | Out-Null
        $previous = Get-TestSnapshot
    }
}
