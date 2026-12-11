# Arquitetura de áreas internas 3D

## Objetivo
Aurélia e cada estabelecimento são áreas independentes. A porta inicia o carregamento assíncrono da cena interna; a troca de cena libera a árvore da área externa, em vez de manter cidade e interior ativos simultaneamente. Ao sair, a área interna é substituída pela cena externa e o jogador recebe a transformação salva antes da entrada.

## Catálogo
O autoload `GerenciadorAreas3D` mantém oito IDs estáveis: ferreiro, curandeiro, biblioteca, estalagem, comerciante, guilda, armazem e residencia. Cada ID aponta para uma cena própria em `res://scenes/3d/interiores/`. Os arquivos de cenário ainda precisam ser produzidos; o gerenciador falha de forma segura se a cena ainda não existir.

## Fluxo
1. A interação espacial da porta é validada no servidor.
2. O controlador local chama `GerenciadorAreas3D.entrar(area_id, jogador)`.
3. A posição, rotação e região externa são guardadas.
4. `ResourceLoader.load_threaded_request` carrega apenas o interior solicitado.
5. `change_scene_to_packed` troca a cena ativa e libera a anterior.
6. A saída usa `sair_para_exterior()`, recarrega Aurélia e restaura o ponto externo.

## Multiplayer e limites atuais
Este primeiro incremento implementa o ciclo de carregamento e retorno no cliente e o catálogo estável. Ainda NÃO implementa isolamento de instâncias no servidor, presença de jogadores dentro do mesmo interior, sincronização de estado interno nem a validação RPC final da porta. Esses itens são necessários antes de considerar o fluxo multiplayer pronto. A troca de cena também não deve ser habilitada na cena principal até a migração completa do mundo 3D e a existência dos oito interiores.

## Desempenho
- Carregamento assíncrono para evitar leitura síncrona de recursos durante a interação.
- Uma cena de área ativa por cliente.
- O conteúdo de cada interior é instanciado somente sob demanda.
- Não manter Aurélia escondida em segundo plano: a troca de cena é intencional para liberar nós, colisões e recursos exclusivos da área.
- Recursos compartilhados podem permanecer no cache do ResourceLoader; descarregar a árvore não garante que toda textura/mesh saia imediatamente da memória. Avaliar cache e memória real em profiling mobile.
