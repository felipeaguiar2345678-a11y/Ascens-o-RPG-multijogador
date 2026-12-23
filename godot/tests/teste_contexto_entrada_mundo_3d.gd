extends SceneTree

const CONTEXTO = preload("res://scripts/3d/contexto_entrada_mundo_3d.gd")
const ADAPTADOR = preload("res://scripts/3d/adaptador_coordenadas_3d.gd")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var novo := CONTEXTO.resolver({
		"region_id": "clareira_inicial",
		"position3d": {"x": 35.0, "y": 1.25, "z": 42.0},
		"rotation_y": 1.4
	})
	assert(novo.region_id == "clareira_inicial")
	assert(novo.position.is_equal_approx(Vector3(35.0, 1.25, 42.0)))
	assert(is_equal_approx(novo.rotation_y, 1.4))
	assert(novo.restored)

	var legado := CONTEXTO.resolver({"posicaoMundo": {"x": 1200.0, "y": 1500.0}})
	assert(legado.region_id == "clareira_inicial")
	assert(legado.position.is_equal_approx(ADAPTADOR.mundo_2d_para_3d(Vector2(1200.0, 1500.0))))
	assert(not legado.restored)

	var fallback := CONTEXTO.resolver({
		"region_id": "regiao_inexistente",
		"position3d": {"x": 900.0, "y": 0.0, "z": 900.0}
	})
	assert(fallback.region_id == "clareira_inicial")
	assert(fallback.position.is_equal_approx(ADAPTADOR.mundo_2d_para_3d(Vector2(1190.0, 1520.0))))
	assert(not fallback.restored)

	var coordenada_nao_finita := CONTEXTO.resolver({
		"position3d": [NAN, 0.0, 40.0]
	})
	assert(coordenada_nao_finita.position.is_equal_approx(ADAPTADOR.mundo_2d_para_3d(Vector2(1190.0, 1520.0))))

	print("OK: entrada 3D restaura posição espacial válida, mantém perfis legados e bloqueia região/coordenadas inválidas.")
	quit(0)
