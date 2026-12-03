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
	var camera := piloto.get_node("Camera3D") as Camera3D
	if camera.size < 32.0 or camera.size > 35.0:
		_falhar("O enquadramento deve mostrar a clareira e a copa das árvores sem cortes.")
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
	var arvore_real := piloto.get_node_or_null("Arvore_3D_00")
	if arvore_real == null:
		_falhar("O modelo 3D CC0 de árvore não foi instanciado no piloto.")
		return
	var malha_arvore := _encontrar_malha(arvore_real)
	if malha_arvore == null or malha_arvore.mesh == null or malha_arvore.mesh.get_surface_count() < 2:
		_falhar("O modelo 3D da árvore precisa expor as superfícies separadas de casca e folhas.")
		return
	var arvore_segunda := piloto.get_node_or_null("Arvore_3D_01") as Node3D
	if arvore_segunda == null:
		_falhar("O segundo exemplar 3D de árvore não foi instanciado.")
		return
	if arvore_real.scale.distance_to(arvore_segunda.scale) < 0.08:
		_falhar("As árvores não podem repetir exatamente a mesma silhueta e proporção.")
		return
	var material_casca := malha_arvore.get_surface_override_material(0) as StandardMaterial3D
	var material_folhas := malha_arvore.get_surface_override_material(1) as StandardMaterial3D
	if material_casca == null or material_folhas == null:
		_falhar("As superfícies da árvore precisam receber materiais próprios.")
		return
	if not material_casca.vertex_color_use_as_albedo or not material_folhas.vertex_color_use_as_albedo:
		_falhar("Os materiais da árvore precisam preservar o sombreado por cores de vértice.")
		return
	if material_folhas.albedo_color.g <= material_folhas.albedo_color.r or material_casca.albedo_color.r <= material_casca.albedo_color.g:
		_falhar("A árvore precisa ter folhagem verde e casca marrom, não superfícies brancas.")
		return
	if arbustos < 12:
		_falhar("O piloto precisa de sub-bosque modular suficiente para testar densidade.")
		return
	var primeiro_arbusto := piloto.get_node_or_null("Arbusto_00")
	if primeiro_arbusto == null or primeiro_arbusto.get_child_count() < 3:
		_falhar("Os arbustos precisam ter massas orgânicas de folhagem agrupadas.")
		return
	for massa in primeiro_arbusto.get_children():
		if not massa is MeshInstance3D or not massa.mesh is ArrayMesh:
			_falhar("O sub-bosque não pode voltar às esferas geométricas provisórias.")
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


func _encontrar_malha(no: Node) -> MeshInstance3D:
	if no is MeshInstance3D:
		return no as MeshInstance3D
	for filho in no.get_children():
		var encontrada := _encontrar_malha(filho)
		if encontrada != null:
			return encontrada
	return null


func _falhar(mensagem: String) -> void:
	push_error("TESTE PILOTO 2.5D: " + mensagem)
	quit(1)
