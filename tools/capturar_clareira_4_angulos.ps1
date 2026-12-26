param(
 [string]$ProjetoPrincipal="C:\Users\user\Documents\AscensaoDoSoberano3D",
 [string]$GodotExe="C:\Users\user\Desktop\Godot_v4.7-stable_win64.exe",
 [int]$TempoEstabilizacao=7,
 [switch]$NaoEnviarGitHub
)
$ErrorActionPreference="Stop"
$Branch="capturas/clareira-inicial"
$Cena="res://scenes/3d/mundo_3d.tscn"
$Repo=Split-Path -Parent $PSScriptRoot
if (!(Test-Path (Join-Path $ProjetoPrincipal "project.godot"))) { throw "Projeto Godot nao encontrado." }
if (!(Test-Path $GodotExe)) { throw "Executavel Godot nao encontrado." }
if (!(Test-Path (Join-Path $Repo ".git"))) { throw "Clone Git nao encontrado." }
Add-Type -AssemblyName System.Drawing
if (-not ([System.Management.Automation.PSTypeName]'AscensaoCapture4').Type) {
 Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class AscensaoCapture4 {
 [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left,Top,Right,Bottom; }
 [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X,Y; }
 [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h,out RECT r);
 [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h,ref POINT p);
 [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
 [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h,int n);
 [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h,out uint p);
}
"@
}
$Pasta=Join-Path $Repo "_capturas"
New-Item -ItemType Directory -Force $Pasta | Out-Null
$Proc=Start-Process -FilePath $GodotExe -ArgumentList @("--path",$ProjetoPrincipal,"--scene",$Cena,"--windowed","--resolution","1600x900") -WorkingDirectory $ProjetoPrincipal -PassThru
try {
 $limite=(Get-Date).AddSeconds(45); $Janela=[IntPtr]::Zero
 do { $Proc.Refresh(); $Janela=[IntPtr]$Proc.MainWindowHandle; if($Janela -eq [IntPtr]::Zero){Start-Sleep -Milliseconds 500} } while($Janela -eq [IntPtr]::Zero -and (Get-Date)-lt $limite)
 if($Janela -eq [IntPtr]::Zero){throw "Janela Godot nao apareceu."}
 $pidJanela=[uint32]0; [void][AscensaoCapture4]::GetWindowThreadProcessId($Janela,[ref]$pidJanela)
 if($pidJanela -ne [uint32]$Proc.Id){throw "Janela nao pertence ao processo Godot."}
 [void][AscensaoCapture4]::ShowWindow($Janela,9); [void][AscensaoCapture4]::BringWindowToTop($Janela); [void][AscensaoCapture4]::SetForegroundWindow($Janela)
 $limite=(Get-Date).AddSeconds(12)
 while([AscensaoCapture4]::GetForegroundWindow() -ne $Janela -and (Get-Date)-lt $limite){[void][AscensaoCapture4]::BringWindowToTop($Janela);[void][AscensaoCapture4]::SetForegroundWindow($Janela);Start-Sleep -Milliseconds 300}
 if([AscensaoCapture4]::GetForegroundWindow() -ne $Janela){throw "Nao foi possivel focar o Godot."}
 Start-Sleep -Seconds $TempoEstabilizacao
 $r=New-Object AscensaoCapture4+RECT
 if(-not [AscensaoCapture4]::GetClientRect($Janela,[ref]$r)){throw "Falha ao obter viewport."}
 $w=$r.Right-$r.Left; $h=$r.Bottom-$r.Top
 if($w -lt 640 -or $h -lt 360){throw "Viewport pequeno: $($w)x$($h)."}
 $p=New-Object AscensaoCapture4+POINT; $p.X=0; $p.Y=0
 if(-not [AscensaoCapture4]::ClientToScreen($Janela,[ref]$p)){throw "Falha ao localizar viewport."}
 $cx=$p.X+[int]($w/2); $cy=$p.Y+[int]($h/2)
 $nomes=@("clareira-frente.png","clareira-lateral-direita.png","clareira-traseira.png","clareira-lateral-esquerda.png")
 for($i=0;$i -lt 4;$i++){
  if($i -gt 0){
   [void][AscensaoCapture4]::SetCursorPos($cx,$cy); Start-Sleep -Milliseconds 150
   [AscensaoCapture4]::mouse_event(0x0008,0,0,0,[UIntPtr]::Zero)
   [AscensaoCapture4]::mouse_event(0x0001,196,0,0,[UIntPtr]::Zero)
   [AscensaoCapture4]::mouse_event(0x0010,0,0,0,[UIntPtr]::Zero)
   Start-Sleep -Milliseconds 1200
  }
  if([AscensaoCapture4]::GetForegroundWindow() -ne $Janela){throw "Foco perdido durante captura."}
  $dest=Join-Path $Pasta $nomes[$i]; $bmp=New-Object System.Drawing.Bitmap($w,$h); $g=[System.Drawing.Graphics]::FromImage($bmp)
  try{$g.CopyFromScreen($p.X,$p.Y,0,0,$bmp.Size);$bmp.Save($dest,[System.Drawing.Imaging.ImageFormat]::Png)}finally{$g.Dispose();$bmp.Dispose()}
  $img=[System.Drawing.Bitmap]::FromFile($dest)
  try{
   $cores=New-Object 'System.Collections.Generic.HashSet[string]'
   for($y=0;$y -lt $img.Height;$y+=[Math]::Max(1,[int]($img.Height/18))){for($x=0;$x -lt $img.Width;$x+=[Math]::Max(1,[int]($img.Width/18))){[void]$cores.Add($img.GetPixel($x,$y).ToArgb().ToString())}}
   if($cores.Count -lt 12){throw "Imagem parece vazia: $($nomes[$i])."}
  }finally{$img.Dispose()}
  $f=Get-Item $dest; if($f.Length -lt 50000){throw "Arquivo muito pequeno: $($nomes[$i])."}
  Write-Host "OK $($nomes[$i]) | $($f.Length) bytes | $($w)x$($h)" -ForegroundColor Green
 }
 if(-not $NaoEnviarGitHub){
  & git -C $Repo add -- "_capturas/clareira-frente.png" "_capturas/clareira-lateral-direita.png" "_capturas/clareira-traseira.png" "_capturas/clareira-lateral-esquerda.png"
  if($LASTEXITCODE -ne 0){throw "Falha ao adicionar imagens."}
  & git -C $Repo commit -m "Captura quatro perspectivas da Clareira Inicial"
  if($LASTEXITCODE -ne 0){throw "Falha no commit; verifique se ja existem alteracoes iguais."}
  & git -C $Repo push origin "HEAD:refs/heads/$Branch"
  if($LASTEXITCODE -ne 0){throw "Commit criado, mas push falhou."}
  Write-Host "QUATRO CAPTURAS ENVIADAS: $Branch" -ForegroundColor Green
 }else{Write-Host "Capturas salvas localmente; envio desativado." -ForegroundColor Yellow}
} finally {if($Proc -and -not $Proc.HasExited){Stop-Process -Id $Proc.Id -Force}}
