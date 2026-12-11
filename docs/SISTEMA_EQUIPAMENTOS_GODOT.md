# Equipamentos originados das criaturas

## Regra de design

Cada espécie pode originar materiais e equipamentos próprios. O equipamento herda a anatomia, a matéria, a afinidade e as propriedades funcionais da criatura. A raridade é uma rolagem separada da identidade do material: uma criatura fraca pode, rarissimamente, produzir um item World, enquanto criaturas de rank alto têm distribuição muito mais favorável.

O servidor executa a rolagem e persiste o resultado. O cliente nunca escolhe raridade, atributos, material ou recompensa.

## Raridades e probabilidades iniciais

As probabilidades abaixo são condicionais: representam a raridade **depois que uma tentativa de equipamento já foi concedida**. A chance de cair algum equipamento é uma rolagem separada, controlada pela tabela de drops da criatura.

| Rank de origem | Comum | Incomum | Raro | Épico | Lendário | Mítico | World |
|---|---:|---:|---:|---:|---:|---:|---:|
| E | 60% | 22% | 12% | 4,5% | 1% | 0,3% | **0,2%** |
| D | 52% | 23% | 14% | 7% | 2,5% | 1,25% | 0,25% |
| C | 44% | 24% | 16% | 10% | 3,5% | 2,2% | 0,3% |
| B | 36% | 23% | 18% | 13% | 5,5% | 4,1% | 0,4% |
| A | 28% | 21% | 19% | 16% | 8% | 7,5% | **0,5%** |
| S | 22% | 20% | 19% | 18% | 10% | 10% | 1% |
| SS | 18% | 18% | 19% | 18% | 12% | 12,5% | 2,5% |
| SSS | 15% | 17% | 18% | 18% | 13% | 14% | 5% |

Cada linha totaliza 100%. São parâmetros iniciais de balanceamento, não promessas de frequência observada. A chance de World para criaturas fracas começa em 0,2%; no rank A é 0,5%. Criaturas S/SS/SSS recebem probabilidades maiores. O ajuste futuro deve considerar dados de economia, frequência de abate, tamanho do grupo e quantidade de itens gerados.

## Duas rolagens independentes

1. O motor de drops decide se haverá uma tentativa de equipamento.
2. Se houver, o gerador sorteia a raridade conforme o rank de origem.
3. O projeto do item é gerado a partir da forma escolhida, semente, espécie e raridade.
4. O servidor valida e persiste o identificador, origem, propriedades, atributos e semente.
5. O inventário só recebe o item após a validação da recompensa.

Assim, 0,2% significa chance de World entre equipamentos gerados, e não 0,2% de chance de qualquer criatura derrubar um item.

## Identidade anatômica: exemplo dos Slimes

A família gelatinosa usa material de origem `gel viscoso de slime`, família visual `gel_translucido` e efeito `lentidao_viscosa`. As propriedades incluem elasticidade, viscosidade, translucidez, amortecimento de impacto e lentidão. Em raridades Mítica e World, a gelatina pode absorver formas de maneira mais pronunciada.

Exemplos de aplicação:
- Armas: lâminas ou maças flexíveis que transmitem impacto e viscosidade.
- Escudos: superfícies elásticas que amortecem golpes.
- Armaduras: proteção translúcida que absorve parte do impacto.
- Acessórios: bônus ligados à elasticidade, recuperação ou resistência.

O material não deve ser apenas uma textura azul aplicada a qualquer modelo. A forma, silhueta, animação e efeito devem comunicar a origem gelatinosa. Outros grupos de criaturas terão famílias próprias: escamas dracônicas, carapaças, quitina, ossos, penas, cristais, pelos, madeira viva, tecidos e essências.

## World não é apenas número maior

Um item World deve ter identidade própria: aparência, comportamento visual e pelo menos uma propriedade ou habilidade diferenciada. Não basta multiplicar o dano e trocar a cor. As habilidades precisam ser validadas por limites de combate, custos, duração, resistência e contrajogo.

## Limitações ainda existentes

- O gerador de dados e a família gelatinosa estão sendo preparados; isso não significa que os modelos 3D de todas as peças estejam prontos.
- O renderizador modular precisa transformar `familiaVisual` e `propriedadesAnatomicas` em malhas, materiais e efeitos reais.
- A rolagem de raridade precisa ser conectada à concessão real de recompensas de combate.
- As probabilidades precisam de simulação estatística e telemetria antes do balanceamento final.
- O inventário, a distribuição de grupo e a persistência global precisam validar o resultado no servidor.
