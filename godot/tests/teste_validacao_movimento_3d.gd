extends SceneTree

const Contrato = preload("res://scripts/3d/contrato_espacial_3d.gd")
const Validacao = preload("res://scripts/sistema_validacao_movimento_3d.gd")

func _initialize() -> void:
	var falhas: Array[String] = []
	var minimo := Vector3(-10.0, -2.0, -10.0)
	var maximo := Vector3(10.0, 8.0, 10.0)
	var anterior := Vector3.ZERO
	var permitido := Contrato.criar_snapshot("clareira_inicial", Vector3(0.5, 0.0, 0.0), 0.0, Vector3(2.0, 0.0, 0.0), true)
	if not Validacao.snapshot_valido(anterior, permitido, "clareira_inicial", 250, 5.0, 8.0, minimo, maximo):
		falhas.append("Movimento horizontal dentro do limite foi rejeitado.")

	var teleporte := Contrato.criar_snapshot("clareira_inicial", Vector3(8.0, 0.0, 0.0), 0.0, Vector3.ZERO, true)
	if Validacao.snapshot_valido(anterior, teleporte, "clareira_inicial", 250, 5.0, 8.0, minimo, maximo):
		falhas.append("Deslocamento horizontal excessivo foi aceito.")

	var salto_excessivo := Contrato.criar_snapshot("clareira_inicial", Vector3(0.0, 5.0, 0.0), 0.0, Vector3(0.0, 20.0, 0.0), false)
	if Validacao.snapshot_valido(anterior, salto_excessivo, "clareira_inicial", 100, 5.0, 8.0, minimo, maximo):
		falhas.append("Deslocamento/velocidade vertical excessivos foram aceitos.")

	var regiao_errada := permitido.duplicate(true)
	regiao_errada["region_id"] = "floresta_arcana"
	if Validacao.snapshot_valido(anterior, regiao_errada, "clareira_inicial", 250, 5.0, 8.0, minimo, maximo):
		falhas.append("Snapshot de outra região foi aceito.")

	var fora_do_mundo := Contrato.criar_snapshot("clareira_inicial", Vector3(11.0, 0.0, 0.0), 0.0, Vector3.ZERO, true)
	if Validacao.snapshot_valido(anterior, fora_do_mundo, "clareira_inicial", 250, 5.0, 8.0, minimo, maximo):
		falhas.append("Posição fora dos limites foi aceita.")

	if Validacao.snapshot_valido(anterior, permitido, "clareira_inicial", 0, 5.0, 8.0, minimo, maximo):
		falhas.append("Intervalo temporal inválido foi aceito.")

	if not falhas.is_empty():
		for falha in falhas:
			push_error(falha)
		quit(1)
		return
	print("OK: validação espacial 3D parametrizada, região, limites, velocidade e deslocamento.")
	quit(0)
