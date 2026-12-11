extends RefCounted
## Validação geométrica independente para snapshots espaciais 3D.
## Não substitui simulação física autoritativa nem validação de colisões.
const Contrato = preload("res://scripts/3d/contrato_espacial_3d.gd")
const TEMPO_MAXIMO_CREDITADO_MS := 250
const MULTIPLICADOR_TOLERANCIA := 1.25

static func snapshot_valido(
	anterior: Vector3,
	snapshot: Dictionary,
	regiao_autorizada: String,
	decorrido_ms: int,
	velocidade_horizontal_autorizada: float,
	velocidade_vertical_autorizada: float,
	limites_minimos: Vector3,
	limites_maximos: Vector3,
	tolerancia_metros: float = 0.25
) -> bool:
	if not Contrato.validar_snapshot(snapshot):
		return false
	if not _vetor_finito(anterior) or not _vetor_finito(limites_minimos) or not _vetor_finito(limites_maximos):
		return false
	if not is_finite(velocidade_horizontal_autorizada) or not is_finite(velocidade_vertical_autorizada) or not is_finite(tolerancia_metros):
		return false
	if regiao_autorizada.strip_edges().is_empty() or str(snapshot["region_id"]) != regiao_autorizada:
		return false
	if decorrido_ms <= 0 or velocidade_horizontal_autorizada < 0.0 or velocidade_vertical_autorizada < 0.0 or tolerancia_metros < 0.0:
		return false
	if limites_minimos.x > limites_maximos.x or limites_minimos.y > limites_maximos.y or limites_minimos.z > limites_maximos.z:
		return false

	var solicitada := Contrato.posicao_de_snapshot(snapshot)
	var velocidade := Contrato.velocidade_de_snapshot(snapshot)
	if not _dentro_dos_limites(solicitada, limites_minimos, limites_maximos):
		return false
	if not _dentro_dos_limites(anterior, limites_minimos, limites_maximos):
		return false

	var tempo_creditado := mini(decorrido_ms, TEMPO_MAXIMO_CREDITADO_MS)
	var fator := float(tempo_creditado) / 1000.0 * MULTIPLICADOR_TOLERANCIA
	var deslocamento_horizontal := Vector2(solicitada.x - anterior.x, solicitada.z - anterior.z).length()
	var deslocamento_vertical := absf(solicitada.y - anterior.y)
	var velocidade_horizontal := Vector2(velocidade.x, velocidade.z).length()
	if deslocamento_horizontal > velocidade_horizontal_autorizada * fator + tolerancia_metros:
		return false
	if deslocamento_vertical > velocidade_vertical_autorizada * fator + tolerancia_metros:
		return false
	if velocidade_horizontal > velocidade_horizontal_autorizada * MULTIPLICADOR_TOLERANCIA:
		return false
	if absf(velocidade.y) > velocidade_vertical_autorizada * MULTIPLICADOR_TOLERANCIA:
		return false
	return true

static func _dentro_dos_limites(posicao: Vector3, minimo: Vector3, maximo: Vector3) -> bool:
	return (
		posicao.x >= minimo.x and posicao.y >= minimo.y and posicao.z >= minimo.z
		and posicao.x <= maximo.x and posicao.y <= maximo.y and posicao.z <= maximo.z
	)

static func _vetor_finito(valor: Vector3) -> bool:
	return is_finite(valor.x) and is_finite(valor.y) and is_finite(valor.z)
