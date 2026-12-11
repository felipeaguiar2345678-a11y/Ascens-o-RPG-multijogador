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
		falhas.append("Relevo procedural não apresenta variação entre regiões da clareira.")

	if mundo.jogador == null:
		falhas.append("Jogador não foi instanciado no mundo.")
	else:
		var pos := mundo.jogador.global_position
		var altura_solo := mundo.altura_terreno(pos.x, pos.z)
		if pos.y <= altura_solo or pos.y > altura_solo + 0.1:
			falhas.append("Spawn do jogador precisa começar praticamente apoiado no terreno, sem flutuar.")
		if pos.x < 0.0 or pos.x > 80.0 or pos.z < 0.0 or pos.z > 80.0:
			falhas.append("Spawn do jogador está fora dos limites do terreno.")

	mundo.queue_free()
	await process_frame
	if not falhas.is_empty():
		for falha in falhas:
			push_error(falha)
		quit(1)
		return
	print("OK: terreno procedural 3D, colisão trimesh, relevo variável e spawn alinhado.")
	quit(0)
