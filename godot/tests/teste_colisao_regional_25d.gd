extends SceneTree

const PONTE = preload("res://scripts/ponte_coordenadas_25d.gd")
const GERENCIADOR = preload("res://scripts/gerenciador_regioes_terreno_25d.gd")
const SHADER_PISO = preload("res://shaders/piso_floresta_25d.gdshader")

const AREAS := [
	{"nome":"Clareira","posicao":Vector2(1190.0, 1520.0)},
	{"nome":"Floresta","posicao":Vector2(900.0, 1320.0)},
	{"nome":"Aurelia","posicao":Vector2(1260.0, 1010.0)},
	{"nome":"Lago","posicao":Vector2(1530.0, 820.0)},
	{"nome":"Rio","posicao":Vector2(1320.0, 1330.0)},
	{"nome":"Pantano","posicao":Vector2(1815.0, 1450.0)},
	{"nome":"Deserto","posicao":Vector2(600.0, 1700.0)},
	{"nome":"Montanhas","posicao":Vector2(1630.0, 542.0)}
]


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	# A orientação esperada deve ser a mesma que o gerador nativo do Godot
	# produz para a ordem dos triângulos usada no terreno regional.
	var referencia_normais := SurfaceTool.new()
	referencia_normais.begin(Mesh.PRIMITIVE_TRIANGLES)
	referencia_normais.add_vertex(Vector3(0.0, 0.0, 0.0))
	referencia_normais.add_vertex(Vector3(0.0, 0.0, 1.0))
	referencia_normais.add_vertex(Vector3(1.0, 0.0, 0.0))
	referencia_normais.generate_normals()
	var malha_referencia := referencia_normais.commit()
	var normais_referencia: PackedVector3Array = malha_referencia.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
	print("DIAG_NORMAL_GODOT_PLANO=%s" % str(normais_referencia[0]))
	var normal_manual_plana := Vector3(0.0, 1.0, 0.0)
	print("DIAG_NORMAL_MANUAL_PLANO=%s" % str(normal_manual_plana))
	var gerenciador := GERENCIADOR.new() as Node3D
	gerenciador.set("deslocamento_grade_regional_3d", Vector2(12.0, 0.0))
	root.add_child(gerenciador)
	for area: Dictionary in AREAS:
		var mundo: Vector2 = area["posicao"]
		var local: Vector3 = PONTE.mundo_2d_para_local_3d(mundo)
		gerenciador.atualizar_regioes(mundo)
		await physics_frame
		await physics_frame
		var chave: Vector2i = gerenciador.call("_chave_regiao_local", Vector2(local.x, local.z))
		var regioes: Dictionary = gerenciador.get("_regioes_carregadas")
		if not regioes.has(chave):
			_falhar("%s não carregou sua região 2.5D." % area["nome"], gerenciador)
			return
		var regiao := regioes[chave] as Node3D
		var superficie := regiao.get_node_or_null("Superficie") as MeshInstance3D
		var material_solo := superficie.get_active_material(0) as ShaderMaterial if superficie != null else null
		if superficie == null or superficie.mesh == null or superficie.mesh.get_surface_count() == 0:
			_falhar("%s não criou a malha visual do terreno." % area["nome"], gerenciador)
			return
		if str(area["nome"]) == "Clareira":
			# Verifica a mesma coordenada mundial dos dois lados de uma costura.
			# Normais calculadas apenas por chunk deixam uma faixa de iluminação
			# mesmo quando as alturas e os UVs coincidem.
			var chave_vizinha := chave + Vector2i.RIGHT
			var vizinha := regioes.get(chave_vizinha) as Node3D
			var superficie_vizinha := vizinha.get_node_or_null("Superficie") as MeshInstance3D if vizinha != null else null
			var normal_borda_a := _obter_normal_vertice(superficie, gerenciador.tamanho_regiao_3d, 12.0)
			var normal_borda_b := _obter_normal_vertice(superficie_vizinha, 0.0, 12.0)
			if normal_borda_a == Vector3.ZERO or normal_borda_b == Vector3.ZERO:
				_falhar("Não foi possível amostrar as normais na costura entre regiões.", gerenciador)
				gerenciador.queue_free()
				return
			if normal_borda_a.distance_to(normal_borda_b) > 0.001:
				_falhar("As normais do terreno divergem na costura entre regiões vizinhas.", gerenciador)
				gerenciador.queue_free()
				return
		if material_solo == null or material_solo.shader != SHADER_PISO:
			_falhar("%s não recebeu o shader de solo procedural do piloto 2.5D." % area["nome"], gerenciador)
			return
		var arrays_superficie: Array = superficie.mesh.surface_get_arrays(0)
		var uvs_solo: PackedVector2Array = arrays_superficie[Mesh.ARRAY_TEX_UV]
		if uvs_solo.is_empty():
			_falhar("%s não recebeu UVs para a textura procedural de solo." % area["nome"], gerenciador)
			return
		var uv_minimo := Vector2(INF, INF)
		var uv_maximo := Vector2(-INF, -INF)
		for uv: Vector2 in uvs_solo:
			uv_minimo.x = minf(uv_minimo.x, uv.x)
			uv_minimo.y = minf(uv_minimo.y, uv.y)
			uv_maximo.x = maxf(uv_maximo.x, uv.x)
			uv_maximo.y = maxf(uv_maximo.y, uv.y)
		if uv_maximo.x - uv_minimo.x < 0.30 or uv_maximo.y - uv_minimo.y < 0.30:
			_falhar("%s recebeu UVs sem variação espacial suficiente para o detalhe de solo." % area["nome"], gerenciador)
			return
		var corpo := regiao.get_node_or_null("ColisaoTerreno25D") as StaticBody3D
		var forma := corpo.get_node_or_null("FormaTerrenoRegional") as CollisionShape3D if corpo != null else null
		if corpo == null or forma == null or not (forma.shape is HeightMapShape3D):
			_falhar("%s não recebeu colisão HeightMap regional." % area["nome"], gerenciador)
			return
		var heightmap := forma.shape as HeightMapShape3D
		var esperado: int = gerenciador.subdivisoes + 1
		if heightmap.map_width != esperado or heightmap.map_depth != esperado or heightmap.map_data.size() != esperado * esperado:
			_falhar("%s recebeu heightmap incompleto." % area["nome"], gerenciador)
			return
		if corpo.collision_layer != 2 or corpo.collision_mask != 0:
			_falhar("%s não isolou a camada física do piso." % area["nome"], gerenciador)
			return

		# O HeightMap precisa reproduzir as mesmas alturas da malha visual,
		# inclusive nas bordas e no centro de cada região.
		var passo_grade: float = gerenciador.tamanho_regiao_3d / float(gerenciador.subdivisoes)
		if forma.position.distance_to(Vector3(gerenciador.tamanho_regiao_3d * 0.5, 0.0, gerenciador.tamanho_regiao_3d * 0.5)) > 0.001:
			_falhar("%s deslocou o HeightMap em relação à malha visual." % area["nome"], gerenciador)
			return
		if forma.scale.distance_to(Vector3.ONE * passo_grade) > 0.001:
			_falhar("%s aplicou escala incorreta ao HeightMap." % area["nome"], gerenciador)
			return
		for indice_z in range(esperado):
			for indice_x in range(esperado):
				var altura_visual: float = float(gerenciador._altura(
					chave,
					float(indice_x) * passo_grade,
					float(indice_z) * passo_grade
				))
				var indice := indice_z * esperado + indice_x
				var altura_fisica := heightmap.map_data[indice] * forma.scale.y
				if absf(altura_fisica - altura_visual) > 0.001:
					_falhar("%s divergiu entre altura visual e física no vértice (%d, %d)." % [area["nome"], indice_x, indice_z], gerenciador)
					return
		var centro := regiao.global_position + Vector3(
			gerenciador.tamanho_regiao_3d * 0.5,
			0.0,
			gerenciador.tamanho_regiao_3d * 0.5
		)
		var consulta := PhysicsRayQueryParameters3D.create(
			centro + Vector3.UP * 30.0,
			centro + Vector3.DOWN * 30.0
		)
		consulta.collision_mask = 2
		consulta.collide_with_areas = false
		consulta.collide_with_bodies = true
		var impacto := gerenciador.get_world_3d().direct_space_state.intersect_ray(consulta)
		if impacto.is_empty() or impacto.get("collider") != corpo:
			_falhar("%s não respondeu ao raio físico sobre o terreno regional." % area["nome"], gerenciador)
			return
		print("OK: colisão regional %s em %s." % [area["nome"], str(chave)])

	gerenciador.queue_free()
	print("OK: HeightMap regional ativo e consultável nas oito áreas do mundo.")
	quit(0)


func _obter_normal_vertice(superficie: MeshInstance3D, x: float, z: float) -> Vector3:
	if superficie == null or superficie.mesh == null or superficie.mesh.get_surface_count() == 0:
		return Vector3.ZERO
	var arrays: Array = superficie.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normais: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var limite := mini(vertices.size(), normais.size())
	for indice in range(limite):
		if absf(vertices[indice].x - x) <= 0.001 and absf(vertices[indice].z - z) <= 0.001:
			return normais[indice]
	return Vector3.ZERO


func _falhar(mensagem: String, gerenciador: Node) -> void:
	push_error(mensagem)
	gerenciador.queue_free()
	quit(1)
