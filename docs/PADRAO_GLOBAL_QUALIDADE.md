# Padrão global de qualidade — Ascensão do Soberano

Este documento transforma a diretriz de qualidade do projeto em critérios verificáveis para todas as áreas. Não autoriza substituir conteúdo funcional por mockups, imagens genéricas ou placeholders. Toda implementação deve preservar o multiplayer persistente, a autoridade do servidor e a legibilidade em dispositivos móveis.

## Princípio central

Cada elemento relevante precisa ter identidade própria, coerência com o mundo, comportamento compreensível e acabamento proporcional à sua importância. A qualidade não será medida pela quantidade de partículas ou textos, mas pela leitura visual, consistência, resposta do jogo e integração técnica.

## Escala de acabamento e raridade

A escala é aplicada a equipamentos, materiais, recompensas, criaturas especiais, efeitos e elementos de interface que representem raridade.

- **Comum:** forma e material legíveis, acabamento funcional, sem brilho gratuito.
- **Incomum:** detalhe adicional de material, silhueta ou ornamentação.
- **Rara:** identidade visual evidente, acabamento mais refinado e efeito discreto quando fizer sentido.
- **Épica:** construção visual mais elaborada, efeitos coerentes e animações próprias.
- **Lendária:** silhueta reconhecível, materiais e ornamentos exclusivos, apresentação especial.
- **Mítica:** acabamento excepcional, animação/efeitos exclusivos e comportamento que reforce a fantasia do item.
- **Mundial:** tratamento singular, glitch pulsante cyan/magenta/branco e presença visual incomparável. Não é apenas uma cor ou uma moldura mais brilhante.

A raridade não pode, sozinha, conceder poder desproporcional. Estatísticas, custo, progressão e efeitos precisam de testes de equilíbrio.

## Diretrizes por domínio

### Personagens, raças e animação
- O mesmo personagem deve ser reconhecível na criação, mapa top-down, combate em perspectiva e telas sociais.
- Anatomia racial altera silhueta, proporções, postura, membros e acessórios naturais; não pode ser apenas uma troca de cor.
- Cabelos, roupas, capas, asas, chifres e caudas precisam reagir a movimento, vento, aceleração, aterrissagem e dano quando a anatomia permitir.
- Equipamentos são camadas reais sobre o corpo. O personagem recém-criado continua sem armadura e sem arma, usando apenas a roupa íntima definida pelo projeto.
- Não ocultar traços raciais importantes com equipamento sem regra explícita de encaixe.

### Equipamentos e itens
- Todo item equipável precisa de miniatura de inventário e representação equipada coerentes entre si.
- Materiais devem ser reconhecíveis: madeira, couro, tecido, osso, ferro, aço, cristal e materiais mágicos não podem compartilhar o mesmo acabamento genérico.
- A raridade altera ornamentos, moldura e efeitos sem apagar a forma do item.
- Equipamentos de One Piece mantêm a identidade específica de cada arma; armas especiais recebem acabamento, animações e habilidades próprias. A Tripla Katana permanece a combinação de Wado Ichimonji, Sandai Kitetsu e Enma.
- Itens sem arte ou cena de equipamento validada não podem ser apresentados como finalizados.

### Combate e habilidades
- Cada ataque deve comunicar preparação, trajetória, impacto e recuperação.
- Habilidades possuem silhueta, cor, som, ritmo e resposta visual próprios, sem depender apenas de trocar a cor de uma partícula.
- A Suprema precisa de preparação cinematográfica, leitura clara, impacto e encerramento; a câmera e os efeitos não podem esconder o campo de batalha.
- Ações, dano, acertos, custos, recargas e resultados continuam autoritativos no servidor. O cliente apresenta o evento confirmado, sem inventar dano.
- Chefes e habilidades perigosas devem ter telegráficos legíveis e oportunidade real de resposta.

### Criaturas, ecologia e chefes
- Cada espécie deve ter silhueta, locomoção, sentidos, comportamento, ataques, reações e papel ecológico próprios.
- Criaturas devem reagir ao ambiente, hora, clima, ferimentos, ameaça, fome, território e presença de outras espécies quando esses sistemas forem aplicáveis.
- Ferimentos e mudanças anatômicas precisam corresponder ao estado persistido e não podem reaparecer por duplicação de eventos.
- Evoluções, casulos, transformações e fases de chefes precisam ser comunicadas por animações e telegráficos; não podem ser apenas aumentos invisíveis de atributos.
- A raridade de uma criatura deve refletir presença, comportamento e recompensa, não apenas uma aura colorida.

### Mundo, cidades e exploração
- Aurélia, Clareira Inicial e Floresta Arcana precisam ter identidade arquitetônica, vegetação, iluminação, sons e pontos de interesse distintos.
- A área inicial permanece concentrada. Regiões marítimas e terras distantes são descobertas por navegação e pelo redemoinho, não adicionadas aleatoriamente ao mapa inicial.
- Dia, noite, fases lunares, eclipses e eventos celestes devem afetar iluminação, áudio, criaturas e oportunidades de exploração de forma coerente.
- Destruição, rastros de chefes e alterações relevantes do mundo precisam respeitar persistência global e limites de desempenho.

### Interface e experiência móvel
- A interface deve ser discreta, hierárquica e legível em telas pequenas.
- Exibir informação contextual somente quando necessária. O painel de Ally aparece apenas quando existe Ally; o indicador lunar só aparece quando há evento lunar relevante.
- Evitar caixas retangulares provisórias, textos redundantes, painéis permanentes sem função e efeitos que cubram a ação.
- Inventário, criação, combate e menus devem compartilhar tipografia, espaçamento, molduras e linguagem visual.
- A interface deve permanecer utilizável por toque, com alvos adequados e sem depender de hover.

### Áudio e feedback
- Sons devem reforçar material, peso, distância, ambiente e raridade.
- Passos, golpes, bloqueios, magia, criaturas, clima e interface precisam de famílias sonoras coerentes.
- Feedback visual e sonoro deve confirmar ações sem poluir a tela nem mascarar sinais importantes.

### Multiplayer, persistência e justiça
- D1/servidor continua sendo a fonte autoritativa para mundo, inventário, combate, recompensas, eventos e estado de criaturas.
- Efeitos locais podem antecipar animações, mas devem reconciliar com o evento confirmado pelo servidor.
- Reentrada, reconexão e múltiplos jogadores não podem duplicar recompensas, ferimentos, eventos ou efeitos persistentes.
- Nenhum refinamento visual pode introduzir vantagem injusta, esconder telegráficos ou alterar regras sem validação de equilíbrio.

## Portão de qualidade obrigatório

Uma funcionalidade só pode ser marcada como concluída quando:

1. Possui identidade visual e comportamento coerentes com seu domínio.
2. Está integrada às cenas e aos dados reais, sem placeholder apresentado como conteúdo final.
3. Mantém leitura clara em câmera top-down, arena de combate e tela móvel, quando aplicável.
4. Respeita acessibilidade visual, contraste, legibilidade e feedback.
5. Tem testes de lógica, regressão, persistência e multiplayer adequados ao risco.
6. Foi importada e executada no Godot 4.7.2 sem erros.
7. Quando envolve arte ou animação, possui captura da cena real para inspeção; teste de código isolado não substitui inspeção visual.
8. Quando envolve servidor, foi validada sem publicar em produção até autorização explícita.

## Ordem de execução

1. **Fundação visual e consistência:** personagem entre perspectivas, slots de equipamento, materiais, escala de raridade e interface móvel.
2. **Combate:** animações de entrada/saque, ataques básicos, habilidades, Supremas, impactos e telegráficos.
3. **Criaturas e ecologia:** anatomia, locomoção, IA, ferimentos, evolução e chefes.
4. **Mundo:** Aurélia, floresta, ciclo celeste, áudio ambiental, destruição e exploração marítima.
5. **Progressão e economia:** itens, crafting, recompensas, raridades, missões opcionais e balanceamento.
6. **Multiplayer e acabamento final:** reconciliação, persistência, reconexão, testes de carga e inspeção em dispositivos móveis.

A ordem pode ser ajustada por dependências técnicas, mas não elimina nenhum portão de qualidade.

## Regra de comunicação de progresso

Relatórios devem separar claramente:
- implementado no código;
- teste automatizado aprovado;
- execução real/captura visual inspecionada;
- pendente ou bloqueado.

Não declarar um sistema visualmente finalizado com base apenas em existência de arquivo, teste unitário ou referência conceitual. Não gerar APK nem publicar servidor sem autorização explícita do usuário.
