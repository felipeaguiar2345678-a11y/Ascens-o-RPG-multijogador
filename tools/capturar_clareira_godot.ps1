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
if (-not ([System.Management.Automation.PSTypeName]'AscensaoWin32V4').Type) {
    Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public static class AscensaoWin32V4 {
    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }
    [StructLayout(LayoutKind.Sequential)]
    public struct POINT { public int X; public int Y; }
    public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);
    [DllImport("user32.dll")] public static extern bool EnumWindows(EnumWindowsProc callback, IntPtr lParam);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint processId);
    [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr hWnd, StringBuilder text, int count);
    [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr hWnd, out RECT rect);
    [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr hWnd, ref POINT point);
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
    public static IntPtr FindVisibleWindow(uint targetPid) {
        IntPtr found = IntPtr.Zero;
        long bestArea = 0;
        EnumWindows(delegate(IntPtr hWnd, IntPtr lParam) {
            uint pid;
            GetWindowThreadProcessId(hWnd, out pid);
            if (pid == targetPid && IsWindowVisible(hWnd)) {
                RECT r;
                if (GetClientRect(hWnd, out r)) {
                    long w = r.Right - r.Left;
                    long h = r.Bottom - r.Top;
                    long area = w * h;
                    // Ignore console/auxiliary/initializing windows; prefer the largest real viewport.
                    if (w >= 320 && h >= 240 && area > bestArea) {
                        bestArea = area;
                        found = hWnd;
                    }
                }
            }
            return true;
        }, IntPtr.Zero);
        return found;
    }
    public static string GetTitle(IntPtr hWnd) {
        StringBuilder b = new StringBuilder(512);
        GetWindowText(hWnd, b, b.Capacity);
        return b.ToString();
    }
}
"@
}
Write-Host "Abrindo a Clareira Inicial para captura..." -ForegroundColor Cyan
$Processo = Start-Process -FilePath $GodotExe -ArgumentList @("--path", $ProjetoPrincipal, "--scene", $Cena, "--windowed", "--resolution", "1600x900") -WorkingDirectory $ProjetoPrincipal -PassThru
$Limite = (Get-Date).AddSeconds(45)
$Janela = [IntPtr]::Zero
do {
    # Usa o handle principal informado pelo proprio processo Godot.
    # Isso evita selecionar janelas auxiliares ou handles transitorios via EnumWindows.
    $Processo.Refresh()
    $Janela = [IntPtr]$Processo.MainWindowHandle
    if ($Janela -eq [IntPtr]::Zero) { Start-Sleep -Milliseconds 500 }
} while ($Janela -eq [IntPtr]::Zero -and (Get-Date) -lt $Limite)
if ($Janela -eq [IntPtr]::Zero) {
    throw "O processo Godot (PID $($Processo.Id)) nao disponibilizou MainWindowHandle em 45 segundos. A captura foi cancelada."
}
$TituloJanela = [AscensaoWin32V4]::GetTitle($Janela)
$DonoJanela = [uint32]0
[void][AscensaoWin32V4]::GetWindowThreadProcessId($Janela, [ref]$DonoJanela)
if ($DonoJanela -ne [uint32]$Processo.Id) {
    throw "A janela localizada nao pertence ao processo Godot. Captura cancelada."
}
Write-Host "Janela Godot identificada: $TituloJanela (PID $DonoJanela)" -ForegroundColor Green
[void][AscensaoWin32V4]::ShowWindow($Janela, 9)
[void][AscensaoWin32V4]::BringWindowToTop($Janela)
[void][AscensaoWin32V4]::SetForegroundWindow($Janela)

# Confirma que a janela ativa e exatamente a janela pertencente ao processo Godot.
$LimiteFoco = (Get-Date).AddSeconds(12)
while ([AscensaoWin32V4]::GetForegroundWindow() -ne $Janela -and (Get-Date) -lt $LimiteFoco) {
    [void][AscensaoWin32V4]::BringWindowToTop($Janela)
    [void][AscensaoWin32V4]::SetForegroundWindow($Janela)
    Start-Sleep -Milliseconds 400
}
if ([AscensaoWin32V4]::GetForegroundWindow() -ne $Janela) {
    throw "O Windows nao trouxe a janela real do Godot para primeiro plano. Nenhuma captura foi enviada."
}
Start-Sleep -Seconds $TempoEstabilizacao

# Aguarda a viewport real do jogo adquirir dimensoes validas; nunca captura janela 0x0.
$LimiteViewport = (Get-Date).AddSeconds(20)
$Cliente = New-Object AscensaoWin32V4+RECT
do {
    if (-not [AscensaoWin32V4]::GetClientRect($Janela, [ref]$Cliente)) {
        Start-Sleep -Milliseconds 500
        continue
    }
    $Largura = $Cliente.Right - $Cliente.Left
    $Altura = $Cliente.Bottom - $Cliente.Top
    if ($Largura -ge 320 -and $Altura -ge 240) { break }
    Start-Sleep -Milliseconds 500
} while ((Get-Date) -lt $LimiteViewport)
if ($Largura -lt 320 -or $Altura -lt 240) {
    throw "A janela principal do Godot nao apresentou viewport valida apos 20 segundos. Captura cancelada."
}

# Captura somente a area cliente do Godot, sem barra de titulo nem pixels de janelas vizinhas.
$Cliente = New-Object AscensaoWin32V4+RECT
if (-not [AscensaoWin32V4]::GetClientRect($Janela, [ref]$Cliente)) { throw "Nao foi possivel obter a area cliente do Godot." }
$Ponto = New-Object AscensaoWin32V4+POINT
$Ponto.X = 0
$Ponto.Y = 0
if (-not [AscensaoWin32V4]::ClientToScreen($Janela, [ref]$Ponto)) { throw "Nao foi possivel converter as coordenadas da janela." }
$Largura = $Cliente.Right - $Cliente.Left
$Altura = $Cliente.Bottom - $Cliente.Top
if ($Largura -lt 320 -or $Altura -lt 240) { throw "A area cliente retornou dimensoes invalidas: $($Largura)x$($Altura)" }

$Bitmap = New-Object System.Drawing.Bitmap($Largura, $Altura)
$Graphics = [System.Drawing.Graphics]::FromImage($Bitmap)
try {
    $Graphics.CopyFromScreen($Ponto.X, $Ponto.Y, 0, 0, $Bitmap.Size)
    $Bitmap.Save($Captura, [System.Drawing.Imaging.ImageFormat]::Png)
}
finally { $Graphics.Dispose(); $Bitmap.Dispose() }

$Info = Get-Item $Captura
if ($Info.Length -lt 50000) { throw "Captura suspeita: arquivo muito pequeno ($($Info.Length) bytes)." }

# Valida dimensoes, diversidade de pixels e que a captura nao contenha grandes faixas pretas.
$Imagem = [System.Drawing.Bitmap]::FromFile($Captura)
try {
    if ($Imagem.Width -lt 320 -or $Imagem.Height -lt 240) { throw "PNG gerado com dimensoes invalidas." }
    $Cores = New-Object 'System.Collections.Generic.HashSet[string]'
    for ($Y = 0; $Y -lt $Imagem.Height; $Y += [Math]::Max(1, [int]($Imagem.Height / 16))) {
        for ($X = 0; $X -lt $Imagem.Width; $X += [Math]::Max(1, [int]($Imagem.Width / 16))) {
            [void]$Cores.Add($Imagem.GetPixel($X, $Y).ToArgb().ToString())
        }
    }
    if ($Cores.Count -lt 8) { throw "Captura parece vazia ou quase toda uniforme: apenas $($Cores.Count) cores amostradas." }
}
finally { $Imagem.Dispose() }

$Hash = (Get-FileHash -LiteralPath $Captura -Algorithm SHA256).Hash
Write-Host "CAPTURA GERADA E VALIDADA: $Captura" -ForegroundColor Green
Write-Host "Area cliente: $($Largura)x$($Altura) | Bytes: $($Info.Length) | Cores amostradas: $($Cores.Count) | SHA256: $Hash"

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
