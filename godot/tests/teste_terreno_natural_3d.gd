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

	var terreno := mundo.get_node_or_null("TerrenoNatural3D") as Node3D
	var corpo := mundo.get_node_or_null("ColisaoTerreno") as Node3D
	var vegetacao := mundo.get_node_or_null("Vegetacao") as Node3D
	var colisoes_vegetacao := mundo.get_node_or_null("ColisoesVegetacao") as Node3D
	if terreno == null or terreno.get_child_count() != 9:
		falhas.append("O streaming precisa manter nove chunks visuais de terreno.")
	if corpo == null or corpo.get_child_count() != 9:
		falhas.append("O streaming precisa manter nove chunks de colisão de terreno.")
	if vegetacao == null or vegetacao.get_child_count() != 9:
		falhas.append("A vegetação precisa acompanhar os nove chunks ativos.")
	if colisoes_vegetacao == null or colisoes_vegetacao.get_child_count() != 9:
		falhas.append("As colisões de troncos precisam acompanhar os nove chunks ativos.")

	if terreno != null and corpo != null:
		for filho in terreno.get_children():
			var malha := filho.get_node_or_null("Malha") as MeshInstance3D
			if malha == null or malha.mesh == null:
				falhas.append("Chunk sem malha de terreno: " + filho.name)
				continue
			var material_solo := malha.mesh.surface_get_material(0) as ShaderMaterial
			if material_solo == null or material_solo.shader == null:
				falhas.append("Chunk sem material procedural de solo: " + filho.name)
			else:
				var codigo_shader := material_solo.shader.code
				if not codigo_shader.contains("vec2 p = UV;"):
					falhas.append("Shader do terreno não usa coordenadas UV contínuas do mundo: " + filho.name)
				if codigo_shader.contains("MODEL_MATRIX"):
					falhas.append("Shader do terreno ainda depende da matriz do chunk: " + filho.name)
				if not codigo_shader.contains("folha_forma") or not codigo_shader.contains("fbm"):
					falhas.append("Material do solo não contém manchas orgânicas e detalhes de folhas: " + filho.name)
				if not codigo_shader.contains("solo_medio = vec3(0.40, 0.58, 0.18)"):
					falhas.append("Paleta do solo não usa o verde médio aprimorado: " + filho.name)
				if codigo_shader.contains("shadows_disabled"):
					falhas.append("Material do solo não deve desativar a recepção de sombras: " + filho.name)
			var arrays := malha.mesh.surface_get_arrays(0)
			if arrays.size() <= Mesh.ARRAY_TEX_UV or (arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array).is_empty():
				falhas.append("Chunk sem coordenadas UV para textura contínua: " + filho.name)
		for filho in corpo.get_children():
			var corpo_chunk := filho.get_node_or_null("Colisao") as StaticBody3D
			var forma := corpo_chunk.get_node_or_null("Altimetria") as CollisionShape3D if corpo_chunk != null else null
			if forma == null or not (forma.shape is HeightMapShape3D):
				falhas.append("Chunk sem colisão HeightMap: " + filho.name)

	if vegetacao != null:
		var total_instancias := 0
		var tipos_visuais: Dictionary = {}
		for chunk in vegetacao.get_children():
			for visual in chunk.get_children():
				if visual is MultiMeshInstance3D and visual.multimesh != null:
					total_instancias += visual.multimesh.instance_count
					tipos_visuais[visual.name] = visual.multimesh.instance_count
		if total_instancias < 80:
			falhas.append("A vegetação natural básica dos chunks ativos ficou abaixo de 80 instâncias.")
		for tipo in ["FloresDiscretas", "Pedras", "GramaBaixa", "Samambaias", "Trevos"]:
			if not tipos_visuais.has(tipo) or int(tipos_visuais.get(tipo, 0)) <= 0:
				falhas.append("Detalhe natural discreto ausente nos chunks ativos: " + tipo)
	if colisoes_vegetacao != null:
		var total_troncos := 0
		for chunk in colisoes_vegetacao.get_children():
			total_troncos += chunk.get_child_count()
		if total_troncos <= 0:
			falhas.append("Nenhuma colisão de tronco foi instanciada nos chunks ativos.")

	if absf(mundo.altura_terreno(12.0, 14.0) - mundo.altura_terreno(68.0, 61.0)) < 0.05:
		falhas.append("Relevo procedural não apresenta variação entre regiões.")

	if mundo.jogador == null:
		falhas.append("Jogador não foi instanciado no mundo.")
	else:
		var pos := posicao_spawn_inicial
		var solo := mundo.altura_terreno(pos.x, pos.z)
		if not is_equal_approx(pos.y, solo + 0.03):
			falhas.append("Posição de spawn configurada não corresponde à altura do terreno.")
		if pos.x < 0.0 or pos.x > 80.0 or pos.z < 0.0 or pos.z > 80.0:
			falhas.append("Spawn fora dos limites do terreno.")
		if not mundo.jogador.is_on_floor():
			falhas.append("Jogador não estabilizou sobre a colisão do terreno após doze quadros físicos.")
		var deslocamento_spawn := Vector2(mundo.jogador.global_position.x, mundo.jogador.global_position.z).distance_to(Vector2(pos.x, pos.z))
		if deslocamento_spawn > 0.75:
			falhas.append("Jogador sofreu deslocamento horizontal excessivo ao assentar no terreno.")

	var chunks_antes: Array = mundo.call("obter_chunks_terreno_ativos")
	mundo.jogador.global_position.x = 45.0
	mundo.call("atualizar_streaming_terreno", true)
	await process_frame
	var chunks_depois: Array = mundo.call("obter_chunks_terreno_ativos")
	if chunks_depois.size() != 9 or chunks_depois == chunks_antes:
		falhas.append("Chunks do terreno não foram substituídos ao mudar de setor.")
	if vegetacao != null and vegetacao.get_child_count() != 9:
		falhas.append("A vegetação antiga não foi descarregada ou a nova não foi carregada.")
	if colisoes_vegetacao != null and colisoes_vegetacao.get_child_count() != 9:
		falhas.append("As colisões antigas não foram descarregadas com seus chunks.")

	# Força outro ciclo de vento após descarregar os chunks antigos. O ciclo
	# deve descartar referências liberadas antes de tentar convertê-las ou animá-las.
	mundo.call("_atualizar_vento", 0.016)
	for grupo_animacao in mundo.get("_vegetacao_animada"):
		var referencia_visual: Variant = grupo_animacao.get("visual")
		if not is_instance_valid(referencia_visual):
			falhas.append("O ciclo de vento manteve referência inválida após o streaming.")
			break

	mundo.queue_free()
	await process_frame
	if not falhas.is_empty():
		for falha in falhas:
			push_error(falha)
		quit(1)
		return
	print("OK: terreno, vegetação MultiMesh e colisões são carregados/descarregados por chunk.")
	quit(0)
