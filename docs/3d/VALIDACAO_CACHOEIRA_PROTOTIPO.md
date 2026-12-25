# Validação — cachoeira de prova da Clareira

**Branch:** `feature/clareira-plato-cachoeiras`  
**Estado:** terceira iteração de posicionamento publicada; ainda precisa ser executada no Godot 4.7.2.

## Diagnóstico da primeira captura

A captura mostrou a água como uma faixa azul estreita atravessando a mata. A auditoria do código encontrou um erro de posicionamento mais importante do que a largura da malha:

- A área jogável mede 80 × 80 m e seus bloqueios ficam junto às coordenadas 0 e 80.
- O horizonte cria terreno decorativo por mais 36 m para fora dessa área, de -36 a 116.
- A primeira cachoeira consultava a altura em Z=0 e ficava próxima de Z=-1,45: portanto, aparecia junto à borda jogável, no meio da faixa de transição verde, não na borda externa do platô decorativo.

## Correção de posicionamento

O script agora posiciona a queda norte na extremidade externa do terreno decorativo:

- Altimetria consultada: Z = -36,0 m.
- Face rochosa: aproximadamente Z = -37,35 m.
- Cortina de água: aproximadamente Z = -36,55 m.
- A água fica entre a câmera (lado interno, Z crescente) e a rocha (lado externo, Z menor).

Isso mantém os bloqueios e a área explorável sem alterações. O cenário externo continua sendo decoração sem colisão ou navegação.

## Estrutura visual atualmente publicada

- Escarpa de prova com variação de profundidade e cor por vértice.
- Cortina principal de 27 m, com ondulações e variação de alpha.
- Três filetes secundários.
- Nenhuma animação real de fluxo, espuma de impacto, névoa ou nuvens ainda.

**Limitação conhecida:** a escarpa ainda é uma superfície procedural fina, não um volume rochoso completo. Esta etapa corrige primeiro o local onde a queda aparece; só depois da captura devemos decidir a próxima geometria.

## Atualizar a pasta principal do Godot

Execute no PowerShell:

```powershell
$repo = Get-ChildItem $env:TEMP -Directory -Filter "AscensaoDoSoberano3D-git-*" |
    Sort-Object LastWriteTime -Descending |
    Select-Object -First 1

if (-not $repo) { throw "Clone temporario do publicador nao encontrado." }

git -C $repo.FullName fetch origin feature/clareira-plato-cachoeiras
if ($LASTEXITCODE -ne 0) { throw "Falha no fetch." }
git -C $repo.FullName checkout feature/clareira-plato-cachoeiras
if ($LASTEXITCODE -ne 0) { throw "Falha ao trocar de branch." }
git -C $repo.FullName pull --ff-only origin feature/clareira-plato-cachoeiras
if ($LASTEXITCODE -ne 0) { throw "Falha no pull." }

$origem = Join-Path $repo.FullName "projetos/AscensaoDoSoberano3D/scripts/3d/geografia_plato_clareira_3d.gd"
$destino = "C:\Users\user\Documents\AscensaoDoSoberano3D\scripts\3d\geografia_plato_clareira_3d.gd"

if (-not (Test-Path "C:\Users\user\Documents\AscensaoDoSoberano3D\project.godot")) {
    throw "Projeto principal nao encontrado. Nada foi copiado."
}
if (-not (Test-Path $origem)) { throw "Script atualizado nao encontrado." }

Copy-Item -LiteralPath $origem -Destination $destino -Force
$h1 = (Get-FileHash -LiteralPath $origem).Hash
$h2 = (Get-FileHash -LiteralPath $destino).Hash
if ($h1 -ne $h2) { throw "Os hashes nao conferem." }

Write-Host "Cachoeira atualizada na pasta principal. Hashes conferem." -ForegroundColor Green
```

## Validação no Godot

1. Abra `C:\Users\user\Documents\AscensaoDoSoberano3D\project.godot`.
2. Execute a cena principal.
3. Observe se a queda está agora na borda externa norte, depois da faixa decorativa.
4. Confira a leitura da água e da rocha a partir da câmera normal do jogo.
5. Verifique que o jogador continua bloqueado no limite de 80 × 80 m.
6. Confira Output e Debugger para erros de parser ou renderização.

Envie uma captura da mesma direção da primeira imagem e, se possível, uma segunda captura olhando a borda de lado.

## Critérios para avançar

- A cachoeira aparece no contorno externo, e não atravessando a mata.
- A água nasce visualmente no topo da escarpa e não parece flutuar.
- A rocha dá leitura de profundidade sem formar uma parede reta artificial.
- Nenhum limite, terreno jogável, spawn, riacho, vegetação ou colisão foi alterado.
- Só depois dessa validação serão adicionados o volume rochoso mais profundo, espuma e névoa.
- Não replicar nos outros três lados antes da aprovação visual.
