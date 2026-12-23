extends RefCounted
class_name ValidacaoMovimento3D

## Valida propostas de movimento no espaço 3D antes da aceitação pelo servidor.
## A posição anterior é sempre a última posição confirmada pelo servidor.
## A velocidade enviada pelo cliente nunca é usada como velocidade autorizada.
const Contrato = preload("res://scripts/3d/contrato_espacial_3d.gd")
const TEMPO_MAXIMO_CREDITADO_MS := 250
const MULTIPLICADOR_TOLERANCIA := 1.35
const TOLERANCIA_FIXA_METROS := 0.17
const VELOCIDADE_VERTICAL_TOLERADA := 0.5

static func snapshot_valido(
	anterior: Vector3,
	solicitado: Dictionary,
	regiao_esperada: String,
	decorrido_ms: int,
	velocidade_autorizada_m_s: float,
	altura_minima: float,
	altura_maxima: float,
	limites_minimos: Vector2,
	limites_maximos: Vector2
) -> bool:
	if not _vetor_finito(anterior) or not Contrato.validar_snapshot(solicitado):
		return false
	if regiao_esperada.strip_edges().is_empty() or str(solicitado.get("region_id", "")) != regiao_esperada:
		return false
	if decorrido_ms <= 0 or not is_finite(velocidade_autorizada_m_s) or velocidade_autorizada_m_s <= 0.0:
		return false
	if not is_finite(altura_minima) or not is_finite(altura_maxima) or altura_minima >= altura_maxima:
		return false
	if not _vetor_finito_2d(limites_minimos) or not _vetor_finito_2d(limites_maximos):
		return false
	if limites_minimos.x >= limites_maximos.x or limites_minimos.y >= limites_maximos.y:
		return false
	var posicao := Contrato.posicao_de_snapshot(solicitado)
	if not _posicao_dentro_dos_limites(posicao, altura_minima, altura_maxima, limites_minimos, limites_maximos):
		return false
	var velocidade_proposta := Contrato.velocidade_de_snapshot(solicitado)
	# Velocidade do cliente é apenas um sinal de plausibilidade, nunca autoridade.
	if velocidade_proposta.length() > velocidade_autorizada_m_s * MULTIPLICADOR_TOLERANCIA + VELOCIDADE_VERTICAL_TOLERADA:
		return false
	var tempo_creditado := mini(decorrido_ms, TEMPO_MAXIMO_CREDITADO_MS)
	var distancia_maxima := (
		velocidade_autorizada_m_s * (float(tempo_creditado) / 1000.0)
		* MULTIPLICADOR_TOLERANCIA + TOLERANCIA_FIXA_METROS
	)
	return anterior.distance_squared_to(posicao) <= distancia_maxima * distancia_maxima

static func _posicao_dentro_dos_limites(
	posicao: Vector3,
	altura_minima: float,
	altura_maxima: float,
	limites_minimos: Vector2,
	limites_maximos: Vector2
) -> bool:
	return (
		posicao.x >= limites_minimos.x and posicao.x <= limites_maximos.x
		and posicao.z >= limites_minimos.y and posicao.z <= limites_maximos.y
		and posicao.y >= altura_minima and posicao.y <= altura_maxima
	)

static func _vetor_finito(valor: Vector3) -> bool:
	return is_finite(valor.x) and is_finite(valor.y) and is_finite(valor.z)

static func _vetor_finito_2d(valor: Vector2) -> bool:
	return is_finite(valor.x) and is_finite(valor.y)

## Impede caminhar abaixo do solo ou declarar grounded longe da superfície.
## Jogadores no ar podem ficar acima do terreno; velocidade e deslocamento continuam validados.
static func altura_compativel_com_terreno(
	posicao: Vector3,
	altura_solo: float,
	no_chao: bool,
	tolerancia_solo: float = 0.75,
	tolerancia_subsolo: float = 0.35
) -> bool:
	if not _vetor_finito(posicao) or not is_finite(altura_solo):
		return false
	if not is_finite(tolerancia_solo) or not is_finite(tolerancia_subsolo):
		return false
	if tolerancia_solo < 0.0 or tolerancia_subsolo < 0.0:
		return false
	if posicao.y < altura_solo - tolerancia_subsolo:
		return false
	if no_chao and absf(posicao.y - altura_solo) > tolerancia_solo:
		return false
	return true
