extends RefCounted
## Recursos de coleta distribuídos proceduralmente conforme o bioma real do mundo.
## O catálogo é determinístico: servidor e clientes calculam os mesmos IDs e posições.
## A disponibilidade individual continua persistida no perfil do jogador.
## Estes nós são independentes dos estoques ecológicos consumidos pela fauna.

const DISTANCIA_COLETA := 82.0
const PASSO_GRADE := 112.0
const CHANCE_CELULA_RECURSO := 0.42
const AMBIENTES = preload("res://scripts/sistema_ambientes_mundo.gd")
const GEOMETRIA = preload("res://scripts/sistema_geometria_mundo.gd")

static var _nos_cache: Array = []

static func _garantir_cache() -> void:
	if _nos_cache.is_empty():
		_nos_cache = _gerar_nos_contextuais()

static func listar_nos() -> Array:
	_garantir_cache()
	return _nos_cache.duplicate(true)

static func obter_mais_proximo(posicao: Vector2, distancia_maxima: float = 130.0) -> Dictionary:
	if not is_finite(posicao.x) or not is_finite(posicao.y) or not is_finite(distancia_maxima) or distancia_maxima < 0.0:
		return {}
	var melhor: Dictionary = {}
	var menor_distancia := distancia_maxima
	_garantir_cache()
	for no in _nos_cache:
		var distancia := posicao.distance_to(Vector2(float(no["x"]), float(no["y"])))
		if distancia <= menor_distancia:
			menor_distancia = distancia
			melhor = no
	return melhor

static func obter_no(no_id: String) -> Dictionary:
	if no_id.strip_edges().is_empty():
		return {}
	_garantir_cache()
	for no in _nos_cache:
		if str(no.get("id", "")) == no_id:
			return no
	return {}

static func _gerar_nos_contextuais() -> Array:
	var resultado: Array = []
	var indice_x := 0
	for x in range(72, 2328, int(PASSO_GRADE)):
		var indice_y := 0
		for y in range(72, 2328, int(PASSO_GRADE)):
			var semente_celula := int(posmod(hash("%d:%d:ascensao-recursos-v2" % [indice_x, indice_y]), 2147483000)) + 1
			var rng := RandomNumberGenerator.new()
			rng.seed = semente_celula
			if rng.randf() > CHANCE_CELULA_RECURSO:
				indice_y += 1
				continue
			var posicao := Vector2(
				float(x) + rng.randf_range(18.0, PASSO_GRADE - 18.0),
				float(y) + rng.randf_range(18.0, PASSO_GRADE - 18.0)
			)
			var contexto := AMBIENTES.obter_contexto(posicao)
			if contexto.is_empty() or not GEOMETRIA.dentro_do_continente(posicao, 14.0) or bool(contexto.get("agua", false)) or str(contexto.get("terreno", "")) == "urbano":
				indice_y += 1
				continue
			var opcoes := _opcoes_do_ecossistema(str(contexto.get("ecossistemaId", "")))
			if opcoes.is_empty():
				indice_y += 1
				continue
			var recurso: Dictionary = opcoes[rng.randi_range(0, opcoes.size() - 1)].duplicate(true)
			var bioma := str(contexto.get("bioma", ""))
			var ecossistema := str(contexto.get("ecossistemaId", ""))
			var id := "coleta_%s_%02d_%02d" % [ecossistema, indice_x, indice_y]
			recurso["id"] = id
			recurso["x"] = posicao.x
			recurso["y"] = posicao.y
			recurso["bioma"] = bioma
			recurso["ecossistemaId"] = ecossistema
			recurso["escalaVisual"] = rng.randf_range(0.86, 1.14)
			recurso["variacaoVisual"] = rng.randi_range(0, 2)
			resultado.append(recurso)
			indice_y += 1
		indice_x += 1
	return resultado

static func _opcoes_do_ecossistema(ecossistema: String) -> Array:
	var madeira := {"tipo":"madeira","nome":"Árvore Arcana","itemId":"madeira_arcana","itemNome":"Madeira Arcana","quantidade":2,"raridade":"incomum","respawnSegundos":900}
	var erva := {"tipo":"erva","nome":"Erva Lunar","itemId":"erva_lunar","itemNome":"Erva Lunar","quantidade":2,"raridade":"incomum","respawnSegundos":600}
	var fungo := {"tipo":"fungo","nome":"Cogumelo Arcano","itemId":"cogumelo_arcano","itemNome":"Cogumelo Arcano","quantidade":1,"raridade":"raro","respawnSegundos":1200}
	match ecossistema:
		"floresta_arcana":
			return [madeira, madeira, erva, fungo, fungo]
		"deserto_ancestral":
			return [erva, erva, fungo]
		"montanhas_gelidas":
			return [madeira, erva, fungo, fungo]
		"sombras":
			return [erva, fungo, fungo]
		"central":
			return [madeira, erva, erva, fungo]
		_:
			return []

static func validar_coleta(no_id: String, posicao_jogador: Vector2, ultima_coleta_unix: int, agora_unix: int) -> Dictionary:
	var no := obter_no(no_id)
	if no.is_empty():
		return {"ok":false,"erro":"Este recurso não existe nesta região."}
	var posicao_no := Vector2(float(no["x"]), float(no["y"]))
	if not is_finite(posicao_jogador.x) or not is_finite(posicao_jogador.y) or posicao_jogador.distance_to(posicao_no) > DISTANCIA_COLETA:
		return {"ok":false,"erro":"Aproxime-se do recurso para coletá-lo."}
	if ultima_coleta_unix < 0 or agora_unix < ultima_coleta_unix:
		return {"ok":false,"erro":"Não foi possível validar o tempo de recuperação do recurso."}
	var restante := int(no["respawnSegundos"]) - (agora_unix - ultima_coleta_unix)
	if ultima_coleta_unix > 0 and restante > 0:
		return {"ok":false,"erro":"Este recurso ainda está se recuperando.","segundosRestantes":restante}
	var drop := {
		"itemId":str(no["itemId"]),
		"nome":str(no["itemNome"]),
		"categoria":"material",
		"raridade":str(no["raridade"]),
		"quantidade":int(no["quantidade"])
	}
	return {"ok":true,"no":no,"drop":drop}
