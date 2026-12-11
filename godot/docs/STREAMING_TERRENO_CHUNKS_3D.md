# Streaming espacial do terreno 3D

## Implementação atual — Clareira Inicial
O terreno procedural da Clareira Inicial é dividido em chunks de 20 x 20 metros, com 20 subdivisões por eixo (amostragem de 1 metro). O gerador usa a mesma função determinística `altura_terreno(x, z)` em todos os chunks, evitando diferenças de altura nas bordas.

O jogador mantém ativos apenas os chunks dentro de um raio de um chunk ao redor do setor atual. Na posição inicial conhecida, isso significa 9 chunks ativos em uma área de 4 x 4 (16 chunks totais). Cada chunk possui:
- uma malha própria;
- uma colisão HeightMap própria;
- vegetação agrupada em MultiMesh por setor (árvores comuns, pinheiros, arbustos e grama alta);
- colisões de troncos agrupadas no mesmo setor;
- descarregamento conjunto de terreno, vegetação instanciada e colisões quando sai do raio.

Os pontos de vegetação são gerados deterministicamente e particionados por coordenada de chunk. As malhas GLTF são carregadas como recursos compartilhados; o que entra e sai do streaming são as instâncias visuais e físicas. O vento anima apenas os MultiMeshes ativos. Ao descarregar um chunk, o ciclo valida a referência ainda como Variant antes de qualquer cast tipado, remove nós já liberados e ignora MultiMeshes ausentes. O teste de terreno força um novo ciclo de vento depois da troca de setor para proteger esse caminho contra regressões.

A atualização é disparada quando o jogador muda de setor. Não é criada uma malha única para os 80 x 80 metros inteiros.

## Escala e limites desta fatia
A Clareira Inicial atual ocupa 80 x 80 metros (16 chunks). Isso é apenas a área de protótipo atual, não a escala final do continente. O sistema ainda não implementa streaming de regiões inteiras como Floresta Arcana, Aurélia ou Mar Eterno.

## Próximos incrementos
1. Distribuir recursos, criaturas e objetos interativos por chunk, instanciando apenas os próximos ao jogador.
2. Adicionar margem de pré-carregamento na direção do movimento para evitar que o jogador alcance uma borda antes do próximo chunk estar pronto.
3. Introduzir catálogo de regiões com identificadores estáveis, cenas/recursos próprios, pontos de entrada e regras de persistência.
4. Fazer o servidor autorizar região/chunk e publicar apenas entidades relevantes à área de interesse do jogador.
5. Medir tempo de geração, draw calls, colisões e memória em aparelhos móveis reais.

## Critérios de validação
O teste `teste_terreno_natural_3d.gd` exige 9 chunks iniciais de terreno, vegetação e colisões; verifica malha e colisão HeightMap por chunk, comprova que as instâncias de vegetação estão ativas e verifica a substituição dos setores ao deslocar o jogador. A validação de CI precisa concluir com sucesso antes de considerar o incremento aprovado.
