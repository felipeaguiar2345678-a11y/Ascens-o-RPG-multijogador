# Arquitetura de habilidades e ataques de criaturas

## Objetivo

Definir a próxima evolução do combate de Ascensão do Soberano usando duas referências de design, sem copiar assets, animações ou conteúdo proprietário:

- **Grand Line Adventures:** variedade, personalidade e leitura imediata dos ataques e habilidades dos personagens.
- **Monster Hunter:** identidade de combate por espécie, movimentos que revelam intenção, ecologia, estados comportamentais, fadiga, raiva e ataques ligados à anatomia.

A perspectiva continua sendo a arena 2D/2.5D de Ascensão: herói no quadrante inferior esquerdo e criatura no superior direito. A referência inspira o desenho das ações, não a câmera ou a apresentação original dos outros jogos.

## Princípios obrigatórios

1. Um ataque deve ser reconhecível pela silhueta, preparação, trajetória e impacto, mesmo sem ler seu nome.
2. A habilidade precisa fazer sentido para o corpo e o comportamento da espécie.
3. A criatura não escolhe ataques que dependem de partes destruídas, amputadas ou comprometidas além do limite definido.
4. Ferimentos mudam postura, deslocamento, alcance e opções de ataque; não são apenas textura.
5. Estados de raiva, cansaço, medo e transformação mudam o ritmo e o repertório, sem tornar o monstro aleatório.
6. A apresentação visual nunca decide dano, acerto, estado ou recompensa. O servidor continua autoritativo.
7. O jogador lê sinais naturais da criatura. Emboscadas ocultas não recebem aviso artificial; a exclamação vermelha pequena continua exclusiva da perseguição aberta no mapa.
8. A arena apresenta o mesmo indivíduo encontrado no mapa, preservando espécie, identidade, ferimentos e anatomia.

## Modelo de habilidade

Cada habilidade de criatura deve ter, quando aplicável, estes campos de catálogo:

- `id`: identificador estável e único dentro do catálogo.
- `nome`: nome localizado para histórico/inspeção, não obrigatório durante a animação.
- `parteAtaque`: parte anatômica que executa a ação.
- `partesNecessarias`: lista de partes indispensáveis para liberar o ataque.
- `animacaoId`: chave da animação corporal apresentada no palco.
- `perfilImpacto`: perfil de reação/impacto específico, sem resolver dano.
- `tipoAlcance`: contato, curto, linha, área, salto, mergulho, projétil ou controle de espaço.
- `preparacao`: postura ou movimento de antecipação observável.
- `tempoPreparacao`: janela configurada pelo servidor para a ação.
- `custoVigor` e `recuperacao`: custos e recuperação administrados pelo servidor.
- `estadosPermitidos`: estados em que a habilidade pode ser usada.
- `efeitos`: efeitos de combate validados pelo servidor.
- `prioridadeComportamental`: contexto em que a criatura tende a escolher a habilidade.

Os nomes de animação e de perfil são identificadores de apresentação. O cliente só reproduz eventos confirmados pelo servidor.

## Ciclo de execução

1. **Escolha:** a IA do servidor avalia distância, posição dos jogadores, ambiente, estado emocional, vigor, cooldowns e anatomia.
2. **Preparação:** o servidor anuncia a ação e sua parte corporal. O visual mostra postura, tensão muscular, energia ou deslocamento preparatório.
3. **Janela de resposta:** o jogador pode esquivar, defender, interromper quando a regra permitir ou reposicionar-se. A duração depende da velocidade e do porte da espécie.
4. **Execução:** o servidor resolve alvo, acerto, dano, efeitos e consumo de vigor.
5. **Impacto:** o cliente reproduz animação, câmera/efeito, som e reação corporal a partir do evento confirmado.
6. **Recuperação:** a criatura fica vulnerável por uma janela coerente com o esforço e o tipo de ataque.
7. **Adaptação:** a IA reavalia anatomia, vigor, ferimentos e comportamento antes de escolher a próxima ação.

A abertura de combate por emboscada é um caso especial: a transição para a arena deve continuar o mesmo bote já iniciado no mapa, sem repetir o ataque, telegraph artificial ou aplicar dano duas vezes.

## Famílias de habilidades por anatomia e ecologia

As famílias abaixo são exemplos de padrões de design, não uma lista obrigatória para toda espécie:

| Família | Habilidades possíveis | Dependências e consequências |
| --- | --- | --- |
| Quadrúpede | bote, mordida de contenção, ombrada, atropelamento | patas e mandíbula; patas feridas reduzem aceleração e estabilidade |
| Réptil/dragão | sopro elemental, investida, golpe de cauda, mordida, salto esmagador | cauda, mandíbula, garganta/glândula elemental, patas e asas conforme a espécie |
| Aracnídeo | salto, teia de contenção, jato de veneno, golpe de patas | quelíceras, glândulas e patas; perda de patas altera equilíbrio e sequência de saltos |
| Voador | mergulho, rasante, agarrão, rajada de vento, bicada | asas e garras; dano nas asas altera altitude, precisão e possibilidade de voo |
| Aquático | bote, chicotada, jato, arrasto e submersão | cauda, nadadeiras, mandíbula e ambiente aquático; não forçar deslocamento terrestre |
| Mineral/colossal | pisão, esmagamento, onda de choque, fragmentos e investida pesada | placas, membros e núcleo; ataques pesados custam mais vigor e deixam recuperação maior |

Uma espécie deve ter um conjunto pequeno de movimentos básicos bem animados e algumas habilidades distintivas. Não se deve preencher a lista com variações cosméticas do mesmo golpe.

## Estados comportamentais

A IA deve combinar estados com o repertório disponível:

- **Vigilante:** observa, mede distância e reage a aproximações.
- **Agressivo:** encadeia ataques adequados à distância e ao alvo.
- **Enfurecido:** acelera ou altera combinações e pode liberar ataques especiais; sinais corporais e sonoros mudam.
- **Exausto:** ataques custam mais esforço, movimentos perdem força e surgem aberturas.
- **Ferido:** adapta postura e evita movimentos que agravariam a lesão.
- **Anatomicamente comprometido:** elimina ataques dependentes das partes inutilizadas e reorganiza a estratégia.
- **Transformando:** executa a sequência específica da espécie, com janela de interrupção quando prevista.
- **Sobrevivente hostil:** criatura que venceu o grupo pode vagar ferida, reconhecer ameaças anteriores, desenvolver raiva e atacar novamente quando encontrar jogadores.

A mudança de estado deve ser comunicada pela criatura — postura, respiração, som, ritmo, movimento e efeitos discretos — e não por números de dano anatômico expostos no HUD.

## Regras de anatomia

- A vida total da criatura continua sendo a única barra de vida apresentada ao jogador.
- O dano acumulado por parte permanece interno ao sistema autoritativo.
- Uma cauda amputada remove chicotadas e outros ataques que realmente dependam dela.
- Asas comprometidas podem impedir voo, mergulhos ou manobras específicas, de acordo com a espécie.
- Patas destruídas afetam deslocamento, equilíbrio, recuperação e ataques que exijam apoio.
- Mandíbula/quelíceras danificadas podem bloquear mordidas, agarrões ou aplicação de veneno.
- A perda de uma parte não deve remover ataques sem relação anatômica com ela.
- A criatura demonstra a consequência visualmente: coto, ferida, postura alterada, queda, arrasto ou tentativa frustrada de executar o movimento.

## Transformações e fases

Uma transformação precisa alterar mais que a aparência. Cada forma deve declarar:

- anatomia e partes próprias;
- habilidades liberadas e removidas;
- novos perfis de movimento e impacto;
- mudanças de vigor, alcance, ritmo e comportamento;
- transição visual e sonora específica;
- condições de início, duração, interrupção e conclusão controladas pelo servidor.

Exemplo já definido: a aranha pode recolher-se em um casulo por um ou dois turnos. Se não for derrotada nesse intervalo, rompe o casulo e emerge com anatomia, atributos e ataques próprios da nova forma.

## Habilidades dos jogadores

A variedade inspirada em Grand Line Adventures também deve orientar as classes:

- Espadachim: cortes com trajetórias distintas, estocadas, giros, sequências e golpes carregados.
- Mago: projéteis, áreas persistentes, explosões, controle e magias elementais com gestos e trajetórias próprios.
- Invocador: criaturas aliadas com comportamento e ataques reconhecíveis, integradas às combinações do grupo.
- Gigante: golpes de grande peso, esmagamentos, ondas de choque e controle de espaço.

Habilidades comuns, especiais e Supremas devem ter animações e leitura distintas. Supremas podem receber enquadramento e apresentação cinematográfica mais intensa, sem interromper excessivamente o ritmo ou alterar a autoridade do servidor.

## Perspectiva e apresentação da arena

- Manter o herói no quadrante inferior esquerdo e o inimigo no superior direito.
- Usar trajetórias diagonais e laterais legíveis na composição da arena.
- Preservar escala relativa: criaturas colossais devem transmitir massa sem esconder completamente o herói ou a leitura das ações.
- Mostrar deslocamento, antecipação, execução, contato e recuperação como partes da mesma ação.
- Reações do alvo variam conforme o golpe: recuo, desequilíbrio, queda, arrasto, interrupção, atordoamento ou contenção.
- Efeitos visuais não devem esconder a anatomia atingida nem os sinais de preparação.
- Som e pequenas alterações de câmera podem reforçar ataques importantes, sem excesso de tremor ou flashes.

## Multiplayer, segurança e desempenho

- Servidor escolhe e valida a habilidade, alvo, custo, dano, efeitos, cooldown e resultado.
- Eventos de preparação e impacto usam IDs únicos para deduplicação.
- Clientes reproduzem somente a apresentação dos eventos confirmados.
- Todos os participantes do mesmo encontro recebem o mesmo estado e a mesma sequência autoritativa.
- A apresentação deve tolerar atraso, reconexão e chegada tardia: se o evento de preparação já passou, não reiniciar uma animação antiga como se fosse nova.
- Limitar partículas, fragmentos, tremores e efeitos simultâneos para manter desempenho em Android e em encontros com vários jogadores.

## Plano de implementação

1. Auditar o catálogo atual de espécies e ataques para identificar quais dados já existem e quais faltam.
2. Criar validação de catálogo para IDs, partes necessárias, estados permitidos e referências de animação.
3. Integrar a seleção de habilidade à IA autoritativa, usando vigor, distância, estado e anatomia.
4. Padronizar eventos de preparação, execução e impacto com IDs únicos e metadados visuais.
5. Criar animações corporais distintas no palco para uma amostra vertical: dragão, aranha, quadrúpede e criatura aquática.
6. Cobrir com testes a perda de partes, mudança de estado, esgotamento, transformação, multiplayer e deduplicação.
7. Validar a cena real e o desempenho em Android antes de expandir o catálogo para todas as espécies.

## Critério de conclusão

A etapa não estará concluída só porque há nomes de ataques ou efeitos diferentes. Deve ser possível observar uma criatura, reconhecer sua preparação, responder ao ataque, perceber a consequência anatômica e notar que o monstro mudou de estratégia — tudo com dano e decisões validados pelo servidor.
