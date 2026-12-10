extends SceneTree
## Verifica os dois padrões diagonais da malha de água e impede normais invertidas.

const GERENCIADOR = preload("res://scripts/gerenciador_regioes_terreno_25d.gd")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var gerenciador := GERENCIADOR.new() as Node3D
	root.add_child(gerenciador)

	# Água nos cantos 0 e 2: as duas manchas precisam permanecer separadas.
	var diagonal_a: Array[Vector3] = [
		Vector3(0.0, 0.42, 0.0),
		Vector3(0.5, 0.42, 0.0),
		Vector3(1.0, 0.42, 0.5),
		Vector3(1.0, 0.42, 1.0),
		Vector3(0.5, 0.42, 1.0),
		Vector3(0.0, 0.42, 0.5)
	]
	var triangulos_a: Array[Vector3] = gerenciador._triangulos_manchas_diagonais(
		diagonal_a, [true, false, true, false]
	)
	if not _validar_duas_manchas(triangulos_a, [Vector2(0.0, 0.0), Vector2(1.0, 1.0)]):
		_falhar("O padrão diagonal 0/2 gerou triângulos ausentes, invertidos ou conectados.")
		return

	# Água nos cantos 1 e 3: verifica separadamente a orientação, que era
	# invertida na implementação anterior.
	var diagonal_b: Array[Vector3] = [
		Vector3(0.5, 0.42, 0.0),
		Vector3(1.0, 0.42, 0.0),
		Vector3(1.0, 0.42, 0.5),
		Vector3(0.5, 0.42, 1.0),
		Vector3(0.0, 0.42, 1.0),
		Vector3(0.0, 0.42, 0.5)
	]
	var triangulos_b: Array[Vector3] = gerenciador._triangulos_manchas_diagonais(
		diagonal_b, [false, true, false, true]
	)
	if not _validar_duas_manchas(triangulos_b, [Vector2(1.0, 0.0), Vector2(0.0, 1.0)]):
		_falhar("O padrão diagonal 1/3 gerou triângulos ausentes, invertidos ou conectados.")
		return

	if not gerenciador._triangulos_manchas_diagonais(
		diagonal_a, [true, true, false, false]
	).is_empty():
		_falhar("Uma célula não diagonal foi classificada como duas manchas isoladas.")
		return

	# A água deve manter a cor de cada habitat nos vértices, em vez de escolher
	# uma única cor por célula e criar retângulos de tonalidade entre chunks.
	var superficie_teste := SurfaceTool.new()
	superficie_teste.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cor_rio := Color("#4c9aaa")
	var cor_lago := Color("#438fa0")
	var cor_pantano := Color("#315e5d")
	gerenciador.call(
		"_adicionar_triangulo_colorido",
		superficie_teste,
		Vector3(0.0, 0.42, 0.0),
		Vector3(1.0, 0.42, 0.0),
		Vector3(0.0, 0.42, 1.0),
		cor_rio,
		cor_lago,
		cor_pantano
	)
	superficie_teste.generate_normals()
	var malha_teste := superficie_teste.commit()
	if malha_teste == null or malha_teste.get_surface_count() != 1:
		_falhar("A superfície aquática não conseguiu construir triângulo com cores por vértice.")
		return
	var arrays_teste: Array = malha_teste.surface_get_arrays(0)
	var cores_agua: PackedColorArray = arrays_teste[Mesh.ARRAY_COLOR]
	if cores_agua.size() != 3:
		_falhar("A malha de água descartou as três cores ecológicas dos vértices.")
		return
	if not _cores_iguais(cores_agua[0], cor_rio) or not _cores_iguais(cores_agua[1], cor_lago) or not _cores_iguais(cores_agua[2], cor_pantano):
		_falhar("A água não preservou a interpolação entre rio, lago e pântano.")
		return

	gerenciador.queue_free()
	print("OK: manchas diagonais separadas, normais +Y e cores aquáticas interpoladas por vértice.")
	quit(0)


func _cores_iguais(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.001 and absf(a.g - b.g) < 0.001 and absf(a.b - b.b) < 0.001 and absf(a.a - b.a) < 0.001


func _validar_duas_manchas(vertices: Array[Vector3], quadrantes: Array) -> bool:
	if vertices.size() != 6:
		return false
	for indice in range(0, vertices.size(), 3):
		var a := vertices[indice]
		var b := vertices[indice + 1]
		var c := vertices[indice + 2]
		var normal := (b - a).cross(c - a)
		if normal.y <= 0.0:
			return false
		var centro := (a + b + c) / 3.0
		var quadrante: Vector2 = quadrantes[int(indice / 3)]
		if quadrante.x < 0.5 and centro.x >= 0.5:
			return false
		if quadrante.x > 0.5 and centro.x <= 0.5:
			return false
		if quadrante.y < 0.5 and centro.z >= 0.5:
			return false
		if quadrante.y > 0.5 and centro.z <= 0.5:
			return false
	return true


func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
