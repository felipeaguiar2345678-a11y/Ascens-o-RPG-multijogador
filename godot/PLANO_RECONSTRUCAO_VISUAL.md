# Plano de reconstrução visual — Ascensão do Soberano

Este plano transforma os critérios visuais obrigatórios em etapas de implementação e aceite. Registrar uma etapa não significa concluí-la: cada item só muda para concluído após integração no gameplay, validação no Godot e evidência visual.

## Direção de qualidade

- O protótipo atual é uma base técnica, não representa a qualidade final pretendida.
- Não aceitar retângulos, polígonos genéricos, ícones soltos ou sprites temporários como arte final.
- Não usar mockup ou imagem promocional como prova de integração.
- Preservar o multiplayer e a autoridade do servidor enquanto a apresentação visual é refeita.
- Não contratar serviços pagos nem consumir geração paga sem autorização explícita.
- APK de usuário só volta a ser distribuído depois do aceite visual e funcional da mini versão.

## Ordem de trabalho

### Etapa 1 — Direção de arte e mundo jogável
- [ ] Definir uma paleta e linguagem visual coerentes para Clareira Inicial, Floresta Arcana e Aurelia.
- [x] Definir a geografia principal em cinco continentes separados pelo Mar Eterno, com quatro travessias estreitas.
- [ ] Construir terreno contínuo com textura, variação de solo, trilhas e transições naturais.
- [x] Criar mapa autoral Tiled da Clareira Inicial com camadas de árvores e sub-bosque; validação visual final ainda pendente.
- [ ] Integrar vegetação em camadas, árvores com copa, raízes, pedras, flores e elementos de primeiro plano.
- [x] Substituir a dispersão automática de árvores e touceiras por objetos posicionados no arquivo Tiled; revisar densidade na captura de gameplay.
- [ ] Refazer construções com silhuetas legíveis, telhados, portas, janelas e detalhes.
- [ ] Compor Aurelia ao sul com escala e atmosfera de distância.
- [ ] Rever colisões, sombras, iluminação e legibilidade em tela Android.
- **Aceite:** captura de gameplay navegável mostrando a clareira, a borda da floresta e Aurelia; nenhum elemento principal usa placeholder geométrico.

### Etapa 2 — Personagem e criaturas
- [ ] Criar identidade visual consistente para o avatar nas quatro direções.
- [ ] Distinguir raças por anatomia e silhueta; manter compatibilidade entre corpo e equipamento.
- [ ] Integrar caminhada, repouso e ações essenciais.
- [ ] Criar modelos visuais próprios para as criaturas do primeiro bioma.
- [ ] Integrar animações de repouso, deslocamento, ataque, dano e derrota.
- [ ] Conferir escala e leitura em dispositivos móveis.
- **Aceite:** personagem equipado e criaturas reconhecíveis em gameplay, sem desenhos geométricos substitutos.

### Etapa 3 — Combate
- [ ] Criar palco ilustrado coerente com o bioma e perspectiva definida: costas do herói, frente da criatura.
- [ ] Reutilizar a identidade visual do personagem e da criatura do mundo.
- [ ] Implementar animações de ataque, defesa, dano, carga, quebra de postura e derrota.
- [ ] Dar identidade visual própria às habilidades e às quatro ações.
- [ ] Permitir selecionar até três alvos por toque.
- [ ] Validar o ciclo de turnos e respostas do servidor com mensagens claras de estado.
- **Aceite:** combate completo do início ao resultado, testado tocando alvos e comandos, com evidência em vídeo.

### Etapa 4 — Interface e acabamento
- [ ] Refinar HUD, minimapa, relógio, inventário, diálogos e painéis.
- [ ] Garantir textos em português e hierarquia visual legível.
- [ ] Integrar efeitos, áudio e feedback tátil sem poluir a tela.
- [ ] Revisar acessibilidade, safe areas, orientação e desempenho Android.
- **Aceite:** sessão contínua sem telas provisórias, controles inacessíveis ou travamentos.

### Etapa 5 — Multiplayer real e liberação
- [ ] Validar dois clientes simultâneos no mesmo mundo compartilhado.
- [ ] Confirmar movimento, presença, interação, encontro e combate sincronizados.
- [ ] Confirmar persistência após sair e entrar novamente.
- [ ] Registrar capturas e resultados dos testes.
- [ ] Só então liberar compilação APK para teste externo.
- **Aceite:** checklist visual e funcional completo, com evidências e testes aprovados.

## Estado inicial

- [x] Critérios visuais obrigatórios consultados e adotados como bloqueio de aceite.
- [x] Exportação automática de APK em todo push removida para evitar distribuir protótipos prematuramente.
- [ ] Etapa 1 — Direção de arte e mundo jogável: não iniciada.
- [ ] Etapas 2–5: não iniciadas.

## Regra de transparência

Nunca declarar multiplayer, arte, combate ou mini versão concluídos com base apenas em compilação bem-sucedida. Relatar separadamente o que foi implementado, o que foi validado automaticamente e o que ainda precisa de teste real no dispositivo.
