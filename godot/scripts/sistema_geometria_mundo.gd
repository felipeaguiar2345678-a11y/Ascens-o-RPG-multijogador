extends RefCounted
## Geografia oficial do mundo compartilhado.
## As coordenadas são do mapa-múndi 2400x2400, já migradas para a versão 2.

const TAMANHO_MUNDO := Vector2(2400.0, 2400.0)
const VERSAO_COORDENADAS := 2
const TAMANHO_MUNDO_LEGADO := Vector2(2400.0, 1600.0)
const DESLOCAMENTO_VERTICAL_LEGADO := 400.0
const CENTRO_MUNDO := Vector2(1200.0, 1200.0)
const RAIO_TERRA := 1040.0
const RAIO_CORPO_SERPENTE := 1120.0
const RAIO_LIMITE_MUNDO := 1190.0

static var _continentes_cache: Array = []
static var _regioes_bioma_cache: Array = []

static func obter_continentes() -> Array:
	if _continentes_cache.is_empty():
		_continentes_cache = [
			{
				"id": "montanhas_gelidas",
				"nome": "MONTANHAS GÉLIDAS",
				"cor": Color("#84979b"),
				# Costa setentrional talhada por fiordes, cabos rochosos e enseadas glaciais.
				"pontos": PackedVector2Array([
					Vector2(950, 570), Vector2(912, 535), Vector2(900, 485),
					Vector2(915, 442), Vector2(900, 398), Vector2(936, 360),
					Vector2(1005, 318), Vector2(1050, 245), Vector2(1120, 208),
					Vector2(1200, 175), Vector2(1325, 180), Vector2(1380, 180),
					Vector2(1450, 210), Vector2(1508, 245), Vector2(1560, 285),
					Vector2(1630, 300), Vector2(1670, 355), Vector2(1740, 415),
					Vector2(1780, 485), Vector2(1810, 590), Vector2(1775, 625),
					Vector2(1740, 650), Vector2(1640, 680), Vector2(1580, 700),
					Vector2(1500, 724), Vector2(1400, 740), Vector2(1300, 747),
					Vector2(1200, 750), Vector2(1100, 735), Vector2(1080, 720),
					Vector2(1015, 685), Vector2(980, 660)
				])
			},
			{
				"id": "ocidente",
				"nome": "TERRAS OCIDENTAIS",
				"cor": Color("#4d7048"),
				# Costa ocidental irregular e reentrâncias que formam pequenos golfos florestais.
				"pontos": PackedVector2Array([
					Vector2(205, 1080), Vector2(195, 1010), Vector2(210, 930),
					Vector2(240, 855), Vector2(290, 800), Vector2(370, 755),
					Vector2(450, 720), Vector2(560, 700), Vector2(650, 710),
					Vector2(740, 735), Vector2(810, 770), Vector2(860, 825),
					Vector2(900, 880), Vector2(925, 950), Vector2(945, 1030),
					Vector2(932, 1090), Vector2(910, 1135), Vector2(930, 1180),
					Vector2(942, 1230), Vector2(920, 1280), Vector2(945, 1350),
					Vector2(932, 1420), Vector2(930, 1510), Vector2(900, 1660),
					Vector2(820, 1780), Vector2(760, 1835), Vector2(700, 1870),
					Vector2(650, 1910), Vector2(560, 1940), Vector2(495, 1925),
					Vector2(435, 1900), Vector2(400, 1840), Vector2(360, 1780),
					Vector2(330, 1700), Vector2(270, 1600), Vector2(240, 1500),
					Vector2(205, 1400), Vector2(180, 1320), Vector2(175, 1250)
				])
			},
			{
				"id": "imperio",
				"nome": "IMPÉRIO DE AURÉLIA",
				"cor": Color("#6b804f"),
				# A costa imperial alterna promontórios baixos e enseadas protegidas.
				"pontos": PackedVector2Array([
					Vector2(990, 930), Vector2(1025, 875), Vector2(1060, 830),
					Vector2(1115, 798), Vector2(1200, 778), Vector2(1300, 772),
					Vector2(1400, 770), Vector2(1470, 782), Vector2(1550, 800),
					Vector2(1605, 835), Vector2(1660, 900), Vector2(1685, 950),
					Vector2(1705, 1040), Vector2(1690, 1105), Vector2(1668, 1155),
					Vector2(1685, 1200), Vector2(1702, 1260), Vector2(1710, 1310),
					Vector2(1705, 1370), Vector2(1688, 1425), Vector2(1662, 1460),
					Vector2(1695, 1515), Vector2(1680, 1530), Vector2(1660, 1610),
					Vector2(1640, 1700), Vector2(1600, 1760), Vector2(1540, 1820),
					Vector2(1450, 1845), Vector2(1370, 1850), Vector2(1290, 1856),
					Vector2(1190, 1850), Vector2(1110, 1828), Vector2(1040, 1790),
					Vector2(1005, 1720), Vector2(980, 1640), Vector2(972, 1550),
					Vector2(970, 1460), Vector2(978, 1385), Vector2(985, 1280),
					Vector2(974, 1200), Vector2(970, 1100), Vector2(980, 1020)
				])
			},
			{
				"id": "sombras",
				"nome": "REGIÃO DAS SOMBRAS",
				"cor": Color("#4c4b58"),
				# O litoral sombrio tem escarpas, reentrâncias pantanosas e dois cabos.
				"pontos": PackedVector2Array([
					Vector2(1780, 970), Vector2(1810, 915), Vector2(1880, 860),
					Vector2(1960, 828), Vector2(2010, 830), Vector2(2085, 860),
					Vector2(2160, 900), Vector2(2205, 955), Vector2(2220, 1030),
					Vector2(2230, 1120), Vector2(2238, 1190), Vector2(2218, 1260),
					Vector2(2200, 1370), Vector2(2180, 1440), Vector2(2160, 1530),
					Vector2(2130, 1610), Vector2(2110, 1690), Vector2(2050, 1760),
					Vector2(2010, 1800), Vector2(1960, 1840), Vector2(1900, 1880),
					Vector2(1850, 1855), Vector2(1810, 1810), Vector2(1780, 1750),
					Vector2(1760, 1680), Vector2(1740, 1620), Vector2(1715, 1580),
					Vector2(1745, 1530), Vector2(1745, 1450), Vector2(1745, 1350),
					Vector2(1755, 1270), Vector2(1760, 1170), Vector2(1752, 1090),
					Vector2(1760, 1020)
				])
			},
			{
				"id": "regiao_central",
				"nome": "REGIÃO CENTRAL",
				"cor": Color("#707b50"),
				# A massa austral tem cabos largos e enseadas suaves no litoral norte.
				"pontos": PackedVector2Array([
					Vector2(850, 1950), Vector2(920, 1915), Vector2(990, 1900),
					Vector2(1070, 1883), Vector2(1170, 1880), Vector2(1260, 1884),
					Vector2(1370, 1885), Vector2(1450, 1898), Vector2(1540, 1930),
					Vector2(1600, 1970), Vector2(1660, 2020), Vector2(1690, 2065),
					Vector2(1680, 2100), Vector2(1645, 2130), Vector2(1600, 2150),
					Vector2(1530, 2180), Vector2(1450, 2200), Vector2(1370, 2195),
					Vector2(1300, 2180), Vector2(1220, 2160), Vector2(1150, 2140),
					Vector2(1075, 2110), Vector2(980, 2090), Vector2(920, 2065),
					Vector2(880, 2030), Vector2(860, 1995)
				])
			}
		]
		for indice in range(_continentes_cache.size()):
			var continente: Dictionary = _continentes_cache[indice]
			var pontos_base: PackedVector2Array = continente.get("pontos", PackedVector2Array())
			continente["pontos"] = _suavizar_contorno(pontos_base, 5)
			_continentes_cache[indice] = continente
	return _continentes_cache

## Geografia ativa da mini versão. A geografia completa acima permanece preservada
## para a expansão final, mas não deve ser apresentada como conteúdo jogável agora.
static func obter_continentes_mini_versao() -> Array:
	var ativos: Array = []
	for continente in obter_continentes():
		var id := str(continente.get("id", ""))
		if id == "ocidente" or id == "imperio":
			ativos.append(continente)
	return ativos


## Istmo natural que une a costa da Floresta Arcana ao território de Aurélia.
## Não é estrada: é terreno contínuo com vegetação e relevo próprio.
static func obter_corredor_terrestre_mini_versao() -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(900, 1080), Vector2(930, 1090), Vector2(958, 1120),
		Vector2(980, 1160), Vector2(995, 1200), Vector2(1000, 1240),
		Vector2(992, 1280), Vector2(990, 1320), Vector2(995, 1360),
		Vector2(985, 1400), Vector2(960, 1440), Vector2(925, 1460),
		Vector2(900, 1435), Vector2(925, 1400), Vector2(935, 1360),
		Vector2(930, 1320), Vector2(930, 1280), Vector2(935, 1240),
		Vector2(930, 1200), Vector2(920, 1160), Vector2(905, 1120)
	])


static func posicao_na_mini_versao(posicao: Vector2, margem: float = 0.0) -> bool:
	if not _vetor_finito(posicao) or not is_finite(margem) or margem < 0.0:
		return false
	for continente in obter_continentes_mini_versao():
		var pontos: PackedVector2Array = continente.get("pontos", PackedVector2Array())
		if not Geometry2D.is_point_in_polygon(posicao, pontos) or not _respeita_margem(posicao, pontos, margem):
			continue
		# A porção árida ocidental permanece reservada à versão final.
		for regiao in obter_regioes_bioma():
			if str(regiao.get("id", "")) != "deserto_ancestral":
				continue
			var pontos_reservados: PackedVector2Array = regiao.get("pontos", PackedVector2Array())
			if Geometry2D.is_point_in_polygon(posicao, pontos_reservados):
				return false
		return true
	# O istmo natural é parte do mesmo território explorável.
	var corredor := obter_corredor_terrestre_mini_versao()
	if Geometry2D.is_point_in_polygon(posicao, corredor) and _respeita_margem(posicao, corredor, margem):
		return true
	return false



## Classificação explícita do espaço marítimo da primeira versão.
## O mar navegável ocupa apenas o limite circular e nunca invade massas terrestres
## reservadas para expansões futuras. Ilhas pequenas serão subtraídas desta área
## quando seus polígonos forem incorporados ao catálogo de geografia ativa.
static func posicao_no_mar_navegavel_mini_versao(posicao: Vector2, margem: float = 0.0) -> bool:
	if not dentro_do_limite_circular(posicao, margem):
		return false
	if dentro_do_continente(posicao, margem):
		return false
	return true


## Ponto válido para desembarque: precisa pertencer ao território terrestre
## ativo e respeitar a margem da costa para evitar desembarque sobre água.
static func posicao_desembarque_valida_mini_versao(posicao: Vector2, margem_costa: float = 0.0) -> bool:
	if not is_finite(margem_costa) or margem_costa < 0.0:
		return false
	return posicao_na_mini_versao(posicao, margem_costa)


## Distingue terra ativa de terra reservada. Um cliente não pode converter
## coordenadas de continentes futuros em posições marítimas válidas.
static func posicao_em_terra_reservada(posicao: Vector2) -> bool:
	if not dentro_do_continente(posicao):
		return false
	return not posicao_na_mini_versao(posicao)


static func obter_regioes_bioma() -> Array:
	## Sub-regiões visuais não criam novas massas de terra nem alteram colisões.
	if _regioes_bioma_cache.is_empty():
		var deserto_base := PackedVector2Array([
			Vector2(210, 1420), Vector2(270, 1600), Vector2(360, 1780),
			Vector2(435, 1900), Vector2(560, 1940), Vector2(700, 1870),
			Vector2(820, 1780), Vector2(900, 1660), Vector2(930, 1510),
			Vector2(860, 1560), Vector2(760, 1538), Vector2(650, 1570),
			Vector2(540, 1525), Vector2(420, 1560), Vector2(310, 1530)
		])
		_regioes_bioma_cache = [
			{"id": "deserto_ancestral", "nome": "DESERTO ANCESTRAL", "pontos": _suavizar_contorno(deserto_base)}
		]
	return _regioes_bioma_cache


## Catmull-Rom suaviza a costa; a mesma malha alimenta desenho e validação a pé.
static func _suavizar_contorno(pontos_base: PackedVector2Array, subdivisoes: int = 5) -> PackedVector2Array:
	if pontos_base.size() < 4 or subdivisoes < 2:
		return pontos_base.duplicate()
	var resultado := PackedVector2Array()
	var quantidade := pontos_base.size()
	for indice in range(quantidade):
		var p0 := pontos_base[(indice - 1 + quantidade) % quantidade]
		var p1 := pontos_base[indice]
		var p2 := pontos_base[(indice + 1) % quantidade]
		var p3 := pontos_base[(indice + 2) % quantidade]
		for passo in range(subdivisoes):
			var t := float(passo) / float(subdivisoes)
			var t2 := t * t
			var t3 := t2 * t
			var curva := 0.5 * (
				(2.0 * p1)
				+ (-p0 + p2) * t
				+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
				+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
			)
			resultado.append(curva)
	return resultado


## Converte coordenadas do mapa retangular antigo para o mapa-múndi.
static func migrar_posicao_legada(posicao: Vector2) -> Vector2:
	if not _vetor_finito(posicao):
		return Vector2(-1.0, -1.0)
	if posicao.x < 0.0 or posicao.y < 0.0 or posicao.x > TAMANHO_MUNDO_LEGADO.x or posicao.y > TAMANHO_MUNDO_LEGADO.y:
		return Vector2(-1.0, -1.0)
	return posicao + Vector2(0.0, DESLOCAMENTO_VERTICAL_LEGADO)


static func restaurar_posicao_legada(posicao: Vector2) -> Vector2:
	if not _vetor_finito(posicao):
		return Vector2(-1.0, -1.0)
	var restaurada := posicao - Vector2(0.0, DESLOCAMENTO_VERTICAL_LEGADO)
	if restaurada.x < 0.0 or restaurada.y < 0.0 or restaurada.x > TAMANHO_MUNDO_LEGADO.x or restaurada.y > TAMANHO_MUNDO_LEGADO.y:
		return Vector2(-1.0, -1.0)
	return restaurada


## Retorna true somente quando a posição está dentro de uma das cinco massas terrestres.
## Os canais de água entre elas continuam pertencendo ao Mar Eterno.
static func dentro_do_continente(posicao: Vector2, margem: float = 0.0) -> bool:
	if not _vetor_finito(posicao) or not is_finite(margem) or margem < 0.0:
		return false
	for continente in obter_continentes():
		var pontos: PackedVector2Array = continente["pontos"]
		if Geometry2D.is_point_in_polygon(posicao, pontos) and _respeita_margem(posicao, pontos, margem):
			return true
	return false


static func _respeita_margem(posicao: Vector2, pontos: PackedVector2Array, margem: float) -> bool:
	if margem <= 0.0:
		return true
	var menor_distancia := INF
	for indice in range(pontos.size()):
		var a := pontos[indice]
		var b := pontos[(indice + 1) % pontos.size()]
		menor_distancia = minf(menor_distancia, _distancia_ponto_segmento(posicao, a, b))
	return menor_distancia >= margem


static func _distancia_ponto_segmento(ponto: Vector2, a: Vector2, b: Vector2) -> float:
	var segmento := b - a
	var comprimento_quadrado := segmento.length_squared()
	if comprimento_quadrado <= 0.0001:
		return ponto.distance_to(a)
	var proporcao := clampf((ponto - a).dot(segmento) / comprimento_quadrado, 0.0, 1.0)
	return ponto.distance_to(a + segmento * proporcao)


## Distância assinada até a costa continental: positiva em terra, negativa no mar.
## Usa os mesmos polígonos suavizados da geografia oficial.
static func distancia_assinada_a_costa(posicao: Vector2) -> float:
	if not _vetor_finito(posicao):
		return -INF
	var menor_distancia := INF
	for continente in obter_continentes():
		var pontos: PackedVector2Array = continente.get("pontos", PackedVector2Array())
		for indice in range(pontos.size()):
			var a: Vector2 = pontos[indice]
			var b: Vector2 = pontos[(indice + 1) % pontos.size()]
			menor_distancia = minf(menor_distancia, _distancia_ponto_segmento(posicao, a, b))
	if not is_finite(menor_distancia):
		return -INF
	return menor_distancia if dentro_do_continente(posicao) else -menor_distancia


static func dentro_do_limite_circular(posicao: Vector2, margem: float = 0.0) -> bool:
	if not _vetor_finito(posicao) or not is_finite(margem) or margem < 0.0:
		return false
	var raio_permitido := RAIO_LIMITE_MUNDO - margem
	if raio_permitido < 0.0:
		return false
	return posicao.distance_squared_to(CENTRO_MUNDO) <= raio_permitido * raio_permitido


static func posicao_na_circunferencia(angulo: float, raio: float = RAIO_CORPO_SERPENTE) -> Vector2:
	if not is_finite(angulo) or not is_finite(raio) or raio < 0.0:
		return Vector2.ZERO
	return CENTRO_MUNDO + Vector2(cos(angulo), sin(angulo)) * raio


static func angulo_da_posicao(posicao: Vector2) -> float:
	if not _vetor_finito(posicao):
		return 0.0
	return (posicao - CENTRO_MUNDO).angle()


static func _vetor_finito(valor: Vector2) -> bool:
	return is_finite(valor.x) and is_finite(valor.y)
