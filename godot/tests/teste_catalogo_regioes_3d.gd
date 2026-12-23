extends SceneTree

const CATALOGO = preload("res://scripts/3d/catalogo_regioes_3d.gd")
const VALIDACAO = preload("res://scripts/3d/validacao_movimento_3d.gd")
const CONTRATO = preload("res://scripts/3d/contrato_espacial_3d.gd")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	assert(CATALOGO.regiao_ativa("clareira_inicial"))
	assert(not CATALOGO.regiao_ativa("floresta_arcana"))
	assert(not CATALOGO.regiao_ativa("aurelia"))
	assert(CATALOGO.obter("regiao_inexistente").is_empty())

	var clareira := CATALOGO.obter("clareira_inicial")
	assert(clareira.get("limites_minimos") == Vector2.ZERO)
	assert(clareira.get("limites_maximos") == Vector2(80.0, 80.0))
	assert(CATALOGO.ids_ativos() == ["clareira_inicial"])
	assert(CATALOGO.posicao_dentro_dos_limites("clareira_inicial", Vector3(40.0, 0.0, 40.0)))
	assert(CATALOGO.posicao_dentro_dos_limites("clareira_inicial", Vector3(0.0, -8.0, 80.0)))
	assert(CATALOGO.posicao_dentro_dos_limites("clareira_inicial", Vector3(80.0, 24.0, 0.0)))
	assert(not CATALOGO.posicao_dentro_dos_limites("clareira_inicial", Vector3(40.0, 24.1, 40.0)))
	assert(not CATALOGO.posicao_dentro_dos_limites("clareira_inicial", Vector3(40.0, -8.1, 40.0)))
	assert(not CATALOGO.posicao_dentro_dos_limites("clareira_inicial", Vector3(80.1, 0.0, 40.0)))
	assert(not CATALOGO.posicao_dentro_dos_limites("floresta_arcana", Vector3(40.0, 0.0, 40.0)))
	assert(not CATALOGO.posicao_dentro_dos_limites("clareira_inicial", Vector3(INF, 0.0, 40.0)))

	var snapshot_clareira := CONTRATO.criar_snapshot(
		"clareira_inicial", Vector3(40.0, 0.0, 40.0), 0.0, Vector3.ZERO, true
	)
	var snapshot_fraude := CONTRATO.criar_snapshot(
		"floresta_arcana", Vector3(40.1, 0.0, 40.0), 0.0, Vector3.ZERO, true
	)
	assert(VALIDACAO.snapshot_valido(
		Vector3(40.0, 0.0, 40.0), snapshot_clareira, "clareira_inicial",
		100, 6.0, -8.0, 24.0, Vector2.ZERO, Vector2(80.0, 80.0)
	))
	assert(not VALIDACAO.snapshot_valido(
		Vector3(40.0, 0.0, 40.0), snapshot_fraude, "clareira_inicial",
		100, 6.0, -8.0, 24.0, Vector2.ZERO, Vector2(80.0, 80.0)
	))

	print("TESTE CATALOGO REGIONAL: Clareira ativa; regiões não cadastradas bloqueadas; tentativa de trocar region_id pelo snapshot rejeitada.")
	quit(0)
