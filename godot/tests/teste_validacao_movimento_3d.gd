extends SceneTree

const Contrato = preload("res://scripts/3d/contrato_espacial_3d.gd")
const Validacao = preload("res://scripts/3d/validacao_movimento_3d.gd")

func _initialize() -> void:
	var falhas: Array[String] = []
	var minimo := Vector2(0.0, 0.0)
	var maximo := Vector2(80.0, 80.0)
	var anterior := Vector3(10.0, 1.0, 10.0)
	var permitido := Contrato.criar_snapshot("clareira_inicial", Vector3(10.5, 1.0, 10.0), 0.1, Vector3(5.0, 0.0, 0.0), true)
	if not Validacao.snapshot_valido(anterior, permitido, "clareira_inicial", 100, 5.5, -8.0, 24.0, minimo, maximo):
		falhas.append("Movimento horizontal dentro do limite foi rejeitado.")

	var teleporte := Contrato.criar_snapshot("clareira_inicial", Vector3(40.0, 1.0, 40.0), 0.1, Vector3.ZERO, true)
	if Validacao.snapshot_valido(anterior, teleporte, "clareira_inicial", 100, 5.5, -8.0, 24.0, minimo, maximo):
		falhas.append("Teleporte 3D foi aceito.")

	var salto_excessivo := Contrato.criar_snapshot("clareira_inicial", Vector3(10.0, 5.0, 10.0), 0.1, Vector3(0.0, 20.0, 0.0), false)
	if Validacao.snapshot_valido(anterior, salto_excessivo, "clareira_inicial", 100, 5.5, -8.0, 24.0, minimo, maximo):
		falhas.append("Velocidade vertical excessiva foi aceita.")

	var regiao_errada := permitido.duplicate(true)
	regiao_errada["region_id"] = "floresta_arcana"
	if Validacao.snapshot_valido(anterior, regiao_errada, "clareira_inicial", 100, 5.5, -8.0, 24.0, minimo, maximo):
		falhas.append("Snapshot de outra região foi aceito.")

	var fora_do_mundo := Contrato.criar_snapshot("clareira_inicial", Vector3(81.0, 1.0, 10.0), 0.1, Vector3.ZERO, true)
	if Validacao.snapshot_valido(anterior, fora_do_mundo, "clareira_inicial", 100, 5.5, -8.0, 24.0, minimo, maximo):
		falhas.append("Posição fora dos limites foi aceita.")

	var tempo_invalido := Validacao.snapshot_valido(anterior, permitido, "clareira_inicial", 0, 5.5, -8.0, 24.0, minimo, maximo)
	if tempo_invalido:
		falhas.append("Intervalo temporal nulo foi aceito.")

	var nan_snapshot := permitido.duplicate(true)
	nan_snapshot["position"] = [10.0, NAN, 10.0]
	if Validacao.snapshot_valido(anterior, nan_snapshot, "clareira_inicial", 100, 5.5, -8.0, 24.0, minimo, maximo):
		falhas.append("Coordenada NaN foi aceita.")

	if not falhas.is_empty():
		for falha in falhas:
			push_error(falha)
		quit(1)
		return
	print("OK: validação espacial 3D, região, limites, velocidade, anti-teleporte e NaN.")
	quit(0)
