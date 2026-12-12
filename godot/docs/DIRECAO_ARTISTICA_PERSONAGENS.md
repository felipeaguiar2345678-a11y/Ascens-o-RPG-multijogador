# Direção artística dos personagens — Ascensão do Soberano

**Status:** direção visual definida para orientar a reconstrução dos personagens. Esta especificação não declara que os modelos finais já foram produzidos ou integrados.

## Referências e identidade

A direção usa as três referências visuais fornecidas pelo usuário em 11/12/2026:
- Guerreiro espadachim com vestimentas em camadas, manto amplo, tecido gasto, faixas, proteções e cabelo preso volumoso.
- Espadachim elegante com sobreposição de vestes claras e escuras, detalhes ornamentais, faixa e bainha trabalhada.
- Guerreiro arcano de porte muito musculoso, presença física marcante e efeitos mágicos azuis.

O objetivo é criar uma identidade original para Ascensão do Soberano. As referências orientam linguagem visual, não autorizam copiar personagens, ilustrações, roupas, símbolos ou designs protegidos.

## Linguagem visual oficial

- Fantasia anime tridimensional estilizada, com acabamento de jogo e materiais legíveis em câmera de exploração.
- Rostos expressivos e estilizados, olhos definidos sem proporções infantis exageradas; nariz e boca discretos, volumes faciais tridimensionais.
- Anatomia humana estilizada, sem aparência de boneco genérico ou realismo humano fotográfico.
- Diversidade de silhuetas e biotipos: esguio, atlético, musculoso, robusto e colossal. Não uniformizar todos os corpos.
- Cabelos com penteados reconhecíveis, mechas agrupadas e silhueta própria; preparar movimento sem simular cada fio individualmente quando isso prejudicar o desempenho.
- Vestimentas em camadas com leitura clara: túnicas, mantos, faixas, cintos, tecidos, peles, couro, placas e acessórios. A complexidade deve respeitar a classe, cultura, região, raridade e história do equipamento.
- Materiais com acabamento estilizado: tecido, couro, metal, madeira e efeitos mágicos devem ser visualmente distinguíveis.
- Equipamentos e armas precisam ter geometria própria, encaixe correto e escala coerente; bainhas, alças e acessórios acompanham a animação.
- Magias e efeitos devem complementar a silhueta sem esconder o personagem.

## Variedade de personagens

A identidade não deve reduzir todas as classes a um mesmo corpo ou uniforme:
- Espadachins podem ter vestes tradicionais, mantos, armaduras leves ou equipamentos de várias culturas.
- Magos podem usar vestimentas ornamentadas, símbolos e acessórios próprios.
- Guerreiros podem apresentar corpos robustos e armaduras pesadas.
- Arqueiros, ladinos, ferreiros e outras classes precisam de silhuetas e equipamentos identificáveis.
- Raças mantêm traços próprios, como altura, proporções, orelhas, chifres, caudas, asas e características anatômicas, sem destruir a compatibilidade do rig.

## Requisitos técnicos e de desempenho

1. O modelo exibido no criador deve ser o mesmo recurso visual usado no mundo multiplayer e no combate.
2. Priorizar uma base humanoide estilizada com topologia adequada a deformações, expressões e personalização.
3. Avaliar separadamente geometria facial, olhos, cabelo, corpo e roupas para permitir personalização modular.
4. Roupas devem ser ajustadas ao corpo e rigadas; não usar caixas ou primitivas como aparência final.
5. Cabelo deve ser composto por malhas estilizadas próprias, com anexação correta ao crânio e movimento controlado.
6. Criar LODs e reduzir materiais/draw calls quando possível, preservando a silhueta.
7. Manter escala racial e biotipos por parâmetros controlados e validar deformações em animações.
8. Testar repouso, caminhada, corrida, giro, salto, ataques, defesa, dano e combate.
9. Validar visualmente no Godot e medir desempenho em hardware móvel antes de substituir os recursos provisórios.
10. Preservar os arquivos e níveis de qualidade originais dos assets importados; não excluir alternativas inferiores sem autorização e justificativa técnica.

## Ordem de produção

1. Selecionar ou produzir uma nova base corporal estilizada masculina e feminina.
2. Validar proporções, rosto, rig, escala e deformações.
3. Produzir roupa íntima e vestimentas ajustadas à nova base.
4. Criar cabelos estilizados e acessórios.
5. Integrar equipamentos, armas, mantos e detalhes por classe.
6. Retargetar e validar animações.
7. Preparar LODs e testes de desempenho móvel.
8. Validar o mesmo avatar no criador, mundo compartilhado e combate.
9. Só então substituir definitivamente as primitivas provisórias.

## Critérios de aceite visual

- [ ] O personagem não parece um humanoide genérico de pacote.
- [ ] O rosto apresenta identidade anime tridimensional e expressões legíveis.
- [ ] Os corpos apresentam biotipos realmente distintos.
- [ ] Roupas têm camadas, caimento e materiais legíveis.
- [ ] Cabelos têm silhuetas e penteados reconhecíveis.
- [ ] Raças e classes são reconhecíveis sem depender apenas da cor.
- [ ] Armas, bainhas e acessórios acompanham o corpo corretamente.
- [ ] Não há clipping grave nem deformações nas animações principais.
- [ ] LODs mantêm a leitura visual e o desempenho móvel é aceitável.
- [ ] Criador, mundo multiplayer e combate usam a mesma identidade visual.

## Limites desta etapa

Esta documentação registra a direção artística e os critérios para orientar a produção. Não representa modelagem, retopologia, rigging, animação, exportação GLB ou integração já concluídos. Os modelos atuais e recursos provisórios devem ser preservados até que os substitutos sejam produzidos e aprovados.
