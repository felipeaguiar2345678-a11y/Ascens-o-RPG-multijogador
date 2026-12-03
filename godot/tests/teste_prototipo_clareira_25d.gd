extends SceneTree

func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var packed := load("res://scenes/prototipo_clareira_25d.tscn") as PackedScene
	if packed == null:
		_falhar("A cena isolada do piloto 2.5D não pôde ser carregada.")
		return
	var piloto := packed.instantiate() as Node3D
	if piloto == null:
		_falhar("A raiz do piloto 2.5D não é Node3D.")
		return
	root.add_child(piloto)
	await process_frame

	var terreno := piloto.get_node_or_null("Terreno") as MeshInstance3D
	if terreno == null or terreno.mesh == null or terreno.mesh.get_surface_count() == 0:
		_falhar("A malha do terreno 2.5D não foi gerada.")
		return
	if piloto.get_node_or_null("Camera3D") == null:
		_falhar("A câmera superior inclinada não foi criada.")
		return
	if piloto.get_node_or_null("Personagem_Referencia") == null:
		_falhar("O manequim 3D de escala não foi integrado ao terreno.")
		return
	if piloto.get_node_or_null("LuzPrincipal") == null:
		_falhar("A luz principal do ambiente não foi criada.")
		return

	var arvores := 0
	var arbustos := 0
	for filho in piloto.get_children():
		if filho.name.begins_with("Arvore_"):
			arvores += 1
		elif filho.name.begins_with("Arbusto_"):
			arbustos += 1
	if arvores < 10:
		_falhar("O piloto precisa de ao menos dez árvores 3D no anel de vegetação.")
		return
	if arbustos < 12:
		_falhar("O piloto precisa de sub-bosque modular suficiente para testar densidade.")
		return
	if piloto.get_node_or_null("Rio") == null:
		_falhar("O pequeno curso d'água não foi criado.")
		return
	if piloto.get_node_or_null("Trilha_Norte") == null or piloto.get_node_or_null("Trilha_Sudeste") == null:
		_falhar("As duas rotas de exploração não foram criadas.")
		return

	print("TESTE PILOTO 2.5D: terreno em malha, câmera, luz, %d árvores, %d arbustos, água e trilhas carregados." % [arvores, arbustos])
	piloto.queue_free()
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE PILOTO 2.5D: " + mensagem)
	quit(1)
