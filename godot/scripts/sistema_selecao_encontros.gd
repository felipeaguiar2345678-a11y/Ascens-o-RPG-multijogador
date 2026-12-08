extends RefCounted
## Seleção determinística de criaturas já geradas e registradas.
## Não cria inimigos nem decide sozinha o local do encontro.
const RARIDADES_PESO := {
	"comum": 1000, "incomum": 650, "raro": 350, "epico": 180,
	"lendario": 80, "mitico": 35, "divino": 12,
	"transcendente": 3, "unico": 1
}
const LIMIAR_FUGA_FAUNA := 0.85
const SISTEMA_POPULACAO = preload("res://scripts/sistema_populacao_criaturas.gd")
const SISTEMA_LUNAR = preload("res://scripts/sistema_ecologia_lunar.gd")

static func calcular_influencia_destruicao(marcas: Array, posicao: Vector2, agora_unix: int) -> float:
	var maior_influencia := 0.0
	for marca in marcas:
		if not (marca is Dictionary):
			continue
		var expira := int(marca.get("expiraUnix", 0))
		var criado := int(marca.get("criadoUnix", 0))
		if expira <= agora_unix or criado <= 0 or expira <= criado:
			continue
		var raio := clampf(float(marca.get("raio", 0.0)), 0.0, 2000.0)
		if raio <= 0.0:
			continue
		var centro := Vector2(float(marca.get("x", -10000.0)), float(marca.get("y", -10000.0)))
		var distancia := posicao.distance_to(centro)
		if distancia >= raio:
			continue
		var progresso := clampf(float(agora_unix - criado) / float(expira - criado), 0.0, 1.0)
		var recuperacao := progresso * progresso * (3.0 - 2.0 * progresso)
		var intensidade := clampf(float(marca.get("intensidade", 1.0)), 0.1, 1.0)
		var influencia := (1.0 - distancia / raio) * intensidade * (1.0 - recuperacao)
		maior_influencia = maxf(maior_influencia, influencia)
	return clampf(maior_influencia, 0.0, 1.0)

static func calcular_direcao_fuga_cicatriz(marcas: Array, posicao: Vector2, agora_unix: int) -> Vector2:
	var maior_influencia := 0.0
	var direcao := Vector2.ZERO
	for marca in marcas:
		if not (marca is Dictionary):
			continue
		var raio := maxf(0.0, float(marca.get("raio", 0.0)))
		var expira := int(marca.get("expiraUnix", 0))
		var criado := int(marca.get("criadoUnix", 0))
		if raio <= 0.0 or expira <= agora_unix or criado <= 0 or expira <= criado:
			continue
		var centro := Vector2(float(marca.get("x", -10000.0)), float(marca.get("y", -10000.0)))
		var vetor := posicao - centro
		var distancia := vetor.length()
		if distancia >= raio:
			continue
		var influencia := calcular_influencia_destruicao([marca], posicao, agora_unix)
		if influencia > maior_influencia:
			maior_influencia = influencia
			direcao = vetor.normalized() if distancia > 0.01 else Vector2.RIGHT
	return direcao if maior_influencia >= 0.15 else Vector2.ZERO

static func selecionar(catalogo: Array, ecossistema_id: String, bioma: String, perigo: int, permitir_chefe: bool, semente: int, periodo: String = "dia", posicao_encontro: Vector2 = Vector2(-1.0, -1.0), marcas_destruicao: Array = [], agora_unix: int = -1, habitat_desejado: String = "", contexto_celeste: Dictionary = {}) -> Dictionary:
	if ecossistema_id.strip_edges().is_empty() or bioma.strip_edges().is_empty():
		return {}
	if perigo < 0 or perigo > 100 or catalogo.is_empty():
		return {}
	var agora := agora_unix if agora_unix >= 0 else int(Time.get_unix_time_from_system())
	var influencia := 0.0
	if posicao_encontro.x >= 0.0 and posicao_encontro.y >= 0.0 and not marcas_destruicao.is_empty():
		influencia = calcular_influencia_destruicao(marcas_destruicao, posicao_encontro, agora)
	var contexto_lunar := contexto_celeste.duplicate(true)
	contexto_lunar["ecossistemaId"] = ecossistema_id
	contexto_lunar["bioma"] = bioma
	var catalogo_encontros := catalogo.duplicate(true)
	catalogo_encontros.append_array(SISTEMA_LUNAR.listar_criaturas_lunares(ecossistema_id, bioma, contexto_lunar))
	var candidatas: Array = []
	var peso_total := 0
	for criatura in catalogo_encontros:
		if not (criatura is Dictionary):
			continue
		if not preload("res://scripts/sistema_ciclo_noturno.gd").criatura_disponivel(criatura, periodo, contexto_celeste):
			continue
		if not SISTEMA_LUNAR.criatura_disponivel_no_evento(criatura, periodo, contexto_lunar):
			continue
		if str(criatura.get("ecossistemaId", "")) != ecossistema_id:
			continue
		if str(criatura.get("bioma", "")) != bioma:
			continue
		if not habitat_desejado.is_empty() and not _habitat_compativel(criatura, habitat_desejado):
			continue
		var nivel_perigo := int(criatura.get("perigo", -1))
		if nivel_perigo < 0 or nivel_perigo > perigo:
			continue
		var chefe := bool(criatura.get("chefe", false)) or bool(criatura.get("chefeMundial", false)) or str(criatura.get("categoria", "")).to_lower() == "chefe_mundial"
		if chefe and not permitir_chefe:
			continue
		if chefe:
			var estados_chefes: Dictionary = contexto_lunar.get("estadoChefes", {}) if contexto_lunar.get("estadoChefes", {}) is Dictionary else {}
			var estado_chefe: Dictionary = estados_chefes.get(str(criatura.get("estadoChefeGlobalId", criatura.get("id", ""))), {})
			if str(estado_chefe.get("estado", "")) == "derrotado" and int(estado_chefe.get("proximoRespawnUnix", 0)) > agora:
				continue
		# Chefes e eventos especiais não são apagados por uma cicatriz local.
		if influencia >= LIMIAR_FUGA_FAUNA and not chefe:
			continue
		var raridade := str(criatura.get("raridade", "comum")).to_lower()
		var peso := int(RARIDADES_PESO.get(raridade, 0))
		var fator_populacional := SISTEMA_POPULACAO.fator_frequencia_encontro(criatura, criatura.get("estadoPopulacional", {}) if criatura.get("estadoPopulacional", {}) is Dictionary else {})
		var fator_lunar := SISTEMA_LUNAR.calcular_peso_aparicao(criatura, contexto_lunar, bioma)
		peso = maxi(1, roundi(float(peso) * fator_populacional * fator_lunar)) if peso > 0 and fator_lunar > 0.0 else 0
		if peso <= 0:
			continue
		if not chefe and influencia > 0.0:
			peso = maxi(1, roundi(float(peso) * (1.0 - influencia * 0.85)))
		candidatas.append({"criatura":criatura,"peso":peso})
		peso_total += peso
	if candidatas.is_empty() or peso_total <= 0:
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var sorteio := rng.randi_range(1, peso_total)
	for candidata in candidatas:
		sorteio -= int(candidata["peso"])
		if sorteio <= 0:
			return candidata["criatura"].duplicate(true)
	return {}


## Monta a formação de combate a partir de indivíduos persistidos do grupo.
## A espécie precisa declarar ecologia.formacaoCombate; sem essa declaração,
## o encontro permanece individual. Nenhuma mutação ou evolução é inventada aqui.
static func montar_encontro_grupo(grupo: Dictionary, especie: Dictionary, semente: int, limite_tecnico: int = 10) -> Dictionary:
	if grupo.is_empty() or especie.is_empty() or limite_tecnico < 1:
		return {"ok":false,"erro":"grupo_ou_especie_invalido"}
	var grupo_id := str(grupo.get("grupoId", "")).strip_edges()
	var especie_id := str(especie.get("id", "")).strip_edges()
	if grupo_id.is_empty() or especie_id.is_empty() or str(grupo.get("especieId", "")) != especie_id:
		return {"ok":false,"erro":"identidade_do_grupo_nao_corresponde"}
	var ecologia: Dictionary = especie.get("ecologia", {}) if especie.get("ecologia", {}) is Dictionary else {}
	var formacao: Dictionary = ecologia.get("formacaoCombate", {}) if ecologia.get("formacaoCombate", {}) is Dictionary else {}
	var minimo := 1
	var maximo := 1
	if not formacao.is_empty():
		var tipos_formacao := ["dupla", "matilha", "bando", "patrulha", "colonia", "enxame", "cardume", "manada", "tropa", "alcateia"]
		var tipo_formacao := str(formacao.get("tipo", "")).strip_edges().to_lower()
		minimo = int(formacao.get("minimo", 0))
		maximo = int(formacao.get("maximo", 0))
		if tipo_formacao not in tipos_formacao or minimo < 2 or maximo < minimo or maximo > 10:
			return {"ok":false,"erro":"formacao_combate_nao_declarada_ou_invalida"}
	var vivos: Array = []
	var ids := {}
	for item in grupo.get("individuos", []):
		if not (item is Dictionary) or not bool(item.get("vivo", true)):
			continue
		var individuo_id := str(item.get("individuoId", "")).strip_edges()
		if individuo_id.is_empty() or ids.has(individuo_id):
			return {"ok":false,"erro":"identidade_individual_duplicada_ou_vazia"}
		ids[individuo_id] = true
		vivos.append(item.duplicate(true))
	if vivos.is_empty():
		return {"ok":false,"erro":"grupo_sem_individuos_vivos"}
	var quantidade_maxima := mini(mini(maximo, limite_tecnico), vivos.size())
	var quantidade_minima := mini(minimo, quantidade_maxima)
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var quantidade := rng.randi_range(quantidade_minima, quantidade_maxima)
	var lider_id := str(grupo.get("liderAtual", {}).get("individuoId", ""))
	var selecionados: Array = []
	if not lider_id.is_empty():
		for indice in range(vivos.size()):
			if str(vivos[indice].get("individuoId", "")) == lider_id:
				selecionados.append(vivos[indice])
				vivos.remove_at(indice)
				break
	while selecionados.size() < quantidade and not vivos.is_empty():
		var indice_sorteado := rng.randi_range(0, vivos.size() - 1)
		selecionados.append(vivos[indice_sorteado])
		vivos.remove_at(indice_sorteado)
	var resultado: Array = []
	for individuo in selecionados:
		var combatente: Dictionary = especie.duplicate(true)
		combatente["individuoId"] = str(individuo.get("individuoId", ""))
		combatente["grupoId"] = grupo_id
		combatente["dadosIndividuo"] = individuo.duplicate(true)
		combatente["atributos"] = individuo.get("atributos", especie.get("atributos", {})).duplicate(true)
		combatente["mutacoes"] = individuo.get("mutacoes", []).duplicate(true) if individuo.get("mutacoes", []) is Array else []
		combatente["formaAtualId"] = str(individuo.get("formaAtualId", ""))
		combatente["historicoIndividuo"] = individuo.get("historico", []).duplicate(true) if individuo.get("historico", []) is Array else []
		combatente["liderDoGrupo"] = str(individuo.get("individuoId", "")) == lider_id
		combatente["_grupo"] = {"grupoId":grupo_id,"liderAtual":grupo.get("liderAtual", {}).duplicate(true),"personalidade":grupo.get("personalidade", {}).duplicate(true)}
		resultado.append(combatente)
	return {"ok":true,"grupoId":grupo_id,"especieId":especie_id,"quantidade":resultado.size(),"individuos":resultado,"semente":semente}

## Uma espécie só aparece em habitats alternativos que declarou explicitamente.
static func _habitat_compativel(criatura: Dictionary, habitat_desejado: String) -> bool:
	if str(criatura.get("habitat", "")) == habitat_desejado:
		return true
	var ecologia: Dictionary = criatura.get("ecologia", {}) if criatura.get("ecologia", {}) is Dictionary else {}
	var alternativos: Array = ecologia.get("habitatsAlternativos", []) if ecologia.get("habitatsAlternativos", []) is Array else []
	return alternativos.has(habitat_desejado)
