# Sistema de equipamentos — Godot

## Implementado nesta etapa

- Catálogo de armas físicas, mágicas e híbridas.
- Armas de uma mão e de duas mãos.
- Escudos leves, médios, pesados e arcanos.
- Armaduras leves, médias e pesadas em cabeça, torso, pernas, mãos e pés, além de capa/manto.
- Acessórios: um anel, um colar, bracelete e cinto.
- Inventário persistente e espaços equipados guardados no perfil do personagem.
- Equipar e desequipar passam por pedidos multiplayer confiáveis; o servidor identifica o peer autenticado, verifica posse e regras, persiste e devolve o perfil atualizado.
- Verificação de posse do item no inventário antes de equipar.
- Cálculo inicial de defesa, peso, penalidade de agilidade e redução de velocidade.

## Regras de mãos

- Arma de uma mão pode ser usada sozinha.
- Arma de uma mão pode combinar com escudo na mão secundária.
- Arma de duas mãos ocupa a mão principal e reserva a secundária.
- Arma pesada do catálogo usa duas mãos.
- Escudo só pode ser equipado pelas classes corpo a corpo definidas no sistema (Guerreiro, Cavaleiro, Assassino e Monge).
- A mão secundária é reservada para escudo.

## Categorias e efeitos

- Armadura leve: menor peso e menor penalidade de mobilidade.
- Armadura média: equilíbrio entre proteção e peso.
- Armadura pesada: defesa maior, peso elevado e penalidade maior conforme a força do personagem.
- Classes não têm bloqueio geral de armaduras leves/médias/pesadas; o impacto é calculado pelo peso e atributos.
- O catálogo inclui armas mágicas além de cajados e varinhas: foice arcana, orbe, grimório, corrente etérea, espada rúnica, lança elemental e arco híbrido.

## Anatomia racial e aparência

Equipamentos são armazenados em espaços próprios, separados dos dados raciais. O sistema não substitui nem apaga o campo de anatomia racial do personagem. A representação visual de peças vestidas em sprites modulares ainda precisa ser desenvolvida; nesta fase as regras e persistência estão implementadas, mas o avatar ainda não renderiza todas as peças.

## Limitações e próximos passos

- O catálogo atual é uma base inicial e pode crescer com itens gerados pela IA.
- Bônus de atributos de acessórios já são descritos no catálogo, mas ainda precisam ser somados ao cálculo geral de atributos em combate.
- Afinidade/classe e requisitos de atributo podem ganhar regras mais granulares sem proibir escolhas criativas.
- Ainda falta interface visual de inventário/equipamento e animação/camadas de sprites.
- Não existe integração com combate real ainda; o combate por turnos é uma etapa futura.


## Aparência visual no avatar
O avatar procedural agora desenha camadas para armadura de torso, capacete, pernas, luvas/manoplas, botas, capa, arma principal, escudo e acessórios visíveis. O personagem recém-criado usa roupa íntima simples; as peças de armadura aparecem apenas quando equipadas. As camadas são limitadas à silhueta do corpo para preservar traços raciais como chifres, orelhas, asas e caudas. Quando o servidor confirma uma troca, o próprio avatar recebe o novo perfil; os demais jogadores também recebem a atualização cosmética pública e veem a mudança.

Esses desenhos são protótipos geométricos, não sprites pixel art finais. Ainda falta criar sprites modulares detalhados, animações e variações visuais por material/raridade. Bônus de acessórios e penalidades ainda precisam ser consolidados nos atributos efetivos usados pelo combate.


## Atributos efetivos e bônus de equipamento

A função `calcular_atributos_efetivos` parte dos atributos-base do perfil e soma os bônus dos itens realmente equipados e reconhecidos pelo catálogo. Anel, colar, bracelete e cinto já afetam seus atributos correspondentes; bônus futuros de equipamentos também podem ser adicionados ao campo `bonus` de cada item. A defesa, o peso, a penalidade de agilidade e o percentual de velocidade são retornados como valores derivados.

O cálculo não grava os valores derivados na ficha-base, evitando que bônus sejam somados repetidamente a cada atualização. Equipamentos desconhecidos são ignorados. A penalidade de armadura é calculada usando a força efetiva. A integração com o cálculo de dano, movimento e combate ainda depende da implementação do sistema de combate autoritativo no servidor.


## Mobilidade aplicada à exploração

A velocidade local do personagem agora é recalculada quando o perfil chega do servidor e quando o equipamento muda. O servidor também calcula o limite de deslocamento permitido usando os mesmos equipamentos persistidos, portanto o cliente não escolhe o próprio multiplicador de velocidade. A margem de tolerância de rede existente permanece. Isso integra o peso da armadura à exploração; defesa e atributos efetivos ficam preparados para o futuro combate, ainda não implementado.


## Loot de equipamento por raridade e origem anatômica

O gerador de equipamentos por criatura sorteia a raridade separadamente da tentativa de drop. A tabela de raridade é condicionada ao rank da criatura e inclui World. Criaturas rank E têm 0,2% de chance World por tentativa de equipamento; rank A tem 0,5%. Criaturas de ranks superiores têm chances progressivamente maiores. Essas são probabilidades condicionais, não a chance de a criatura derrubar qualquer equipamento.

O equipamento herda material, elemento, propriedades anatômicas e família visual da criatura. Exemplo: Slimes podem gerar itens de gel viscoso, com translucidez, elasticidade, viscosidade, amortecimento de impacto e efeito de lentidão. Raridades superiores amplificam as propriedades e podem desbloquear comportamentos especiais. O gerador registra a origem da criatura, a espécie, a semente e a raridade.

O valor de raridade World não deve ser apenas um multiplicador numérico: os modelos, efeitos e habilidades exclusivos ainda precisam ser produzidos pelo pipeline visual e validados no combate. A família gelatinosa já está representada nos dados gerados, mas isso não significa que as malhas 3D finais estejam prontas.


## Chance de obter equipamento e raridade

A tentativa de obter qualquer equipamento é uma rolagem separada da raridade. Valores iniciais por rank: E 2%, D 2,5%, C 3,5%, B 4,5%, A 6%, S 8%, SS 12%, SSS 16%. Quando a tentativa é bem-sucedida, o gerador sorteia a raridade conforme a tabela de raridade deste documento. Assim, a chance final de World por morte é o produto das duas probabilidades, antes de outros modificadores legítimos de caça. Por exemplo, um rank E com 2% de chance de equipamento e 0,2% de World por equipamento tem 0,004% de chance World por morte, antes de modificadores.

A forma do equipamento (arma, armadura, escudo ou acessório) é escolhida pelo servidor quando não há forma específica definida no contexto da recompensa. O resultado gerado inclui o objeto completo em `dadosEquipamento`, seu ID estável e a origem da criatura. A integração está no motor central `SistemaDrops.resolver_tentativas`; o próximo passo é conectar o objeto completo à concessão transacional do inventário do jogador e à distribuição de loot de grupo.


## Interpretação final das chances World

A chance World indicada na tabela é uma chance **direta por morte de criatura**, não uma chance condicional depois de conseguir outro equipamento. O motor faz primeiro a rolagem World (E 0,2%, A 0,5%, ranks superiores progressivamente maiores). Se ela não acontecer, faz a rolagem independente de equipamento normal (E 2%, D 2,5%, C 3,5%, B 4,5%, A 6%, S 8%, SS 12%, SSS 16%). A tabela de raridade normal é sorteada sem World, evitando contar World duas vezes. Portanto, um Slime rank E tem exatamente 0,2% de chance World por morte, além de sua chance de equipamento normal. Os modificadores noturnos e de liderança afetam a tentativa normal, mas não alteram a chance-base World.
