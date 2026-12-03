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
	var extensao_terreno := terreno.mesh.get_aabb().size
	if extensao_terreno.x < 78.0 or extensao_terreno.z < 78.0:
		_falhar("O terreno precisa ultrapassar o enquadramento para esconder bordas retangulares.")
		return
	var material_solo := terreno.mesh.surface_get_material(0) as StandardMaterial3D
	if material_solo == null or not material_solo.vertex_color_use_as_albedo or material_solo.albedo_texture != null:
		_falhar("O solo precisa usar variação procedural suave por cor de vértice, sem textura repetitiva.")
		return
	if piloto.get_node_or_null("Camera3D") == null:
		_falhar("A câmera superior inclinada não foi criada.")
		return
	var camera := piloto.get_node("Camera3D") as Camera3D
	if camera.size < 36.0 or camera.size > 40.0:
		_falhar("O enquadramento amplo deve mostrar a clareira e as copas sem cortes.")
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
	if arvores < 16:
		_falhar("O piloto precisa de dezesseis árvores 3D em maciços irregulares nas bordas da clareira.")
		return
	var arvore_real := piloto.get_node_or_null("Arvore_00") as Node3D
	if arvore_real == null:
		_falhar("A primeira árvore procedural 3D não foi instanciada.")
		return
	if arvore_real.get_node_or_null("Tronco") == null or arvore_real.get_node_or_null("CopaOrganica") == null:
		_falhar("A árvore de copa larga precisa ter tronco e copa volumétrica integrados.")
		return
	var arvore_segunda := piloto.get_node_or_null("Arvore_01") as Node3D
	if arvore_segunda == null:
		_falhar("O segundo exemplar 3D de árvore não foi instanciado.")
		return
	if arvore_real.scale.distance_to(arvore_segunda.scale) < 0.08:
		_falhar("As árvores não podem repetir exatamente a mesma silhueta e proporção.")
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
	var quantidade_samambaias := 0
	for filho in piloto.get_children():
		if filho.name.begins_with("Samambaia_"):
			quantidade_samambaias += 1
	if quantidade_samambaias < 18:
		_falhar("O sub-bosque precisa manter pelo menos dezoito pontos de samambaias 3D.")
		return
	var samambaia := piloto.get_node_or_null("Samambaia_00") as MeshInstance3D
	if samambaia == null or samambaia.mesh == null or not samambaia.mesh is ArrayMesh:
		_falhar("A samambaia precisa ser uma malha 3D própria, não um disco ou sprite provisório.")
		return
	if piloto.get_node_or_null("Margem_Rio") == null:
		_falhar("As margens do riacho não foram criadas.")
		return
	if piloto.get_node_or_null("Rio") == null:
		_falhar("O pequeno curso d'água não foi criado.")
		return
	if piloto.get_node_or_null("Trilha_Norte") == null or piloto.get_node_or_null("Trilha_Sudeste") == null:
		_falhar("As duas rotas de exploração não foram criadas.")
		return

	print("TESTE PILOTO 2.5D: terreno amplo sem bordas, câmera, luz, %d árvores em maciços, %d arbustos, %d samambaias, água suavizada e trilhas." % [arvores, arbustos, quantidade_samambaias])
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
