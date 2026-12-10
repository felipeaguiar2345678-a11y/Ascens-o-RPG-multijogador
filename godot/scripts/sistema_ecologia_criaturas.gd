extends RefCounted
## Relações ecológicas explícitas entre criaturas geradas e catalogadas.
## Não presume dieta por aparência, rank ou nome: só usa dados declarados pelo gerador.
const SISTEMA_POPULACAO = preload("res://scripts/sistema_populacao_criaturas.gd")
const SISTEMA_RECURSOS = preload("res://scripts/sistema_recursos_ecologicos.gd")

static func avaliar_relacao(a: Dictionary, b: Dictionary) -> Dictionary:
	var id_a := str(a.get("id", ""))
	var id_b := str(b.get("id", ""))
	if id_a.is_empty() or id_b.is_empty() or id_a == id_b:
		return {"tipo":"neutra","alvo":""}
	var ecologia_a: Dictionary = a.get("ecologia", {})
	var ecologia_b: Dictionary = b.get("ecologia", {})
	var presas_a: Array = ecologia_a.get("especiesPresas", [])
	var predadores_b: Array = ecologia_b.get("especiesPredadoras", [])
	var presas_b: Array = ecologia_b.get("especiesPresas", [])
	var predadores_a: Array = ecologia_a.get("especiesPredadoras", [])
	var a_caca_b := presas_a.has(id_b) or predadores_b.has(id_a)
	var b_caca_a := presas_b.has(id_a) or predadores_a.has(id_b)
	# Declarações opostas são ambíguas; o servidor não escolhe um vencedor por inferência.
	if a_caca_b == b_caca_a:
		return {"tipo":"neutra","alvo":"","motivo":"relacao_ausente_ou_contraditoria"}
	if a_caca_b:
		return {"tipo":"predador","predador":id_a,"presa":id_b}
	return {"tipo":"predador","predador":id_b,"presa":id_a}

## Liga espécies já existentes sem pedir à IA que invente IDs.
## Só cria relações entre predadores carnívoros e presas compatíveis do mesmo ecossistema/habitat.
static func construir_rede_alimentar(catalogo: Array, max_presas_por_predador: int = 8) -> Dictionary:
	if max_presas_por_predador < 1 or max_presas_por_predador > 16:
		return {"ok":false,"erro":"Limite de presas por predador inválido."}
	var especies: Array = []
	var ids_vistos := {}
	for entrada in catalogo:
		if not (entrada is Dictionary):
			return {"ok":false,"erro":"Catálogo contém espécie inválida."}
		var id := str(entrada.get("id", "")).strip_edges()
		if id.is_empty() or ids_vistos.has(id):
			return {"ok":false,"erro":"IDs de espécies ausentes ou duplicados."}
		var copia: Dictionary = entrada.duplicate(true)
		var ecologia: Dictionary = copia.get("ecologia", {}) if copia.get("ecologia", {}) is Dictionary else {}
		ecologia["especiesPresas"] = []
		ecologia["especiesPredadoras"] = []
		copia["ecologia"] = ecologia
		ids_vistos[id] = true
		especies.append(copia)
	especies.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a.get("id", "")) < str(b.get("id", ""))
	)
	var ranks := ["E", "D", "C", "B", "A", "S", "SS", "SSS"]
	var relacoes := 0
	for predador in especies:
		var ecologia_predador: Dictionary = predador.get("ecologia", {})
		var papel := str(ecologia_predador.get("papelEcologico", ""))
		var dieta := str(ecologia_predador.get("dieta", ""))
		if papel != "predador" or dieta != "carne":
			continue
		var ecossistema := str(predador.get("ecossistemaId", ""))
		var habitat := str(predador.get("habitat", ""))
		var rank_predador := ranks.find(str(predador.get("rank", "E")))
		if ecossistema.is_empty() or habitat.is_empty() or rank_predador < 0:
			continue
		var candidatos: Array = []
		for presa in especies:
			if str(presa.get("id", "")) == str(predador.get("id", "")):
				continue
			if str(presa.get("ecossistemaId", "")) != ecossistema or str(presa.get("habitat", "")) != habitat:
				continue
			var rank_presa := ranks.find(str(presa.get("rank", "E")))
			if rank_presa < 0 or rank_presa > rank_predador:
				continue
			var ecologia_presa: Dictionary = presa.get("ecologia", {})
			var papel_presa := str(ecologia_presa.get("papelEcologico", ""))
			var dieta_presa := str(ecologia_presa.get("dieta", ""))
			var elegivel := (papel_presa == "herbivoro" and dieta_presa == "vegetais") or (papel_presa == "onivoro" and dieta_presa == "onivora") or (papel_presa == "anfibio" and dieta_presa in ["vegetais", "onivora", "recursos_aquaticos"])
			if elegivel:
				candidatos.append(presa)
		candidatos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var ra := ranks.find(str(a.get("rank", "E")))
			var rb := ranks.find(str(b.get("rank", "E")))
			if ra != rb:
				return ra > rb
			return str(a.get("id", "")) < str(b.get("id", ""))
		)
		for presa in candidatos:
			if ecologia_predador["especiesPresas"].size() >= max_presas_por_predador:
				break
			var ecologia_presa: Dictionary = presa.get("ecologia", {})
			if ecologia_presa["especiesPredadoras"].size() >= 64:
				continue
			ecologia_predador["especiesPresas"].append(str(presa.get("id", "")))
			ecologia_presa["especiesPredadoras"].append(str(predador.get("id", "")))
			predador["ecologia"] = ecologia_predador
			presa["ecologia"] = ecologia_presa
			relacoes += 1
	var fontes := anexar_recursos_ambientais(especies)
	if not bool(fontes.get("ok", false)):
		return fontes
	return {"ok":true,"criaturas":fontes.get("criaturas", []),"relacoesCriadas":relacoes,"fontesCriadas":int(fontes.get("fontesCriadas", 0))}

## Cria estoques naturais compartilhados por habitat a partir da dieta declarada.
## São pools ecológicos do servidor; não são itens inventados pela IA nem drops.
static func anexar_recursos_ambientais(catalogo: Array) -> Dictionary:
	var consumidores_por_fonte := {}
	var parametros_por_fonte := {}
	for criatura in catalogo:
		var ecologia: Dictionary = criatura.get("ecologia", {})
		var dieta := str(ecologia.get("dieta", ""))
		var tipo_fonte := ""
		var capacidade := 0.0
		var inicial := 0.0
		var recuperacao := 0.0
		var consumo := 0.0
		match dieta:
			"vegetais", "onivora":
				tipo_fonte = "flora_nativa"
				capacidade = 12000.0
				inicial = 9000.0
				recuperacao = 1500.0
				consumo = 2.0
			"recursos_aquaticos":
				tipo_fonte = "biomassa_aquatica"
				capacidade = 15000.0
				inicial = 12000.0
				recuperacao = 2000.0
				consumo = 2.5
			"detritos":
				tipo_fonte = "materia_organica"
				capacidade = 10000.0
				inicial = 6000.0
				recuperacao = 1800.0
				consumo = 1.2
			"carcacas":
				tipo_fonte = "carcacas_naturais"
				capacidade = 6000.0
				inicial = 2500.0
				recuperacao = 800.0
				consumo = 1.8
			_:
				continue
		var ecossistema := str(criatura.get("ecossistemaId", ""))
		var habitat := str(criatura.get("habitat", ""))
		var especie_id := str(criatura.get("id", ""))
		if ecossistema.is_empty() or habitat.is_empty() or especie_id.is_empty():
			continue
		var fonte_id := "habitat_%s_%s_%s" % [ecossistema, habitat, tipo_fonte]
		if not consumidores_por_fonte.has(fonte_id):
			consumidores_por_fonte[fonte_id] = []
			parametros_por_fonte[fonte_id] = {
				"capacidade":capacidade,
				"quantidadeInicial":inicial,
				"recuperacaoPorDia":recuperacao,
				"consumoPorIndividuoDia":consumo
			}
		var consumidores: Array = consumidores_por_fonte[fonte_id]
		if not consumidores.has(especie_id):
			consumidores.append(especie_id)
		consumidores_por_fonte[fonte_id] = consumidores
	for fonte_id in consumidores_por_fonte:
		consumidores_por_fonte[fonte_id].sort()
	var atualizadas: Array = []
	for criatura in catalogo:
		var copia: Dictionary = criatura.duplicate(true)
		var ecologia: Dictionary = copia.get("ecologia", {}).duplicate(true)
		var recursos_existentes: Array = ecologia.get("recursosAmbientais", []).duplicate(true) if ecologia.get("recursosAmbientais", []) is Array else []
		# Recursos gerados anteriormente pelo servidor são reconstruídos para retirar consumidores removidos.
		var preservados: Array = []
		for recurso in recursos_existentes:
			if not (recurso is Dictionary) or not str(recurso.get("id", "")).begins_with("habitat_"):
				preservados.append(recurso)
		for fonte_id in consumidores_por_fonte:
			if consumidores_por_fonte[fonte_id].has(str(copia.get("id", ""))):
				var parametros: Dictionary = parametros_por_fonte[fonte_id]
				preservados.append({
					"id":fonte_id,
					"capacidade":parametros["capacidade"],
					"quantidadeInicial":parametros["quantidadeInicial"],
					"recuperacaoPorDia":parametros["recuperacaoPorDia"],
					"consumoPorIndividuoDia":parametros["consumoPorIndividuoDia"],
					"especiesConsumidoras":[str(copia.get("id", ""))]
				})
		ecologia["recursosAmbientais"] = preservados
		copia["ecologia"] = ecologia
		if not validar_ecologia(ecologia, str(copia.get("id", ""))):
			return {"ok":false,"erro":"Recurso ambiental gerado é inválido para a espécie " + str(copia.get("id", ""))}
		atualizadas.append(copia)
	return {"ok":true,"criaturas":atualizadas,"fontesCriadas":consumidores_por_fonte.size()}

static func esta_no_territorio(criatura: Dictionary, posicao: Vector2) -> bool:
	var ecologia: Dictionary = criatura.get("ecologia", {})
	var territorio: Dictionary = ecologia.get("territorio", {})
	if territorio.is_empty():
		return false
	var centro = territorio.get("centro", {})
	if not (centro is Dictionary):
		return false
	var x := float(centro.get("x", -1.0))
	var y := float(centro.get("y", -1.0))
	var raio := float(territorio.get("raio", 0.0))
	if x < 0.0 or y < 0.0 or raio <= 0.0 or raio > 1000.0:
		return false
	return posicao.distance_to(Vector2(x, y)) <= raio


## Constrói um contexto de interação entre duas criaturas próximas.
## A direção da relação é explícita; não inventa dieta ou hostilidade.
static func criar_contexto_interacao(criatura: Dictionary, vizinha: Dictionary, distancia: float, forca_criatura: float, forca_vizinha: float, posicao_vizinha: Vector2) -> Dictionary:
	if distancia < 0.0 or distancia > 180.0:
		return {}
	var relacao := avaliar_relacao(criatura, vizinha)
	var id_atual := str(criatura.get("id", ""))
	var id_predador := str(relacao.get("predador", ""))
	if relacao.get("tipo") == "predador":
		if id_predador == id_atual:
			if forca_criatura > forca_vizinha:
				return {"presaPresente":true,"forcaCriatura":forca_criatura,"forcaAmeaca":forca_vizinha,"posicaoAlvo":posicao_vizinha,"distanciaAmeaca":distancia}
			return {"ameacaPresente":true,"forcaCriatura":forca_criatura,"forcaAmeaca":forca_vizinha,"posicaoAlvo":posicao_vizinha,"distanciaAmeaca":distancia}
		return {"ameacaPresente":true,"forcaCriatura":forca_criatura,"forcaAmeaca":forca_vizinha,"posicaoAlvo":posicao_vizinha,"distanciaAmeaca":distancia}
	if esta_no_territorio(criatura, posicao_vizinha):
		return {"invasorTerritorio":true,"forcaCriatura":forca_criatura,"forcaAmeaca":forca_vizinha,"posicaoAlvo":posicao_vizinha,"distanciaAmeaca":distancia}
	return {}

static func validar_ecologia(ecologia: Variant, especie_id: String = "") -> bool:
	if ecologia == null:
		return true
	if not (ecologia is Dictionary):
		return false
	for campo_habitats in ["habitatsAlternativos", "habitatsPredacao"]:
		var habitats: Variant = ecologia.get(campo_habitats, [])
		if not (habitats is Array) or habitats.size() > 16:
			return false
		var vistos_habitats := {}
		for habitat_var in habitats:
			var habitat_id := str(habitat_var).strip_edges()
			if habitat_id.is_empty() or habitat_id.length() > 80 or vistos_habitats.has(habitat_id):
				return false
			vistos_habitats[habitat_id] = true
	var presas = ecologia.get("especiesPresas", [])
	var predadores = ecologia.get("especiesPredadoras", [])
	if not (presas is Array) or not (predadores is Array):
		return false
	if presas.size() > 64 or predadores.size() > 64:
		return false
	var vistos_presas := {}
	var vistos_predadores := {}
	for entrada in presas:
		var id_presa := str(entrada).strip_edges()
		if id_presa.is_empty() or id_presa.length() > 128 or vistos_presas.has(id_presa):
			return false
		if not especie_id.is_empty() and id_presa == especie_id:
			return false
		vistos_presas[id_presa] = true
	for entrada in predadores:
		var id_predador := str(entrada).strip_edges()
		if id_predador.is_empty() or id_predador.length() > 128 or vistos_predadores.has(id_predador):
			return false
		if not especie_id.is_empty() and id_predador == especie_id:
			return false
		vistos_predadores[id_predador] = true
	# Uma espécie não pode declarar a si própria como presa/predadora,
	# nem ocupar os dois lados da mesma relação alimentar.
	for id_relacionado in vistos_presas:
		if vistos_predadores.has(id_relacionado):
			return false
	var formacao_combate: Variant = ecologia.get("formacaoCombate", null)
	if formacao_combate != null:
		if not (formacao_combate is Dictionary):
			return false
		var tipo_formacao := str(formacao_combate.get("tipo", "")).strip_edges().to_lower()
		var minimo_formacao := int(formacao_combate.get("minimo", 0))
		var maximo_formacao := int(formacao_combate.get("maximo", 0))
		if tipo_formacao not in ["dupla", "matilha", "bando", "patrulha", "colonia", "enxame", "cardume", "manada", "tropa", "alcateia"]:
			return false
		if minimo_formacao < 2 or maximo_formacao < minimo_formacao or maximo_formacao > 10:
			return false
	if not SISTEMA_POPULACAO.validar_configuracao(ecologia.get("populacao", null)):
		return false
	var recursos = ecologia.get("recursosAmbientais", [])
	if not (recursos is Array) or not SISTEMA_RECURSOS.validar_configuracoes(recursos):
		return false
	var necrofagos = ecologia.get("especiesNecrófagas", [])
	var consumo_carcaca := float(ecologia.get("consumoCarcacaPorIndividuoDia", 0.0))
	if not is_finite(consumo_carcaca) or not (necrofagos is Array) or necrofagos.size() > 64 or consumo_carcaca < 0.0 or consumo_carcaca > 1000000.0:
		return false
	if not necrofagos.is_empty() and consumo_carcaca <= 0.0:
		return false
	var vistos_necrofagos := {}
	for especie_necrofaga_id in necrofagos:
		var id_necrofago := str(especie_necrofaga_id)
		if id_necrofago.is_empty() or id_necrofago.length() > 128 or vistos_necrofagos.has(id_necrofago) or vistos_presas.has(id_necrofago) or vistos_predadores.has(id_necrofago):
			return false
		vistos_necrofagos[id_necrofago] = true
	var carcaca = ecologia.get("carcaca", {})
	if not (carcaca is Dictionary):
		return false
	if not carcaca.is_empty():
		var unidades := float(carcaca.get("unidades", 1.0))
		var decomposicao := float(carcaca.get("decomposicaoPorDia", unidades * 0.1))
		if unidades < 1.0 or unidades > 1000000.0 or decomposicao < 0.0 or decomposicao > unidades:
			return false
	var rotas = ecologia.get("rotasMigracao", [])
	if not (rotas is Array) or rotas.size() > 16:
		return false
	var ids_rotas := {}
	for rota in rotas:
		if not (rota is Dictionary):
			return false
		var rota_id := str(rota.get("id", ""))
		var ecossistema_rota := str(rota.get("ecossistemaId", ""))
		var bioma_rota := str(rota.get("bioma", ""))
		var habitat_rota := str(rota.get("habitat", ""))
		var territorio_rota = rota.get("territorio", {})
		if rota_id.is_empty() or rota_id.length() > 128 or ids_rotas.has(rota_id):
			return false
		if ecossistema_rota.is_empty() or bioma_rota.is_empty() or habitat_rota.is_empty() or not (territorio_rota is Dictionary):
			return false
		var centro_rota = territorio_rota.get("centro", {})
		if not (centro_rota is Dictionary):
			return false
		var x_rota := float(centro_rota.get("x", -1.0))
		var y_rota := float(centro_rota.get("y", -1.0))
		var raio_rota := float(territorio_rota.get("raio", 0.0))
		if x_rota < 0.0 or x_rota > 2400.0 or y_rota < 0.0 or y_rota > 2400.0 or raio_rota < 20.0 or raio_rota > 1000.0:
			return false
		ids_rotas[rota_id] = true
	var territorio = ecologia.get("territorio", {})
	if not (territorio is Dictionary):
		return false
	if not territorio.is_empty():
		var centro = territorio.get("centro", {})
		if not (centro is Dictionary):
			return false
		var x := float(centro.get("x", -1.0))
		var y := float(centro.get("y", -1.0))
		var raio := float(territorio.get("raio", 0.0))
		if x < 0.0 or x > 2400.0 or y < 0.0 or y > 2400.0 or raio <= 0.0 or raio > 1000.0:
			return false
	return true

## Caça entre habitats diferentes só ocorre quando a espécie predadora declarou
## explicitamente o habitat da presa em ecologia.habitatsPredacao.
static func habitats_compativeis_para_caca(ecologia_predador: Dictionary, habitat_predador: String, habitat_presa: String) -> bool:
	if habitat_predador == habitat_presa:
		return true
	# Dados ausentes não autorizam uma relação entre habitats diferentes.
	if habitat_predador.is_empty() or habitat_presa.is_empty():
		return false
	var declarados: Array = ecologia_predador.get("habitatsPredacao", []) if ecologia_predador.get("habitatsPredacao", []) is Array else []
	return declarados.has(habitat_presa)
