extends RefCounted
## Validação determinística de snapshots espaciais recebidos pelo servidor.
## O plano X/Z é projetado para o sistema geográfico existente; Y permanece altura física.
## Este adaptador ainda não substitui o RPC 2D de produção.

const CONTRATO = preload("res://scripts/contrato_coordenadas_mundo_25d.gd")
const COORDENADAS = preload("res://scripts/ponte_coordenadas_25d.gd")
const VALIDACAO_2D = preload("res://scripts/sistema_validacao_movimento.gd")

const TEMPO_MAXIMO_CREDITADO_MS := 250
const MULTIPLICADOR_TOLERANCIA_VERTICAL := 1.35
const TOLERANCIA_VERTICAL_METROS := 0.65
const ALTURA_MINIMA_POR_PACOTE := 1.25


static func validar_movimento(
	anterior: Vector3,
	snapshot_solicitado: Dictionary,
	decorrido_ms: int,
	velocidade_autorizada_m_s: float,
	origem_mundo_2d: Vector2 = COORDENADAS.ORIGEM_MUNDO_CLAREIRA,
	pixels_por_unidade: float = COORDENADAS.PIXELS_POR_UNIDADE_PADRAO,
	limites_mundo: Vector2 = Vector2(2400.0, 2400.0),
	limite_circular: bool = true,
	exigir_terra: bool = true
) -> Dictionary:
	if not CONTRATO.posicao_valida(anterior):
		return _rejeitar("posicao_anterior_invalida")
	if decorrido_ms < 0 or not is_finite(velocidade_autorizada_m_s) or velocidade_autorizada_m_s <= 0.0:
		return _rejeitar("parametros_movimento_invalidos")
	if not is_finite(pixels_por_unidade) or pixels_por_unidade <= 0.0:
		return _rejeitar("escala_espacial_invalida")

	var leitura: Dictionary = CONTRATO.decodificar_posicao(snapshot_solicitado)
	if not bool(leitura.get("ok", false)) or bool(leitura.get("migrado", false)):
		return _rejeitar("snapshot_3d_invalido_ou_legado")
	var solicitada: Vector3 = leitura.get("posicao", Vector3.ZERO)
	if not CONTRATO.posicao_valida(solicitada):
		return _rejeitar("posicao_solicitada_invalida")

	var anterior_2d := COORDENADAS.local_3d_para_mundo_2d(anterior, origem_mundo_2d, pixels_por_unidade)
	var solicitada_2d := COORDENADAS.local_3d_para_mundo_2d(solicitada, origem_mundo_2d, pixels_por_unidade)
	var velocidade_autorizada_pixels := velocidade_autorizada_m_s * pixels_por_unidade
	if not VALIDACAO_2D.posicao_valida(
		anterior_2d,
		solicitada_2d,
		decorrido_ms,
		velocidade_autorizada_pixels,
		limites_mundo,
		limite_circular,
		exigir_terra
	):
		return _rejeitar("limite_geografico_ou_velocidade_excedido")

	var tempo_creditado := mini(decorrido_ms, TEMPO_MAXIMO_CREDITADO_MS)
	var deslocamento_horizontal := Vector2(
		solicitada.x - anterior.x,
		solicitada.z - anterior.z
	).length()
	var deslocamento_vertical_maximo := maxf(
		ALTURA_MINIMA_POR_PACOTE,
		deslocamento_horizontal * MULTIPLICADOR_TOLERANCIA_VERTICAL + TOLERANCIA_VERTICAL_METROS
	)
	if absf(solicitada.y - anterior.y) > deslocamento_vertical_maximo:
		return _rejeitar("variacao_vertical_excedida")

	var tempo_segundos := maxf(float(tempo_creditado) / 1000.0, 0.001)
	var velocidade_calculada := (solicitada - anterior) / tempo_segundos
	return {
		"ok": true,
		"posicao": solicitada,
		"rotacao_y": float(leitura.get("rotacao_y", 0.0)),
		"velocidade_calculada": velocidade_calculada,
		"posicao_projetada_2d": solicitada_2d,
		"motivo": ""
	}


static func _rejeitar(motivo: String) -> Dictionary:
	return {
		"ok": false,
		"posicao": Vector3.ZERO,
		"rotacao_y": 0.0,
		"velocidade_calculada": Vector3.ZERO,
		"posicao_projetada_2d": Vector2.ZERO,
		"motivo": motivo
	}
