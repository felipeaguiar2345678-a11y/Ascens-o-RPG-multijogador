extends SceneTree

const PONTE = preload("res://scripts/ponte_coordenadas_25d.gd")
const GERENCIADOR = preload("res://scripts/gerenciador_regioes_terreno_25d.gd")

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
	var gerenciador := GERENCIADOR.new() as Node3D
	root.add_child(gerenciador)
	for area: Dictionary in AREAS:
		var mundo: Vector2 = area["posicao"]
		var local: Vector3 = PONTE.mundo_2d_para_local_3d(mundo)
		gerenciador.atualizar_regioes(mundo)
		await physics_frame
		await physics_frame
		var chave := Vector2i(
			floori(local.x / gerenciador.tamanho_regiao_3d),
			floori(local.z / gerenciador.tamanho_regiao_3d)
		)
		var regioes: Dictionary = gerenciador.get("_regioes_carregadas")
		if not regioes.has(chave):
			_falhar("%s não carregou sua região 2.5D." % area["nome"], gerenciador)
			return
		var regiao := regioes[chave] as Node3D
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


func _falhar(mensagem: String, gerenciador: Node) -> void:
	push_error(mensagem)
	gerenciador.queue_free()
	quit(1)
