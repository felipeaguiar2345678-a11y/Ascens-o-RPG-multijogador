extends RefCounted
class_name SistemaCombateCooperativo

## Motor determinístico por semente, executado exclusivamente no servidor.
const ACAO_ATAQUE := "ataque"
const ACAO_DEFENDER := "defender"
const ACAO_ESQUIVAR := "esquivar"
const ACAO_SUPREMA := "suprema"
const EM_ANDAMENTO := "em_andamento"
const VITORIA := "vitoria"
const DERROTA := "derrota"
const CatalogoArmasOnePiece = preload("res://scripts/catalogo_armas_one_piece.gd")
const SistemaMaestriaArmas = preload("res://scripts/sistema_maestria_armas.gd")
const Equipamentos = preload("res://scripts/sistema_equipamentos.gd")
const SistemaCombate = preload("res://scripts/sistema_combate.gd")
const SistemaSupremas = preload("res://scripts/sistema_supremas_one_piece.gd")
const SistemaSupremasClasses = preload("res://scripts/sistema_supremas_classes.gd")
const ACAO_SUPREMA_CLASSE := "suprema_classe"
const ACAO_SUPREMA_AVANCADA := "suprema_avancada"
const ACAO_SUPREMA_COMBINADA := "suprema_combinada"
const ACOES_SUPREMAS_CLASSE := [ACAO_SUPREMA_CLASSE, ACAO_SUPREMA_AVANCADA, ACAO_SUPREMA_COMBINADA]


## Evita que um aliado fora do habitat da criatura ou sem vida entre no encontro.
## Os três identificadores ambientais são calculados pelo servidor.
static func pode_participar_encontro_por_contexto(contexto_membro: Dictionary, contexto_criatura: Dictionary, vida_atual: int) -> bool:
	if vida_atual <= 0 or contexto_membro.is_empty() or contexto_criatura.is_empty():
		return false
	for chave in ["ecossistemaId", "bioma", "habitat"]:
		var valor_membro := str(contexto_membro.get(chave, "")).strip_edges()
		var valor_criatura := str(contexto_criatura.get(chave, "")).strip_edges()
		if valor_membro.is_empty() or valor_criatura.is_empty() or valor_membro != valor_criatura:
			return false
	return true

## Mantém no encontro apenas quem interagiu com a mesma criatura na janela de confirmação.
## A proximidade e a identidade da Ally são verificadas separadamente pelo servidor.
static func filtrar_peers_com_intencao_encontro(peers_proximos: Array, intencoes_por_peer: Dictionary, criatura_id: String, agora_ms: int, janela_ms: int) -> Array:
	var id := criatura_id.strip_edges()
	if id.is_empty() or agora_ms <= 0 or janela_ms <= 0:
		return []
	var resultado: Array = []
	var vistos: Dictionary = {}
	for peer_bruto in peers_proximos:
		var peer_id := int(peer_bruto)
		if peer_id <= 0 or vistos.has(peer_id):
			continue
		var registro_bruto: Variant = intencoes_por_peer.get(peer_id, intencoes_por_peer.get(str(peer_id), {}))
		if not (registro_bruto is Dictionary):
			continue
		var registro: Dictionary = registro_bruto
		var enviada_em_ms := int(registro.get("enviadaEmMs", 0))
		if str(registro.get("criaturaId", "")) != id or enviada_em_ms <= 0 or enviada_em_ms > agora_ms:
			continue
		if agora_ms - enviada_em_ms > janela_ms:
			continue
		vistos[peer_id] = true
		resultado.append(peer_id)
	return resultado

## Identifica quem pertence à luta ativa. Um integrante derrotado continua bloqueado
## no mapa enquanto os demais lutam; espectadores da sala não entram nesta lista.
static func uid_participa_encontro_ativo(encontro: Dictionary, uid: String) -> bool:
	var uid_consulta := uid.strip_edges()
	if uid_consulta.is_empty():
		return false
	var combate_bruto: Variant = encontro.get("combate", {})
	if not (combate_bruto is Dictionary):
		return false
	var combate: Dictionary = combate_bruto
	var status := str(combate.get("status", ""))
	var resolvendo_resultado := false
	if status == EM_ANDAMENTO:
		resolvendo_resultado = bool(encontro.get("ativo", false))
	elif status == VITORIA:
		resolvendo_resultado = not bool(encontro.get("ecologiaConcluida", false)) or not bool(encontro.get("recompensasConcluidas", false))
	elif status == DERROTA:
		resolvendo_resultado = not bool(encontro.get("recursosDerrotaConcluidos", false))
	if not resolvendo_resultado:
		return false
	for participante in combate.get("participantes", []):
		if str(participante.get("uid", "")) == uid_consulta:
			return true
	return false

static func _registrar_contribuicao(membro: Dictionary, criatura: Dictionary, dano: int) -> void:
	if dano <= 0:
		return
	var criatura_id := str(criatura.get("individuoId", criatura.get("id", ""))).strip_edges()
	if criatura_id.is_empty():
		return
	var vida_maxima := maxi(1, int(criatura.get("vidaMaxima", criatura.get("vida", 1))))
	var contribuicoes: Dictionary = membro.get("contribuicaoPorCriatura", {}).duplicate(true)
	var registro: Dictionary = contribuicoes.get(criatura_id, {"dano": 0})
	var dano_total := int(registro.get("dano", 0)) + dano
	var percentual := float(dano_total) * 100.0 / float(vida_maxima)
	registro["dano"] = dano_total
	registro["vidaMaxima"] = vida_maxima
	registro["percentual"] = snappedf(percentual, 0.01)
	registro["atingiuMinimo"] = dano_total * 10 >= vida_maxima
	registro["nomeVerde"] = bool(registro["atingiuMinimo"])
	contribuicoes[criatura_id] = registro
	membro["contribuicaoPorCriatura"] = contribuicoes

static func _partes_corpo_criatura(criatura: Dictionary) -> Array:
	var anatomia: Variant = criatura.get("anatomia", {})
	if anatomia is Dictionary and anatomia.get("partesCorporais", []) is Array:
		return anatomia.get("partesCorporais", []).duplicate(true)
	var partes_legadas: Variant = criatura.get("partesCorporais", [])
	return partes_legadas.duplicate(true) if partes_legadas is Array else []

static func anexar_estado_anatomico_recompensas(criaturas_originais: Array, combate: Dictionary) -> Array:
	var criaturas: Array = criaturas_originais.duplicate(true)
	var estados: Array = combate.get("inimigos", []) if combate.get("inimigos", []) is Array else []
	if estados.is_empty() and combate.get("criatura", {}) is Dictionary:
		estados = [combate.get("criatura", {})]
	var estado_por_individuo: Dictionary = {}
	for estado_inimigo in estados:
		if not (estado_inimigo is Dictionary):
			continue
		for chave_estado in [str(estado_inimigo.get("id", "")).strip_edges(), str(estado_inimigo.get("individuoId", "")).strip_edges()]:
			if not chave_estado.is_empty():
				estado_por_individuo[chave_estado] = estado_inimigo
	for criatura in criaturas:
		if not (criatura is Dictionary):
			continue
		var id_individuo := str(criatura.get("individuoId", "")).strip_edges()
		var id_especie := str(criatura.get("id", "")).strip_edges()
		var estado_individuo: Dictionary = estado_por_individuo.get(id_individuo, {})
		if estado_individuo.is_empty():
			estado_individuo = estado_por_individuo.get(id_especie, {})
		if estado_individuo.is_empty():
			continue
		criatura["partesDanificadas"] = estado_individuo.get("partesDanificadas", []).duplicate(true)
		criatura["partesIntactas"] = estado_individuo.get("partesIntactas", []).duplicate(true)
		criatura["danoPorParte"] = estado_individuo.get("danoPorParte", {}).duplicate(true)
	return criaturas

static func criar_estado(criatura: Dictionary, participantes: Array) -> Dictionary:
	if criatura.is_empty() or participantes.size() < 2 or participantes.size() > 4:
		return {}
	var vida_criatura := int(criatura.get("vidaMaxima", criatura.get("vida", 0)))
	if vida_criatura < 1 or vida_criatura > 100000000:
		return {}
	var membros: Array = []
	var uids: Dictionary = {}
	for membro in participantes:
		if not (membro is Dictionary):
			return {}
		var uid := str(membro.get("uid", "")).strip_edges()
		var nome := str(membro.get("nome", "Aventureiro")).strip_edges()
		if uid.is_empty() or uid.length() > 256 or uids.has(uid) or nome.is_empty() or nome.length() > 40:
			return {}
		var vida_maxima := clampi(int(membro.get("vidaMaxima", 100)), 1, 1000000)
		var vida := clampi(int(membro.get("vida", vida_maxima)), 0, vida_maxima)
		var arma_id := str(membro.get("armaId", membro.get("armaOnePieceId", ""))).strip_edges().to_lower()
		var arma_suprema_id := str(membro.get("armaOnePieceId", arma_id)).strip_edges().to_lower()
		var estado_suprema := SistemaSupremas.criar_estado(arma_suprema_id) if SistemaSupremas.pode_usar(arma_suprema_id) else {}
		var classe_id := str(membro.get("classeId", "")).strip_edges().to_lower()
		var estado_supremas_classe := SistemaSupremasClasses.criar_estado(classe_id, int(membro.get("nivel", 1)), arma_suprema_id)
		uids[uid] = true
		membros.append({
			"uid": uid,
			"nome": nome,
			"vida": vida,
			"vidaMaxima": vida_maxima,
			"estadoCombate": "vivo" if vida > 0 else "derrotado",
			"conectado": true,
			"elegivelRecompensas": false,
			"danoCausado": 0,
			"contribuicaoPorCriatura": {},
			"ataque": clampi(int(membro.get("ataque", 5)), 1, 1000000),
			"defesa": clampi(int(membro.get("defesa", 0)), 0, 1000000),
			"agilidade": clampi(int(membro.get("agilidade", 5)), 0, 1000000),
			"sorte": clampf(float(membro.get("sorte", 0.0)), 0.0, 100.0),
			"classeId": classe_id,
			"nivel": maxi(1, int(membro.get("nivel", 1))),
			"armaOnePieceId": str(membro.get("armaOnePieceId", membro.get("armaId", ""))).strip_edges().to_lower(),
			"armaId": arma_id,
			"suprema": estado_suprema,
			"supremasClasse": estado_supremas_classe,
			"escudoSuprema": 0,
			"maestriaArmas": membro.get("maestriaArmas", {}).duplicate(true) if membro.get("maestriaArmas", {}) is Dictionary else {},
			"defendendo": false,
			"esquivando": false
		})
	if membros.size() < 2:
		return {}
	var primeiro := _proximo_vivo(membros, -1)
	if primeiro < 0:
		return {}
	var resultado := {
		"status": EM_ANDAMENTO,
		"supremaEventoId": "",
		"criatura": {
			"id": str(criatura.get("id", "")),
			"individuoId": str(criatura.get("individuoId", "")),
			"nome": str(criatura.get("nome", "Criatura")),
			"rank": str(criatura.get("rank", "E")),
			"nivel": int(criatura.get("nivel", 1)),
			"vida": vida_criatura,
			"vidaMaxima": vida_criatura,
			"ataque": clampi(int(criatura.get("ataque", 5)), 1, 1000000),
			"defesa": clampi(int(criatura.get("defesa", 0)), 0, 1000000),
			"imagemId": str(criatura.get("imagemId", "")),
			"iconePath": str(criatura.get("iconePath", "")),
			"detalhePath": str(criatura.get("detalhePath", "")),
			"partesCorporais": _partes_corpo_criatura(criatura),
			"danoPorParte": {},
			"partesDanificadas": [],
			"partesIntactas": []
		},
		"participantes": membros,
		"indiceTurno": primeiro,
		"rodada": 1,
		"historico": ["A equipe encontrou %s." % str(criatura.get("nome", "uma criatura"))]
	}

	for campo_combate in ["padroesAtaque", "tipoCorpo", "porte", "elemento", "chefeMundial", "eventoCelesteExclusivo", "faseLunarChefe", "indicePadraoAtaque", "turnoAtaqueEspecial", "contadorQuedasQuebra", "resistenciaAoImpacto"]:
		if criatura.has(campo_combate):
			var valor_combate: Variant = criatura[campo_combate]
			resultado["criatura"][campo_combate] = valor_combate.duplicate(true) if valor_combate is Dictionary or valor_combate is Array else valor_combate
	return resultado


## Cria encontro cooperativo contra até dez indivíduos reais.
## O primeiro inimigo mantém o campo legado "criatura" para clientes antigos.
static func criar_estado_grupo(criaturas: Array, participantes: Array) -> Dictionary:
	if criaturas.is_empty() or criaturas.size() > 10:
		return {}
	var estado := criar_estado(criaturas[0], participantes)
	if estado.is_empty():
		return {}
	var inimigos: Array = []
	var ids: Dictionary = {}
	for criatura in criaturas:
		if not (criatura is Dictionary) or criatura.is_empty():
			return {}
		var id := str(criatura.get("individuoId", criatura.get("id", ""))).strip_edges()
		var vida_maxima := int(criatura.get("vidaMaxima", criatura.get("vida", 0)))
		var vida_atual := int(criatura.get("vida", vida_maxima))
		var rank := str(criatura.get("rank", "E")).to_upper()
		if id.is_empty() or ids.has(id) or vida_maxima < 1 or vida_maxima > 100000000 or vida_atual < 1 or vida_atual > vida_maxima:
			return {}
		if not ["E", "D", "C", "B", "A", "S", "SS", "SSS"].has(rank):
			return {}
		ids[id] = true
		var inimigo_estado := {
			"id": id,
			"especieId": str(criatura.get("especieId", criatura.get("id", ""))),
			"grupoId": str(criatura.get("grupoId", "")),
			"individuoId": str(criatura.get("individuoId", "")),
			"nome": str(criatura.get("nome", "Criatura")),
			"rank": rank,
			"nivel": int(criatura.get("nivel", 1)),
			"vida": vida_atual,
			"vidaMaxima": vida_maxima,
			"ataque": clampi(int(criatura.get("ataque", 5)), 1, 1000000),
			"defesa": clampi(int(criatura.get("defesa", 0)), 0, 1000000),
			"imagemId": str(criatura.get("imagemId", "")),
			"iconePath": str(criatura.get("iconePath", "")),
			"detalhePath": str(criatura.get("detalhePath", "")),
			"partesCorporais": _partes_corpo_criatura(criatura),
			"danoPorParte": {},
			"partesDanificadas": [],
			"partesIntactas": []
		}
		for campo_visual in ["mutacoes", "identidadeVisual", "anatomia", "formaAtualId", "tipoCorpo", "porte", "elemento", "padroesAtaque", "dadosIndividuo", "lider", "chefeMundial", "eventoCelesteExclusivo", "faseLunarChefe", "indicePadraoAtaque", "turnoAtaqueEspecial", "contadorQuedasQuebra", "resistenciaAoImpacto"]:
			if criatura.has(campo_visual):
				var valor_visual: Variant = criatura[campo_visual]
				inimigo_estado[campo_visual] = valor_visual.duplicate(true) if valor_visual is Dictionary or valor_visual is Array else valor_visual
		inimigos.append(inimigo_estado)
	estado["inimigos"] = inimigos
	estado["alvoSelecionadoId"] = str(inimigos[0].get("id", ""))
	estado["criatura"] = inimigos[0].duplicate(true)
	estado["historico"] = ["A equipe encontrou %d criaturas selvagens." % inimigos.size()]
	return estado

## Marca uma desconexão sem remover o integrante nem sua contribuição.
static func marcar_desconectado(estado_original: Dictionary, uid: String) -> Dictionary:
	var estado: Dictionary = estado_original.duplicate(true)
	if str(estado.get("status", "")) != EM_ANDAMENTO:
		return estado
	var membros: Array = estado.get("participantes", [])
	for i in range(membros.size()):
		if str(membros[i].get("uid", "")) == uid:
			membros[i]["conectado"] = false
			if int(estado.get("indiceTurno", -1)) == i:
				var proximo := _proximo_vivo(membros, i)
				estado["indiceTurno"] = proximo
				estado["aguardandoReconexao"] = proximo < 0
			var historico: Array = estado.get("historico", []).duplicate()
			historico.append("%s desconectou; sua participação e seu dano foram preservados." % str(membros[i].get("nome", "Aventureiro")))
			while historico.size() > 60:
				historico.pop_front()
			estado["historico"] = historico
			break
	estado["participantes"] = membros
	return estado

## Reativa o integrante quando a mesma conta retorna à sala.
static func marcar_reconectado(estado_original: Dictionary, uid: String) -> Dictionary:
	var estado: Dictionary = estado_original.duplicate(true)
	if str(estado.get("status", "")) != EM_ANDAMENTO:
		return estado
	var membros: Array = estado.get("participantes", [])
	for i in range(membros.size()):
		if str(membros[i].get("uid", "")) == uid:
			# Integrantes derrotados também voltam a receber a batalha e seus resultados;
			# apenas quem ainda tem vida pode reassumir um turno.
			membros[i]["conectado"] = true
			if int(membros[i].get("vida", 0)) > 0 and int(estado.get("indiceTurno", -1)) < 0:
				estado["indiceTurno"] = i
				estado["aguardandoReconexao"] = false
			var historico: Array = estado.get("historico", []).duplicate()
			historico.append("%s retornou à equipe." % str(membros[i].get("nome", "Aventureiro")))
			while historico.size() > 60:
				historico.pop_front()
			estado["historico"] = historico
			break
	estado["participantes"] = membros
	return estado

static func executar_acao(estado_original: Dictionary, uid: String, acao: String, semente: int, alvo_id: String = "") -> Dictionary:
	if estado_original.get("inimigos", []) is Array and not estado_original.get("inimigos", []).is_empty():
		return _executar_acao_grupo(estado_original, uid, acao, semente, alvo_id)
	if str(estado_original.get("status", "")) != EM_ANDAMENTO:
		return {"ok": false, "erro": "Este combate já foi encerrado."}
	if not [ACAO_ATAQUE, ACAO_DEFENDER, ACAO_ESQUIVAR, ACAO_SUPREMA, ACAO_SUPREMA_CLASSE, ACAO_SUPREMA_AVANCADA, ACAO_SUPREMA_COMBINADA].has(acao):
		return {"ok": false, "erro": "Ação cooperativa inválida."}
	var estado: Dictionary = estado_original.duplicate(true)
	estado.erase("supremaExecutada")
	estado.erase("supremaClasseExecutada")
	estado.erase("supremaParticipanteUid")
	estado.erase("danosSuprema")
	var membros: Array = estado.get("participantes", [])
	var indice := int(estado.get("indiceTurno", -1))
	if indice < 0 or indice >= membros.size() or str(membros[indice].get("uid", "")) != uid:
		return {"ok": false, "erro": "Ainda não é o turno deste participante."}
	var criatura: Dictionary = estado.get("criatura", {})
	var membro: Dictionary = membros[indice]
	if not bool(membro.get("conectado", true)):
		return {"ok": false, "erro": "Este participante está desconectado e não pode agir."}
	if int(membro.get("vida", 0)) <= 0:
		return {"ok": false, "erro": "Este participante está fora de combate."}
	var historico: Array = estado.get("historico", []).duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = semente if semente != 0 else 1
	if acao == ACAO_SUPREMA:
		var resultado_suprema := SistemaSupremas.executar(membro.get("suprema", {}), [criatura], str(criatura.get("id", "")))
		if not bool(resultado_suprema.get("ok", false)):
			return resultado_suprema
		criatura = resultado_suprema["inimigos"][0]
		criatura = SistemaCombate.registrar_danos_anatomicos([criatura], resultado_suprema.get("danos", []), rng, historico)[0]
		for dano_suprema in resultado_suprema.get("danos", []):
			if int(dano_suprema.get("dano", 0)) > 0:
				SistemaCombate._aplicar_dano_barra_quebra(criatura, int(dano_suprema.get("dano", 0)), historico)
		membro["suprema"] = resultado_suprema["estadoSuprema"]
		estado["supremaExecutada"] = resultado_suprema["efeitoVisual"].duplicate(true)
		estado["supremaEventoId"] = str(Time.get_ticks_usec())
		estado["supremaParticipanteUid"] = str(membro.get("uid", uid))
		estado["supremaParticipanteNome"] = str(membro.get("nome", "Aventureiro"))
		estado["danosSuprema"] = resultado_suprema.get("danos", []).duplicate(true)
		historico.append("%s liberou %s!" % [membro.get("nome", "Aventureiro"), resultado_suprema["efeitoVisual"].get("nome", "a Suprema")])
		for dano_suprema in resultado_suprema.get("danos", []):
			var dano_aplicado := int(dano_suprema.get("dano", 0))
			membro["danoCausado"] = int(membro.get("danoCausado", 0)) + dano_aplicado
			_registrar_contribuicao(membro, criatura, dano_aplicado)
			historico.append("%s recebeu %d de dano da Suprema." % [criatura.get("nome", "Criatura"), dano_aplicado])
	elif ACOES_SUPREMAS_CLASSE.has(acao):
		var resultado_classe := SistemaSupremasClasses.executar(membro.get("supremasClasse", {}), acao, [criatura], str(criatura.get("id", "")), membro.get("suprema", {}))
		if not bool(resultado_classe.get("ok", false)):
			return resultado_classe
		criatura = resultado_classe["inimigos"][0]
		criatura = SistemaCombate.registrar_danos_anatomicos([criatura], resultado_classe.get("danos", []), rng, historico)[0]
		for dano_classe in resultado_classe.get("danos", []):
			if int(dano_classe.get("dano", 0)) > 0:
				SistemaCombate._aplicar_dano_barra_quebra(criatura, int(dano_classe.get("dano", 0)), historico)
		membro["supremasClasse"] = resultado_classe["estadoSupremasClasse"]
		var cura_classe := int(round(float(membro.get("vidaMaxima", 1)) * float(resultado_classe.get("curaJogador", 0)) / 100.0))
		membro["vida"] = mini(int(membro.get("vidaMaxima", 1)), int(membro.get("vida", 0)) + cura_classe)
		membro["escudoSuprema"] = maxi(int(membro.get("escudoSuprema", 0)), int(round(float(membro.get("vidaMaxima", 1)) * float(resultado_classe.get("escudoJogador", 0)) / 100.0)))
		if not resultado_classe.get("invocacaoSuprema", {}).is_empty():
			membro["invocacaoSuprema"] = resultado_classe["invocacaoSuprema"].duplicate(true)
		if acao == ACAO_SUPREMA_COMBINADA:
			membro["suprema"] = resultado_classe["estadoSupremaArma"]
		estado["supremaClasseExecutada"] = resultado_classe["efeitoVisual"].duplicate(true)
		estado["supremaExecutada"] = resultado_classe["efeitoVisual"].duplicate(true)
		estado["supremaEventoId"] = str(Time.get_ticks_usec())
		estado["supremaParticipanteUid"] = str(membro.get("uid", uid))
		estado["supremaParticipanteNome"] = str(membro.get("nome", "Aventureiro"))
		estado["danosSuprema"] = resultado_classe.get("danos", []).duplicate(true)
		for dano_classe in resultado_classe.get("danos", []):
			var dano_classe_aplicado := int(dano_classe.get("dano", 0))
			membro["danoCausado"] = int(membro.get("danoCausado", 0)) + dano_classe_aplicado
			_registrar_contribuicao(membro, criatura, dano_classe_aplicado)
			historico.append("%s recebeu %d de dano da Suprema de classe." % [criatura.get("nome", "Criatura"), dano_classe_aplicado])
		if cura_classe > 0:
			historico.append("%s restaurou %d pontos de vida." % [membro.get("nome", "Aventureiro"), cura_classe])
		if int(membro.get("escudoSuprema", 0)) > 0:
			historico.append("Uma barreira Suprema protege %s." % membro.get("nome", "o aventureiro"))
	elif acao == ACAO_ATAQUE:
		var dano := maxi(1, int(membro.get("ataque", 1)) + rng.randi_range(0, 5) - int(criatura.get("defesa", 0)))
		var maestria_atual := SistemaMaestriaArmas.progresso(membro.get("maestriaArmas", {}), str(membro.get("armaId", "")))
		dano = SistemaMaestriaArmas.aplicar_bonus_dano(dano, int(maestria_atual.get("nivel", 1)))
		criatura["vida"] = maxi(0, int(criatura.get("vida", 0)) - dano)
		criatura = SistemaCombate.registrar_impacto_anatomico(criatura, dano, rng, historico)
		SistemaCombate._aplicar_dano_barra_quebra(criatura, dano, historico)
		membro["danoCausado"] = int(membro.get("danoCausado", 0)) + dano
		_registrar_contribuicao(membro, criatura, dano)
		var progresso_maestria := SistemaMaestriaArmas.registrar_acerto(membro.get("maestriaArmas", {}), str(membro.get("armaId", "")))
		membro["maestriaArmas"] = progresso_maestria["maestrias"]
		estado["maestriaArmasAtualizada"] = {str(membro.get("uid", "")): membro["maestriaArmas"].duplicate(true)}
		estado["armaMaestria"] = SistemaMaestriaArmas.progresso(membro["maestriaArmas"], str(membro.get("armaId", "")))
		estado["maestriaSubiuNivel"] = bool(progresso_maestria.get("subiuNivel", false))
		var efeito_arma := _obter_efeito_ataque_arma(str(membro.get("armaId", "")), membro.get("maestriaArmas", {}))
		if not efeito_arma.is_empty():
			estado["efeitoAtaqueArma"] = efeito_arma
		historico.append("%s causou %d de dano em %s." % [membro.get("nome", "Aventureiro"), dano, criatura.get("nome", "a criatura")])
	elif acao == ACAO_DEFENDER:
		membro["defendendo"] = true
		historico.append("%s assumiu uma postura defensiva." % membro.get("nome", "Aventureiro"))
	else:
		membro["esquivando"] = true
		historico.append("%s preparou uma esquiva." % membro.get("nome", "Aventureiro"))
	if acao != ACAO_SUPREMA and not ACOES_SUPREMAS_CLASSE.has(acao) and not membro.get("suprema", {}).is_empty():
		membro["suprema"] = SistemaSupremas.carregar_por_turno(membro["suprema"])
	if not ACOES_SUPREMAS_CLASSE.has(acao) and not membro.get("supremasClasse", {}).is_empty():
		membro["supremasClasse"] = SistemaSupremasClasses.carregar_por_turno(membro["supremasClasse"])
	if int(criatura.get("vida", 0)) <= 0:
		estado["status"] = VITORIA
		estado["retornoGrupo"] = "aventura_compartilhada"
		var maior_dano := -1
		var uid_maior_dano := ""
		for participante_dano in membros:
			var dano_total := int(participante_dano.get("danoCausado", 0))
			if dano_total > maior_dano:
				maior_dano = dano_total
				uid_maior_dano = str(participante_dano.get("uid", ""))
		estado["uidMaiorDano"] = uid_maior_dano
		estado["maiorDano"] = maxi(0, maior_dano)
		for participante_final in membros:
			participante_final["elegivelRecompensas"] = true
			if int(participante_final.get("vida", 0)) <= 0:
				participante_final["vida"] = 1
				participante_final["estadoCombate"] = "retornando_com_1_hp"
			else:
				participante_final["estadoCombate"] = "vivo"
		historico.append("%s foi derrotada! Todos os participantes recebem direito às recompensas." % criatura.get("nome", "A criatura"))
	else:
		var resposta_especial := _resolver_resposta_especial_cooperativa(estado, criatura, rng, historico)
		var multiplicador_inimigo := float(resposta_especial.get("multiplicador", 1.0))
		var resposta_sem_dano := bool(resposta_especial.get("preparando", false)) or bool(resposta_especial.get("interrompido", false)) or not str(resposta_especial.get("acaoAerea", "")).is_empty()
		var dano_inimigo := 0 if resposta_sem_dano else maxi(1, int(round((float(criatura.get("ataque", 1)) + rng.randi_range(0, 4)) * multiplicador_inimigo)) - int(membro.get("defesa", 0)))
		if bool(membro.get("defendendo", false)):
			dano_inimigo = maxi(1, int(ceil(float(dano_inimigo) * 0.5)))
		elif bool(membro.get("esquivando", false)):
			var chance := clampf(float(membro.get("agilidade", 0)) / 100.0, 0.05, 0.65)
			if rng.randf() < chance:
				dano_inimigo = 0
		if resposta_sem_dano:
			dano_inimigo = 0
		var escudo_membro := maxi(0, int(membro.get("escudoSuprema", 0)))
		if escudo_membro > 0:
			var absorvido_membro := mini(escudo_membro, dano_inimigo)
			membro["escudoSuprema"] = escudo_membro - absorvido_membro
			dano_inimigo -= absorvido_membro
			historico.append("A barreira Suprema absorveu %d de dano." % absorvido_membro)
		membro["vida"] = maxi(0, int(membro.get("vida", 0)) - dano_inimigo)
		if int(membro.get("vida", 0)) <= 0:
			membro["estadoCombate"] = "derrotado"
		membro["defendendo"] = false
		membro["esquivando"] = false
		if dano_inimigo > 0:
			historico.append("%s recebeu %d de dano." % [membro.get("nome", "Aventureiro"), dano_inimigo])
		else:
			historico.append("%s esquivou do ataque." % membro.get("nome", "Aventureiro"))
		var proximo := _proximo_vivo(membros, indice)
		if proximo < 0:
			var existe_vivo := false
			for participante_restante in membros:
				if int(participante_restante.get("vida", 0)) > 0:
					existe_vivo = true
					break
			if existe_vivo:
				estado["indiceTurno"] = -1
				estado["aguardandoReconexao"] = true
				historico.append("Todos os aventureiros vivos estão desconectados. O combate aguarda o retorno de alguém.")
			else:
				estado["status"] = DERROTA
				estado["retornoGrupo"] = "ponto_renascimento"
				for participante_final in membros:
					participante_final["estadoCombate"] = "derrotado"
					participante_final["elegivelRecompensas"] = false
				historico.append("Toda a equipe foi derrotada. O grupo retornará ao último ponto de renascimento.")
		else:
			if proximo <= indice:
				estado["rodada"] = int(estado.get("rodada", 1)) + 1
			estado["indiceTurno"] = proximo
			estado["aguardandoReconexao"] = false
	estado["criatura"] = criatura
	estado["participantes"] = membros
	while historico.size() > 60:
		historico.pop_front()
	estado["historico"] = historico
	return {"ok": true, "estado": estado}



## Resolve alvo individual e respostas de todos os inimigos vivos.
static func _executar_acao_grupo(estado_original: Dictionary, uid: String, acao: String, semente: int, alvo_solicitado: String) -> Dictionary:
	if str(estado_original.get("status", "")) != EM_ANDAMENTO:
		return {"ok":false,"erro":"Este combate já foi encerrado."}
	if not [ACAO_ATAQUE, ACAO_DEFENDER, ACAO_ESQUIVAR, ACAO_SUPREMA, ACAO_SUPREMA_CLASSE, ACAO_SUPREMA_AVANCADA, ACAO_SUPREMA_COMBINADA].has(acao):
		return {"ok":false,"erro":"Ação cooperativa inválida."}
	var estado: Dictionary = estado_original.duplicate(true)
	estado.erase("supremaExecutada")
	estado.erase("supremaClasseExecutada")
	estado.erase("supremaParticipanteUid")
	estado.erase("danosSuprema")
	var membros: Array = estado.get("participantes", [])
	var indice := int(estado.get("indiceTurno", -1))
	if indice < 0 or indice >= membros.size() or str(membros[indice].get("uid", "")) != uid:
		return {"ok":false,"erro":"Ainda não é o turno deste participante."}
	var membro: Dictionary = membros[indice]
	if not bool(membro.get("conectado", true)):
		return {"ok":false,"erro":"Este participante está desconectado e não pode agir."}
	if int(membro.get("vida", 0)) <= 0:
		return {"ok":false,"erro":"Este participante está fora de combate."}
	var inimigos: Array = estado.get("inimigos", []).duplicate(true)
	var indice_alvo := -1
	var alvo_id := alvo_solicitado if not alvo_solicitado.is_empty() else str(estado.get("alvoSelecionadoId", ""))
	for i in range(inimigos.size()):
		if str(inimigos[i].get("id", "")) == alvo_id and int(inimigos[i].get("vida", 0)) > 0:
			indice_alvo = i
			break
	if indice_alvo < 0 and not alvo_solicitado.is_empty():
		return {"ok":false,"erro":"A criatura escolhida não está viva ou não pertence a este encontro."}
	if indice_alvo < 0:
		for i in range(inimigos.size()):
			if int(inimigos[i].get("vida", 0)) > 0:
				indice_alvo = i
				break
	if indice_alvo < 0:
		return {"ok":false,"erro":"Não há criaturas vivas neste combate."}
	var rng := RandomNumberGenerator.new()
	rng.seed = semente if semente != 0 else 1
	var historico: Array = estado.get("historico", []).duplicate()
	var alvo: Dictionary = inimigos[indice_alvo]
	estado["alvoSelecionadoId"] = str(alvo.get("id", ""))
	if acao == ACAO_SUPREMA:
		var resultado_suprema_grupo := SistemaSupremas.executar(membro.get("suprema", {}), inimigos, alvo_id)
		if not bool(resultado_suprema_grupo.get("ok", false)):
			return resultado_suprema_grupo
		inimigos = SistemaCombate.registrar_danos_anatomicos(resultado_suprema_grupo["inimigos"], resultado_suprema_grupo.get("danos", []), rng, historico)
		for dano_suprema_grupo in resultado_suprema_grupo.get("danos", []):
			if int(dano_suprema_grupo.get("dano", 0)) <= 0:
				continue
			for indice_quebra in range(inimigos.size()):
				if str(inimigos[indice_quebra].get("id", "")) == str(dano_suprema_grupo.get("id", "")):
					var alvo_quebra: Dictionary = inimigos[indice_quebra]
					SistemaCombate._aplicar_dano_barra_quebra(alvo_quebra, int(dano_suprema_grupo.get("dano", 0)), historico)
					inimigos[indice_quebra] = alvo_quebra
					break
		membro["suprema"] = resultado_suprema_grupo["estadoSuprema"]
		estado["supremaExecutada"] = resultado_suprema_grupo["efeitoVisual"].duplicate(true)
		estado["supremaEventoId"] = str(Time.get_ticks_usec())
		estado["supremaParticipanteUid"] = str(membro.get("uid", uid))
		estado["supremaParticipanteNome"] = str(membro.get("nome", "Aventureiro"))
		estado["danosSuprema"] = resultado_suprema_grupo.get("danos", []).duplicate(true)
		historico.append("%s liberou %s!" % [membro.get("nome", "Aventureiro"), resultado_suprema_grupo["efeitoVisual"].get("nome", "a Suprema")])
		for dano_suprema_grupo in resultado_suprema_grupo.get("danos", []):
			var dano_aplicado := int(dano_suprema_grupo.get("dano", 0))
			membro["danoCausado"] = int(membro.get("danoCausado", 0)) + dano_aplicado
			for inimigo_registro in inimigos:
				if str(inimigo_registro.get("id", "")) == str(dano_suprema_grupo.get("id", "")):
					_registrar_contribuicao(membro, inimigo_registro, dano_aplicado)
					break
			var nome_alvo := "Criatura"
			for inimigo_suprema in inimigos:
				if str(inimigo_suprema.get("id", "")) == str(dano_suprema_grupo.get("id", "")):
					nome_alvo = str(inimigo_suprema.get("nome", "Criatura"))
					break
			historico.append("%s recebeu %d de dano da Suprema." % [nome_alvo, dano_aplicado])
	elif ACOES_SUPREMAS_CLASSE.has(acao):
		var resultado_classe_grupo := SistemaSupremasClasses.executar(membro.get("supremasClasse", {}), acao, inimigos, alvo_id, membro.get("suprema", {}))
		if not bool(resultado_classe_grupo.get("ok", false)):
			return resultado_classe_grupo
		inimigos = SistemaCombate.registrar_danos_anatomicos(resultado_classe_grupo["inimigos"], resultado_classe_grupo.get("danos", []), rng, historico)
		for dano_classe_grupo in resultado_classe_grupo.get("danos", []):
			if int(dano_classe_grupo.get("dano", 0)) <= 0:
				continue
			for indice_quebra_classe in range(inimigos.size()):
				if str(inimigos[indice_quebra_classe].get("id", "")) == str(dano_classe_grupo.get("id", "")):
					var alvo_quebra_classe: Dictionary = inimigos[indice_quebra_classe]
					SistemaCombate._aplicar_dano_barra_quebra(alvo_quebra_classe, int(dano_classe_grupo.get("dano", 0)), historico)
					inimigos[indice_quebra_classe] = alvo_quebra_classe
					break
		membro["supremasClasse"] = resultado_classe_grupo["estadoSupremasClasse"]
		var cura_classe_grupo := int(round(float(membro.get("vidaMaxima", 1)) * float(resultado_classe_grupo.get("curaJogador", 0)) / 100.0))
		membro["vida"] = mini(int(membro.get("vidaMaxima", 1)), int(membro.get("vida", 0)) + cura_classe_grupo)
		membro["escudoSuprema"] = maxi(int(membro.get("escudoSuprema", 0)), int(round(float(membro.get("vidaMaxima", 1)) * float(resultado_classe_grupo.get("escudoJogador", 0)) / 100.0)))
		if not resultado_classe_grupo.get("invocacaoSuprema", {}).is_empty():
			membro["invocacaoSuprema"] = resultado_classe_grupo["invocacaoSuprema"].duplicate(true)
		if acao == ACAO_SUPREMA_COMBINADA:
			membro["suprema"] = resultado_classe_grupo["estadoSupremaArma"]
		estado["supremaClasseExecutada"] = resultado_classe_grupo["efeitoVisual"].duplicate(true)
		estado["supremaExecutada"] = resultado_classe_grupo["efeitoVisual"].duplicate(true)
		estado["supremaEventoId"] = str(Time.get_ticks_usec())
		estado["supremaParticipanteUid"] = str(membro.get("uid", uid))
		estado["supremaParticipanteNome"] = str(membro.get("nome", "Aventureiro"))
		estado["danosSuprema"] = resultado_classe_grupo.get("danos", []).duplicate(true)
		for dano_classe_grupo in resultado_classe_grupo.get("danos", []):
			var dano_classe_grupo_aplicado := int(dano_classe_grupo.get("dano", 0))
			membro["danoCausado"] = int(membro.get("danoCausado", 0)) + dano_classe_grupo_aplicado
			for inimigo_registro_classe in inimigos:
				if str(inimigo_registro_classe.get("id", "")) == str(dano_classe_grupo.get("id", "")):
					_registrar_contribuicao(membro, inimigo_registro_classe, dano_classe_grupo_aplicado)
					break
			historico.append("Uma criatura recebeu %d de dano da Suprema de classe." % dano_classe_grupo_aplicado)
		if cura_classe_grupo > 0:
			historico.append("%s restaurou %d pontos de vida." % [membro.get("nome", "Aventureiro"), cura_classe_grupo])
		if int(membro.get("escudoSuprema", 0)) > 0:
			historico.append("Uma barreira Suprema protege %s." % membro.get("nome", "o aventureiro"))
	elif acao == ACAO_ATAQUE:
		var dano := maxi(1, int(membro.get("ataque", 1)) + rng.randi_range(0, 5) - int(alvo.get("defesa", 0)))
		var maestria_atual := SistemaMaestriaArmas.progresso(membro.get("maestriaArmas", {}), str(membro.get("armaId", "")))
		dano = SistemaMaestriaArmas.aplicar_bonus_dano(dano, int(maestria_atual.get("nivel", 1)))
		alvo["vida"] = maxi(0, int(alvo.get("vida", 0)) - dano)
		alvo = SistemaCombate.registrar_impacto_anatomico(alvo, dano, rng, historico)
		SistemaCombate._aplicar_dano_barra_quebra(alvo, dano, historico)
		membro["danoCausado"] = int(membro.get("danoCausado", 0)) + dano
		_registrar_contribuicao(membro, alvo, dano)
		var progresso_maestria := SistemaMaestriaArmas.registrar_acerto(membro.get("maestriaArmas", {}), str(membro.get("armaId", "")))
		membro["maestriaArmas"] = progresso_maestria["maestrias"]
		estado["maestriaArmasAtualizada"] = {str(membro.get("uid", "")): membro["maestriaArmas"].duplicate(true)}
		estado["armaMaestria"] = SistemaMaestriaArmas.progresso(membro["maestriaArmas"], str(membro.get("armaId", "")))
		estado["maestriaSubiuNivel"] = bool(progresso_maestria.get("subiuNivel", false))
		var efeito_arma := _obter_efeito_ataque_arma(str(membro.get("armaId", "")), membro.get("maestriaArmas", {}))
		if not efeito_arma.is_empty():
			estado["efeitoAtaqueArma"] = efeito_arma
		historico.append("%s causou %d de dano em %s." % [membro.get("nome", "Aventureiro"), dano, alvo.get("nome", "a criatura")])
		if int(alvo.get("vida", 0)) <= 0:
			historico.append("%s foi derrotada." % alvo.get("nome", "A criatura"))
	elif acao == ACAO_DEFENDER:
		membro["defendendo"] = true
		historico.append("%s assumiu uma postura defensiva." % membro.get("nome", "Aventureiro"))
	else:
		membro["esquivando"] = true
		historico.append("%s preparou uma esquiva." % membro.get("nome", "Aventureiro"))
	if acao != ACAO_SUPREMA and not ACOES_SUPREMAS_CLASSE.has(acao) and not membro.get("suprema", {}).is_empty():
		membro["suprema"] = SistemaSupremas.carregar_por_turno(membro["suprema"])
	if not ACOES_SUPREMAS_CLASSE.has(acao) and not membro.get("supremasClasse", {}).is_empty():
		membro["supremasClasse"] = SistemaSupremasClasses.carregar_por_turno(membro["supremasClasse"])
	if acao != ACAO_SUPREMA and not ACOES_SUPREMAS_CLASSE.has(acao):
		inimigos[indice_alvo] = alvo
	var todos_derrotados := true
	for inimigo in inimigos:
		if int(inimigo.get("vida", 0)) > 0:
			todos_derrotados = false
			break
	if todos_derrotados:
		estado["status"] = VITORIA
		estado["retornoGrupo"] = "aventura_compartilhada"
		var maior_dano := -1
		var uid_maior_dano := ""
		for participante_dano in membros:
			var dano_total := int(participante_dano.get("danoCausado", 0))
			if dano_total > maior_dano:
				maior_dano = dano_total
				uid_maior_dano = str(participante_dano.get("uid", ""))
		estado["uidMaiorDano"] = uid_maior_dano
		estado["maiorDano"] = maxi(0, maior_dano)
		for participante_final in membros:
			participante_final["elegivelRecompensas"] = true
			if int(participante_final.get("vida", 0)) <= 0:
				participante_final["vida"] = 1
				participante_final["estadoCombate"] = "retornando_com_1_hp"
			else:
				participante_final["estadoCombate"] = "vivo"
		historico.append("Todas as criaturas foram derrotadas! A equipe recebe direito às recompensas.")
	else:
		var dano_total_recebido := 0
		for inimigo in inimigos:
			if int(inimigo.get("vida", 0)) <= 0:
				continue
			var resposta_especial_grupo := _resolver_resposta_especial_cooperativa(estado, inimigo, rng, historico)
			var multiplicador_inimigo_grupo := float(resposta_especial_grupo.get("multiplicador", 1.0))
			var resposta_sem_dano_grupo := bool(resposta_especial_grupo.get("preparando", false)) or bool(resposta_especial_grupo.get("interrompido", false)) or not str(resposta_especial_grupo.get("acaoAerea", "")).is_empty()
			var dano_inimigo := 0 if resposta_sem_dano_grupo else maxi(1, int(round((float(inimigo.get("ataque", 1)) + rng.randi_range(0, 4)) * multiplicador_inimigo_grupo)) - int(membro.get("defesa", 0)))
			if bool(membro.get("defendendo", false)):
				dano_inimigo = maxi(1, int(ceil(float(dano_inimigo) * 0.5)))
			elif bool(membro.get("esquivando", false)):
				var chance := clampf(float(membro.get("agilidade", 0)) / 100.0, 0.05, 0.65)
				if rng.randf() < chance:
					dano_inimigo = 0
			if resposta_sem_dano_grupo:
				dano_inimigo = 0
			dano_total_recebido += dano_inimigo
			if dano_inimigo > 0:
				historico.append("%s atingiu %s causando %d de dano." % [inimigo.get("nome", "A criatura"), membro.get("nome", "Aventureiro"), dano_inimigo])
		var escudo_membro_grupo := maxi(0, int(membro.get("escudoSuprema", 0)))
		if escudo_membro_grupo > 0:
			var absorvido_membro_grupo := mini(escudo_membro_grupo, dano_total_recebido)
			membro["escudoSuprema"] = escudo_membro_grupo - absorvido_membro_grupo
			dano_total_recebido -= absorvido_membro_grupo
			historico.append("A barreira Suprema absorveu %d de dano." % absorvido_membro_grupo)
		membro["vida"] = maxi(0, int(membro.get("vida", 0)) - dano_total_recebido)
		membro["defendendo"] = false
		membro["esquivando"] = false
		if int(membro.get("vida", 0)) <= 0:
			membro["estadoCombate"] = "derrotado"
			historico.append("%s foi derrotado." % membro.get("nome", "Aventureiro"))
		var proximo := _proximo_vivo(membros, indice)
		if proximo < 0:
			var existe_vivo := false
			for participante_restante in membros:
				if int(participante_restante.get("vida", 0)) > 0:
					existe_vivo = true
					break
			if existe_vivo:
				estado["indiceTurno"] = -1
				estado["aguardandoReconexao"] = true
				historico.append("A equipe aguarda a reconexão de um aventureiro vivo.")
			else:
				estado["status"] = DERROTA
				estado["retornoGrupo"] = "ponto_renascimento"
				for participante_final in membros:
					participante_final["estadoCombate"] = "derrotado"
					participante_final["elegivelRecompensas"] = false
				historico.append("Toda a equipe foi derrotada. O grupo retornará ao último ponto de renascimento.")
		else:
			if proximo <= indice:
				estado["rodada"] = int(estado.get("rodada", 1)) + 1
			estado["indiceTurno"] = proximo
			estado["aguardandoReconexao"] = false
	var alvo_final: Dictionary = {}
	for inimigo in inimigos:
		if str(inimigo.get("id", "")) == str(estado.get("alvoSelecionadoId", "")) and int(inimigo.get("vida", 0)) > 0:
			alvo_final = inimigo
			break
	if alvo_final.is_empty():
		for inimigo in inimigos:
			if int(inimigo.get("vida", 0)) > 0:
				alvo_final = inimigo
				break
	if not alvo_final.is_empty():
		estado["alvoSelecionadoId"] = str(alvo_final.get("id", ""))
		estado["criatura"] = alvo_final.duplicate(true)
	else:
		estado["criatura"] = inimigos[0].duplicate(true)
	estado["inimigos"] = inimigos
	estado["participantes"] = membros
	while historico.size() > 60:
		historico.pop_front()
	estado["historico"] = historico
	return {"ok":true,"estado":estado}

## Divide a experiência entre todos os participantes originais e marca o maior dano
## como único destinatário dos drops. O desempate mantém a ordem original da equipe.
## Executa o mesmo ciclo de golpes carregados do combate individual, mas dentro do estado cooperativo autoritativo.
## Cada criatura mantém sua própria preparação, barra de ruptura e evento visual.
static func _resolver_resposta_especial_cooperativa(estado: Dictionary, inimigo: Dictionary, rng: RandomNumberGenerator, historico: Array) -> Dictionary:
	var especial := SistemaCombate._obter_ataque_especial_para_impacto(inimigo, historico)
	if bool(especial.get("preparando", false)):
		if not inimigo.has("ataqueEspecialPreparando"):
			especial = SistemaCombate._iniciar_barra_quebra(especial, inimigo)
		inimigo["ataqueEspecialPreparando"] = especial.duplicate(true)
		var barra_maxima := int(especial.get("barraQuebraMaxima", 0))
		if barra_maxima > 0:
			historico.append("%s começa a carregar %s! Ataquem para romper a preparação (%d/%d)." % [inimigo.get("nome", "A criatura"), especial.get("nome", "um ataque poderoso"), int(especial.get("barraQuebraAtual", barra_maxima)), barra_maxima])
		else:
			historico.append("%s começa a carregar %s! Este golpe não possui barra de ruptura." % [inimigo.get("nome", "A criatura"), especial.get("nome", "um ataque poderoso")])
		return {"preparando":true,"multiplicador":1.0}
	if bool(especial.get("interrompido", false)):
		return especial
	if not especial.is_empty():
		SistemaCombate._registrar_ataque_especial_executado(estado, inimigo, especial)
		if not str(especial.get("nome", "")).is_empty():
			historico.append("%s libera %s!" % [inimigo.get("nome", "A criatura"), especial.get("nome", "o ataque carregado")])
	return especial


## Mapeia apenas armas One Piece; armas comuns não recebem efeitos especiais.
static func _obter_efeito_ataque_arma(arma_id: String, maestria: Dictionary = {}) -> Dictionary:
	var arma: Dictionary = CatalogoArmasOnePiece.obter(arma_id)
	if arma.is_empty():
		arma = Equipamentos.obter(arma_id)
	if arma.is_empty() or str(arma.get("tipo", "arma")) != "arma":
		return {}
	var efeito := ""
	match arma_id:
		"gryphon", "ace":
			efeito = "haki_do_rei"
		"murakumogiri":
			efeito = "tremor"
		"yoru":
			efeito = "corte_negro"
		"kikoku":
			efeito = "energia_espacial"
		"enma":
			efeito = "haki_roxo"
		"shodai_kitetsu", "nidai_kitetsu":
			efeito = "energia_carmesim"
		"tripla_katana", "espadas_vista":
			efeito = "corte_triplo"
		"wado_ichimonji", "durandal":
			efeito = "corte_dourado"
		"shusui":
			efeito = "aura_negra"
		"ame_no_habakiri":
			efeito = "vento_celeste"
		"raiu":
			efeito = "raio_sombrio"
		"soul_solid":
			efeito = "chama_azul"
		"pretzel":
			efeito = "corte_doce"
		"shirauo":
			efeito = "corte_fino"
		"oto":
			efeito = "onda_sonica"
		"kogarashi":
			efeito = "vento_cortante"
		"funkfreed":
			efeito = "impacto_zou"
		"yakuza_kasen":
			efeito = "gravidade"
		"espada_rayleigh":
			efeito = "haki_dourado"
		"espada_sukiyaki":
			efeito = "energia_ancestral"
		_:
			efeito = "corte"
	var raridade := str(arma.get("raridade", "comum"))
	var nivel_maestria := clampi(int(maestria.get("nivel", 1)), 1, SistemaMaestriaArmas.NIVEL_MAXIMO)
	var intensidade_base := 0.14 + float(nivel_maestria - 1) * 0.006
	var intensidade := clampf(intensidade_base, 0.14, 0.44) if raridade == "comum" else clampf(0.24 + float(nivel_maestria - 1) * 0.007, 0.24, 0.58) if raridade == "rara" else 0.72 if raridade == "lendaria" else 0.92 if raridade == "mitica" else 1.0
	return {"armaId":arma_id,"nome":str(arma.get("nome", "Arma")),"efeito":efeito,"raridade":raridade,"intensidadeVisual":intensidade,"nivelMaestria":nivel_maestria,"bonusDanoPercentual":int(round((SistemaMaestriaArmas.multiplicador_dano(nivel_maestria) - 1.0) * 100.0)),"marcoMaestria":SistemaMaestriaArmas.obter_marco(nivel_maestria)}

static func calcular_distribuicao_recompensas(estado: Dictionary, experiencia_total: int) -> Array:
	if str(estado.get("status", "")) != VITORIA or experiencia_total < 0 or experiencia_total > 100000000:
		return []
	var membros: Array = estado.get("participantes", [])
	if membros.size() < 2 or membros.size() > 4:
		return []
	var uids: Dictionary = {}
	for membro in membros:
		if not (membro is Dictionary):
			return []
		var uid := str(membro.get("uid", "")).strip_edges()
		var dano := int(membro.get("danoCausado", 0))
		if uid.is_empty() or uids.has(uid) or dano < 0:
			return []
		uids[uid] = true
	var base := int(experiencia_total / membros.size())
	var resto := experiencia_total % membros.size()
	var resultado: Array = []
	for indice in range(membros.size()):
		var uid := str(membros[indice].get("uid", ""))
		resultado.append({
			"uid": uid,
			"experiencia": base + (1 if indice < resto else 0),
			"receberDrops": bool(membros[indice].get("elegivelRecompensas", false))
		})
	return resultado

static func _proximo_vivo(membros: Array, indice_atual: int) -> int:
	if membros.is_empty():
		return -1
	for passo in range(1, membros.size() + 1):
		var candidato := (indice_atual + passo) % membros.size()
		if int(membros[candidato].get("vida", 0)) > 0 and bool(membros[candidato].get("conectado", true)):
			return candidato
	return -1
