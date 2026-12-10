# Sistema de drops das criaturas

## Direção do sistema

O motor de drops é genérico: não mantém uma lista fixa de monstros nem inventa um banco manual de inimigos. Cada criatura criada pelo sistema de geração de criaturas poderá fornecer sua própria `tabelaDrops`, validada antes de ser aceita pelo servidor.

Arquivo inicial: `godot/scripts/sistema_drops.gd`.

## Categorias previstas

- Materiais: couro, pele, escamas, ossos, dentes, presas, garras, chifres, carapaças e partes preservadas.
- Núcleos e essências: elementais, arcanos, espirituais, sombrios, dracônicos e outras afinidades que a criatura possuir.
- Equipamentos: armas físicas, mágicas e híbridas; armaduras leves, médias e pesadas; escudos e acessórios.
- Conhecimento: grimórios, pergaminhos, fragmentos de habilidade e receitas.
- Itens especiais: ovos, criaturas seladas, chaves, mapas, relíquias e componentes de evolução.

A categoria e o identificador do item vêm da tabela da criatura. O motor não limita o gerador a uma lista fechada de tipos de item.

## Diversidade mínima por criatura

A geração solicita de 4 a 8 entradas de drop por espécie, preferindo 4 a 6 materiais próprios e no máximo 2 equipamentos. A validação determinística rejeita tabelas com menos de 3 materiais, menos de 2 famílias materiais distintas, menos de 2 partes anatômicas distintas ou `itemId` repetido. Chefes também precisam cumprir a variedade de materiais; o equipamento especial garantido é adicional, não substitui os materiais.

A composição deve refletir a anatomia e ecologia daquela espécie: criaturas diferentes não devem compartilhar automaticamente a mesma lista genérica de couro e osso. A IA pode combinar partes anatômicas, secreções, venenos, cristais e essências apenas quando fizerem sentido para o organismo e o habitat. A regra é aplicada antes do registro persistente, e a ferraria só exibe materiais realmente existentes no catálogo.

## Raridades

Comum, incomum, raro, épico, lendário, mítico, divino, transcendente e único.

O motor aplica multiplicadores de chance por raridade. Esses valores são parâmetros iniciais de balanceamento, não probabilidades finais prometidas; deverão ser ajustados com testes de jogo e dados de economia.

## Condições da batalha

A criatura declara `anatomia.partesCorporais`, uma lista própria das partes que realmente possui. Cada material deve declarar obrigatoriamente `parteCorporal` e apontar para uma parte dessa lista; a validação rejeita origem ausente, partes desconhecidas e combinações incompatíveis entre família e anatomia (por exemplo, couro vindo de garras). Cada criatura precisa distribuir seus materiais por pelo menos duas partes corporais distintas. Equipamentos devem declarar origem corporal vazia. O contexto da batalha informa quais partes foram danificadas ou preservadas:
- Parte danificada: o material correspondente não é gerado.
- Parte intacta: chance de obtenção recebe bônus.
- Sem informação: chance normal.

Isso permite que o modo de derrotar a criatura altere os materiais recuperados.

## Formato de uma entrada

```gdscript
{
    "itemId": "escama_draconica",
    "nome": "Escama dracônica",
    "categoria": "material",
    "raridade": "raro",
    "chance": 0.35,
    "quantidadeMinima": 1,
    "quantidadeMaxima": 3,
    "parteCorporal": "escamas"
}
```

## Segurança e multiplayer

A tabela deve ser validada e o sorteio executado no servidor dedicado. O cliente não escolhe item, quantidade, raridade nem resultado. O servidor também deve validar participação, elegibilidade e distribuição de recompensas antes de creditar inventário.

## Integrações já existentes

1. O Worker de geração por IA exige drops temáticos e converte a resposta para `tabelaDrops`.
2. O repositório global valida e persiste a tabela junto à criatura gerada.
3. A vitória cooperativa executa rolagens individuais no servidor, com semente estável por encontro, criatura e jogador.
4. O servidor entrega XP, moedas, drops e recursos em uma única gravação idempotente do perfil.
5. Os itens persistidos guardam `origemCriaturaId`, `parteCorporal`, família, nome da espécie e contexto ecológico (ecossistema, bioma e habitat); materiais iguais de espécies ou partes diferentes permanecem em pilhas separadas.
6. A mochila mostra a origem do material de forma compacta, incluindo criatura, bioma e parte corporal quando disponíveis.
7. O histórico de recibos impede duplicação de recompensas em reconexões e retomadas após falhas.

## Integração da ferraria com drops de monstros

O contrato de geração agora exige que cada drop do tipo MATERIAL declare uma `familiaMaterialId` canônica (couro, osso, presa, garra, escama, chifre, carapaça, essências, veneno, tecido ou cristal). O identificador individual do item continua único e a família não substitui sua identidade nem sua origem.

A família e a parte corporal de origem acompanham a rolagem e o catálogo de fontes da ferraria. A parte corporal permite que a batalha influencie o aproveitamento sem inventar anatomia no cliente. O inventário mantém pilhas separadas por criatura de origem e parte corporal, mesmo quando o item e a família coincidem, e persiste `parteCorporal` junto aos metadados ecológicos. A ferraria consulta os materiais realmente guardados, soma apenas a família exigida e consome os itens dessas pilhas no salvamento atômico do perfil.

As receitas antigas deixaram de pedir madeira/erva/cogumelo genéricos: agora pedem famílias de materiais que precisam vir de drops de criaturas. A interface mostra quantidade possuída, quantidade exigida e os IDs das criaturas que forneceram os materiais. A receita do Cetro dos Brotos já exige osso incomum e essência arcana rara, enquanto as receitas iniciais aceitam materiais comuns.

## Progressão de raridade por rank

A validação do Worker limita a raridade máxima dos drops de MATERIAL pelo rank da criatura: E fornece até comum; D até incomum; C até raro; B até épico; A até lendário; S até mítico; SS e SSS até mundo (convertido para divino no catálogo Godot). A IA recebe a mesma regra no prompt, mas a validação determinística do servidor é a autoridade final. Equipamentos seguem sua própria validação de rank e raridade e não são afetados por esse teto de materiais. O repositório Godot repete o teto ao validar o catálogo persistido: E=comum, D=incomum, C=raro, B=épico, A=lendário, S=mítico e SS/SSS=divino. Assim, uma resposta remota malformada não consegue registrar materiais acima do rank mesmo que contorne a etapa anterior.

## Estado honesto

A ponte IA → anatomia/família de material → drop → inventário → receita está implementada no código. A validação e o consumo continuam autoritativos no servidor. Os testes de proveniência cobrem concessão direta e recibo idempotente, separação por criatura e parte corporal, além da preservação de nome, bioma e chance-base. A confirmação final depende da execução do workflow Godot; o catálogo ainda pode conter criaturas antigas sem família e seus drops não contam para receitas novas.

## Consulta de fontes na ferraria

Ao abrir a ferraria, o cliente solicita ao servidor o catálogo de materiais das criaturas persistidas. A consulta é permitida somente com sessão autenticada, sem combate ativo e dentro do alcance da bancada no interior da ferraria. O cliente não envia nomes, chances nem regiões.

O servidor lê o repositório persistido de criaturas e publica uma lista compacta com espécie, ecossistema, bioma, habitat, rank, nível, item, família, raridade, chance-base e quantidade mínima/máxima. A lista é limitada a 1.200 entradas e inclui somente materiais de famílias canônicas válidas. Também rejeita item sem ID, raridade desconhecida, chance ou quantidade fora dos limites e combinações impossíveis entre família e parte corporal. O catálogo de fontes repete a validação do teto de raridade por rank (incluindo E=comum, D=incomum e C=raro), para que dados antigos ou malformados nunca apareçam como ingredientes caçáveis acima do limite da espécie. Quando a criatura declara anatomia, a parte precisa existir em `anatomia.partesCorporais`; fontes antigas sem anatomia explícita continuam compatíveis, desde que família e parte sejam coerentes.

A interface cruza esse catálogo com as exigências de cada receita. Assim, mostra quais criaturas podem fornecer cada ingrediente mesmo antes de o jogador obter o primeiro exemplar. O filtro por receita fica centralizado em `SistemaOficina.listar_fontes_materiais_receita`, que recebe somente as entradas catalogadas pelo servidor, aplica família e raridade mínima e anota a quantidade exigida; a interface não reconstrói nem inventa fontes. Quando o jogador recebe o drop, o inventário também preserva nome da criatura, região, habitat e chance efetiva calculada para aquela rolagem.

Criaturas antigas, registradas antes da exigência de \`familiaMaterialId\`, não são classificadas por adivinhação: seus drops não aparecem como fonte de receita até que possuam uma família canônica válida. Isso evita transformar materiais de natureza desconhecida em ingredientes aceitos pela ferraria.

