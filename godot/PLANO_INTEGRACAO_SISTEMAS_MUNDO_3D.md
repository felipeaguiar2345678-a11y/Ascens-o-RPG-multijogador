# Plano de integração dos sistemas no mundo 3D

**Status:** plano técnico ativo; itens só mudam para concluídos após implementação e testes.
**Motor:** Godot 4.7.2.
**Branch:** `feat/integracao-sistemas-mundo-3d`.
**Base:** commit `9433c0bd8e8a0392daa7386f48a278896c7306ba`.
**Regra:** nenhuma etapa autoriza merge em `main`, deploy, migração de produção ou APK.

## Objetivo

Transformar Ascensão do Soberano em um MMORPG 3D contínuo, compartilhado e persistente. O cliente 3D apresenta o mundo e envia intenções; o servidor continua responsável por validar ações, estado, combate, recompensas e persistência. A apresentação 2D antiga não é destino final, mas seus contratos e regras só serão removidos depois de substituição comprovada.

## Auditoria inicial confirmada no repositório

- `project.godot` já declara a descrição de MMORPG 3D e carrega `GerenciadorAreas3D` como autoload.
- A cena principal ainda é `res://scenes/conexao_multiplayer.tscn`; a entrada no mundo 3D ainda precisa ser consolidada como fluxo completo.
- `CatalogoRegioes3D` registra atualmente `clareira_inicial` como região ativa de 80 × 80 m.
- `GerenciadorAreas3D` faz transições para interiores e retorno ao exterior, mas não é ainda um streaming geral de regiões conectadas.
- `JogadorMundo3D` já movimenta o personagem com câmera relativa e envia snapshots espaciais pelo autoload de rede.
- `FaunaEspacial3D` recebe listas/atualizações e interpola posições, mas ainda cria âncoras Node3D sem modelo real; não tratar isso como criaturas visuais concluídas.
- Há sistemas de domínio reutilizáveis para combate, drops, ecologia, população de criaturas, equipamentos, moedas, invocações, missões, recursos e progressão.
- `SistemaCombate` contém regras de turno e estado de batalha; sua integração visual deve ocorrer no mesmo espaço 3D, sem trocar para uma arena isolada.
- O servidor dedicado possui ciclo de lease, encerramento e sincronização global; essas garantias não podem ser enfraquecidas por refatoração de gameplay.
- Existem testes automatizados extensos em Godot e Cloudflare; cada fatia deve acrescentar testes focados e preservar a suíte existente.

## Arquitetura-alvo

1. **Cliente 3D:** cenas regionais, terreno, iluminação, vegetação, personagens, criaturas, NPCs, objetos, câmera, controles móveis e HUD.
2. **Adaptadores:** convertem snapshots e eventos de rede em estados visuais; nenhuma entidade visual passa a ser autoridade.
3. **Domínio:** regras puras e independentes de cena para combate, atributos, itens, drops, missões, ecologia, progressão e economia.
4. **Servidor autoritativo:** valida movimento, região, interações, combate, inventário, recompensas, comércio, eventos e persistência.
5. **Persistência versionada:** snapshots compatíveis, validação de payload, migração explícita e proteção contra sobrescrita de dados inválidos.

## Ordem de implementação

### Etapa A — Contratos e fluxo de entrada 3D
- Formalizar estado de sessão, perfil, região atual e snapshot espacial.
- Garantir que o login/seleção de personagem leve à cena regional 3D com restauração de posição.
- Definir tratamento de desconexão, reconexão, timeout e região inválida.
- Preservar o protocolo legado até existir adaptador validado.

### Etapa B — Entidades compartilhadas
- Jogador local e jogadores remotos com interpolação e remoção segura.
- Criaturas e grupos com identidade persistente, modelo 3D real, animação e LOD.
- NPCs e recursos com interação contextual e estado replicado.
- Culling/streaming por distância, região e relevância de rede.

### Etapa C — Combate no mundo
- Iniciar encontro sem trocar de cena e sem congelar terceiros.
- Replicar participantes, alvo, turno, ação e resultado confirmados pelo servidor.
- Manter criaturas não participantes e jogadores externos ativos.
- Integrar animações e efeitos à confirmação de ação, nunca usar efeito visual como autoridade de dano.

### Etapa D — Inventário, equipamento e progressão
- Uma fonte de verdade para inventário e slots equipados.
- Visualização 3D do equipamento aplicado ao avatar.
- Recompensas idempotentes, moeda e progressão persistidas no servidor.
- Testes de reconexão para impedir duplicação/perda de itens.

### Etapa E — Ecologia, missões e mundo persistente
- Zonas de spawn por região, habitat, horário e condições ambientais.
- Estados de criatura e recursos consistentes para jogadores próximos.
- Missões e NPCs vinculados a locais e eventos do mundo.
- Eventos globais, lua/noite e chefe mundial sincronizados.

### Etapa F — Regiões e streaming
- Região como pacote de cena/dados com limites, pontos de entrada/saída e dependências.
- Pré-carregamento e troca sem perda de estado.
- Regiões simultâneas no mesmo mundo persistente, sem carregar o continente inteiro.
- A Clareira Inicial permanece em 80 × 80 m; sua borda externa é cenográfica, não expansão jogável.

### Etapa G — Qualidade e Android
- Benchmark de renderer, memória, frame time, draw calls, sombras, transparência e temperatura.
- Perfis de qualidade e controles touch.
- Testes com múltiplos clientes e aparelho Android real antes de qualquer publicação.

## Regras de execução

- Cada etapa deve ser dividida em fatias pequenas, com arquivos e testes identificáveis.
- Não criar sistemas paralelos quando já existir um domínio equivalente; adaptar o sistema existente.
- Não apagar assets originais, LODs, fontes Blender ou contratos persistidos sem migração aprovada.
- Não introduzir serviços pagos, APIs pagas ou assets pagos sem autorização específica.
- Não afirmar que um sistema está pronto apenas porque existe um script ou documento.
- Rodar validação direcionada e suíte completa antes de considerar uma etapa concluída.
- Manter esta branch e PR em rascunho até revisão; nunca mesclar automaticamente.

## Primeiro alvo de implementação

Consolidar o fluxo de entrada e restauração no mundo 3D e os contratos entre perfil, sessão, região e snapshot. Esse é o eixo que conecta os sistemas já existentes sem reescrever combate, inventário ou ecologia antes de saber que o jogador entra no mundo com estado consistente.
