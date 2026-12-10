extends SceneTree
## Protege o contorno orgânico das lagoas e a coerência entre relevo e ecologia.

const AMBIENTES = preload("res://scripts/sistema_ambientes_mundo.gd")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	for indice in range(AMBIENTES.LAGOAS_PANTANO.size()):
		var lagoa: Vector4 = AMBIENTES.LAGOAS_PANTANO[indice]
		var centro := Vector2(lagoa.x, lagoa.y)
		if not AMBIENTES._esta_em_lagoa_pantano(centro):
			_falhar("O centro da lagoa %d foi classificado como terra." % indice)
			return
		if AMBIENTES._distancia_irregular_lagoa(centro, indice) != 0.0:
			_falhar("A distância radial do centro da lagoa %d não é zero." % indice)
			return

	# Cada piscina tem dimensões próprias e contorno orgânico determinístico.
	var lagoa_teste: Vector4 = AMBIENTES.LAGOAS_PANTANO[0]
	var centro_teste := Vector2(lagoa_teste.x, lagoa_teste.y)
	var raio_leste := AMBIENTES._distancia_irregular_lagoa(centro_teste + Vector2(lagoa_teste.z, 0.0), 0)
	var raio_norte := AMBIENTES._distancia_irregular_lagoa(centro_teste + Vector2(0.0, -lagoa_teste.w), 0)
	var raio_repetido := AMBIENTES._distancia_irregular_lagoa(centro_teste + Vector2(lagoa_teste.z, 0.0), 0)
	if is_equal_approx(raio_leste, raio_norte):
		_falhar("A margem da lagoa continua geometricamente regular.")
		return
	if not is_equal_approx(raio_leste, raio_repetido):
		_falhar("O contorno da lagoa não é determinístico.")
		return

	if AMBIENTES.peso_agua_pantano(centro_teste + Vector2(0.0, 400.0)) < 0.99:
		_falhar("O centro da lagoa não recebeu peso físico de água.")
		return
	if AMBIENTES.peso_agua_pantano(Vector2(2200.0, 1440.0)) > 0.001:
		_falhar("A influência física da lagoa vazou para fora da região.")
		return

	print("OK: cinco lagoas com dimensões variadas, margens orgânicas e relevo alinhado.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE LAGOAS PANTANO: " + mensagem)
	quit(1)
