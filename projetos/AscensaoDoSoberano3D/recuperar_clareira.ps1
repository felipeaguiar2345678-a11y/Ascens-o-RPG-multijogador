$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$Repo = 'felipeaguiar2345678-a11y/Ascens-o-RPG-multijogador'
$Commit = 'cb9124bdf17727795b55e94611712a397325a305'
$BaseUrl = "https://raw.githubusercontent.com/$Repo/$Commit"
$Root = $PSScriptRoot
$DestinationRoot = Join-Path $Root 'Atualizacao\arquivos'
$Manifest = Join-Path $Root 'MANIFESTO_RECUPERACAO_CLAREIRA.txt'
$Files = @(
    'godot/scripts/3d/mundo_3d.gd'
    'godot/scripts/3d/modelo_terreno_clareira_3d.gd'
    'godot/scripts/3d/identidade_clareira_3d.gd'
    'godot/scripts/3d/horizonte_clareira_3d.gd'
    'godot/scripts/3d/jogador_3d.gd'
    'godot/scripts/3d/avatar_personagem_3d.gd'
    'godot/scripts/3d/camera_3d.gd'
    'godot/scripts/3d/controle_toque_3d.gd'
    'godot/scripts/3d/contrato_espacial_3d.gd'
    'godot/scripts/3d/fauna_espacial_3d.gd'
    'godot/scripts/3d/adaptador_coordenadas_3d.gd'
    'godot/scripts/3d/catalogo_regioes_3d.gd'
    'godot/scripts/3d/validacao_movimento_3d.gd'
    'godot/scripts/3d/regiao_externa_3d.gd'
    'godot/scenes/3d/mundo_3d.tscn'
    'godot/scenes/3d/jogador_mundo_3d.tscn'
    'godot/scenes/3d/controles_mundo_3d.tscn'
    'godot/scenes/3d/regioes/clareira_inicial.tscn'
    'godot/assets/biomas/textura_solo_clareira_v4.svg'
    'godot/assets/biomas/textura_detalhe_solo_clareira_v6.svg'
    'godot/assets/characters/innerscene/base_humanoide/base_masculina.glb'
    'godot/assets/characters/innerscene/base_humanoide/base_feminina.glb'
    'godot/assets/nature/quaternius/megakit/CommonTree_1.gltf'
    'godot/assets/nature/quaternius/megakit/CommonTree_1.bin'
    'godot/assets/nature/quaternius/megakit/CommonTree_3.gltf'
    'godot/assets/nature/quaternius/megakit/CommonTree_3.bin'
    'godot/assets/nature/quaternius/megakit/CommonTree_4.gltf'
    'godot/assets/nature/quaternius/megakit/CommonTree_4.bin'
    'godot/assets/nature/quaternius/megakit/CommonTree_5.gltf'
    'godot/assets/nature/quaternius/megakit/CommonTree_5.bin'
    'godot/assets/nature/quaternius/megakit/GiantPine_1.gltf'
    'godot/assets/nature/quaternius/megakit/GiantPine_1.bin'
    'godot/assets/nature/quaternius/megakit/Bush_Large.gltf'
    'godot/assets/nature/quaternius/megakit/Bush_Large.bin'
    'godot/assets/nature/quaternius/megakit/Grass_Common_Tall.gltf'
    'godot/assets/nature/quaternius/megakit/Grass_Common_Tall.bin'
    'godot/assets/nature/quaternius/megakit/Grass_Common_Short.gltf'
    'godot/assets/nature/quaternius/megakit/Grass_Common_Short.bin'
    'godot/assets/nature/quaternius/megakit/Fern_1.gltf'
    'godot/assets/nature/quaternius/megakit/Fern_1.bin'
    'godot/assets/nature/quaternius/megakit/Clover_1.gltf'
    'godot/assets/nature/quaternius/megakit/Clover_1.bin'
    'godot/assets/nature/quaternius/megakit/Flower_1_Group.gltf'
    'godot/assets/nature/quaternius/megakit/Flower_1_Group.bin'
    'godot/assets/nature/quaternius/megakit/Rock_Medium_2.gltf'
    'godot/assets/nature/quaternius/megakit/Rock_Medium_2.bin'
    'godot/assets/nature/quaternius/megakit/Bark_NormalTree_Normal.png'
    'godot/assets/nature/quaternius/megakit/Bark_NormalTree.png'
    'godot/assets/nature/quaternius/megakit/Leaves_NormalTree_C.png'
    'godot/assets/nature/quaternius/megakit/Bark_PineTree_Normal.png'
    'godot/assets/nature/quaternius/megakit/Bark_PineTree.png'
    'godot/assets/nature/quaternius/megakit/Leaves_GiantPine_C.png'
    'godot/assets/nature/quaternius/megakit/Grass.png'
    'godot/assets/nature/quaternius/megakit/Leaves.png'
    'godot/assets/nature/quaternius/megakit/Flowers.png'
    'godot/assets/nature/quaternius/megakit/Rocks_Diffuse.png'
    'godot/assets/nature/quaternius/megakit/CREDITOS_CC0.md'
)

Write-Host ''
Write-Host 'RECUPERACAO DA CLAREIRA INICIAL - ASCENSAO DO SOBERANO' -ForegroundColor Cyan
Write-Host ('Commit fixado: ' + $Commit)
Write-Host ('Arquivos previstos: ' + $Files.Count)
Write-Host 'Destino: Atualizacao\arquivos (nenhum arquivo do projeto sera aplicado agora).'
Write-Host ''
New-Item -ItemType Directory -Force -Path $DestinationRoot | Out-Null
$Downloaded = New-Object System.Collections.Generic.List[string]
$Failed = New-Object System.Collections.Generic.List[string]
$Index = 0
foreach ($RelativePath in $Files) {
    $Index++
    $TargetPath = Join-Path $DestinationRoot ($RelativePath.Substring(6).Replace('/', '\\'))
    $TargetDirectory = Split-Path -Parent $TargetPath
    New-Item -ItemType Directory -Force -Path $TargetDirectory | Out-Null
    $UrlPath = $RelativePath.Replace(' ', '%20')
    $Url = "$BaseUrl/$UrlPath"
    $TempPath = "$TargetPath.download"
    try {
        Write-Host ("[{0}/{1}] {2}" -f $Index, $Files.Count, $RelativePath)
        Invoke-WebRequest -Uri $Url -OutFile $TempPath -UseBasicParsing
        if (-not (Test-Path -LiteralPath $TempPath) -or (Get-Item -LiteralPath $TempPath).Length -le 0) {
            throw 'Download vazio ou inexistente.'
        }
        Move-Item -LiteralPath $TempPath -Destination $TargetPath -Force
        $Downloaded.Add($RelativePath)
    } catch {
        if (Test-Path -LiteralPath $TempPath) { Remove-Item -LiteralPath $TempPath -Force }
        $Failed.Add($RelativePath)
        Write-Host ('  FALHOU: ' + $_.Exception.Message) -ForegroundColor Red
    }
}

$ManifestLines = @(
    'ASCENSAO DO SOBERANO - RECUPERACAO DA CLAREIRA INICIAL',
    ('Repositorio: ' + $Repo),
    ('Commit: ' + $Commit),
    ('Concluidos: ' + $Downloaded.Count),
    ('Falhas: ' + $Failed.Count),
    '',
    'ARQUIVOS BAIXADOS:'
) + $Downloaded + @('', 'ARQUIVOS COM FALHA:') + $Failed
Set-Content -LiteralPath $Manifest -Value $ManifestLines -Encoding UTF8

Write-Host ''
Write-Host ('Downloads concluidos: ' + $Downloaded.Count) -ForegroundColor Green
Write-Host ('Falhas: ' + $Failed.Count) -ForegroundColor $(if ($Failed.Count -gt 0) { 'Red' } else { 'Green' })
Write-Host ('Manifesto: ' + $Manifest)
if ($Failed.Count -gt 0) {
    Write-Host 'Nao execute o atualizador enquanto houver falhas.' -ForegroundColor Red
    exit 1
}
Write-Host ''
Write-Host 'Recuperacao baixada. Nada foi aplicado ao projeto ainda.' -ForegroundColor Green
Write-Host 'Proximo passo seguro: executar o atualizador existente em modo -Simular.' -ForegroundColor Yellow
exit 0
