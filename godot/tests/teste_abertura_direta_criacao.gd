extends SceneTree
## Garante que a criação de personagem pode ser aberta diretamente como primeira tela,
## sem depender da interface de login.

func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	print("CRIACAO_DIRETA_DIAG 01: carregando cena")
	var packed := load("res://scenes/criacao_personagem.tscn") as PackedScene
	if packed == null:
		_falhar("A cena de criação não pôde ser carregada diretamente.")
		return

	var tela := packed.instantiate() as Control
	if tela == null:
		_falhar("A cena de criação não gerou um Control.")
		return
	root.add_child(tela)
	current_scene = tela
	await process_frame

	if current_scene != tela or tela.name != "CriacaoPersonagem":
		_falhar("A criação direta não permaneceu como cena atual.")
		return
	print("CRIACAO_DIRETA_DIAG 02: cena montada")

	for propriedade in ["campo_nome", "escolha_sexo", "escolha_aparencia", "escolha_raca", "escolha_classe", "texto_estado", "botao_criar", "preview_avatar"]:
		if tela.get(propriedade) == null:
			_falhar("A interface direta não criou o controle: " + propriedade)
			return

	var botao := tela.get("botao_criar") as Button
	if botao == null or botao.text != "CRIAR PERSONAGEM E ENTRAR NO MUNDO":
		_falhar("O botão principal de criação não está disponível.")
		return

	# Em --headless não há garantia de frame_post_draw; a primeira process_frame
	# já confirmou a entrada em SceneTree. Validamos a visibilidade sem aguardar GPU.
	if not tela.is_visible_in_tree() or tela.get_viewport().get_visible_rect().size.x <= 0.0:
		_falhar("A tela direta não ficou visível após a primeira renderização.")
		return

	var avatar_previa := tela.get("preview_avatar") as Node2D
	if avatar_previa == null or avatar_previa.get_child_count() == 0:
		_falhar("A prévia visual do personagem não foi montada.")
		return
	var opcoes_aparencia := tela.get("escolha_aparencia") as OptionButton
	for indice in range(opcoes_aparencia.item_count):
		if "elmo" in str(opcoes_aparencia.get_item_metadata(indice)):
			_falhar("A criação ainda oferece elmo como aparência inicial.")
			return
	print("CRIACAO_DIRETA_DIAG 03: controles, prévia visual e primeiro quadro validados")
	print("ABERTURA DIRETA OK: criação de personagem abriu sem depender do login.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE CRIACAO DIRETA: " + mensagem)
	quit(1)
