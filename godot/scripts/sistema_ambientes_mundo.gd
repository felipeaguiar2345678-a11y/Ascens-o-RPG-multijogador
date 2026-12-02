extends RefCounted
## Classifica o terreno no servidor para orientar encontros e ecologia.
## As coordenadas recebidas já foram migradas para o mapa circular; o desenho
## local do mundo continua descrito no plano legado, deslocado 400 px no eixo Y.
const Geometria = preload("res://scripts/sistema_geometria_mundo.gd")
const LAGO_AURELIA := Vector2(1530.0, 420.0)
const CENTRO_AURELIA := Vector2(1260.0, 610.0)
const RAIO_AURELIA := 178.0
const LARGURA_UTIL_RIO := 11.5
const PONTOS_RIO := [
	Vector2(1510, 690), Vector2(1430, 820), Vector2(1320, 930),
	Vector2(1370, 1060), Vector2(1280, 1190), Vector2(1320, 1350),
	Vector2(1190, 1510), Vector2(1110, 1660)
]

static func obter_contexto(posicao: Vector2) -> Dictionary:
	if not is_finite(posicao.x) or not is_finite(posicao.y):
		return {}
	if not Geometria.dentro_do_limite_circular(posicao):
		return {}
	# A faixa entre a costa e o limite circular é água navegável do Mar Eterno.
	# Não tenta converter essa faixa para o retângulo legado, pois ela não possui
	# um bioma terrestre correspondente.
	if not Geometria.dentro_do_continente(posicao):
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
		return _contexto("floresta_arcana", "bosque", "floresta", 0, "terrestre", 20)
	if terreno.x >= 300.0 and terreno.x <= 900.0 and terreno.y >= 1240.0 and terreno.y <= 1395.0:
		return _contexto("deserto_ancestral", "dunas", "areia", 0, "terrestre", 25)
	if terreno.x >= 1690.0 and terreno.y >= 980.0 and terreno.y <= 1390.0:
		return _contexto("sombras", "pantano", "lama", 0, "terrestre", 25)
	return _contexto("central", "planicie", "planicie", 0, "terrestre", 5)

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


## Encontra um centro persistente para uma população selvagem dentro do habitat exato.
## A identidade da espécie determina a ordem de busca; ocupação já existente evita sobreposição.
static func encontrar_territorio_fauna(
	ecossistema_id: String,
	bioma: String,
	habitat: String,
	identidade: String,
	territorios_ocupados: Array = [],
	raio: float = 24.0
) -> Dictionary:
	if ecossistema_id.is_empty() or bioma.is_empty() or habitat.is_empty() or identidade.is_empty():
		return {}
	if not is_finite(raio) or raio < 20.0 or raio > 80.0:
		return {}
	var candidatos: Array[Vector2] = []
	if habitat == "rio":
		# O leito é estreito: amostra a linha central real do rio em coordenadas atuais.
		for indice in range(PONTOS_RIO.size() - 1):
			var inicio: Vector2 = PONTOS_RIO[indice] + Vector2(0.0, Geometria.DESLOCAMENTO_VERTICAL_LEGADO)
			var fim: Vector2 = PONTOS_RIO[indice + 1] + Vector2(0.0, Geometria.DESLOCAMENTO_VERTICAL_LEGADO)
			var distancia := inicio.distance_to(fim)
			var passos := maxi(1, ceili(distancia / 8.0))
			for passo in range(passos + 1):
				candidatos.append(inicio.lerp(fim, float(passo) / float(passos)))
	elif habitat == "agua_doce":
		candidatos.append(LAGO_AURELIA + Vector2(0.0, Geometria.DESLOCAMENTO_VERTICAL_LEGADO))
	elif habitat == "agua_pantanosa":
		for indice_lagoa in range(13):
			candidatos.append(Vector2(
				1870.0 + float((indice_lagoa * 37) % 200),
				1040.0 + float((indice_lagoa * 47) % 320) + Geometria.DESLOCAMENTO_VERTICAL_LEGADO
			))
	else:
		# A amostragem cobre o mapa circular e só mantém pontos já classificados pelo servidor.
		for y in range(40, 2361, 32):
			for x in range(40, 2361, 32):
				var ponto := Vector2(float(x), float(y))
				if not Geometria.dentro_do_limite_circular(ponto, raio):
					continue
				var contexto := obter_contexto(ponto)
				if str(contexto.get("ecossistemaId", "")) == ecossistema_id and str(contexto.get("bioma", "")) == bioma and str(contexto.get("habitat", "")) == habitat:
					candidatos.append(ponto)
	if candidatos.is_empty():
		return {}
	var inicio_busca := posmod(absi(hash(identidade)), candidatos.size())
	var raio_amostra := 4.5 if habitat == "rio" else maxf(12.0, raio - 4.0)
	for deslocamento in range(candidatos.size()):
		var centro: Vector2 = candidatos[(inicio_busca + deslocamento) % candidatos.size()]
		if not Geometria.dentro_do_limite_circular(centro, raio):
			continue
		var valido := true
		for indice_amostra in range(8):
			var amostra := centro + Vector2.RIGHT.rotated(TAU * float(indice_amostra) / 8.0) * raio_amostra
			var contexto_amostra := obter_contexto(amostra)
			if str(contexto_amostra.get("ecossistemaId", "")) != ecossistema_id or str(contexto_amostra.get("bioma", "")) != bioma or str(contexto_amostra.get("habitat", "")) != habitat:
				valido = false
				break
		if not valido:
			continue
		for ocupado in territorios_ocupados:
			if not (ocupado is Dictionary):
				continue
			var territorio_ocupado: Dictionary = ocupado.get("territorio", ocupado)
			var centro_ocupado_dados: Dictionary = territorio_ocupado.get("centro", {})
			if centro_ocupado_dados.is_empty():
				continue
			var centro_ocupado := Vector2(float(centro_ocupado_dados.get("x", -10000.0)), float(centro_ocupado_dados.get("y", -10000.0)))
			var raio_ocupado := maxf(0.0, float(territorio_ocupado.get("raio", 0.0)))
			if centro.distance_to(centro_ocupado) < raio + raio_ocupado + 18.0:
				valido = false
				break
		if valido:
			return {"centro":{"x":centro.x,"y":centro.y},"raio":raio}
	return {}

static func distancia_ao_rio(terreno_legado: Vector2) -> float:
	return _distancia_ao_rio(terreno_legado)

static func _distancia_ao_rio(posicao: Vector2) -> float:
	var menor := INF
	for indice in range(PONTOS_RIO.size() - 1):
		menor = minf(menor, _distancia_ponto_segmento(posicao, PONTOS_RIO[indice], PONTOS_RIO[indice + 1]))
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

static func _esta_em_lagoa_pantano(posicao: Vector2) -> bool:
	for i in range(13):
		var lagoa := Vector2(1870.0 + float((i * 37) % 200), 1040.0 + float((i * 47) % 320))
		var relativo := posicao - lagoa
		if pow(relativo.x / 40.6, 2.0) + pow(relativo.y / 25.3, 2.0) <= 1.0:
			return true
	return false
