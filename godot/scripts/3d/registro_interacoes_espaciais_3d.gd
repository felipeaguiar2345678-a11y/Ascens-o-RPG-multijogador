extends RefCounted
class_name RegistroInteracoesEspaciais3D

## Registro autoritativo de alvos interativos do mundo 3D.
## Instanciar e mutar somente na autoridade do servidor; clientes recebem apenas IDs.
const CONTRATO_ESPACIAL = preload("res://scripts/3d/contrato_espacial_3d.gd")
const CONTRATO_INTERACAO = preload("res://scripts/3d/contrato_interacao_espacial_3d.gd")
const TIPOS_PERMITIDOS: Array[String] = ["npc", "porta", "comerciante", "recurso", "bau"]
const DISTANCIA_PADRAO_METROS := 3.0
const DISTANCIA_MAXIMA_METROS := 12.0

var _alvos: Dictionary = {}


func registrar_alvo(alvo_id: String, tipo: String, regiao: String, posicao: Vector3, distancia_interacao: float = DISTANCIA_PADRAO_METROS, metadados: Dictionary = {}) -> bool:
	if not _identidade_valida(alvo_id, tipo, regiao):
		return false
	if _alvos.has(alvo_id) or not _vetor_finito(posicao):
		return false
	if not is_finite(distancia_interacao) or distancia_interacao <= 0.0 or distancia_interacao > DISTANCIA_MAXIMA_METROS:
		return false
	_alvos[alvo_id] = {
		"id": alvo_id,
		"type": tipo,
		"region_id": regiao,
		"position": posicao,
		"interaction_distance": distancia_interacao,
		"metadata": metadados.duplicate(true)
	}
	return true


func atualizar_alvo(alvo_id: String, regiao: String, posicao: Vector3, distancia_interacao: float = -1.0) -> bool:
	if not _alvos.has(alvo_id) or regiao.strip_edges().is_empty() or not _vetor_finito(posicao):
		return false
	var alvo: Dictionary = _alvos[alvo_id]
	var distancia := float(alvo["interaction_distance"]) if distancia_interacao < 0.0 else distancia_interacao
	if not is_finite(distancia) or distancia <= 0.0 or distancia > DISTANCIA_MAXIMA_METROS:
		return false
	alvo["region_id"] = regiao
	alvo["position"] = posicao
	alvo["interaction_distance"] = distancia
	_alvos[alvo_id] = alvo
	return true


func remover_alvo(alvo_id: String) -> bool:
	if not _alvos.has(alvo_id):
		return false
	_alvos.erase(alvo_id)
	return true


func pode_interagir(alvo_id: String, snapshot_jogador: Dictionary) -> bool:
	if not _alvos.has(alvo_id) or not CONTRATO_ESPACIAL.validar_snapshot(snapshot_jogador):
		return false
	var alvo: Dictionary = _alvos[alvo_id]
	return CONTRATO_INTERACAO.validar_proximidade(str(snapshot_jogador["region_id"]), CONTRATO_ESPACIAL.posicao_de_snapshot(snapshot_jogador), str(alvo["region_id"]), alvo["position"], float(alvo["interaction_distance"]))


func obter_alvo(alvo_id: String) -> Dictionary:
	if not _alvos.has(alvo_id):
		return {}
	return _alvos[alvo_id].duplicate(true)


func listar_ids() -> Array[String]:
	var ids: Array[String] = []
	for chave in _alvos.keys():
		ids.append(str(chave))
	ids.sort()
	return ids


func _identidade_valida(alvo_id: String, tipo: String, regiao: String) -> bool:
	return not alvo_id.strip_edges().is_empty() and alvo_id.length() <= 128 and TIPOS_PERMITIDOS.has(tipo) and not regiao.strip_edges().is_empty() and regiao.length() <= 96


func _vetor_finito(posicao: Vector3) -> bool:
	return is_finite(posicao.x) and is_finite(posicao.y) and is_finite(posicao.z)
