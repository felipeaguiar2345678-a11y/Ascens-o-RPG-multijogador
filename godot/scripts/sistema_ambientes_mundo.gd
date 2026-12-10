extends RefCounted
## Classifica o terreno no servidor para orientar encontros e ecologia.
## As coordenadas recebidas usam o mapa-múndi com cinco continentes e canais do Mar Eterno.
## O plano legado é consultado apenas para preservar os habitats já existentes.
const Geometria = preload("res://scripts/sistema_geometria_mundo.gd")
const LAGO_AURELIA := Vector2(1530.0, 420.0)
const CENTRO_AURELIA := Vector2(1260.0, 610.0)
const RAIO_AURELIA := 178.0
const LARGURA_UTIL_RIO := 11.5
const LAGOAS_PANTANO := [
	Vector4(1815.0, 1050.0, 54.0, 34.0),
	Vector4(1940.0, 1110.0, 46.0, 31.0),
	Vector4(1845.0, 1210.0, 58.0, 36.0),
	Vector4(1990.0, 1290.0, 50.0, 32.0),
	Vector4(1745.0, 1330.0, 43.0, 29.0)
]
const PONTOS_RIO := [
	Vector2(1510, 690), Vector2(1430, 820), Vector2(1320, 930),
	Vector2(1370, 1060), Vector2(1280, 1190), Vector2(1320, 1350),
	Vector2(1190, 1510), Vector2(1110, 1660)
]
static var _pontos_rio_suavizados_cache := PackedVector2Array()


static func obter_pontos_centro_rio() -> PackedVector2Array:
	return _obter_pontos_rio_suavizados().duplicate()


static func _obter_pontos_rio_suavizados() -> PackedVector2Array:
	if _pontos_rio_suavizados_cache.size() >= 2:
		return _pontos_rio_suavizados_cache
	var curva := Curve2D.new()
	curva.bake_interval = 4.0
	for indice in range(PONTOS_RIO.size()):
		var anterior: Vector2 = PONTOS_RIO[maxi(indice - 1, 0)]
		var seguinte: Vector2 = PONTOS_RIO[mini(indice + 1, PONTOS_RIO.size() - 1)]
		var tangente := (seguinte - anterior) * 0.22
		curva.add_point(PONTOS_RIO[indice], -tangente, tangente)
	_pontos_rio_suavizados_cache = curva.get_baked_points()
	return _pontos_rio_suavizados_cache


static func obter_contexto(posicao: Vector2) -> Dictionary:
	if not is_finite(posicao.x) or not is_finite(posicao.y):
		return {}
	if not Geometria.dentro_do_limite_circular(posicao):
		return {}
	# A faixa entre a costa e o limite circular é água navegável do Mar Eterno.
	# Não tenta converter essa faixa para o retângulo legado, pois ela não possui
	# um bioma terrestre correspondente.
	if not Geometria.dentro_do_continente(posicao) and not Geometria.posicao_na_mini_versao(posicao):
		return _contexto("mar_eternal", "oceano", "mar_aberto", 0, "aquatico", 45)
	var terreno := Geometria.restaurar_posicao_legada(posicao)
	if terreno.x < 0.0:
		return {}
	if terreno.distance_to(LAGO_AURELIA) <= 155.0:
		return _contexto("central", "lago_agua_doce", "agua_doce", 0, "aquatico", 0)
	if _distancia_ao_rio(terreno) <= LARGURA_UTIL_RIO:
		return _contexto("central", "rio", "rio", 0, "aquatico", 8)
	if _esta_em_lagoa_pantano(terreno):
		return _contexto("sombras", "pantano", "agua_pantanosa", 1, "aquatico", 15)
	if _esta_nas_montanhas(terreno):
		var altitude := clampi(roundi((330.0 - terreno.y) / 3.0), 1, 100)
		return _contexto("montanhas_gelidas", "cordilheira", "altitude", altitude, "terrestre", 35)
	if terreno.distance_to(CENTRO_AURELIA) <= RAIO_AURELIA:
		return _contexto("imperio", "aurelia", "urbano", 0, "urbano", 10)
	if terreno.x >= 250.0 and terreno.x <= 900.0 and terreno.y >= 100.0 and terreno.y <= 1235.0:
		return _com_zona_visual(_contexto("floresta_arcana", "bosque", "floresta", 0, "terrestre", 20), terreno)
	if terreno.x >= 300.0 and terreno.x <= 900.0 and terreno.y >= 1240.0 and terreno.y <= 1395.0:
		return _contexto("deserto_ancestral", "dunas", "areia", 0, "terrestre", 25)
	if terreno.x >= 1690.0 and terreno.y >= 980.0 and terreno.y <= 1390.0:
		return _contexto("sombras", "pantano", "lama", 0, "terrestre", 25)
	return _com_zona_visual(_contexto("central", "planicie", "planicie", 0, "terrestre", 5), terreno)


## Identidade visual regional sem alterar a ecologia autoritativa.
## ecossistemaId/bioma/habitat continuam iguais; zonaVisual orienta apenas
## materiais, relevo secundário e composição de vegetação no cliente.
static func _com_zona_visual(contexto: Dictionary, terreno: Vector2) -> Dictionary:
	var resultado := contexto.duplicate(true)
	var zona := "pradaria_aberta"
	var densidade := 0.22
	if terreno.x < 330.0:
		zona = "campos_costeiros"
		densidade = 0.16
	elif terreno.x >= 330.0 and terreno.x < 560.0:
		zona = "clareiras_ocidentais"
		densidade = 0.38
	elif terreno.x >= 560.0 and terreno.x <= 900.0:
		zona = "bosques_altos"
		densidade = 0.62
	elif terreno.x > 900.0 and terreno.x < 1120.0:
		zona = "colinas_do_istmo"
		densidade = 0.34
	elif terreno.x >= 1120.0 and terreno.x < 1660.0 and terreno.y >= 900.0:
		zona = "campos_imperiais"
		densidade = 0.18
	elif terreno.x >= 1120.0 and terreno.x < 1660.0:
		zona = "vale_imperial"
		densidade = 0.28
	if _distancia_ao_rio(terreno) > LARGURA_UTIL_RIO and _distancia_ao_rio(terreno) <= 92.0:
		zona = "vale_ribeirinho"
		densidade = maxf(densidade, 0.42)
	resultado["zonaVisual"] = zona
	resultado["densidadeVegetacaoVisual"] = densidade
	return resultado


## Confere se uma ficha pode aparecer no ponto. Habitats alternativos precisam
## ser declarados pela própria espécie em ecologia.habitatsAlternativos.
static func contexto_corresponde_a_especie(contexto: Dictionary, especie: Dictionary) -> bool:
	if contexto.is_empty():
		return false
	if str(contexto.get("ecossistemaId", "")) != str(especie.get("ecossistemaId", "")):
		return false
	if str(contexto.get("bioma", "")) != str(especie.get("bioma", "")):
		return false
	var habitat := str(contexto.get("habitat", ""))
	if habitat == str(especie.get("habitat", "")):
		return true
	var ecologia: Dictionary = especie.get("ecologia", {}) if especie.get("ecologia", {}) is Dictionary else {}
	var alternativos: Array = ecologia.get("habitatsAlternativos", []) if ecologia.get("habitatsAlternativos", []) is Array else []
	return alternativos.has(habitat)

static func distancia_ao_rio(terreno_legado: Vector2) -> float:
	return _distancia_ao_rio(terreno_legado)

static func _distancia_ao_rio(posicao: Vector2) -> float:
	var pontos_suaves := _obter_pontos_rio_suavizados()
	var menor := INF
	for indice in range(pontos_suaves.size() - 1):
		menor = minf(menor, _distancia_ponto_segmento(posicao, pontos_suaves[indice], pontos_suaves[indice + 1]))
	return menor

static func _distancia_ponto_segmento(ponto: Vector2, inicio: Vector2, fim: Vector2) -> float:
	var segmento := fim - inicio
	var comprimento_quadrado := segmento.length_squared()
	if comprimento_quadrado <= 0.0001:
		return ponto.distance_to(inicio)
	var proporcao := clampf((ponto - inicio).dot(segmento) / comprimento_quadrado, 0.0, 1.0)
	return ponto.distance_to(inicio + segmento * proporcao)

static func _contexto(ecossistema: String, bioma: String, habitat: String, altitude: int, terreno: String, perigo: int) -> Dictionary:
	return {
		"ecossistemaId":ecossistema, "bioma":bioma, "habitat":habitat,
		"altitude":altitude, "terreno":terreno, "perigoBase":perigo,
		"agua":terreno == "aquatico"
	}

static func _esta_nas_montanhas(posicao: Vector2) -> bool:
	var picos := [
		PackedVector2Array([Vector2(1480, 70), Vector2(1630, 285), Vector2(1780, 70)]),
		PackedVector2Array([Vector2(1660, 30), Vector2(1840, 330), Vector2(2020, 30)]),
		PackedVector2Array([Vector2(1870, 75), Vector2(2010, 270), Vector2(2150, 75)])
	]
	for pico in picos:
		if Geometry2D.is_point_in_polygon(posicao, pico):
			return true
	return false

## Peso contínuo da água dentro das lagoas: a ecologia mantém sua borda
## definida, mas a geometria ganha uma faixa suave para não criar degraus.
static func peso_agua_pantano(posicao_mapa: Vector2) -> float:
	if not is_finite(posicao_mapa.x) or not is_finite(posicao_mapa.y):
		return 0.0
	var terreno := Geometria.restaurar_posicao_legada(posicao_mapa)
	if terreno.x < 1690.0 or terreno.y < 980.0 or terreno.y > 1390.0:
		return 0.0
	var maior_peso := 0.0
	for i in range(LAGOAS_PANTANO.size()):
		var distancia_normalizada := _distancia_irregular_lagoa(terreno, i)
		# A transição física acompanha a margem orgânica e continua mais larga
		# que a classificação ecológica, preservando uma descida navegável.
		var peso := 1.0 - smoothstep(0.55, 1.45, distancia_normalizada)
		maior_peso = maxf(maior_peso, peso)
	return maior_peso


static func _esta_em_lagoa_pantano(posicao: Vector2) -> bool:
	for i in range(LAGOAS_PANTANO.size()):
		if _distancia_irregular_lagoa(posicao, i) <= 1.0:
			return true
	return false


## Contorno determinístico com variação radial em múltiplas escalas. A mesma
## função alimenta ecologia e relevo para que a margem visual nunca se separe
## da água navegável nem repita treze elipses idênticas.
static func _distancia_irregular_lagoa(posicao: Vector2, indice: int) -> float:
	if indice < 0 or indice >= LAGOAS_PANTANO.size():
		return INF
	var lagoa: Vector4 = LAGOAS_PANTANO[indice]
	var centro := Vector2(lagoa.x, lagoa.y)
	var relativo := posicao - centro
	var normalizado := Vector2(relativo.x / lagoa.z, relativo.y / lagoa.w)
	var distancia := normalizado.length()
	if distancia <= 0.0001:
		return 0.0
	var angulo := atan2(normalizado.y, normalizado.x)
	var fase := float(indice) * 1.731
	var raio := 1.0 + 0.16 * sin(angulo * 2.0 + fase) + 0.09 * cos(angulo * 3.0 - fase * 0.7) + 0.045 * sin(angulo * 5.0 + fase * 1.3)
	return distancia / raio
