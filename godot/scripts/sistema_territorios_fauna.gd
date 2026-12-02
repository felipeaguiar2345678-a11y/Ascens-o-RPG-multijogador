extends RefCounted
## Define população e território locais para espécies de cache já validadas.
## Não gera espécies, imagens nem relações alimentares por inferência.

const AMBIENTES = preload("res://scripts/sistema_ambientes_mundo.gd")
const ECOLOGIA = preload("res://scripts/sistema_ecologia_criaturas.gd")
const POPULACAO = preload("res://scripts/sistema_populacao_criaturas.gd")

static func preparar_especie_para_fauna(criatura_original: Dictionary, territorios_ocupados: Array = []) -> Dictionary:
	var criatura := criatura_original.duplicate(true)
	if bool(criatura.get("chefe", false)) or bool(criatura.get("chefeMundial", false)):
		return criatura
	var ecossistema := str(criatura.get("ecossistemaId", ""))
	var bioma := str(criatura.get("bioma", ""))
	var habitat := str(criatura.get("habitat", ""))
	var id := str(criatura.get("id", ""))
	if ecossistema.is_empty() or bioma.is_empty() or habitat.is_empty() or id.is_empty():
		return {}

	var ecologia: Dictionary = criatura.get("ecologia", {}).duplicate(true) if criatura.get("ecologia", {}) is Dictionary else {}
	var populacao: Variant = ecologia.get("populacao", null)
	if populacao == null:
		populacao = _criar_populacao_padrao(habitat, int(criatura.get("perigo", 0)))
	elif not POPULACAO.validar_configuracao(populacao):
		return {}
	if not (populacao is Dictionary):
		return {}

	var territorio: Variant = ecologia.get("territorio", {})
	if territorio == null:
		territorio = {}
	if not (territorio is Dictionary):
		return {}
	if territorio.is_empty():
		if habitat == "urbano":
			# A fauna comum não ocupa o centro urbano automaticamente.
			return criatura
		var raio := 22.0 if habitat in ["rio", "agua_pantanosa", "mar_aberto"] else 28.0
		var encontrado := AMBIENTES.encontrar_territorio_fauna(
			ecossistema,
			bioma,
			habitat,
			id,
			territorios_ocupados,
			raio
		)
		if encontrado.is_empty():
			# Sem território compatível não há população no mapa. A espécie continua
			# catalogável para seleção de encontros, mas não é colocada fora de habitat.
			return criatura
		territorio = encontrado
		territorio["grupoId"] = _id_grupo_estavel(id)
		if habitat == "rio":
			territorio["raioDispersaoIndividuos"] = 4.0
			territorio["raioMovimento"] = 8.0
		elif habitat in ["agua_pantanosa", "mar_aberto"]:
			territorio["raioDispersaoIndividuos"] = 12.0
			territorio["raioMovimento"] = 16.0
		else:
			territorio["raioDispersaoIndividuos"] = float(territorio.get("raio", 28.0)) * 0.75
			territorio["raioMovimento"] = float(territorio.get("raio", 28.0))
	else:
		if not _territorio_corresponde_ao_habitat(territorio, ecossistema, bioma, habitat):
			return {}
		if str(territorio.get("grupoId", "")).is_empty():
			territorio["grupoId"] = _id_grupo_estavel(id)
		if not territorio.has("raioDispersaoIndividuos"):
			territorio["raioDispersaoIndividuos"] = 4.0 if habitat == "rio" else float(territorio.get("raio", 28.0)) * 0.75
		if not territorio.has("raioMovimento"):
			territorio["raioMovimento"] = 8.0 if habitat == "rio" else float(territorio.get("raio", 28.0))

	ecologia["populacao"] = populacao.duplicate(true)
	ecologia["territorio"] = territorio.duplicate(true)
	ecologia["populacaoMinimaParaLider"] = clampi(int(ecologia.get("populacaoMinimaParaLider", 3)), 2, int(populacao.get("maxima", 12)))
	ecologia["idadeMaturidadeDias"] = clampf(float(ecologia.get("idadeMaturidadeDias", 7.0)), 1.0, 3650.0)
	if str(ecologia.get("grupoReprodutivoId", "")).is_empty():
		ecologia["grupoReprodutivoId"] = id
	criatura["ecologia"] = ecologia
	if not ECOLOGIA.validar_ecologia(ecologia, id):
		return {}
	return criatura

static func _criar_populacao_padrao(habitat: String, perigo: int) -> Dictionary:
	var aquatico := habitat in ["agua_doce", "rio", "agua_pantanosa", "mar_aberto"]
	var inicial := 3 if aquatico else 5
	if perigo >= 50:
		inicial = maxi(2, inicial - 1)
	return {
		"quantidadeInicial":inicial,
		"minima":1 if aquatico else 2,
		"maxima":8 if aquatico else 12,
		"nascimentosPorDia":0.06 if aquatico else 0.10,
		"mortesPorDia":0.02 if aquatico else 0.025
	}

static func _territorio_corresponde_ao_habitat(territorio: Dictionary, ecossistema: String, bioma: String, habitat: String) -> bool:
	var centro: Dictionary = territorio.get("centro", {})
	if centro.is_empty():
		return false
	var posicao := Vector2(float(centro.get("x", -1.0)), float(centro.get("y", -1.0)))
	var contexto := AMBIENTES.obter_contexto(posicao)
	return str(contexto.get("ecossistemaId", "")) == ecossistema and str(contexto.get("bioma", "")) == bioma and str(contexto.get("habitat", "")) == habitat

static func _id_grupo_estavel(especie_id: String) -> String:
	var seguro := especie_id.replace("/", "_").replace("\\", "_").replace(":", "_")
	return "fauna_" + seguro.substr(0, 140)
