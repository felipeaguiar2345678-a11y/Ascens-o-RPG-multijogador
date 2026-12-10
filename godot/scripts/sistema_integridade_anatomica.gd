extends RefCounted
## Integridade anatômica autoritativa; não expõe números de partes ao HUD.
const INTEGRO := "integro"
const FERIDO := "ferido"
const COMPROMETIDO := "comprometido"
const DESTRUIDO := "destruido"
const AMPUTADO := "amputado"

static func preparar(criatura: Dictionary) -> Dictionary:
	var r := criatura.duplicate(true)
	var anatomia: Dictionary = r.get("anatomia", {}) if r.get("anatomia", {}) is Dictionary else {}
	var partes_bruto: Variant = r.get("partesCorporais", anatomia.get("partesCorporais", []))
	var partes: Array = partes_bruto if partes_bruto is Array else []
	var configs_bruto: Variant = anatomia.get("configuracaoPartes", {})
	var configs: Dictionary = configs_bruto if configs_bruto is Dictionary else {}
	var estados_bruto: Variant = r.get("estadoAnatomicoPartes", {})
	var estados: Dictionary = estados_bruto.duplicate(true) if estados_bruto is Dictionary else {}
	var base := maxi(1, int(ceil(float(maxi(1, int(r.get("vidaMaxima", 1)))) / float(maxi(1, partes.size())) * 0.60)))
	var ids: Array[String] = []
	for item in partes:
		var id := str(item.get("id", "")) if item is Dictionary else str(item)
		if id.is_empty() or ids.has(id):
			continue
		ids.append(id)
		var cfg_bruto: Variant = configs.get(id, {})
		var cfg: Dictionary = cfg_bruto if cfg_bruto is Dictionary else {}
		var estado_bruto: Variant = estados.get(id, {})
		var estado: Dictionary = estado_bruto.duplicate(true) if estado_bruto is Dictionary else {}
		if estado.is_empty():
			estado = {"dano":0, "estado":INTEGRO, "resistencia":maxi(1, int(cfg.get("resistencia", base)))}
		else:
			estado["dano"] = maxi(0, int(estado.get("dano", 0)))
			estado["estado"] = str(estado.get("estado", INTEGRO))
			estado["resistencia"] = maxi(1, int(estado.get("resistencia", cfg.get("resistencia", base))))
		estados[id] = estado
	r["partesCorporais"] = ids
	r["estadoAnatomicoPartes"] = estados
	_atualizar_resumo(r)
	return r

static func aplicar_impacto(criatura: Dictionary, dano: int, rng: RandomNumberGenerator, historico: Array = []) -> Dictionary:
	var r := preparar(criatura)
	var partes: Array = r.get("partesCorporais", [])
	if partes.is_empty() or dano <= 0:
		return r
	var id := str(partes[rng.randi_range(0, partes.size() - 1)])
	var estados: Dictionary = r["estadoAnatomicoPartes"].duplicate(true)
	var estado: Dictionary = estados[id].duplicate(true)
	var anterior := str(estado.get("estado", INTEGRO))
	var total := int(estado.get("dano", 0)) + dano
	var resistencia := maxi(1, int(estado.get("resistencia", 1)))
	var anatomia_bruta: Variant = r.get("anatomia", {})
	var anatomia: Dictionary = anatomia_bruta if anatomia_bruta is Dictionary else {}
	var configs_bruto: Variant = anatomia.get("configuracaoPartes", {})
	var configs: Dictionary = configs_bruto if configs_bruto is Dictionary else {}
	var cfg_bruto: Variant = configs.get(id, {})
	var cfg: Dictionary = cfg_bruto if cfg_bruto is Dictionary else {}
	var novo := INTEGRO
	if total >= resistencia:
		novo = AMPUTADO if bool(cfg.get("podeSerAmputada", false)) and total >= int(ceil(float(resistencia) * 1.25)) else DESTRUIDO
	elif total >= int(ceil(float(resistencia) * 0.65)):
		novo = COMPROMETIDO
	elif total >= int(ceil(float(resistencia) * 0.30)):
		novo = FERIDO
	estado["dano"] = total
	estado["estado"] = novo
	estados[id] = estado
	r["estadoAnatomicoPartes"] = estados
	_atualizar_resumo(r)
	if novo != anterior:
		var eventos: Array = r.get("eventosAnatomicos", []).duplicate(true)
		var individuo_id := str(r.get("individuoId", r.get("id", "criatura")))
		var evento := {"eventoId":"%s:%s:%d" % [individuo_id, id, total], "individuoId":individuo_id, "especieId":str(r.get("especieId", r.get("id", ""))), "parteId":id, "estadoAnterior":anterior, "estadoNovo":novo}
		if novo == AMPUTADO:
			var visual_bruto: Variant = cfg.get("visualFragmento", {})
			if visual_bruto is Dictionary and not visual_bruto.is_empty():
				evento["visualFragmento"] = visual_bruto.duplicate(true)
			var reacao_bruta: Variant = cfg.get("reacaoVisual", {})
			if reacao_bruta is Dictionary and not reacao_bruta.is_empty():
				evento["reacaoVisual"] = reacao_bruta.duplicate(true)
		eventos.append(evento)
		r["eventosAnatomicos"] = eventos.slice(maxi(0, eventos.size() - 20))
	return r

static func ataque_disponivel(criatura: Dictionary, ataque: Dictionary) -> bool:
	var requisito := str(ataque.get("parteNecessaria", ""))
	if requisito.is_empty():
		requisito = _inferir_parte_ataque(criatura, ataque)
	var requisitos_bruto: Variant = ataque.get("partesNecessarias", [])
	var requisitos: Array = requisitos_bruto if requisitos_bruto is Array else []
	if not requisito.is_empty() and parte_inutilizada(criatura, requisito):
		return false
	for id in requisitos:
		if parte_inutilizada(criatura, str(id)):
			return false
	return true

static func _inferir_parte_ataque(criatura: Dictionary, ataque: Dictionary) -> String:
	var texto := (str(ataque.get("id", "")) + " " + str(ataque.get("nome", ""))).to_lower()
	var familias: Array = []
	if texto.contains("cauda") or texto.contains("tail"):
		familias = ["cauda", "tail"]
	elif texto.contains("asa") or texto.contains("wing") or texto.contains("voo"):
		familias = ["asa", "wing"]
	elif texto.contains("mordida") or texto.contains("bite"):
		familias = ["mandibula", "maxilar", "jaw"]
	elif texto.contains("chifre") or texto.contains("horn") or texto.contains("investida"):
		familias = ["chifre", "horn"]
	elif texto.contains("garra") or texto.contains("claw"):
		familias = ["garra", "claw"]
	for parte in criatura.get("partesCorporais", []):
		var id := str(parte).to_lower()
		for familia in familias:
			if id.contains(familia):
				return str(parte)
	return ""

static func parte_inutilizada(criatura: Dictionary, id: String) -> bool:
	var estados_bruto: Variant = criatura.get("estadoAnatomicoPartes", {})
	var estados: Dictionary = estados_bruto if estados_bruto is Dictionary else {}
	var estado_bruto: Variant = estados.get(id, {})
	var estado: Dictionary = estado_bruto if estado_bruto is Dictionary else {}
	return str(estado.get("estado", INTEGRO)) in [DESTRUIDO, AMPUTADO]

static func multiplicador_ataque(criatura: Dictionary) -> float:
	var estados: Dictionary = criatura.get("estadoAnatomicoPartes", {})
	var pernas_inutilizadas := 0
	for id in estados:
		var texto := str(id).to_lower()
		if (texto.contains("perna") or texto.contains("pata")) and parte_inutilizada(criatura, str(id)):
			pernas_inutilizadas += 1
	return 0.75 if pernas_inutilizadas >= 2 else 0.90 if pernas_inutilizadas == 1 else 1.0

static func multiplicador_agilidade(criatura: Dictionary) -> float:
	var estados: Dictionary = criatura.get("estadoAnatomicoPartes", {})
	var locomocao := 0
	for id in estados:
		var texto := str(id).to_lower()
		if (texto.contains("perna") or texto.contains("pata") or texto.contains("asa")) and parte_inutilizada(criatura, str(id)):
			locomocao += 1
	return 0.55 if locomocao >= 2 else 0.78 if locomocao == 1 else 1.0

static func _atualizar_resumo(criatura: Dictionary) -> void:
	var estados_bruto: Variant = criatura.get("estadoAnatomicoPartes", {})
	var estados: Dictionary = estados_bruto if estados_bruto is Dictionary else {}
	var danificadas: Array[String] = []
	var intactas: Array[String] = []
	var destruidas: Array[String] = []
	for id in criatura.get("partesCorporais", []):
		var situacao_bruta: Variant = estados.get(str(id), {})
		var situacao: Dictionary = situacao_bruta if situacao_bruta is Dictionary else {}
		var estado := str(situacao.get("estado", INTEGRO))
		if estado == INTEGRO:
			intactas.append(str(id))
		else:
			danificadas.append(str(id))
		if estado in [DESTRUIDO, AMPUTADO]:
			destruidas.append(str(id))
	criatura["partesDanificadas"] = danificadas
	criatura["partesIntactas"] = intactas
	criatura["partesDestruidas"] = destruidas
	var dano_por_parte: Dictionary = {}
	for id in estados:
		var situacao_bruta: Variant = estados[id]
		var situacao: Dictionary = situacao_bruta if situacao_bruta is Dictionary else {}
		dano_por_parte[str(id)] = maxi(0, int(situacao.get("dano", 0)))
	criatura["danoPorParte"] = dano_por_parte

static func _mensagem_estado(nome: String, parte: String, estado: String) -> String:
	var mensagens := {FERIDO:"foi ferida", COMPROMETIDO:"ficou comprometida", DESTRUIDO:"foi destruída", AMPUTADO:"foi amputada"}
	return "%s: %s %s." % [nome, parte, str(mensagens.get(estado, "foi atingida"))]
