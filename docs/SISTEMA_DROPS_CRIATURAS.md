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

## Raridades

Comum, incomum, raro, épico, lendário, mítico, divino, transcendente e único.

O motor aplica multiplicadores de chance por raridade. Esses valores são parâmetros iniciais de balanceamento, não probabilidades finais prometidas; deverão ser ajustados com testes de jogo e dados de economia.

## Condições da batalha

A tabela pode associar um material a uma parte corporal. O contexto da batalha informa quais partes foram danificadas ou preservadas:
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
5. Os itens persistidos guardam `origemCriaturaId`; materiais iguais obtidos de espécies diferentes permanecem em pilhas separadas para preservar a procedência.
6. O histórico de recibos impede duplicação de recompensas em reconexões e retomadas após falhas.

## Integração da ferraria com drops de monstros

O contrato de geração agora exige que cada drop do tipo MATERIAL declare uma `familiaMaterialId` canônica (couro, osso, presa, garra, escama, chifre, carapaça, essências, veneno, tecido ou cristal). O identificador individual do item continua único e a família não substitui sua identidade nem sua origem.

A família acompanha a rolagem e a concessão persistente. O inventário mantém pilhas separadas por criatura de origem, mesmo quando o item e a família coincidem. A ferraria consulta os materiais realmente guardados, soma apenas a família exigida e consome os itens dessas pilhas no salvamento atômico do perfil.

As receitas antigas deixaram de pedir madeira/erva/cogumelo genéricos: agora pedem famílias de materiais que precisam vir de drops de criaturas. A interface mostra quantidade possuída, quantidade exigida e os IDs das criaturas que forneceram os materiais. A receita do Cetro dos Brotos já exige osso incomum e essência arcana rara, enquanto as receitas iniciais aceitam materiais comuns.

## Estado honesto

A ponte IA → família de material → drop → inventário → receita está implementada no código. A validação e o consumo continuam autoritativos no servidor. O teste automatizado novo cobre fabricação comum, exigência de raridade mínima e consumo apenas dos ingredientes qualificados. A confirmação final depende da execução do workflow Godot; o catálogo ainda pode conter criaturas antigas sem família e seus drops não contam para receitas novas.
