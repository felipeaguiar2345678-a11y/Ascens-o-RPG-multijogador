extends SceneTree

const CENA_MUNDO: PackedScene = preload("res://scenes/3d/mundo_3d.tscn")
const POSICAO_INICIAL := Vector2(1190.0, 1520.0)


func _initialize() -> void:
	_testar()


func _testar() -> void:
	var mundo := CENA_MUNDO.instantiate()
	if mundo == null:
		push_error("A cena 3D não pôde ser instanciada para validar o spawn.")
		quit(1)
		return

	var falhas: Array[String] = []
	_verificar_posicao(
		mundo.call("_obter_posicao_legada_perfil", {"x": 840.0, "y": 610.0}),
		Vector2(840.0, 610.0),
		"campos x/y reais do perfil",
		falhas
	)
	_verificar_posicao(
		mundo.call("_obter_posicao_legada_perfil", {"posicaoMundo": {"x": 720.0, "y": 530.0}}),
		Vector2(720.0, 530.0),
		"objeto posicaoMundo",
		falhas
	)
	_verificar_posicao(
		mundo.call("_obter_posicao_legada_perfil", {"posicao_mundo": Vector2(900.0, 700.0)}),
		Vector2(900.0, 700.0),
		"compatibilidade Vector2",
		falhas
	)
	_verificar_posicao(
		mundo.call("_obter_posicao_legada_perfil", {"x": 2600.0, "y": 700.0}),
		POSICAO_INICIAL,
		"coordenada fora dos limites",
		falhas
	)
	_verificar_posicao(
		mundo.call("_obter_posicao_legada_perfil", {}),
		POSICAO_INICIAL,
		"perfil sem posição",
		falhas
	)

	mundo.free()
	if not falhas.is_empty():
		for falha in falhas:
			push_error(falha)
		quit(1)
		return
	print("OK: spawn 3D recupera x/y persistidos, formatos compatíveis e fallback seguro.")
	quit(0)


func _verificar_posicao(obtida: Variant, esperada: Vector2, caso: String, falhas: Array[String]) -> void:
	if not (obtida is Vector2) or not obtida.is_equal_approx(esperada):
		falhas.append("Spawn incorreto para %s: esperado %s, recebido %s." % [caso, esperada, obtida])
