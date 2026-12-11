extends SceneTree

const CENA_MUNDO: PackedScene = preload("res://scenes/3d/mundo_3d.tscn")

func _initialize() -> void:
	_testar()

func _testar() -> void:
	var falhas: Array[String] = []
	var mundo := CENA_MUNDO.instantiate() as MundoReconstrucao3D
	if mundo == null:
		push_error("Cena do mundo 3D não instancia MundoReconstrucao3D.")
		quit(1)
		return
	root.add_child(mundo)
	await process_frame
	var posicao_spawn_inicial := mundo.posicao_spawn_inicial_3d
	for quadro in range(12):
		await physics_frame

	var terreno := mundo.get_node_or_null("TerrenoNatural3D") as MeshInstance3D
	var corpo := mundo.get_node_or_null("ColisaoTerreno") as StaticBody3D
	if terreno == null or terreno.mesh == null:
		falhas.append("Malha de terreno natural não foi criada.")
	if corpo == null or corpo.get_node_or_null("ColisaoTrimesh") == null:
		falhas.append("Colisão trimesh do terreno não foi criada.")
	elif (corpo.get_node("ColisaoTrimesh") as CollisionShape3D).shape == null:
		falhas.append("Shape de colisão do terreno está vazio.")

	if absf(mundo.altura_terreno(12.0, 14.0) - mundo.altura_terreno(68.0, 61.0)) < 0.05:
		falhas.append("Relevo procedural não apresenta variação entre regiões.")

	var vegetacao := mundo.get_node_or_null("Vegetacao") as Node3D
	if vegetacao == null:
		falhas.append("Agrupador de vegetação 3D não foi criado.")
	else:
		for nome in ["ArvoresComuns", "PinheirosAltos", "Arbustos", "GramaAlta"]:
			var visual := vegetacao.get_node_or_null(nome) as MultiMeshInstance3D
			if visual == null or visual.multimesh == null or visual.multimesh.instance_count <= 0:
				falhas.append("Instâncias de vegetação ausentes ou vazias: " + nome)
	var colisoes := mundo.get_node_or_null("ColisoesVegetacao")
	if colisoes == null or colisoes.get_child_count() < 8:
		falhas.append("Colisões dos troncos não foram criadas em quantidade suficiente.")

	if mundo.jogador == null:
		falhas.append("Jogador não foi instanciado no mundo.")
	else:
		var pos := posicao_spawn_inicial
		var solo := mundo.altura_terreno(pos.x, pos.z)
		if not is_equal_approx(pos.y, solo + 0.03):
			falhas.append("Posição de spawn configurada não corresponde à altura do terreno.")
		if pos.x < 0.0 or pos.x > 80.0 or pos.z < 0.0 or pos.z > 80.0:
			falhas.append("Spawn fora dos limites do terreno.")
		print("DIAGNOSTICO TERRENO: spawn=", pos, " atual=", mundo.jogador.global_position, " altura_solo_atual=", mundo.altura_terreno(mundo.jogador.global_position.x, mundo.jogador.global_position.z), " velocidade=", mundo.jogador.velocity, " no_chao=", mundo.jogador.is_on_floor(), " colisoes=", mundo.jogador.get_slide_collision_count())
		for indice_colisao in range(mundo.jogador.get_slide_collision_count()):
			var colisao: KinematicCollision3D = mundo.jogador.get_slide_collision(indice_colisao)
			print("COLISAO JOGADOR: normal=", colisao.get_normal(), " collider=", colisao.get_collider().name if colisao.get_collider() != null else "null")
		var origem_raio := mundo.jogador.global_position + Vector3(0.0, 5.0, 0.0)
		var fim_raio := mundo.jogador.global_position - Vector3(0.0, 5.0, 0.0)
		var parametros_raio := PhysicsRayQueryParameters3D.create(origem_raio, fim_raio)
		print("RAYCAST TERRENO: ", mundo.get_world_3d().direct_space_state.intersect_ray(parametros_raio))
		if not mundo.jogador.is_on_floor():
			falhas.append("Jogador não estabilizou sobre a colisão do terreno após três quadros físicos.")
		var deslocamento_spawn := Vector2(mundo.jogador.global_position.x, mundo.jogador.global_position.z).distance_to(Vector2(pos.x, pos.z))
		if deslocamento_spawn > 0.75:
			falhas.append("Jogador sofreu deslocamento horizontal excessivo ao assentar no terreno.")

	mundo.queue_free()
	await process_frame
	if not falhas.is_empty():
		for falha in falhas:
			push_error(falha)
		quit(1)
		return
	print("OK: terreno procedural, vegetação MultiMesh, troncos físicos e spawn alinhado.")
	quit(0)
