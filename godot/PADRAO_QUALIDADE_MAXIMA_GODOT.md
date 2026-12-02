# Padrão técnico de qualidade máxima — Ascensão do Soberano

Versão-alvo: Godot 4.7.2. Este documento define padrões de implementação, não declara funcionalidades concluídas. Cada recurso precisa ser integrado, testado em dispositivo real e medido.

## Princípio
Usar os recursos nativos avançados do Godot sempre que agregarem qualidade real: renderização 2D, shaders CanvasItem, iluminação, partículas, animação, física, navegação, áudio, streaming de recursos, profiling e multiplayer. Qualidade não significa ligar todos os efeitos indiscriminadamente: significa escolher o melhor recurso por plataforma, testar e manter uma experiência fluida.

## 1. Renderização e direção visual
- Manter um perfil Android de ampla compatibilidade como referência mínima.
- Avaliar o renderer Mobile em aparelhos reais e comparar qualidade, consumo e estabilidade com Compatibility; não migrar sem benchmark e teste de exportação.
- Não usar Forward+ como requisito do Android.
- Usar CanvasItem shaders para água, reflexos estilizados, vento em folhagem, brilho mágico, dissolução, dano e efeitos de ambiente.
- Usar iluminação 2D, sombras e occluders onde a cena se beneficiar; controlar o número de luzes e a área iluminada.
- Usar partículas GPU quando suportadas e necessárias; manter alternativa leve para aparelhos limitados.
- Aplicar parallax, camadas de primeiro plano/fundo, neblina por shader e paletas por bioma sem esconder a leitura do cenário.
- Arte final deve vir de sprites/ilustrações consistentes, com atlas e variações; shader não substitui arte de qualidade.
- Evitar milhares de primitivas desenhadas a cada frame. Preferir cenas reutilizáveis, sprites, TileMapLayer, atlas, MultiMesh quando adequado e atualizações sob demanda.

## 2. Mundo e conteúdo
- Construir terreno com TileMapLayer/TileSet ou cenas modulares conforme o conteúdo; separar chão, detalhes, colisões, decoração e elementos interativos.
- Usar Y-sort/ordenação por profundidade para personagem, criaturas, vegetação e construções.
- Definir colisões por forma real e áreas de interação explícitas.
- Usar NavigationServer2D/NavigationRegion2D para navegação de NPCs e criaturas quando necessário; validar custo e sincronização.
- Dividir o mundo em regiões/carregamento por proximidade quando a escala crescer; não instanciar todo o conteúdo distante.
- Variar vegetação, pedras, trilhas, construções, iluminação e pontos de interesse por bioma, com semente determinística compartilhada.
- Preservar estado persistente e global no servidor; clientes recebem estado e representam visualmente.

## 3. Personagens, criaturas e animação
- Padronizar rigs/sprites e pivôs para quatro direções, camadas de equipamento e silhuetas por raça.
- Usar AnimatedSprite2D ou AnimationPlayer/AnimationTree conforme a complexidade; transições suaves entre repouso, caminhada, ataque, dano e derrota.
- Reutilizar a mesma identidade visual no mundo e no palco de combate.
- Criar bibliotecas de animação e efeitos reutilizáveis.
- Usar IK/ossos 2D somente onde melhorarem visivelmente o movimento e forem sustentáveis no Android.

## 4. Combate e efeitos
- Separar lógica autoritativa de combate, apresentação visual e interface.
- Usar AnimationPlayer, Tween, partículas, shaders e áudio sincronizados com eventos confirmados pelo servidor.
- Alvos selecionáveis por toque, estados de turno claros, feedback de dano, defesa, quebra de postura, carga e resultado.
- Efeitos especiais escaláveis por qualidade gráfica, sem alterar dano, chance ou regras do jogo.

## 5. Interface e acessibilidade
- Construir HUD com Control/Container, âncoras e safe areas; adaptar a telas e proporções diferentes.
- Usar temas, estilos, tipografia legível, ícones consistentes e transições discretas.
- Controles de toque com áreas generosas, feedback imediato e opções de tamanho/posição quando necessário.
- Todos os textos do jogo em português.
- Evitar painéis genéricos e componentes provisórios na versão de aceite.

## 6. Multiplayer e autoridade
- Servidor autoritativo para movimento validado, combate, inventário, drops, moedas, eventos globais e persistência.
- Replicar somente dados necessários; interpolar movimento remoto e limitar frequência de atualizações.
- Usar RPCs validados, limites de tamanho, controle de frequência e tratamento de desconexão.
- Efeitos locais podem ser preditivos, mas resultados e recompensas só são confirmados pelo servidor.
- Testar dois ou mais clientes reais e cenários de latência/perda de conexão.

## 7. Áudio e atmosfera
- Usar AudioStreamPlayer/AudioStreamPlayer2D, buses, transições e atenuação por distância.
- Ambiência específica por bioma e período do dia; sons posicionais de criaturas, água, vento, passos e combate.
- Evitar sobreposição excessiva e oferecer controle de volume por categoria.

## 8. Desempenho e qualidade escalável
- Criar perfis Econômico, Equilibrado e Alto, variando partículas, sombras, luzes, distância de decoração e efeitos.
- Medir em aparelhos reais: FPS e frame time CPU/GPU, memória, carregamento, aquecimento e consumo.
- Registrar objetos visíveis, draw calls, partículas, luzes e nós ativos.
- Usar Godot Profiler, Monitors e contadores de RenderingServer quando disponíveis.
- Definir metas após medir dispositivos reais; não prometer 60 FPS em todo aparelho.
- Usar VisibilityNotifier/VisibleOnScreenNotifier, pooling e carregamento assíncrono quando apropriado.
- Evitar alocação e reconstrução de UI/recursos em _process() sem necessidade.

## 9. Pipeline de arte e validação
- Cada bioma precisa de guia de paleta, escala, silhuetas, iluminação e materiais.
- Usar atlas/recursos importados e compressão apropriada para Android; validar nitidez de SVG e sprites na resolução real.
- Capturas automatizadas ajudam a detectar regressões, mas não substituem revisão visual humana.
- Não aceitar mockup, captura de editor ou arte solta como prova de integração.
- Validar cena executável, controles, colisões e interação no aparelho.
- Nenhuma etapa é concluída só porque compila.

## Ordem de implementação e critérios de aceite
1. Fundação de renderização e mundo: benchmark Compatibility x Mobile; terreno em camadas; profundidade; vegetação e construções finais. Aceite: gameplay real da Clareira Inicial e Floresta Arcana, leitura visual consistente e desempenho medido.
2. Personagens e criaturas: quatro direções, equipamento, animações e fauna integrada. Aceite: deslocamento e interação sem placeholders principais.
3. Combate: palco, animações, efeitos e ciclo de turnos completo. Aceite: combate real jogável e sincronizado.
4. Interface, áudio e atmosfera: HUD, ciclo dia/noite, clima e som. Aceite: sessão completa legível e estável.
5. Multiplayer e otimização: clientes simultâneos, persistência, latência e perfis gráficos. Aceite: evidências de testes reais e métricas registradas.

## Regras de segurança operacional
- Não alterar servidor de produção, Worker, D1 ou segredos sem autorização específica.
- Não contratar serviços pagos nem gerar conteúdo com custo sem autorização explícita.
- Não publicar APK de teste automaticamente a cada commit. Distribuir builds quando houver melhoria integrada que mereça validação.
- Relatar separadamente: implementado, validado automaticamente, validado em aparelho e ainda pendente.