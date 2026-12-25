# Equipe de agentes — Ascensão do Soberano 3D

## Objetivo
Organizar o desenvolvimento em funções especializadas, coordenadas por um agente líder. A equipe começa pela Clareira Inicial e poderá ser reutilizada nas próximas regiões.

## Modelo de execução
Nesta etapa, os papéis são executados de forma coordenada pelo ChatGPT com as ferramentas disponíveis (GitHub, análise de arquivos, execução de código e ferramentas visuais quando aplicáveis). Isso não cria seis processos autônomos independentes nem garante trabalho em segundo plano. Cada ciclo deve produzir evidências verificáveis e registrar o que foi realmente executado.

## Papéis

### 1. Coordenador técnico
- Mantém prioridades, decisões aprovadas e limites do escopo.
- Divide cada ciclo em tarefas pequenas.
- Resolve conflitos entre propostas e impede mudanças não autorizadas.
- Consolida o relatório final.

### 2. Especialista de ambiente 3D
- Analisa terreno, escala, relevo, água, cachoeiras, nuvens, montanhas e vegetação.
- Propõe mudanças compatíveis com a direção artística aprovada.
- Mantém a área jogável da Clareira em 80 × 80 metros.
- Trabalha primeiro na cachoeira norte; não replica as outras antes da aprovação.

### 3. Programador Godot
- Inspeciona cenas, scripts, recursos e compatibilidade com Godot 4.7.
- Implementa mudanças isoladas e reversíveis.
- Não altera a cena principal, o fluxo de inicialização ou sistemas fora do escopo sem autorização.

### 4. Inspetor visual
- Obtém capturas reproduzíveis da cena em execução.
- Confere enquadramento, iluminação, câmera, geometria, materiais e artefatos.
- Compara capturas de versões diferentes.
- Nunca declara uma melhoria visual sem evidência visual.

### 5. Engenheiro de testes
- Executa validações headless e testes gráficos quando disponíveis.
- Verifica erros, recursos ausentes, regressões e consistência dos arquivos.
- Diferencia claramente teste técnico de aprovação visual.

### 6. Integrador GitHub
- Organiza alterações em branches de trabalho.
- Mantém capturas e relatórios fora do fluxo de produção, preferencialmente em branch própria.
- Confere diffs, hashes e resultados antes de recomendar integração.
- Não faz merge, publicação ou deploy sem autorização explícita.

## Ciclo de trabalho obrigatório
1. Inspecionar o estado atual e a tarefa.
2. Registrar critérios de aceitação antes de alterar arquivos.
3. Implementar a menor mudança útil.
4. Validar sintaxe e execução no Godot.
5. Capturar a cena em janela gráfica e verificar que a imagem é válida.
6. Comparar com a referência anterior.
7. Registrar arquivos, commit, testes, limitações e próximos passos.

## Proteções do projeto
- Projeto local: `C:\Users\user\Documents\AscensaoDoSoberano3D`.
- Cena de trabalho: `res://scenes/3d/mundo_3d.tscn`.
- Cena principal atual: `res://scenes/main.tscn`; não substituir.
- Área explorável da Clareira: 80 × 80 metros; não expandir.
- Direção aprovada: platô natural elevado, cachoeiras nos quatro lados, nuvens abaixo e montanhas distantes; limites naturais, sem paredes artificiais.
- Primeira validação: cachoeira norte.
- Não gerar APK, publicar produção, fazer merge ou trocar o fluxo principal sem autorização explícita.
- Preservar backups e não sobrescrever o projeto antigo.

## Primeiro marco
Concluir a ponte de inspeção visual: executar a cena isolada, obter uma captura PNG real da janela do Godot, validar dimensões e conteúdo, e disponibilizar a captura para análise. O script de captura em `tools/capturar_clareira_godot.ps1` foi adicionado ao repositório, mas precisa ser executado e testado no Windows antes de ser considerado funcional.

## Formato do relatório de cada ciclo
- Objetivo e critérios de aceitação.
- Arquivos consultados e alterados.
- Alterações realizadas.
- Testes executados e seus resultados.
- Evidência visual, quando aplicável.
- Limitações e riscos restantes.
- Próxima ação recomendada.
