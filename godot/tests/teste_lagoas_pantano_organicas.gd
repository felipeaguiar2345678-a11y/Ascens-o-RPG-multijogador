extends SceneTree
## Protege o contorno orgânico das lagoas e a coerência entre relevo e ecologia.

const AMBIENTES = preload("res://scripts/sistema_ambientes_mundo.gd")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	for indice in range(13):
		var centro := Vector2(
			1870.0 + float((indice * 37) % 200),
			1040.0 + float((indice * 47) % 320)
		)
		if not AMBIENTES._esta_em_lagoa_pantano(centro):
			_falhar("O centro da lagoa %d foi classificado como terra." % indice)
			return
		if AMBIENTES._distancia_irregular_lagoa(centro, indice) != 0.0:
			_falhar("A distância radial do centro da lagoa %d não é zero." % indice)
			return

	# O contorno não pode continuar sendo a mesma elipse matemática em todos
	# os ângulos. A diferença radial deve ser determinística e reproduzível.
	var centro_teste := Vector2(1870.0, 1040.0)
	var raio_leste := AMBIENTES._distancia_irregular_lagoa(centro_teste + Vector2(40.6, 0.0), 0)
	var raio_norte := AMBIENTES._distancia_irregular_lagoa(centro_teste + Vector2(0.0, -25.3), 0)
	var raio_repetido := AMBIENTES._distancia_irregular_lagoa(centro_teste + Vector2(40.6, 0.0), 0)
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

	print("OK: 13 lagoas com margens orgânicas, determinísticas e alinhadas ao relevo.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE LAGOAS PANTANO: " + mensagem)
	quit(1)
