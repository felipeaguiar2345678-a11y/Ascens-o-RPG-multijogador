extends SceneTree

const RepositorioCriaturas = preload("res://scripts/repositorio_criaturas_servidor.gd")

func _initialize() -> void:
	var especie_florestal := {
		"ecossistemaId":"floresta_arcana",
		"bioma":"bosque",
		"habitat":"floresta"
	}
	if not RepositorioCriaturas.validar_territorio_ecologico_no_mundo(Vector2(400, 900), 25.0, especie_florestal):
		_falhar("Um território florestal inteiramente dentro da região ativa foi rejeitado.")
		return
	if RepositorioCriaturas.validar_territorio_ecologico_no_mundo(Vector2(1200, 2000), 25.0, especie_florestal):
		_falhar("Uma área continental reservada foi aceita como território jogável.")
		return
	if RepositorioCriaturas.validar_territorio_ecologico_no_mundo(Vector2(400, 900), 0.0, especie_florestal):
		_falhar("Um território sem raio válido foi aceito.")
		return
	print("TESTE DE TERRITÓRIOS ECOLÓGICOS ATIVOS: aprovado.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE TERRITÓRIOS ECOLÓGICOS ATIVOS: " + mensagem)
	quit(1)
