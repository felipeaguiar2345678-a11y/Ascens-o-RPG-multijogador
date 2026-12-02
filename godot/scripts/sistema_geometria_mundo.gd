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
static var _pontes_cache: Array = []
static var _regioes_bioma_cache: Array = []

static func obter_continentes() -> Array:
	if _continentes_cache.is_empty():
		_continentes_cache = [
			{
				"id": "montanhas_gelidas",
				"nome": "MONTANHAS GÉLIDAS",
				"cor": Color("#84979b"),
				"pontos": PackedVector2Array([
					Vector2(950, 570), Vector2(910, 460), Vector2(960, 340),
					Vector2(1060, 240), Vector2(1200, 175), Vector2(1380, 180),
					Vector2(1540, 250), Vector2(1670, 355), Vector2(1780, 485),
					Vector2(1810, 590), Vector2(1740, 650), Vector2(1580, 700),
					Vector2(1400, 740), Vector2(1200, 750), Vector2(1080, 720),
					Vector2(980, 660)
				])
			},
			{
				"id": "ocidente",
				"nome": "TERRAS OCIDENTAIS",
				"cor": Color("#4d7048"),
				"pontos": PackedVector2Array([
					Vector2(205, 1080), Vector2(205, 930), Vector2(290, 800),
					Vector2(450, 720), Vector2(650, 710), Vector2(810, 770),
					Vector2(900, 880), Vector2(945, 1030), Vector2(945, 1180),
					Vector2(945, 1350), Vector2(930, 1510), Vector2(900, 1660),
					Vector2(820, 1780), Vector2(700, 1870), Vector2(560, 1940),
					Vector2(435, 1900), Vector2(360, 1780), Vector2(270, 1600),
					Vector2(205, 1400), Vector2(175, 1250)
				])
			},
			{
				"id": "imperio",
				"nome": "IMPÉRIO DE AURÉLIA",
				"cor": Color("#6b804f"),
				"pontos": PackedVector2Array([
					Vector2(990, 930), Vector2(1060, 830), Vector2(1200, 770),
					Vector2(1400, 770), Vector2(1550, 800), Vector2(1660, 900),
					Vector2(1705, 1040), Vector2(1685, 1200), Vector2(1710, 1370),
					Vector2(1680, 1530), Vector2(1640, 1700), Vector2(1540, 1820),
					Vector2(1370, 1850), Vector2(1190, 1850), Vector2(1040, 1790),
					Vector2(980, 1640), Vector2(970, 1460), Vector2(985, 1280),
					Vector2(970, 1100)
				])
			},
			{
				"id": "sombras",
				"nome": "REGIÃO DAS SOMBRAS",
				"cor": Color("#4c4b58"),
				"pontos": PackedVector2Array([
					Vector2(1780, 970), Vector2(1880, 860), Vector2(2010, 830),
					Vector2(2160, 900), Vector2(2220, 1030), Vector2(2238, 1190),
					Vector2(2200, 1370), Vector2(2160, 1530), Vector2(2110, 1690),
					Vector2(2010, 1800), Vector2(1900, 1880), Vector2(1810, 1810),
					Vector2(1760, 1680), Vector2(1770, 1500), Vector2(1745, 1350),
					Vector2(1760, 1170)
				])
			},
			{
				"id": "regiao_central",
				"nome": "REGIÃO CENTRAL",
				"cor": Color("#707b50"),
				"pontos": PackedVector2Array([
					Vector2(850, 1950), Vector2(990, 1900), Vector2(1170, 1880),
					Vector2(1370, 1885), Vector2(1540, 1930), Vector2(1660, 2020),
					Vector2(1680, 2070), Vector2(1600, 2150), Vector2(1450, 2200),
					Vector2(1300, 2180), Vector2(1150, 2140), Vector2(980, 2090),
					Vector2(880, 2030)
				])
			}
		]
		for indice in range(_continentes_cache.size()):
			var continente: Dictionary = _continentes_cache[indice]
			var pontos_base: PackedVector2Array = continente.get("pontos", PackedVector2Array())
			continente["pontos"] = _irregularizar_costas(_suavizar_contorno(pontos_base), indice)
			_continentes_cache[indice] = continente
	return _continentes_cache


static func obter_pontes() -> Array:
	if _pontes_cache.is_empty():
		_pontes_cache = [
			_criar_ponte("ponte_ocidental", Vector2(920, 1300), Vector2(1015, 1300), 48.0, "horizontal"),
			_criar_ponte("ponte_gelida", Vector2(1400, 705), Vector2(1400, 810), 44.0, "vertical"),
			_criar_ponte("ponte_sombras", Vector2(1695, 1350), Vector2(1785, 1350), 48.0, "horizontal"),
			_criar_ponte("ponte_austral", Vector2(1340, 1815), Vector2(1340, 1920), 46.0, "vertical")
		]
	return _pontes_cache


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


## Acrescenta enseadas e pequenas saliências orgânicas à costa, mantendo
## as extremidades das quatro pontes e o limite redondo do mundo estáveis.
static func _irregularizar_costas(pontos_suaves: PackedVector2Array, semente: int) -> PackedVector2Array:
	if pontos_suaves.size() < 12:
		return pontos_suaves.duplicate()
	var pontos_ponte := PackedVector2Array([
		Vector2(920, 1300), Vector2(1015, 1300),
		Vector2(1400, 705), Vector2(1400, 810),
		Vector2(1695, 1350), Vector2(1785, 1350),
		Vector2(1340, 1815), Vector2(1340, 1920)
	])
	var resultado := PackedVector2Array()
	var quantidade := pontos_suaves.size()
	var fase := float(semente) * 1.73
	for indice in range(quantidade):
		var anterior := pontos_suaves[(indice - 1 + quantidade) % quantidade]
		var proximo := pontos_suaves[(indice + 1) % quantidade]
		var tangente := (proximo - anterior).normalized()
		var normal := Vector2(-tangente.y, tangente.x)
		var angulo := TAU * float(indice) / float(quantidade)
		var ruido := (
			sin(angulo * 5.0 + fase) * 17.0
			+ sin(angulo * 11.0 + fase * 2.3) * 7.6
			+ sin(angulo * 19.0 + fase * 3.1) * 3.1
		)
		var protecao := 1.0
		for referencia_ponte in pontos_ponte:
			protecao = minf(protecao, clampf(pontos_suaves[indice].distance_to(referencia_ponte) / 130.0, 0.0, 1.0))
		var ponto_ajustado := pontos_suaves[indice] + normal * ruido * protecao
		var radial := ponto_ajustado - CENTRO_MUNDO
		var raio_seguro := RAIO_TERRA - 12.0
		if radial.length() > raio_seguro:
			ponto_ajustado = CENTRO_MUNDO + radial.normalized() * raio_seguro
		resultado.append(ponto_ajustado)
	return resultado


static func _criar_ponte(identificador: String, inicio: Vector2, fim: Vector2, largura: float, orientacao: String) -> Dictionary:
	var eixo := (fim - inicio).normalized()
	var normal := Vector2(-eixo.y, eixo.x) * largura * 0.5
	return {
		"id": identificador,
		"inicio": inicio,
		"fim": fim,
		"largura": largura,
		"orientacao": orientacao,
		"pontos": PackedVector2Array([inicio - normal, fim - normal, fim + normal, inicio + normal])
	}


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


## Retorna true em uma das cinco massas terrestres ou nas pontes costeiras.
## Os canais de água entre elas continuam pertencendo ao Mar Eterno.
static func dentro_do_continente(posicao: Vector2, margem: float = 0.0) -> bool:
	if not _vetor_finito(posicao) or not is_finite(margem) or margem < 0.0:
		return false
	for continente in obter_continentes():
		var pontos: PackedVector2Array = continente["pontos"]
		if Geometry2D.is_point_in_polygon(posicao, pontos) and _respeita_margem(posicao, pontos, margem):
			return true
	for ponte in obter_pontes():
		var pontos_ponte: PackedVector2Array = ponte["pontos"]
		if Geometry2D.is_point_in_polygon(posicao, pontos_ponte) and _respeita_margem(posicao, pontos_ponte, margem):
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
