extends RefCounted
## Converte o contrato JSON do Worker para o catálogo autoritativo do Godot.
## Não cria ecologia, população, território ou arte que não estejam no payload.

static func adaptar(payload: Dictionary) -> Dictionary:
	var id := str(payload.get("id", "")).strip_edges()
	var nome := str(payload.get("nome", "")).strip_edges()
	var descricao := str(payload.get("descricao", "")).strip_edges()
	var ecossistema := str(payload.get("ecosystemId", "")).strip_edges()
	var bioma := str(payload.get("bioma", "")).strip_edges()
	var habitat := str(payload.get("habitat", "")).strip_edges()
	var rank := str(payload.get("rank", "")).to_upper()
	var raridade := _normalizar_raridade(str(payload.get("raridade", "")))
	if id.is_empty() or nome.length() < 2 or nome.length() > 64 or descricao.is_empty() or descricao.length() > 2000:
		return {}
	if ecossistema.is_empty() or bioma.is_empty() or habitat.is_empty() or raridade.is_empty():
		return {}
	if not (payload.get("ataques", []) is Array) or payload.get("ataques", []).is_empty():
		return {}
	if not (payload.get("drops", []) is Array) or not (payload.get("habilidades", []) is Array):
		return {}

	var habilidades: Array = []
	var ids_habilidades := {}
	for indice in range(payload.get("ataques", []).size()):
		var ataque: Variant = payload.get("ataques", [])[indice]
		if not (ataque is Dictionary):
			return {}
		var habilidade_id := str(ataque.get("id", "")).strip_edges()
		var habilidade_nome := str(ataque.get("nome", "")).strip_edges()
		if habilidade_id.is_empty() or habilidade_nome.is_empty() or ids_habilidades.has(habilidade_id):
			return {}
		ids_habilidades[habilidade_id] = true
		var habilidade: Dictionary = (ataque as Dictionary).duplicate(true)
		habilidade["multiplicadorDano"] = float(ataque.get("multiplicador", 1.0))
		habilidade["categoria"] = "magica" if str(ataque.get("tipoDano", "")).to_lower() in ["magico", "mágico", "magica", "mágica"] else "fisica"
		habilidade["elemento"] = str(ataque.get("elemento", "neutro"))
		habilidades.append(habilidade)

	var tabela_drops: Array = []
	for drop_var in payload.get("drops", []):
		if not (drop_var is Dictionary):
			return {}
		var raridade_drop := _normalizar_raridade(str(drop_var.get("raridade", "")))
		var item_id := str(drop_var.get("itemId", "")).strip_edges()
		var chance_percentual := float(drop_var.get("chancePercentual", -1.0))
		var minimo := int(drop_var.get("quantidadeMinima", 0))
		var maximo := int(drop_var.get("quantidadeMaxima", 0))
		if item_id.is_empty() or raridade_drop.is_empty() or chance_percentual < 0.0 or chance_percentual > 100.0:
			return {}
		if minimo < 1 or maximo < minimo:
			return {}
		var tipo := str(drop_var.get("tipo", "")).to_upper()
		if not ["MATERIAL", "EQUIPAMENTO"].has(tipo):
			return {}
		var entrada := {
			"itemId":item_id,
			"nome":str(drop_var.get("nome", item_id)),
			"descricao":str(drop_var.get("descricao", "")),
			"categoria":"equipamento" if tipo == "EQUIPAMENTO" else "material",
			"tipo":tipo.to_lower(),
			"raridade":raridade_drop,
			"chance":chance_percentual / 100.0,
			"quantidadeMinima":minimo,
			"quantidadeMaxima":maximo,
			"garantido":bool(drop_var.get("garantido", false))
		}
		for campo in ["tipoEquipamento", "raridadeEquipamento", "rankEquipamento", "nivelRequerido", "atributos", "efeitoEspecial"]:
			if drop_var.has(campo):
				entrada[campo] = drop_var[campo].duplicate(true) if drop_var[campo] is Dictionary or drop_var[campo] is Array else drop_var[campo]
		tabela_drops.append(entrada)

	var ecologia: Dictionary = {}
	if payload.get("ecologia", null) is Dictionary:
		ecologia = payload.get("ecologia", {}).duplicate(true)

	return {
		"id":id,
		"nome":nome,
		"descricao":descricao,
		"rank":rank,
		"raridade":raridade,
		"nivel":int(payload.get("nivel", 0)),
		"vidaMaxima":int(payload.get("vidaMaxima", 0)),
		"ataque":int(payload.get("ataque", 0)),
		"defesa":int(payload.get("defesa", 0)),
		"manaMaxima":int(payload.get("manaMaxima", 0)),
		"agilidade":int(payload.get("agilidade", 0)),
		"poderMagico":int(payload.get("poderMagico", 0)),
		"experienciaBase":int(payload.get("experienciaBase", 0)),
		"perigo":int(payload.get("perigo", 0)),
		"ecossistemaId":ecossistema,
		"bioma":bioma,
		"habitat":habitat,
		"habilidades":habilidades,
		"ataques":payload.get("ataques", []).duplicate(true),
		"tabelaDrops":tabela_drops,
		"chefe":bool(payload.get("chefe", false)),
		"ecologia":ecologia,
		"imagemId":str(payload.get("imagemId", "")),
		"iconePath":str(payload.get("iconePath", payload.get("imagemIconeCaminho", ""))),
		"detalhePath":str(payload.get("detalhePath", payload.get("imagemDetalhadaCaminho", ""))),
		"versao":maxi(1, int(payload.get("versao", 1))),
		"origemGeracao":"cache_global"
	}

static func _normalizar_raridade(valor: String) -> String:
	var raridade := valor.strip_edges().to_lower()
	raridade = raridade.replace("é", "e").replace("á", "a").replace("í", "i").replace("ó", "o").replace("ú", "u")
	if raridade == "mundo":
		raridade = "unico"
	return raridade
