[CmdletBinding()]
param(
    [string]$ProjetoPrincipal = "C:\Users\user\Documents\AscensaoDoSoberano3D",
    [string]$GodotExe = "C:\Users\user\Desktop\Godot_v4.7-stable_win64.exe",
    [int]$TempoEstabilizacao = 6,
    [switch]$NaoEnviarGitHub
)
$ErrorActionPreference = "Stop"
$Branch = "capturas/clareira-inicial"
$Cena = "res://scenes/3d/mundo_3d.tscn"
$Repositorio = Split-Path -Parent $PSScriptRoot
if (-not (Test-Path (Join-Path $ProjetoPrincipal "project.godot"))) { throw "Projeto Godot nao encontrado: $ProjetoPrincipal" }
if (-not (Test-Path $GodotExe)) { throw "Executavel Godot nao encontrado: $GodotExe" }
if (-not (Test-Path (Join-Path $Repositorio ".git"))) { throw "Raiz Git nao encontrada: $Repositorio" }

$PastaCapturas = Join-Path $Repositorio "_capturas"
New-Item -ItemType Directory -Path $PastaCapturas -Force | Out-Null
$Captura = Join-Path $PastaCapturas "clareira-atual.png"
Add-Type -AssemblyName System.Drawing
if (-not ([System.Management.Automation.PSTypeName]'AscensaoWin32').Type) {
    Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class AscensaoWin32 {
    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
}
"@
}
Write-Host "Abrindo a Clareira Inicial para captura..." -ForegroundColor Cyan
$Processo = Start-Process -FilePath $GodotExe -ArgumentList @("--path", $ProjetoPrincipal, "--scene", $Cena, "--windowed", "--resolution", "1600x900") -WorkingDirectory $ProjetoPrincipal -PassThru
$Limite = (Get-Date).AddSeconds(30)
do {
    Start-Sleep -Milliseconds 500
    $Processo.Refresh()
} while ($Processo.MainWindowHandle -eq 0 -and (Get-Date) -lt $Limite)
if ($Processo.MainWindowHandle -eq 0) { throw "A janela do Godot nao apareceu em 30 segundos. Processo: $($Processo.Id)" }

[void][AscensaoWin32]::ShowWindow($Processo.MainWindowHandle, 9)
[void][AscensaoWin32]::SetForegroundWindow($Processo.MainWindowHandle)
Start-Sleep -Seconds $TempoEstabilizacao
$Rect = New-Object AscensaoWin32+RECT
if (-not [AscensaoWin32]::GetWindowRect($Processo.MainWindowHandle, [ref]$Rect)) { throw "Nao foi possivel obter os limites da janela do Godot." }
$Largura = $Rect.Right - $Rect.Left
$Altura = $Rect.Bottom - $Rect.Top
if ($Largura -lt 320 -or $Altura -lt 240) { throw "A janela retornou dimensoes invalidas: $($Largura)x$($Altura)" }

$Bitmap = New-Object System.Drawing.Bitmap($Largura, $Altura)
$Graphics = [System.Drawing.Graphics]::FromImage($Bitmap)
try {
    $Graphics.CopyFromScreen($Rect.Left, $Rect.Top, 0, 0, $Bitmap.Size)
    $Bitmap.Save($Captura, [System.Drawing.Imaging.ImageFormat]::Png)
}
finally { $Graphics.Dispose(); $Bitmap.Dispose() }

$Info = Get-Item $Captura
if ($Info.Length -lt 50000) { throw "Captura suspeita: arquivo muito pequeno ($($Info.Length) bytes)." }

# Reabre o PNG e verifica dimensoes e variacao de pixels para evitar enviar tela vazia/preta.
$Imagem = [System.Drawing.Bitmap]::FromFile($Captura)
try {
    if ($Imagem.Width -lt 320 -or $Imagem.Height -lt 240) { throw "PNG gerado com dimensoes invalidas." }
    $Cores = New-Object 'System.Collections.Generic.HashSet[string]'
    for ($Y = 0; $Y -lt $Imagem.Height; $Y += [Math]::Max(1, [int]($Imagem.Height / 12))) {
        for ($X = 0; $X -lt $Imagem.Width; $X += [Math]::Max(1, [int]($Imagem.Width / 12))) {
            [void]$Cores.Add($Imagem.GetPixel($X, $Y).ToArgb().ToString())
        }
    }
    if ($Cores.Count -lt 8) { throw "Captura parece vazia ou quase toda uniforme: apenas $($Cores.Count) cores amostradas." }
}
finally { $Imagem.Dispose() }

$Hash = (Get-FileHash -LiteralPath $Captura -Algorithm SHA256).Hash
Write-Host "CAPTURA GERADA E VALIDADA: $Captura" -ForegroundColor Green
Write-Host "Dimensoes: $($Largura)x$($Altura) | Bytes: $($Info.Length) | Cores amostradas: $($Cores.Count) | SHA256: $Hash"

if (-not $NaoEnviarGitHub) {
    Write-Host "Enviando captura para a branch isolada $Branch..." -ForegroundColor Cyan
    & git -C $Repositorio add -- "_capturas/clareira-atual.png"
    if ($LASTEXITCODE -ne 0) { throw "Falha ao adicionar a captura ao Git." }
    & git -C $Repositorio diff --cached --quiet
    if ($LASTEXITCODE -eq 0) {
        Write-Host "A captura e identica a versao ja registrada; nenhum commit necessario." -ForegroundColor Yellow
    } else {
        & git -C $Repositorio commit -m "Captura visual automatica da Clareira Inicial"
        if ($LASTEXITCODE -ne 0) { throw "Falha ao criar commit da captura." }
        & git -C $Repositorio push --force origin "HEAD:refs/heads/$Branch"
        if ($LASTEXITCODE -ne 0) { throw "Commit criado, mas o envio ao GitHub falhou. Execute git push novamente." }
        Write-Host "CAPTURA ENVIADA AO GITHUB!" -ForegroundColor Green
    }
} else {
    Write-Host "Modo local: captura nao enviada ao GitHub (-NaoEnviarGitHub)." -ForegroundColor Yellow
}
Write-Host "Pronto. A captura esta disponivel para analise automatizada." -ForegroundColor Green
