extends SceneTree
## Exercita as mesmas trocas de cena do fluxo real, sem precisar de credenciais Firebase
## nem conectar a um servidor remoto.

func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	print("ENTRADA_DIAG 01: iniciando teste de login")
	var login_packed := load("res://scenes/conexao_multiplayer.tscn") as PackedScene
	if login_packed == null:
		_falhar("A cena de login não pôde ser carregada.")
		return

	# O teste executa como SceneTree sem uma cena de projeto configurada.
	# Define o login como cena atual inicial para que as trocas de produção
	# (change_scene_to_packed) tenham a mesma precondição do jogo iniciado.
	var login_inicial := login_packed.instantiate() as Control
	if login_inicial == null:
		_falhar("A instância inicial da tela de login não pôde ser criada.")
		return
	root.add_child(login_inicial)
	current_scene = login_inicial
	await process_frame

	var login := current_scene as Control
	if login == null or login.name != "ConexaoMultiplayer":
		_falhar("A tela de login não se tornou a cena atual.")
		return
	if not (login.get("campo_email") is LineEdit) or not (login.get("campo_senha") is LineEdit):
		_falhar("A tela de login não criou seus campos.")
		return

	# Simula somente o sinal de autenticação concluída. Não altera tokens nem
	# autentica a conta de teste; chama a mesma transição usada pelo Firebase.
	print("ENTRADA_DIAG 02: login montado; simulando autenticacao")
	login.call("_ao_autenticacao_concluida", "uid-fluxo-teste", "teste@ascensao.invalid")
	await process_frame
	await process_frame

	print("ENTRADA_DIAG 03: transicao para criacao concluida")
	var criacao := current_scene as Control
	if criacao == null or criacao.name != "CriacaoPersonagem":
		_falhar("O login não conseguiu trocar para a criação de personagem.")
		return
	if not (criacao.get("campo_nome") is LineEdit) or not (criacao.get("botao_criar") is Button):
		_falhar("A criação de personagem não inicializou os controles principais.")
		return

	# O perfil ainda sem personagem não pode pular a criação.
	criacao.call("_ao_receber_perfil", {"personagemCriado": false})
	await process_frame
	if current_scene != criacao:
		_falhar("Um perfil sem personagem avançou indevidamente para o mundo.")
		return

	# Simula o snapshot autoritativo que o servidor envia após criar o personagem.
	# Uma confirmação repetida não pode iniciar duas trocas de cena.
	print("ENTRADA_DIAG 04: perfil confirmado; solicitando entrada no mundo")
	criacao.call("_ao_receber_perfil", {"personagemCriado": true})
	criacao.call("_ao_receber_perfil", {"personagemCriado": true})
	await process_frame
	await process_frame
	await process_frame

	print("ENTRADA_DIAG 05: aguardando cena do mundo")
	var mundo := current_scene as Node2D
	if mundo == null or mundo.name != "MundoPrincipal":
		_falhar("A criação de personagem não conseguiu entrar no mundo principal.")
		return

	print("ENTRADA_DIAG 06: cena do mundo pronta; validando jogador")
	var jogador := mundo.get_node_or_null("Jogador") as CharacterBody2D
	if jogador == null:
		_falhar("A cena do mundo abriu, mas não criou o jogador.")
		return
	if jogador.get_node_or_null("AvatarPersonagem") == null:
		_falhar("O mundo abriu, mas o avatar não foi criado.")
		return
	var camera := jogador.get_node_or_null("Camera2D") as Camera2D
	if camera == null or not camera.is_current():
		_falhar("A câmera principal não ficou ativa após a transição.")
		return

	var mapa := mundo.get_node_or_null("VegetacaoMapaTiled")
	if mapa == null or not bool(mapa.get("esta_carregado")):
		_falhar("O mundo abriu sem carregar o mapa da Clareira Inicial.")
		return

	print("ENTRADA_DIAG 07: jogador, avatar, camera e mapa validados")
	# A troca de cena não basta: aguarda a árvore estabilizar. Em --headless,
	# frame_post_draw pode nunca ser emitido; a visibilidade/viewport são o gate
	# determinístico aqui. A captura visual roda em workflow separado com GPU.
	await process_frame
	await process_frame
	if not mundo.is_visible_in_tree() or not jogador.is_visible_in_tree():
		_falhar("O mundo ou o jogador não ficou visível após o primeiro desenho.")
		return
	if not camera.enabled or not camera.is_current():
		_falhar("A câmera perdeu a ativação durante a primeira renderização.")
		return
	var tamanho_quadro := get_root().get_viewport().get_visible_rect().size
	if tamanho_quadro.x <= 0.0 or tamanho_quadro.y <= 0.0:
		_falhar("A janela não possui uma área de renderização válida.")
		return

	print("ENTRADA_DIAG 08: primeiro quadro renderizado")
	print("FLUXO DE ENTRADA OK: login -> criação -> mundo, jogador, avatar, câmera, mapa e primeiro quadro renderizado.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE FLUXO DE ENTRADA: " + mensagem)
	quit(1)
