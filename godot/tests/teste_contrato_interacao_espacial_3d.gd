extends SceneTree

const CONTRATO = preload("res://scripts/3d/contrato_interacao_espacial_3d.gd")


func _initialize() -> void:
	_testar()


func _testar() -> void:
	var falhas: Array[String] = []
	var jogador := Vector3(10.0, 2.0, 10.0)
	var alvo_perto := Vector3(12.0, 2.0, 10.0)
	var alvo_distante := Vector3(14.0, 2.0, 10.0)

	if not CONTRATO.validar_proximidade("aurelia", jogador, "aurelia", alvo_perto, 2.0):
		falhas.append("Interação válida dentro do alcance foi rejeitada.")
	if CONTRATO.validar_proximidade("aurelia", jogador, "aurelia", alvo_distante, 3.0):
		falhas.append("Interação além do alcance foi aceita.")
	if CONTRATO.validar_proximidade("aurelia", jogador, "aurelia", Vector3(10.0, 6.0, 10.0), 3.0):
		falhas.append("Interação com desnível vertical fora do alcance foi aceita.")
	if CONTRATO.validar_proximidade("aurelia", jogador, "floresta_arcana", alvo_perto, 3.0):
		falhas.append("Interação entre regiões diferentes foi aceita.")
	if CONTRATO.validar_proximidade("", jogador, "aurelia", alvo_perto, 3.0):
		falhas.append("Região vazia foi aceita.")
	if CONTRATO.validar_proximidade("aurelia", Vector3(NAN, 0.0, 0.0), "aurelia", alvo_perto, 3.0):
		falhas.append("Posição NaN foi aceita.")
	if CONTRATO.validar_proximidade("aurelia", jogador, "aurelia", alvo_perto, INF):
		falhas.append("Alcance infinito foi aceito.")
	if CONTRATO.validar_proximidade("aurelia", jogador, "aurelia", alvo_perto, 0.0):
		falhas.append("Alcance nulo foi aceito.")
	if CONTRATO.validar_proximidade("aurelia", jogador, "aurelia", alvo_perto, 12.01):
		falhas.append("Alcance acima do limite seguro foi aceito.")

	if not falhas.is_empty():
		for falha in falhas:
			push_error(falha)
		quit(1)
		return

	print("OK: interação espacial 3D, alcance euclidiano, região e rejeição de valores inválidos.")
	quit(0)
