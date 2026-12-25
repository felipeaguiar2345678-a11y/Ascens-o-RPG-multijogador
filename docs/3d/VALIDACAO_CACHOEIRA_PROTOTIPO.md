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

Foi adicionado um atualizador reutilizável em `tools/atualizar_clareira_godot.ps1`. Ele faz fetch, seleciona a branch desta implementação, executa pull fast-forward, copia o script para a pasta principal e compara SHA256.

No PowerShell, dentro da pasta do clone temporário que contém o repositório, execute:

```powershell
.\tools\atualizar_clareira_godot.ps1
```

O destino padrão é `C:\Users\user\Documents\AscensaoDoSoberano3D`. Se o projeto principal estiver em outro lugar, informe o caminho:

```powershell
.\tools\atualizar_clareira_godot.ps1 -ProjetoPrincipal "D:\Jogos\AscensaoDoSoberano3D"
```

O script aborta se não encontrar o projeto, o clone Git ou o arquivo de origem. Só copia depois que o pull termina sem erro e confirma os hashes SHA256.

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
