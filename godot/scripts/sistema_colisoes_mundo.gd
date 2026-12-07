extends RefCounted
## Obstáculos estáticos calculados pelo servidor a partir da geometria do mapa.
const LIMITES_MUNDO := Vector2(2400.0, 2400.0)
const Geometria = preload("res://scripts/sistema_geometria_mundo.gd")
const SistemaGuardaAurelia = preload("res://scripts/sistema_guarda_aurelia.gd")
const RAIO_JOGADOR := 10.0
const PASSO_AMOSTRAGEM := 5.0
const AURELIA_CENTRO_MUNDO := Vector2(1260.0, 1010.0)
const RAIO_PROTECAO_AURELIA := 230.0
const ROCHAS_DESTRUTIVEIS := [
	Vector2(1040.0, 490.0), Vector2(1115.0, 545.0), Vector2(1290.0, 560.0), Vector2(1380.0, 630.0),
	Vector2(1030.0, 740.0), Vector2(1400.0, 790.0), Vector2(950.0, 650.0), Vector2(1500.0, 700.0)
]
const ESTRUTURAS_DESTRUTIVEIS := [
	Vector2(970.0, 560.0), Vector2(1450.0, 600.0), Vector2(1050.0, 740.0)
]

static func trajeto_valido(inicio: Vector2, destino: Vector2, limite_circular: bool = false, zona_destruida: Dictionary = {}, marcas_destruicao: Array = [], exigir_terra: bool = false) -> bool:
	if not _vetor_finito(inicio) or not _vetor_finito(destino):
		return false
	if not _dentro_do_mundo(inicio, limite_circular, exigir_terra) or not _dentro_do_mundo(destino, limite_circular, exigir_terra):
		return false
	var distancia := inicio.distance_to(destino)
	var etapas := maxi(1, int(ceil(distancia / PASSO_AMOSTRAGEM)))
	for etapa in range(1, etapas + 1):
		var ponto := inicio.lerp(destino, float(etapa) / float(etapas))
		if not _dentro_do_mundo(ponto, limite_circular, exigir_terra) or _ponto_bloqueado(ponto, zona_destruida, marcas_destruicao):
			return false
	return true

static func _ponto_bloqueado(ponto: Vector2, zona_destruida: Dictionary = {}, marcas_destruicao: Array = []) -> bool:
	# Troncos da Floresta Arcana: mesmas 78 posições e exclusões do desenho.
	# O desenho aplica deslocamento vertical de 400 px ao mundo.
	for i in range(78):
		var x := 760.0 + float((i * 137 + 29) % 700)
		var y := 690.0 + float((i * 211 + 71) % 760)
		var ponto_local := Vector2(x, y)
		if ponto_local.distance_to(Vector2(1190.0, 1120.0)) < 205.0:
			continue
		if ponto_local.distance_to(Vector2(1260.0, 610.0)) < 350.0:
			continue
		var centro_obstaculo := Vector2(x, y + 411.5)
		if _esta_dentro_da_zona_destruida(centro_obstaculo, zona_destruida) or _esta_dentro_de_marca_destruicao(centro_obstaculo, marcas_destruicao):
			continue
		if ponto.distance_to(centro_obstaculo) <= 18.0:
			return true

	# Abrigos, fogueira e placa da Clareira Inicial (coordenadas já no mundo).
	for abrigo in [Vector2(1096.0, 1485.0), Vector2(1278.0, 1464.0), Vector2(1198.0, 1608.0)]:
		if not _esta_dentro_da_zona_destruida(abrigo, zona_destruida) and not _esta_dentro_de_marca_destruicao(abrigo, marcas_destruicao) and ponto.distance_to(abrigo) <= 27.0:
			return true
	var fogueira := Vector2(1190.0, 1543.0)
	if ponto.distance_to(fogueira) <= 18.0:
		return true
	var placa := Vector2(1322.0, 1558.0)
	if ponto.distance_to(placa) <= 13.0:
		return true
	for rocha in ROCHAS_DESTRUTIVEIS:
		if _esta_dentro_da_zona_destruida(rocha, zona_destruida) or _esta_dentro_de_marca_destruicao(rocha, marcas_destruicao):
			continue
		if ponto.distance_to(rocha) <= 22.0:
			return true
	for estrutura in ESTRUTURAS_DESTRUTIVEIS:
		if _esta_dentro_da_zona_destruida(estrutura, zona_destruida) or _esta_dentro_de_marca_destruicao(estrutura, marcas_destruicao):
			continue
		if ponto.distance_to(estrutura) <= 30.0:
			return true
	for i in range(12):
		var angulo := TAU * float(i) / 12.0
		var centro := Vector2(1260.0, 1010.0) + Vector2(cos(angulo), sin(angulo)) * 112.0
		if ponto.distance_to(centro) <= 33.0:
			return true

	# O guarda do portão sul é um obstáculo estático compartilhado entre cliente e servidor.
	if ponto.distance_to(SistemaGuardaAurelia.POSICAO_GUARDA) <= SistemaGuardaAurelia.RAIO_COLISAO:
		return true
	return false

static func _esta_dentro_de_marca_destruicao(ponto: Vector2, marcas: Array) -> bool:
	var agora := int(Time.get_unix_time_from_system())
	for marca in marcas:
		if not marca is Dictionary:
			continue
		if int(marca.get("expiraUnix", 0)) <= agora:
			continue
		var centro := Vector2(float(marca.get("x", 0.0)), float(marca.get("y", 0.0)))
		var raio := clampf(float(marca.get("raio", 0.0)), 0.0, 2000.0)
		if raio > 0.0 and ponto.distance_squared_to(centro) <= raio * raio:
			if ponto.distance_to(AURELIA_CENTRO_MUNDO) > RAIO_PROTECAO_AURELIA:
				return true
	return false

static func _esta_dentro_da_zona_destruida(ponto: Vector2, zona: Dictionary) -> bool:
	if zona.is_empty():
		return false
	var recuperacao_unix := int(zona.get("recuperacaoUnix", 0))
	if recuperacao_unix > 0 and int(Time.get_unix_time_from_system()) >= recuperacao_unix:
		return false
	if ponto.distance_to(AURELIA_CENTRO_MUNDO) <= RAIO_PROTECAO_AURELIA:
		return false
	var centro := Vector2(float(zona.get("x", 0.0)), float(zona.get("y", 0.0)))
	var raio := clampf(float(zona.get("raio", 0.0)), 0.0, 2000.0)
	return raio > 0.0 and ponto.distance_squared_to(centro) <= raio * raio

static func _distancia_ponto_segmento(ponto: Vector2, a: Vector2, b: Vector2) -> float:
	var segmento := b - a
	var comprimento_quadrado := segmento.length_squared()
	if comprimento_quadrado <= 0.0001:
		return ponto.distance_to(a)
	var proporcao := clampf((ponto - a).dot(segmento) / comprimento_quadrado, 0.0, 1.0)
	return ponto.distance_to(a + segmento * proporcao)

static func _dentro_do_mundo(ponto: Vector2, limite_circular: bool = false, exigir_terra: bool = false) -> bool:
	var dentro_retangulo := ponto.x >= 0.0 and ponto.y >= 0.0 and ponto.x <= LIMITES_MUNDO.x and ponto.y <= LIMITES_MUNDO.y
	return dentro_retangulo and (not limite_circular or Geometria.dentro_do_limite_circular(ponto)) and (not exigir_terra or Geometria.posicao_na_mini_versao(ponto, RAIO_JOGADOR * 0.5))

static func _vetor_finito(ponto: Vector2) -> bool:
	return is_finite(ponto.x) and is_finite(ponto.y)
