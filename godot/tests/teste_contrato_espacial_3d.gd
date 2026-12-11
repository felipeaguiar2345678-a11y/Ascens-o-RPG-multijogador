extends SceneTree

const CONTRATO = preload("res://scripts/3d/contrato_espacial_3d.gd")
const ADAPTADOR = preload("res://scripts/3d/adaptador_coordenadas_3d.gd")


func _initialize() -> void:
	_testar()


func _testar() -> void:
	var falhas: Array[String] = []
	var posicao := Vector3(12.5, 3.0, -44.25)
	var velocidade := Vector3(0.0, -2.5, 7.0)
	var coordenada_legada := Vector2(1350.0, 870.0)
	var coordenada_espacial := ADAPTADOR.mundo_2d_para_3d(coordenada_legada, 2.4)
	if not coordenada_espacial.is_equal_approx(Vector3(45.0, 2.4, 29.0)):
		falhas.append("Conversão de coordenadas legadas para o plano XZ 3D está incorreta.")
	if not ADAPTADOR.mundo_3d_para_2d(coordenada_espacial).is_equal_approx(coordenada_legada):
		falhas.append("Projeção temporária do plano XZ para consumidores legados perdeu coordenadas.")
	if not is_equal_approx(ADAPTADOR.velocidade_2d_para_3d(165.0), 5.5):
		falhas.append("Conversão de velocidade do jogador para metros por segundo está incorreta.")
	var snapshot: Dictionary = CONTRATO.criar_snapshot("floresta_arcana", posicao, 1.2, velocidade, false)

	if not CONTRATO.validar_snapshot(snapshot):
		falhas.append("Snapshot espacial válido foi rejeitado.")
	if not CONTRATO.posicao_de_snapshot(snapshot).is_equal_approx(posicao):
		falhas.append("Posição Vector3 não foi preservada.")
	if not CONTRATO.velocidade_de_snapshot(snapshot).is_equal_approx(velocidade):
		falhas.append("Velocidade Vector3 não foi preservada.")

	var serializado := JSON.stringify(snapshot)
	var parseado: Variant = JSON.parse_string(serializado)
	if typeof(parseado) != TYPE_DICTIONARY:
		falhas.append("Snapshot não foi recuperado como objeto JSON.")
	elif not CONTRATO.validar_snapshot(parseado):
		falhas.append("Snapshot JSON recuperado não passou pela validação.")

	var versao_incompativel := snapshot.duplicate(true)
	versao_incompativel["schema_version"] = 2
	if CONTRATO.validar_snapshot(versao_incompativel):
		falhas.append("Versão de esquema desconhecida foi aceita.")

	var nan_snapshot := snapshot.duplicate(true)
	nan_snapshot["position"] = [0.0, NAN, 0.0]
	if CONTRATO.validar_snapshot(nan_snapshot):
		falhas.append("Coordenada NaN foi aceita.")

	var infinito_snapshot := snapshot.duplicate(true)
	infinito_snapshot["velocity"] = [0.0, 0.0, INF]
	if CONTRATO.validar_snapshot(infinito_snapshot):
		falhas.append("Velocidade infinita foi aceita.")

	var incompleto := snapshot.duplicate(true)
	incompleto.erase("region_id")
	if CONTRATO.validar_snapshot(incompleto):
		falhas.append("Snapshot sem região foi aceito.")

	if not CONTRATO.criar_snapshot(" ", posicao, 0.0, velocidade, true).is_empty():
		falhas.append("Região vazia gerou snapshot.")

	if not falhas.is_empty():
		for falha in falhas:
			push_error(falha)
		quit(1)
		return

	print("OK: contrato espacial 3D v1, Vector3, região, JSON, versão e rejeição de NaN/Inf.")
	quit(0)
