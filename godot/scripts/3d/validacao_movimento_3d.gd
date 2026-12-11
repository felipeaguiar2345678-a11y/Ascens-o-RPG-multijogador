extends RefCounted
class_name ValidacaoMovimento3D

## Valida snapshots espaciais antes de o servidor aceitar movimento 3D.
## A velocidade e a posição recebidas do cliente são apenas propostas:
## o servidor continua sendo a autoridade e não confia no vetor de velocidade.
const Contrato = preload("res://scripts/3d/contrato_espacial_3d.gd")
const TEMPO_MAXIMO_CREDITADO_MS := 250
const MULTIPLICADOR_TOLERANCIA := 1.35
const TOLERANCIA_FIXA_METROS := 0.17
const POSICAO_MINIMA := Vector3(0.0, -8.0, 0.0)
const POSICAO_MAXIMA := Vector3(80.0, 24.0, 80.0)
const VELOCIDADE_VERTICAL_TOLERADA := 0.5

static func snapshot_valido(
	anterior: Dictionary,
	solicitado: Dictionary,
	decorrido_ms: int,
	velocidade_autorizada_m_s: float
) -> bool:
	if not Contrato.validar_snapshot(anterior) or not Contrato.validar_snapshot(solicitado):
		return false
	if decorrido_ms < 0 or not is_finite(velocidade_autorizada_m_s) or velocidade_autorizada_m_s <= 0.0:
		return false
	var regiao_anterior := str(anterior.get("region_id", ""))
	var regiao_solicitada := str(solicitado.get("region_id", ""))
	if regiao_anterior != regiao_solicitada:
		return false
	var posicao_anterior := Contrato.posicao_de_snapshot(anterior)
	var posicao_solicitada := Contrato.posicao_de_snapshot(solicitado)
	if not _posicao_dentro_do_mundo(posicao_anterior) or not _posicao_dentro_do_mundo(posicao_solicitada):
		return false
	var velocidade_proposta := Contrato.velocidade_de_snapshot(solicitado)
	# Impede snapshots que anunciam velocidades absurdas. Isso não torna a
	# velocidade do cliente autoritativa; apenas rejeita valores impossíveis.
	if velocidade_proposta.length() > velocidade_autorizada_m_s * 1.35 + VELOCIDADE_VERTICAL_TOLERADA:
		return false
	var tempo_creditado := mini(decorrido_ms, TEMPO_MAXIMO_CREDITADO_MS)
	var distancia_maxima := (
		velocidade_autorizada_m_s * (float(tempo_creditado) / 1000.0)
		* MULTIPLICADOR_TOLERANCIA + TOLERANCIA_FIXA_METROS
	)
	return posicao_anterior.distance_squared_to(posicao_solicitada) <= distancia_maxima * distancia_maxima

static func snapshot_inicial_valido(snapshot: Dictionary) -> bool:
	if not Contrato.validar_snapshot(snapshot):
		return false
	return _posicao_dentro_do_mundo(Contrato.posicao_de_snapshot(snapshot))

static func _posicao_dentro_do_mundo(posicao: Vector3) -> bool:
	return (
		posicao.x >= POSICAO_MINIMA.x and posicao.x <= POSICAO_MAXIMA.x
		and posicao.y >= POSICAO_MINIMA.y and posicao.y <= POSICAO_MAXIMA.y
		and posicao.z >= POSICAO_MINIMA.z and posicao.z <= POSICAO_MAXIMA.z
	)
