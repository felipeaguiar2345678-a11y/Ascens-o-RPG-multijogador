extends SceneTree

func _initialize() -> void:
	call_deferred("_verificar")

func _verificar() -> void:
	var cena := load("res://scenes/jogador.tscn") as PackedScene
	if cena == null:
		push_error("Cena do jogador não pôde ser carregada.")
		quit(1)
		return
	var jogador := cena.instantiate() as CharacterBody2D
	root.add_child(jogador)
	await process_frame
	var avatar := jogador.get_node_or_null("AvatarPersonagem")
	if avatar == null or avatar.get_child_count() == 0:
		push_error("O jogador sem perfil remoto precisa exibir um avatar humano padrão.")
		jogador.queue_free()
		await process_frame
		quit(1)
		return
	jogador.queue_free()
	await process_frame
	print("TESTE DO AVATAR PADRÃO: personagem visível antes da chegada do perfil remoto.")
	quit(0)
