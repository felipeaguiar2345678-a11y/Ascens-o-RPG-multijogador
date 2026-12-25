# Validação — cachoeira de prova da Clareira

**Branch:** `feature/clareira-plato-cachoeiras`  
**Estado:** segunda iteração publicada; precisa ser executada no Godot 4.7.2 antes de aprovar ou replicar.

## O que mudou após a primeira captura

A primeira versão apareceu como uma fita azul estreita, sem contexto geológico. A segunda iteração procura corrigir isso com:

- Escarpa rochosa opaca atrás da água, com relevo e variação de cor por vértice.
- Cortina principal ampliada de 19 m para 27 m, com bordas irregulares.
- Variação de cor e opacidade ao longo da superfície da água.
- Três filetes secundários estreitos, separados da cortina principal.
- Todas as malhas continuam decorativas: sem colisão e sem navegação.

## Arquivo alterado

`projetos/AscensaoDoSoberano3D/scripts/3d/geografia_plato_clareira_3d.gd`

A integração em `horizonte_clareira_3d.gd` permanece igual. Não é necessário copiar esse segundo arquivo nesta iteração, a menos que ele também tenha recebido alterações locais.

## Atualizar a pasta principal do Godot

Use a cópia do repositório temporário já atualizada e copie o script diretamente para a pasta principal do projeto:

```powershell
$repo = Get-ChildItem $env:TEMP -Directory -Filter "AscensaoDoSoberano3D-git-*" |
    Sort-Object LastWriteTime -Descending |
    Select-Object -First 1

if (-not $repo) { throw "Clone temporario do publicador nao encontrado." }

$origem = Join-Path $repo.FullName "projetos/AscensaoDoSoberano3D/scripts/3d/geografia_plato_clareira_3d.gd"
$destino = "C:\Users\user\Documents\AscensaoDoSoberano3D\scripts\3d\geografia_plato_clareira_3d.gd"

if (-not (Test-Path "C:\Users\user\Documents\AscensaoDoSoberano3D\project.godot")) {
    throw "A pasta principal do projeto nao foi encontrada. Nada foi copiado."
}
if (-not (Test-Path $origem)) { throw "Script atualizado nao encontrado na origem." }

Copy-Item -LiteralPath $origem -Destination $destino -Force

$hashOrigem = (Get-FileHash -LiteralPath $origem).Hash
$hashDestino = (Get-FileHash -LiteralPath $destino).Hash
if ($hashOrigem -ne $hashDestino) { throw "Os hashes nao conferem." }

Write-Host "Script atualizado na pasta principal. Hashes conferem." -ForegroundColor Green
```

## Validação obrigatória

1. Abra `C:\Users\user\Documents\AscensaoDoSoberano3D\project.godot`.
2. Aguarde a importação.
3. Execute a cena principal e observe a borda norte.
4. Gire a câmera para observar a escarpa e a água de mais de um ângulo.
5. Confirme que a escarpa não invade a área caminhável.
6. Confirme que o bloqueio da borda continua funcionando.
7. Confira Output e Debugger para erros de parser ou renderização.

## O que ainda não está incluído

A água ainda não tem animação real de fluxo, espuma de impacto, névoa inferior, nuvens abaixo do platô ou iluminação volumétrica. A escarpa é uma primeira malha de apoio, não uma formação rochosa final. Não replicar nos outros três lados antes de avaliar esta captura no Godot.

## Critérios para aprovar

- A cortina deve ler como água caindo, não como fita plana.
- A rocha deve dar escala e profundidade sem parecer uma parede reta.
- A transparência não deve criar artefatos graves no renderizador utilizado.
- O terreno, spawn, riacho, vegetação, limites e dimensão explorável devem permanecer inalterados.
