extends RefCounted
class_name SistemaCombate

## Regras puras do combate. A instância autoritativa deve existir no servidor.
## Ataques carregados preservam barra e contador até execução ou ruptura.
## Chefes lunares recebem duração e resistência específicas propagadas pelo padrão anunciado.
## A ruptura é aplicada a acertos diretos, habilidades, companheiros e Supremas, inclusive em grupo.
## Ao romper a carga, o chefe perde a ação corrente sem ataque substituto nem atordoamento duplicado.
## A interface recebe o estado atual da barra por meio do mesmo snapshot autoritativo do inimigo.
const IntegridadeAnatomica = preload("res://scripts/sistema_integridade_anatomica.gd")
const SistemaVooCombate = preload("res://scripts/sistema_voo_combate.gd")
const SistemaComportamentoCriaturas = preload("res://scripts/sistema_comportamento_criaturas.gd")
const Equipamentos = preload("res://scripts/sistema_equipamentos.gd")
const Durabilidade = preload("res://scripts/sistema_durabilidade_equipamentos.gd")
const CatalogoArmasOnePiece = preload("res://scripts/catalogo_armas_one_piece.gd")
const IdentidadeArmasOnePiece = preload("res://scripts/sistema_identidade_armas_one_piece.gd")
const SistemaMaestriaArmas = preload("res://scripts/sistema_maestria_armas.gd")
const SistemaSupremas = preload("res://scripts/sistema_supremas_one_piece.gd")
const SistemaSupremasClasses = preload("res://scripts/sistema_supremas_classes.gd")
const ACAO_ATAQUE := "ataque"
const ACAO_MAGIA := "magia"
const ACAO_HABILIDADE := "habilidade"
const ACAO_DEFENDER := "defender"
const ACAO_ESQUIVAR := "esquivar"
const ACAO_FUGIR := "fugir"
const ACAO_SUPREMA := "suprema"
const ACAO_SUPREMA_CLASSE := "suprema_classe"
const ACAO_SUPREMA_AVANCADA := "suprema_avancada"
const ACAO_SUPREMA_COMBINADA := "suprema_combinada"
const ACAO_CONSUMIVEL := "consumivel"
const ACOES_SUPREMAS_CLASSE := [ACAO_SUPREMA_CLASSE, ACAO_SUPREMA_AVANCADA, ACAO_SUPREMA_COMBINADA]
const STATUS_EM_ANDAMENTO := "em_andamento"
const STATUS_VITORIA := "vitoria"
const STATUS_DERROTA := "derrota"
const STATUS_FUGA := "fuga"


## A poção é uma ação de turno; o servidor fornece efeito e percentual vindos do inventário.
static func _aplicar_pocao_ao_jogador(jogador: Dictionary, efeito: String, percentual: int, historico: Array) -> Dictionary:
	if efeito not in ["cura", "mana"] or percentual < 1 or percentual > 100:
		return {"ok":false,"erro":"Poção inválida."}
	var chave_atual := "vida" if efeito == "cura" else "mana"
	var chave_maxima := "vidaMaxima" if efeito == "cura" else "manaMaxima"
	var maximo := maxi(1, int(jogador.get(chave_maxima, 1)))
	var atual := clampi(int(jogador.get(chave_atual, maximo)), 0, maximo)
	var restauracao := mini(maximo - atual, maxi(1, int(round(float(maximo) * float(percentual) / 100.0))))
	if restauracao <= 0:
		return {"ok":false,"erro":"Sua %s já está completa." % ("vida" if efeito == "cura" else "mana")}
	jogador[chave_atual] = atual + restauracao
	historico.append("%s usou uma poção e restaurou %d pontos de %s." % [jogador.get("nome", "Aventureiro"), restauracao, "vida" if efeito == "cura" else "mana"])
	return {"ok":true,"restaurado":restauracao}


## Registra no servidor a parte atingida e acumula dano anatômico por região.
## A parte é sorteada com o RNG da rodada; nunca é informada pelo cliente.
static func registrar_impacto_anatomico(inimigo: Dictionary, dano: int, rng: RandomNumberGenerator, historico: Array = []) -> Dictionary:
	return IntegridadeAnatomica.aplicar_impacto(inimigo, dano, rng, historico)


## Distribui os danos informados pelos módulos de Suprema às partes corporais de cada alvo.
## A correspondência é feita pelo ID do inimigo, sem confiar em índices vindos do cliente.
static func registrar_danos_anatomicos(inimigos_originais: Array, danos: Array, rng: RandomNumberGenerator, historico: Array = []) -> Array:
	var inimigos: Array = inimigos_originais.duplicate(true)
	for registro in danos:
		if not registro is Dictionary:
			continue
		var id_alvo := str(registro.get("id", ""))
		var dano := maxi(0, int(registro.get("dano", 0)))
		if id_alvo.is_empty() or dano <= 0:
			continue
		for indice in range(inimigos.size()):
			if not inimigos[indice] is Dictionary or str(inimigos[indice].get("id", "")) != id_alvo:
				continue
			var alvo: Dictionary = inimigos[indice]
			inimigos[indice] = registrar_impacto_anatomico(alvo, dano, rng, historico)
			break
	return inimigos

static func criar_estado(perfil: Dictionary, criatura: Dictionary, contexto_ciclo: Dictionary = {}) -> Dictionary:
	if not bool(perfil.get("personagemCriado", false)) or criatura.is_empty():
		return {}
	var periodo := str(contexto_ciclo.get("periodo", "dia"))
	var criatura_com_ajustes: Dictionary = preload("res://scripts/sistema_ciclo_noturno.gd").preparar_criatura_para_periodo(criatura, periodo)
	if criatura_com_ajustes.is_empty():
		return {}
	criatura = criatura_com_ajustes
	var base := {
		"forca": int(perfil.get("forca", 5)), "inteligencia": int(perfil.get("inteligencia", 5)),
		"agilidade": int(perfil.get("agilidade", 5)), "vitalidade": int(perfil.get("vitalidade", 5)),
		"espirito": int(perfil.get("espirito", 5)), "vidaMaxima": int(perfil.get("vidaMaxima", 100)),
		"manaMaxima": int(perfil.get("manaMaxima", 50))
	}
	var classe_id := str(perfil.get("classeId", ""))
	var equipamentos_visuais: Dictionary = perfil.get("equipamentos", {}).duplicate(true) if perfil.get("equipamentos", {}) is Dictionary else {}
	var durabilidades := Durabilidade.normalizar(perfil.get("durabilidadeEquipamentos", {}), equipamentos_visuais, perfil.get("instanciasEquipamento", {}))
	var efetivos := Equipamentos.calcular_atributos_efetivos(base, equipamentos_visuais, classe_id, durabilidades)
	var vida_jogador := clampi(int(perfil.get("vida", efetivos["vidaMaxima"])), 0, int(efetivos["vidaMaxima"]))
	var mana_jogador := clampi(int(perfil.get("mana", efetivos["manaMaxima"])), 0, int(efetivos["manaMaxima"]))
	var anatomia_visual: Dictionary = perfil.get("anatomiaRacial", {}).duplicate(true) if perfil.get("anatomiaRacial", {}) is Dictionary else {}
	var arma_id := str(equipamentos_visuais.get("mao_principal", ""))
	var arma := Equipamentos.obter(arma_id)
	var maestrias_armas: Dictionary = perfil.get("maestriaArmas", {}).duplicate(true) if perfil.get("maestriaArmas", {}) is Dictionary else {}
	var maestria_arma := SistemaMaestriaArmas.progresso(maestrias_armas, arma_id)
	var criatura_vida := maxi(1, int(criatura.get("vidaMaxima", criatura.get("vida", 50))))
	var invocacao_estado: Dictionary = {}
	var id_ativa := str(perfil.get("invocacaoAtivaId", perfil.get("invocacaoInicialId", "")))
	for candidata in perfil.get("invocacoes", []):
		if candidata is Dictionary and str(candidata.get("id", "")) == id_ativa:
			invocacao_estado = candidata.duplicate(true)
			invocacao_estado["vidaMaxima"] = maxi(1, int(invocacao_estado.get("vidaMaxima", invocacao_estado.get("vida", 20))))
			invocacao_estado["vida"] = invocacao_estado["vidaMaxima"]
			invocacao_estado["manaMaxima"] = maxi(0, int(invocacao_estado.get("manaMaxima", int(invocacao_estado.get("poderMagico", 0)) * 3)))
			invocacao_estado["mana"] = invocacao_estado["manaMaxima"]
			invocacao_estado["ativa"] = true
			invocacao_estado["protegendoMestre"] = false
			break
	return {
		"status": STATUS_EM_ANDAMENTO, "turno": "jogador",
		"suprema": SistemaSupremas.criar_estado(str(perfil.get("equipamentos", {}).get("mao_principal", ""))),
		"supremasClasse": SistemaSupremasClasses.criar_estado(classe_id, int(perfil.get("nivel", 1)), str(perfil.get("equipamentos", {}).get("mao_principal", ""))),
		"jogador": {
			"nome": str(perfil.get("nome", "Aventureiro")), "vida": vida_jogador,
			"vidaMaxima": int(efetivos["vidaMaxima"]), "mana": mana_jogador,
			"manaMaxima": int(efetivos["manaMaxima"]), "forca": int(efetivos["forca"]),
			"inteligencia": int(efetivos["inteligencia"]), "agilidade": int(efetivos["agilidade"]),
			"vitalidade": int(efetivos["vitalidade"]), "espirito": int(efetivos["espirito"]),
			"defesaPercentual": float(perfil.get("defesaPercentual", 100)),
			"habilidades": perfil.get("habilidades", []).duplicate(true),
			"defesa": int(round((int(efetivos["defesaEquipamento"]) + int(efetivos["vitalidade"]) / 3.0) * float(perfil.get("defesaPercentual", 100)) / 100.0)),
			"classeId": classe_id, "racaId": str(perfil.get("racaId", "humano")),
			"sexo": str(perfil.get("sexo", "masculino")), "aparenciaId": str(perfil.get("aparenciaId", "")),
			"anatomiaRacial": anatomia_visual, "equipamentos": equipamentos_visuais,
			"armaCompatibilidade": Equipamentos.multiplicador_compatibilidade_classe(arma, classe_id),
			"armaDano": maxi(1, int(round(float(arma.get("dano", 5)) * Equipamentos.multiplicador_compatibilidade_classe(arma, classe_id) * Durabilidade.multiplicador_dano(durabilidades, "mao_principal", arma_id)))), "armaDanoBase": int(arma.get("dano", 5)), "armaAtributo": str(arma.get("atributo", "forca")),
			"durabilidadeEquipamentos": durabilidades.duplicate(true), "armaDurabilidade": int(Durabilidade.obter_estado(durabilidades, "mao_principal", arma_id).get("atual", 100)),
			"armaId": arma_id, "maestriaArmas": maestrias_armas, "armaMaestria": maestria_arma,
			"armaCategoria": str(arma.get("categoria", "fisica")), "armaOnePieceId": str(perfil.get("equipamentos", {}).get("mao_principal", "")) if not CatalogoArmasOnePiece.obter(str(perfil.get("equipamentos", {}).get("mao_principal", ""))).is_empty() else "",
			"defendendo": false, "esquivando": false
		},
		"inimigo": {
			"id": str(criatura.get("id", "criatura_desconhecida")),
			"nome": str(criatura.get("nome", "Criatura desconhecida")), "vida": criatura_vida,
			"vidaMaxima": criatura_vida, "mana": maxi(0, int(criatura.get("manaMaxima", 0))),
			"ataque": maxi(1, int(criatura.get("ataque", 5))),
			"poderMagico": maxi(0, int(criatura.get("poderMagico", 0))),
			"defesa": maxi(0, int(criatura.get("defesa", 0))),
			"agilidade": maxi(0, int(criatura.get("agilidade", 0))),
			"rank": str(criatura.get("rank", "E")),
			"ecossistemaId": str(criatura.get("ecossistemaId", "central")),
			"bioma": str(criatura.get("bioma", "")),
			"habitat": str(criatura.get("habitat", "")),
			"partesCorporais": (criatura.get("anatomia", {}).get("partesCorporais", criatura.get("partesCorporais", [])) if criatura.get("anatomia", {}) is Dictionary else criatura.get("partesCorporais", [])).duplicate(true),
			"danoPorParte": {}, "partesDanificadas": [], "partesIntactas": [],
			"elemento": str(criatura.get("elemento", "arcano")),
			"tipoCorpo": str(criatura.get("tipoCorpo", criatura.get("categoriaCorpo", ""))),
			"imagemId": str(criatura.get("imagemId", "")),
			"especieId": str(criatura.get("especieId", criatura.get("id", "criatura"))),
			"identidadeVisual": (criatura.get("identidadeVisual", {}) if criatura.get("identidadeVisual", {}) is Dictionary else {}).duplicate(true),
			"mutacoes": (criatura.get("mutacoes", []) if criatura.get("mutacoes", []) is Array else []).duplicate(true),
			"raridade": str(criatura.get("raridade", "comum")),
			"nivel": maxi(1, int(criatura.get("nivel", 1))),
			"chefe": bool(criatura.get("chefe", false)),
			"chefeMundial": bool(criatura.get("chefeMundial", false)),
			"eventoCelesteExclusivo": str(criatura.get("eventoCelesteExclusivo", "")),
			"faseLunarChefe": 1,
			"lider": bool(criatura.get("lider", false)),
			"porte": str(criatura.get("porte", criatura.get("anatomia", {}).get("porte", "medio") if criatura.get("anatomia", {}) is Dictionary else "medio")),
			"anatomia": (criatura.get("anatomia", {}) if criatura.get("anatomia", {}) is Dictionary else {}).duplicate(true),
			"padroesAtaque": (criatura.get("padroesAtaque", []) if criatura.get("padroesAtaque", []) is Array else []).duplicate(true),
			"turnoAtaqueEspecial": 0,
			"podeVoar": SistemaVooCombate.criatura_tem_voo(criatura),
			"perfilVoo": str(criatura.get("perfilVoo", "")),
			"temperamento": str(criatura.get("temperamento", criatura.get("comportamento", ""))),
			"distanciaJogador": str(criatura.get("distanciaJogador", "media")),
			"estadoVoo": str(criatura.get("estadoVoo", SistemaVooCombate.SOLO)),
			"altitudeCombate": clampf(float(criatura.get("altitudeCombate", 0.0)), 0.0, 1.0),
			"estadoAnatomicoPartes": (criatura.get("estadoAnatomicoPartes", criatura.get("anatomiaPartes", {})) if criatura.get("estadoAnatomicoPartes", criatura.get("anatomiaPartes", {})) is Dictionary else {}).duplicate(true),
			"quedaVisual": (criatura.get("quedaVisual", {}) if criatura.get("quedaVisual", {}) is Dictionary else {}).duplicate(true),
			"defendendo": false, "esquivando": false
		},
		"invocacao": invocacao_estado,
		"modoCompanheiro": "equilibrado",
		"contadorTurnosCompanheiro": 0,
		"cargaCombo": 0,
		"combosExecutados": 0,
		"ordemCompanheiro": "",
		"alvoCompanheiroId": "",
		"periodo": periodo, "multiplicadorExperiencia": (1.5 if preload("res://scripts/sistema_ciclo_noturno.gd").esta_no_periodo_noturno(periodo) else 1.0),
		"experienciaBase": maxi(0, int(criatura.get("experienciaBase", 0))),
		"historico": ["O combate começou contra %s." % str(criatura.get("nome", "uma criatura"))]
	}

## Cria uma batalha contra até dez indivíduos reais de um mesmo grupo selvagem.
## A primeira criatura mantém o campo legado "inimigo" para compatibilidade visual.
static func registrar_acao_extra(estado_original: Dictionary, quantidade: int = 1) -> Dictionary:
	var estado := estado_original.duplicate(true)
	if estado.is_empty() or quantidade <= 0:
		return estado
	if str(estado.get("status", "")) != STATUS_EM_ANDAMENTO or str(estado.get("turno", "")) != "jogador":
		return estado
	estado["acoesExtrasPendentes"] = mini(10, maxi(0, int(estado.get("acoesExtrasPendentes", 0))) + quantidade)
	return estado

static func criar_estado_grupo(perfil: Dictionary, criaturas: Array, contexto_ciclo: Dictionary = {}) -> Dictionary:
	if criaturas.is_empty() or criaturas.size() > 10:
		return {}
	var inimigos_estado: Array = []
	var estado_base: Dictionary = {}
	for criatura in criaturas:
		if not (criatura is Dictionary) or criatura.is_empty():
			continue
		var parcial := criar_estado(perfil, criatura, contexto_ciclo)
		if parcial.is_empty():
			return {}
		if estado_base.is_empty():
			estado_base = parcial
		var inimigo_estado: Dictionary = parcial["inimigo"].duplicate(true)
		inimigo_estado["id"] = str(criatura.get("individuoId", inimigo_estado.get("id", "")))
		inimigo_estado["individuoId"] = str(criatura.get("individuoId", ""))
		inimigo_estado["grupoId"] = str(criatura.get("grupoId", ""))
		inimigo_estado["especieId"] = str(criatura.get("especieId", criatura.get("id", "")))
		inimigo_estado["vida"] = clampi(int(criatura.get("vida", inimigo_estado.get("vidaMaxima", 1))), 1, int(inimigo_estado.get("vidaMaxima", 1)))
		for campo_individual in ["dadosIndividuo", "mutacoes", "formaAtualId", "historicoIndividuo", "identidadeVisual", "anatomia", "partesCorporais", "padroesAtaque", "chefeMundial", "eventoCelesteExclusivo", "faseLunarChefe", "tipoCorpo", "porte", "elemento", "podeVoar", "perfilVoo", "temperamento", "comportamento", "distanciaJogador", "estadoVoo", "altitudeCombate", "estadoAnatomicoPartes", "anatomiaPartes", "quedaVisual"]:
			if criatura.has(campo_individual):
				var valor_individual: Variant = criatura[campo_individual]
				inimigo_estado[campo_individual] = valor_individual.duplicate(true) if valor_individual is Dictionary or valor_individual is Array else valor_individual
		inimigo_estado["lider"] = bool(criatura.get("liderDoGrupo", criatura.get("liderNato", false)))
		inimigos_estado.append(inimigo_estado)
	if inimigos_estado.is_empty() or estado_base.is_empty():
		return {}
	estado_base["inimigos"] = inimigos_estado
	estado_base["alvoSelecionadoId"] = str(inimigos_estado[0].get("id", ""))
	estado_base["inimigo"] = inimigos_estado[0].duplicate(true)
	estado_base["experienciaBase"] = 0
	for criatura in criaturas:
		if criatura is Dictionary:
			estado_base["experienciaBase"] = int(estado_base["experienciaBase"]) + maxi(0, int(criatura.get("experienciaBase", 0)))
	estado_base["historico"] = ["O combate começou contra %d criaturas selvagens." % inimigos_estado.size()]
	return estado_base

## Define a assinatura do combo a partir dos dados gerados da própria criatura.
## Não depende de uma lista fechada de espécies: criaturas novas recebem um estilo coerente.
static func _assinatura_combo_companheiro(invocacao: Dictionary, habilidade: Dictionary = {}) -> Dictionary:
	var especie := str(invocacao.get("especie", invocacao.get("especieId", invocacao.get("familia", "")))).to_lower()
	var corpo := str(invocacao.get("tipoCorpo", invocacao.get("categoriaCorpo", ""))).to_lower()
	var elemento_habilidade := str(habilidade.get("elemento", "")).to_lower()
	var elemento_invocacao := str(invocacao.get("elemento", "")).to_lower()
	var elemento := elemento_invocacao if not elemento_invocacao.is_empty() and elemento_invocacao != "arcano" else elemento_habilidade if not elemento_habilidade.is_empty() else "arcano"
	var estilo := "sincronia"
	var nome := "Investida Sincronizada"
	var descricao := "ataque combinado"
	if (especie.contains("lobo") or especie.contains("canideo") or especie.contains("raposa")) and elemento not in ["fogo", "chama", "lava", "gelo", "neve", "frio", "raio", "eletrico", "eletricidade", "trovao", "agua", "mar", "correnteza", "sombra", "trevas", "abismo"]:
		estilo = "cacada"
		nome = "Caçada em Dupla"
		descricao = "uma caçada coordenada"
	elif especie.contains("serpente") or especie.contains("cobra") or especie.contains("draco"):
		estilo = "constricao"
		nome = "Espiral Constritora"
		descricao = "uma espiral constritora"
	elif (especie.contains("ave") or especie.contains("passaro") or corpo in ["ave", "voador", "alado"]) and elemento not in ["fogo", "chama", "lava", "gelo", "neve", "frio", "raio", "eletrico", "eletricidade", "trovao", "agua", "mar", "correnteza", "sombra", "trevas", "abismo"]:
		estilo = "mergulho"
		nome = "Mergulho Vinculado"
		descricao = "um mergulho combinado"
	elif (especie.contains("golem") or corpo in ["constructo", "quadrupede_pesado"]) and elemento not in ["fogo", "chama", "lava", "gelo", "neve", "frio", "raio", "eletrico", "eletricidade", "trovao", "agua", "mar", "correnteza", "sombra", "trevas", "abismo"]:
		estilo = "impacto"
		nome = "Impacto de Ressonância"
		descricao = "um impacto conjunto"
	elif (especie.contains("limo") or especie.contains("slime") or corpo == "gelatinoso") and elemento not in ["fogo", "chama", "lava", "gelo", "neve", "frio", "raio", "eletrico", "eletricidade", "trovao", "agua", "mar", "correnteza", "sombra", "trevas", "abismo"]:
		estilo = "onda"
		nome = "Onda Convergente"
		descricao = "uma onda convergente"
	elif elemento in ["fogo", "chama", "lava"]:
		estilo = "explosao_elemental"
		nome = "Ruptura Ígnea"
		descricao = "uma ruptura de fogo"
	elif elemento in ["gelo", "neve", "frio"]:
		estilo = "estilhaco"
		nome = "Estilhaço Glacial"
		descricao = "uma descarga glacial"
	elif elemento in ["raio", "eletrico", "eletricidade", "trovao"]:
		estilo = "descarga"
		nome = "Descarga Relampejante"
		descricao = "uma descarga elétrica"
	elif elemento in ["agua", "mar", "correnteza"]:
		estilo = "mare"
		nome = "Maré Vinculada"
		descricao = "uma maré concentrada"
	elif elemento in ["sombra", "trevas", "abismo"]:
		estilo = "abismo"
		nome = "Ruptura do Abismo"
		descricao = "uma ruptura sombria"
	return {"estiloCombo":estilo,"nomeCombo":nome,"descricaoCombo":descricao,"elementoCombo":elemento,"especieCombo":especie}

## Aplica uma condição real ao inimigo quando um combo elemental é concluído.
static func _aplicar_status_combo(alvo: Dictionary, assinatura: Dictionary, dano_combo: int, historico: Array) -> void:
	var elemento := str(assinatura.get("elementoCombo", "")).to_lower()
	var estilo := str(assinatura.get("estiloCombo", ""))
	var status_id := ""
	var nome_status := ""
	var duracao := 2
	var dano_turno := 0
	if estilo == "constricao":
		status_id = "lentidao"
		nome_status = "Lento"
	elif elemento in ["veneno", "toxina", "peçonha"]:
		status_id = "veneno"
		nome_status = "Envenenado"
		dano_turno = maxi(1, int(round(float(dano_combo) * 0.12)))
	elif elemento in ["fogo", "chama", "lava"]:
		status_id = "queimadura"
		nome_status = "Queimando"
		dano_turno = maxi(1, int(round(float(dano_combo) * 0.10)))
	elif elemento in ["gelo", "neve", "frio"]:
		status_id = "lentidao"
		nome_status = "Lento"
	elif elemento in ["raio", "eletrico", "eletricidade", "trovao"]:
		status_id = "atordoamento"
		nome_status = "Atordoado"
		duracao = 1
	elif elemento in ["agua", "mar", "correnteza"]:
		status_id = "lentidao"
		nome_status = "Encharcado e lento"
	elif elemento in ["sombra", "trevas", "abismo"]:
		status_id = "vulnerabilidade"
		nome_status = "Vulnerável"
	elif estilo in ["cacada", "mergulho"]:
		status_id = "sangramento"
		nome_status = "Sangrando"
		dano_turno = maxi(1, int(round(float(dano_combo) * 0.08)))
	if status_id.is_empty():
		return
	var efeitos: Array = alvo.get("efeitosStatus", []) if alvo.get("efeitosStatus", []) is Array else []
	var encontrado := false
	for efeito in efeitos:
		if efeito is Dictionary and str(efeito.get("id", "")) == status_id:
			efeito["turnos"] = maxi(int(efeito.get("turnos", 0)), duracao)
			efeito["danoPorTurno"] = maxi(int(efeito.get("danoPorTurno", 0)), dano_turno)
			encontrado = true
			break
	if not encontrado:
		efeitos.append({"id":status_id,"nome":nome_status,"turnos":duracao,"danoPorTurno":dano_turno})
	alvo["efeitosStatus"] = efeitos
	historico.append("%s ficou %s por causa do combo!" % [alvo.get("nome", "O inimigo"), nome_status.to_lower()])

## Resolve condições no início da resposta inimiga. Retorna true se ela perder a ação.
static func _processar_status_inimigo(alvo: Dictionary, historico: Array, rng: RandomNumberGenerator) -> bool:
	var efeitos: Array = alvo.get("efeitosStatus", []) if alvo.get("efeitosStatus", []) is Array else []
	var restantes: Array = []
	var perdeu_acao := false
	for efeito in efeitos:
		if not efeito is Dictionary:
			continue
		var id := str(efeito.get("id", ""))
		var turnos := int(efeito.get("turnos", 0))
		if turnos <= 0:
			continue
		var dano := maxi(0, int(efeito.get("danoPorTurno", 0)))
		if dano > 0:
			alvo["vida"] = maxi(0, int(alvo.get("vida", 0)) - dano)
			alvo = registrar_impacto_anatomico(alvo, dano, rng, historico)
			historico.append("%s sofreu %d de dano por %s." % [alvo.get("nome", "O inimigo"), dano, str(efeito.get("nome", id)).to_lower()])
		if id == "atordoamento":
			perdeu_acao = true
		turnos -= 1
		if turnos > 0:
			var atualizado: Dictionary = efeito.duplicate(true)
			atualizado["turnos"] = turnos
			restantes.append(atualizado)
	alvo["efeitosStatus"] = restantes
	return perdeu_acao

## A IA do companheiro age no servidor. Ordens pontuais prevalecem sobre o modo automático.
static func _ataque_automatico_invocacao(estado: Dictionary, alvo: Dictionary, historico: Array, rng: RandomNumberGenerator) -> Dictionary:
	var invocacao: Dictionary = estado.get("invocacao", {}).duplicate(true)
	if invocacao.is_empty() or not bool(invocacao.get("ativa", false)) or int(invocacao.get("vida", 0)) <= 0:
		return alvo
	var jogador: Dictionary = estado.get("jogador", {}).duplicate(true)
	var modo := str(estado.get("modoCompanheiro", "equilibrado"))
	var ordem := str(estado.get("ordemCompanheiro", ""))
	var turno_pet := int(estado.get("contadorTurnosCompanheiro", 0)) + 1
	estado["contadorTurnosCompanheiro"] = turno_pet
	var habilidades: Array = invocacao.get("habilidades", []) if invocacao.get("habilidades", []) is Array else []
	var habilidade_escolhida: Dictionary = {}
	var vida_jogador_pct := float(jogador.get("vida", 0)) / float(maxi(1, int(jogador.get("vidaMaxima", 1))))
	if ordem == "proteger" or (ordem.is_empty() and modo == "defensivo"):
		invocacao["protegendoMestre"] = true
		historico.append("%s se posicionou à frente de seu mestre, preparando-se para protegê-lo." % invocacao.get("nome", "O companheiro"))
		estado["ordemCompanheiro"] = ""
	else:
		var carga_combo := int(estado.get("cargaCombo", 0))
		var combo_pronto := carga_combo >= 3
		var pode_usar_habilidade := ordem == "habilidade" or modo == "agressivo" or (modo == "equilibrado" and turno_pet % 2 == 0) or combo_pronto
		if pode_usar_habilidade:
			for habilidade in habilidades:
				if not habilidade is Dictionary:
					continue
				var custo := maxi(0, int(habilidade.get("custoMana", 0)))
				if custo > int(invocacao.get("mana", 0)):
					continue
				var categoria := str(habilidade.get("categoria", "fisica")).to_lower()
				if combo_pronto and categoria in ["suporte", "cura", "defesa", "protecao"]:
					continue
				if categoria in ["suporte", "cura"] and vida_jogador_pct >= 0.70:
					continue
				if categoria in ["defesa", "protecao"] and modo != "defensivo" and ordem != "habilidade":
					continue
				habilidade_escolhida = habilidade.duplicate(true)
				break
		if not habilidade_escolhida.is_empty() and int(alvo.get("vida", 0)) > 0:
			var custo_habilidade := maxi(0, int(habilidade_escolhida.get("custoMana", 0)))
			invocacao["mana"] = maxi(0, int(invocacao.get("mana", 0)) - custo_habilidade)
			var categoria_habilidade := str(habilidade_escolhida.get("categoria", "fisica")).to_lower()
			if categoria_habilidade in ["suporte", "cura"]:
				var cura := mini(int(jogador.get("vidaMaxima", 1)) - int(jogador.get("vida", 0)), maxi(1, int(round(float(jogador.get("vidaMaxima", 1)) * 0.18))))
				jogador["vida"] = mini(int(jogador.get("vidaMaxima", 1)), int(jogador.get("vida", 0)) + cura)
				estado["efeitoHabilidade"] = habilidade_escolhida.duplicate(true)
				estado["efeitoHabilidade"]["tipoEfeito"] = "cura"
				historico.append("%s usou %s e restaurou %d de vida de seu mestre." % [invocacao.get("nome", "O companheiro"), habilidade_escolhida.get("nome", "uma habilidade"), cura])
			elif categoria_habilidade in ["defesa", "protecao"]:
				invocacao["protegendoMestre"] = true
				estado["efeitoHabilidade"] = habilidade_escolhida.duplicate(true)
				estado["efeitoHabilidade"]["tipoEfeito"] = "defesa"
				historico.append("%s usou %s e protegeu seu mestre." % [invocacao.get("nome", "O companheiro"), habilidade_escolhida.get("nome", "uma habilidade")])
			else:
				var nivel_habilidade := maxf(0.5, float(habilidade_escolhida.get("multiplicadorDano", 1.0)))
				var poder_hibrido := float(invocacao.get("ataque", 3)) + float(invocacao.get("poderMagico", 0)) * 0.45 + float(invocacao.get("nivel", 1)) * 1.5
				var dano_bruto := (poder_hibrido * nivel_habilidade) - float(alvo.get("defesa", 0)) * 0.45
				if combo_pronto:
					dano_bruto *= 1.75
				var dano_habilidade := maxi(1, int(round(dano_bruto)))
				alvo["vida"] = maxi(0, int(alvo.get("vida", 0)) - dano_habilidade)
				alvo = registrar_impacto_anatomico(alvo, dano_habilidade, rng, historico)
				_aplicar_dano_barra_quebra(alvo, dano_habilidade, historico)
				estado["efeitoHabilidade"] = habilidade_escolhida.duplicate(true)
				estado["efeitoHabilidade"]["tipoEfeito"] = "combo_companheiro" if combo_pronto else "invocacao"
				if combo_pronto:
					var assinatura := _assinatura_combo_companheiro(invocacao, habilidade_escolhida)
					for chave in assinatura.keys():
						estado["efeitoHabilidade"][chave] = assinatura[chave]
					estado["cargaCombo"] = 0
					estado["combosExecutados"] = int(estado.get("combosExecutados", 0)) + 1
					_aplicar_status_combo(alvo, assinatura, dano_habilidade, historico)
					historico.append("COMBO DE VÍNCULO — %s! %s e seu mestre executaram %s com %s: %s causou %d de dano!" % [assinatura["nomeCombo"], invocacao.get("nome", "O companheiro"), assinatura["descricaoCombo"], habilidade_escolhida.get("nome", "uma habilidade"), alvo.get("nome", "o inimigo"), dano_habilidade])
				else:
					historico.append("%s liberou %s contra %s e causou %d de dano." % [invocacao.get("nome", "O companheiro"), habilidade_escolhida.get("nome", "uma habilidade"), alvo.get("nome", "o inimigo"), dano_habilidade])
		elif int(alvo.get("vida", 0)) > 0:
			var nivel := maxi(1, int(invocacao.get("nivel", 1)))
			var poder := maxi(1, int(invocacao.get("ataque", 3)) + int(nivel / 2))
			var dano_base := maxi(1, poder - int(round(float(alvo.get("defesa", 0)) * 0.5)))
			var dano := maxi(1, int(round(float(dano_base) * (1.6 if combo_pronto else 1.0))))
			alvo["vida"] = maxi(0, int(alvo.get("vida", 0)) - dano)
			alvo = registrar_impacto_anatomico(alvo, dano, rng, historico)
			_aplicar_dano_barra_quebra(alvo, dano, historico)
			if combo_pronto:
				estado["cargaCombo"] = 0
				estado["combosExecutados"] = int(estado.get("combosExecutados", 0)) + 1
				var assinatura := _assinatura_combo_companheiro(invocacao)
				estado["efeitoHabilidade"] = {"nome":assinatura["nomeCombo"],"tipoEfeito":"combo_companheiro"}
				for chave in assinatura.keys():
					estado["efeitoHabilidade"][chave] = assinatura[chave]
				_aplicar_status_combo(alvo, assinatura, dano, historico)
				historico.append("COMBO DE VÍNCULO — %s! %s e seu mestre executaram %s e causaram %d de dano!" % [assinatura["nomeCombo"], invocacao.get("nome", "O companheiro"), assinatura["descricaoCombo"], dano])
			else:
				historico.append("%s atacou por conta própria e causou %d de dano em %s." % [invocacao.get("nome", "O companheiro"), dano, alvo.get("nome", "o inimigo")])
		estado["ordemCompanheiro"] = ""
	estado["jogador"] = jogador
	estado["invocacao"] = invocacao
	return alvo

static func aplicar_comando_companheiro(estado_original: Dictionary, modo: String, ordem: String, alvo_id: String = "") -> Dictionary:
	if estado_original.is_empty() or str(estado_original.get("status", "")) != STATUS_EM_ANDAMENTO:
		return {"ok":false,"erro":"Não existe combate ativo para comandar o companheiro."}
	if not ["agressivo", "defensivo", "equilibrado"].has(modo):
		return {"ok":false,"erro":"Modo de comportamento inválido."}
	if not ["", "atacar", "proteger", "habilidade"].has(ordem):
		return {"ok":false,"erro":"Ordem do companheiro inválida."}
	var estado := estado_original.duplicate(true)
	if estado.get("invocacao", {}).is_empty():
		return {"ok":false,"erro":"Você não possui um companheiro ativo nesta batalha."}
	if not alvo_id.is_empty():
		var alvo_valido := false
		for inimigo in estado.get("inimigos", [estado.get("inimigo", {})]):
			if str(inimigo.get("id", "")) == alvo_id and int(inimigo.get("vida", 0)) > 0:
				alvo_valido = true
				break
		if not alvo_valido and str(estado.get("inimigo", {}).get("id", "")) != alvo_id:
			return {"ok":false,"erro":"O alvo escolhido não está disponível."}
	estado["modoCompanheiro"] = modo
	estado["ordemCompanheiro"] = ordem
	estado["alvoCompanheiroId"] = alvo_id
	var invocacao: Dictionary = estado["invocacao"]
	invocacao["modoComportamento"] = modo
	estado["invocacao"] = invocacao
	return {"ok":true,"estado":estado}

## Executa uma rodada: ação escolhida pelo jogador e resposta da criatura.
## A semente deve ser gerada no servidor e nunca recebida do cliente.

static func executar_rodada(estado_original: Dictionary, acao: String, semente_servidor: int, alvo_selecionado_id: String = "", habilidade_id: String = "", consumivel_efeito: String = "", consumivel_valor: int = 0) -> Dictionary:
	if estado_original.has("inimigos") and estado_original.get("inimigos", []) is Array and not estado_original.get("inimigos", []).is_empty():
		return _executar_rodada_grupo(estado_original, acao, semente_servidor, alvo_selecionado_id, habilidade_id, consumivel_efeito, consumivel_valor)
	if estado_original.is_empty() or str(estado_original.get("status", "")) != STATUS_EM_ANDAMENTO:
		return {"ok":false,"erro":"Não existe combate ativo."}
	if str(estado_original.get("turno", "")) != "jogador":
		return {"ok":false,"erro":"Ainda não é o turno do jogador."}
	if not [ACAO_ATAQUE, ACAO_MAGIA, ACAO_HABILIDADE, ACAO_DEFENDER, ACAO_ESQUIVAR, ACAO_FUGIR, ACAO_SUPREMA, ACAO_SUPREMA_CLASSE, ACAO_SUPREMA_AVANCADA, ACAO_SUPREMA_COMBINADA, ACAO_CONSUMIVEL].has(acao):
		return {"ok":false,"erro":"Ação de combate inválida."}
	var estado := estado_original.duplicate(true)
	var acao_extra_em_uso := bool(estado.get("acaoExtraDisponivel", false))
	estado.erase("acaoExtraDisponivel")
	estado.erase("efeitoHabilidade")
	estado.erase("supremaExecutada")
	estado.erase("supremaClasseExecutada")
	var habilidade_usada: Dictionary = _buscar_habilidade(estado.get("jogador", {}), habilidade_id) if acao == ACAO_HABILIDADE else {}
	if acao == ACAO_HABILIDADE and habilidade_usada.is_empty():
		return {"ok":false,"erro":"Você não possui essa habilidade."}
	var conceder_acao_extra := acao == ACAO_HABILIDADE and bool(habilidade_usada.get("concedeAcaoExtra", false)) and not bool(estado.get("acaoExtraJaConcedida", false))
	var jogador: Dictionary = estado["jogador"]
	var inimigo: Dictionary = estado["inimigo"]
	if not SistemaVooCombate.pode_ser_atingida_por_acao(inimigo, acao, habilidade_usada):
		return {"ok":false,"erro":"A criatura ganhou altitude ou saiu da arena. Use um ataque à distância ou aguarde seu retorno."}
	estado.erase("efeitoAtaqueArma")
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(semente_servidor) + 1
	var historico: Array = estado.get("historico", [])
	var vida_inicio_rodada := int(jogador.get("vida", 0))
	_aplicar_desgaste_arma_acao(jogador, acao, semente_servidor, historico)
	if acao == ACAO_FUGIR and _tentar_fuga(jogador, [inimigo], rng, historico):
		estado["status"] = STATUS_FUGA
		estado["retornoGrupo"] = "aventura_compartilhada"
		estado["fugaSucesso"] = true
		estado["jogador"] = jogador
		estado["inimigo"] = inimigo
		var invocacao_fuga: Dictionary = estado.get("invocacao", {}).duplicate(true)
		if not invocacao_fuga.is_empty():
			invocacao_fuga["ativa"] = false
			estado["invocacao"] = invocacao_fuga
		estado["historico"] = historico.slice(maxi(0, historico.size() - 30))
		return {"ok":true,"estado":estado}
	if acao == ACAO_CONSUMIVEL:
		var resultado_pocao := _aplicar_pocao_ao_jogador(jogador, consumivel_efeito, consumivel_valor, historico)
		if not bool(resultado_pocao.get("ok", false)):
			return resultado_pocao
	elif acao == ACAO_SUPREMA:
		var resultado_suprema := SistemaSupremas.executar(estado.get("suprema", {}), [inimigo], str(inimigo.get("id", "")))
		if not bool(resultado_suprema.get("ok", false)):
			return resultado_suprema
		var inimigos_suprema: Array = registrar_danos_anatomicos(resultado_suprema["inimigos"], resultado_suprema.get("danos", []), rng, historico)
		inimigo = inimigos_suprema[0]
		for dano_suprema in resultado_suprema.get("danos", []):
			if int(dano_suprema.get("dano", 0)) > 0:
				_aplicar_dano_barra_quebra(inimigo, int(dano_suprema.get("dano", 0)), historico)
		estado["suprema"] = resultado_suprema["estadoSuprema"]
		estado["supremaExecutada"] = resultado_suprema["efeitoVisual"].duplicate(true)
		historico.append("%s liberou %s!" % [jogador.get("nome", "Aventureiro"), resultado_suprema["efeitoVisual"].get("nome", "a Suprema")])
		for dano_suprema in resultado_suprema.get("danos", []):
			historico.append("%s recebeu %d de dano da Suprema." % [inimigo.get("nome", "Criatura"), int(dano_suprema.get("dano", 0))])
		if int(inimigo.get("vida", 0)) <= 0:
			estado["status"] = STATUS_VITORIA
			estado["jogador"] = jogador
			estado["inimigo"] = inimigo
			estado["historico"] = historico
			var invocacao_suprema_fim: Dictionary = estado.get("invocacao", {}).duplicate(true)
			if not invocacao_suprema_fim.is_empty():
				invocacao_suprema_fim["ativa"] = false
				estado["invocacao"] = invocacao_suprema_fim
			return {"ok":true,"estado":estado}
	elif ACOES_SUPREMAS_CLASSE.has(acao):
		var resultado_classe := SistemaSupremasClasses.executar(estado.get("supremasClasse", {}), acao, [inimigo], str(inimigo.get("id", "")), estado.get("suprema", {}))
		if not bool(resultado_classe.get("ok", false)):
			return resultado_classe
		var inimigos_suprema_classe: Array = registrar_danos_anatomicos(resultado_classe["inimigos"], resultado_classe.get("danos", []), rng, historico)
		inimigo = inimigos_suprema_classe[0]
		for dano_classe in resultado_classe.get("danos", []):
			if int(dano_classe.get("dano", 0)) > 0:
				_aplicar_dano_barra_quebra(inimigo, int(dano_classe.get("dano", 0)), historico)
		estado["supremasClasse"] = resultado_classe["estadoSupremasClasse"]
		var cura_suprema := int(round(float(jogador.get("vidaMaxima", 1)) * float(resultado_classe.get("curaJogador", 0)) / 100.0))
		jogador["vida"] = mini(int(jogador["vidaMaxima"]), int(jogador["vida"]) + cura_suprema)
		estado["escudoSuprema"] = maxi(int(estado.get("escudoSuprema", 0)), int(round(float(jogador.get("vidaMaxima", 1)) * float(resultado_classe.get("escudoJogador", 0)) / 100.0)))
		if not resultado_classe.get("invocacaoSuprema", {}).is_empty():
			estado["invocacaoSuprema"] = resultado_classe["invocacaoSuprema"].duplicate(true)
		if cura_suprema > 0:
			historico.append("%s restaurou %d pontos de vida com sua Suprema." % [jogador.get("nome", "Aventureiro"), cura_suprema])
		if int(estado.get("escudoSuprema", 0)) > 0:
			historico.append("Uma barreira Suprema protege o aventureiro.")
		if acao == ACAO_SUPREMA_COMBINADA:
			estado["suprema"] = resultado_classe["estadoSupremaArma"]
		estado["supremaClasseExecutada"] = resultado_classe["efeitoVisual"].duplicate(true)
		historico.append("%s liberou %s!" % [jogador.get("nome", "Aventureiro"), resultado_classe["efeitoVisual"].get("nome", "uma Suprema de classe")])
		for dano_classe in resultado_classe.get("danos", []):
			historico.append("%s recebeu %d de dano da Suprema." % [inimigo.get("nome", "Criatura"), int(dano_classe.get("dano", 0))])
		if int(inimigo.get("vida", 0)) <= 0:
			estado["status"] = STATUS_VITORIA
			estado["jogador"] = jogador
			estado["inimigo"] = inimigo
			estado["historico"] = historico
			var invocacao_classe_fim: Dictionary = estado.get("invocacao", {}).duplicate(true)
			if not invocacao_classe_fim.is_empty():
				invocacao_classe_fim["ativa"] = false
				estado["invocacao"] = invocacao_classe_fim
			return {"ok":true,"estado":estado}
	elif acao == ACAO_DEFENDER:
		jogador["defendendo"] = true
		historico.append("%s assumiu uma postura defensiva." % jogador["nome"])
	elif acao == ACAO_ESQUIVAR:
		jogador["esquivando"] = true
		historico.append("%s se preparou para esquivar." % jogador["nome"])
	elif acao == ACAO_FUGIR:
		pass # A tentativa falhou; as criaturas ainda terão a resposta desta rodada.
	else:
		var categoria_habilidade := str(habilidade_usada.get("categoria", "")) if acao == ACAO_HABILIDADE else ""
		if categoria_habilidade == "suporte":
			var custo_suporte := int(habilidade_usada.get("custoMana", 0))
			if int(jogador["mana"]) < custo_suporte:
				return {"ok":false,"erro":"Mana insuficiente para usar essa habilidade."}
			var cura := mini(int(jogador["vidaMaxima"]) - int(jogador["vida"]), maxi(0, int(round(float(jogador["vidaMaxima"]) * 0.20)) + int(jogador["espirito"])))
			jogador["mana"] = int(jogador["mana"]) - custo_suporte
			jogador["vida"] = mini(int(jogador["vidaMaxima"]), int(jogador["vida"]) + cura)
			estado["efeitoHabilidade"] = habilidade_usada.duplicate(true)
			estado["efeitoHabilidade"]["tipoEfeito"] = "cura"
			historico.append("%s restaurou %d pontos de vida com %s." % [jogador["nome"], cura, habilidade_usada.get("nome", "uma habilidade")])
		elif categoria_habilidade == "defesa":
			var custo_defesa := int(habilidade_usada.get("custoMana", 0))
			if int(jogador["mana"]) < custo_defesa:
				return {"ok":false,"erro":"Mana insuficiente para usar essa habilidade."}
			jogador["mana"] = int(jogador["mana"]) - custo_defesa
			jogador["defendendo"] = true
			estado["efeitoHabilidade"] = habilidade_usada.duplicate(true)
			estado["efeitoHabilidade"]["tipoEfeito"] = "defesa"
			historico.append("%s ergueu %s e reforçou sua defesa." % [jogador["nome"], habilidade_usada.get("nome", "uma barreira")])
		elif categoria_habilidade == "invocacao":
			var custo_invocacao := int(habilidade_usada.get("custoMana", 5))
			var invocacao: Dictionary = estado.get("invocacao", {})
			if bool(estado.get("habilidadeInvocacaoUsada", false)):
				return {"ok":false,"erro":"Sua invocação já recebeu esse comando nesta batalha."}
			if invocacao.is_empty() or str(habilidade_usada.get("invocacaoId", "")) != str(invocacao.get("id", "")):
				return {"ok":false,"erro":"Sua invocação vinculada não está disponível."}
			if int(jogador["mana"]) < custo_invocacao:
				return {"ok":false,"erro":"Mana insuficiente para comandar sua criatura."}
			jogador["mana"] = int(jogador["mana"]) - custo_invocacao
			estado["habilidadeInvocacaoUsada"] = true
			invocacao["ativa"] = true
			estado["invocacao"] = invocacao
			estado["modoCompanheiro"] = "agressivo"
			estado["ordemCompanheiro"] = "habilidade"
			estado["efeitoHabilidade"] = habilidade_usada.duplicate(true)
			estado["efeitoHabilidade"]["tipoEfeito"] = "invocacao"
			historico.append("%s comandou %s a liberar uma habilidade especial por %d PM." % [jogador["nome"], invocacao.get("nome", "sua criatura"), custo_invocacao])
		else:
			var magico := acao == ACAO_MAGIA or (acao == ACAO_HABILIDADE and str(habilidade_usada.get("categoria", "magica")) != "fisica")
			var custo_mana := int(habilidade_usada.get("custoMana", 0)) if acao == ACAO_HABILIDADE else 8
			if magico and int(jogador["mana"]) < custo_mana:
				return {"ok":false,"erro":"Mana insuficiente para usar essa habilidade."}
			if magico:
				jogador["mana"] = int(jogador["mana"]) - custo_mana
			var atributo := "inteligencia" if magico else str(jogador["armaAtributo"])
			var poder := int(jogador.get(atributo, jogador["forca"]))
			var dano_base := int(jogador["armaDano"]) + int(round(float(poder) * 0.8))
			if magico:
				dano_base += int(round(float(jogador["espirito"]) * 0.35))
			if acao == ACAO_HABILIDADE:
				var multiplicador := float(habilidade_usada.get("multiplicadorDano", 1.0))
				if categoria_habilidade == "invocacao":
					multiplicador = maxf(multiplicador, 1.15)
				dano_base = maxi(1, int(round(float(dano_base) * multiplicador)))
				estado["efeitoHabilidade"] = habilidade_usada.duplicate(true)
				if categoria_habilidade == "invocacao":
					estado["efeitoHabilidade"]["tipoEfeito"] = "invocacao"
			if not magico:
				dano_base = SistemaMaestriaArmas.aplicar_bonus_dano(dano_base, int(jogador.get("armaMaestria", {}).get("nivel", 1)))
			var resultado_dano := _calcular_dano(dano_base, int(inimigo["defesa"]), int(inimigo["agilidade"]), int(jogador["agilidade"]), rng)
			if bool(resultado_dano["esquivou"]):
				historico.append("%s evitou o ataque!" % inimigo["nome"])
			else:
				inimigo["vida"] = maxi(0, int(inimigo["vida"]) - int(resultado_dano["dano"]))
				inimigo = registrar_impacto_anatomico(inimigo, int(resultado_dano["dano"]), rng, historico)
				_aplicar_dano_barra_quebra(inimigo, int(resultado_dano["dano"]), historico)
				if acao == ACAO_ATAQUE:
					var progresso_maestria := SistemaMaestriaArmas.registrar_acerto(jogador.get("maestriaArmas", {}), str(jogador.get("armaId", "")))
					jogador["maestriaArmas"] = progresso_maestria["maestrias"]
					jogador["armaMaestria"] = SistemaMaestriaArmas.progresso(jogador["maestriaArmas"], str(jogador.get("armaId", "")))
					estado["maestriaArmasAtualizada"] = jogador["maestriaArmas"].duplicate(true)
					estado["armaMaestria"] = jogador["armaMaestria"].duplicate(true)
					estado["maestriaSubiuNivel"] = bool(progresso_maestria.get("subiuNivel", false))
					var efeito_arma := _obter_efeito_ataque_arma(str(jogador.get("armaId", "")), jogador.get("armaMaestria", {}))
					if not efeito_arma.is_empty():
						var sequencia_efeito := int(estado.get("sequenciaEfeitoAtaqueArma", 0)) + 1
						estado["sequenciaEfeitoAtaqueArma"] = sequencia_efeito
						efeito_arma["eventoId"] = sequencia_efeito
						estado["efeitoAtaqueArma"] = efeito_arma
				if bool(estado.get("invocacao", {}).get("ativa", false)):
					estado["cargaCombo"] = mini(3, int(estado.get("cargaCombo", 0)) + 1)
				var texto_critico := " CRÍTICO!" if bool(resultado_dano["critico"]) else ""
				historico.append("%s causou %d de dano em %s.%s" % [jogador["nome"], resultado_dano["dano"], inimigo["nome"], texto_critico])
				if acao == ACAO_HABILIDADE:
					historico.append("%s liberou %s, afinidade %s." % [jogador["nome"], habilidade_usada.get("nome", "habilidade"), habilidade_usada.get("elemento", "arcano")])
			if int(inimigo["vida"]) <= 0:
				estado["status"] = STATUS_VITORIA
				historico.append("%s foi derrotado." % inimigo["nome"])
				estado["jogador"] = jogador
				estado["inimigo"] = inimigo
				estado["historico"] = historico
				var invocacao_fim_ataque: Dictionary = estado.get("invocacao", {})
				invocacao_fim_ataque["ativa"] = false
				estado["invocacao"] = invocacao_fim_ataque
				return {"ok":true,"estado":estado}
	if bool(estado.get("invocacao", {}).get("ativa", false)):
		inimigo = _ataque_automatico_invocacao(estado, inimigo, historico, rng)
		jogador = estado.get("jogador", jogador)
		if int(inimigo["vida"]) <= 0:
			estado["status"] = STATUS_VITORIA
			historico.append("%s foi derrotado." % inimigo["nome"])
			estado["jogador"] = jogador
			estado["inimigo"] = inimigo
			estado["historico"] = historico
			var invocacao_final: Dictionary = estado.get("invocacao", {})
			invocacao_final["ativa"] = false
			estado["invocacao"] = invocacao_final
			return {"ok":true,"estado":estado}
	if conceder_acao_extra and int(inimigo.get("vida", 0)) > 0:
		estado["acaoExtraDisponivel"] = true
		estado["acaoExtraJaConcedida"] = true
		historico.append("Ação adicional concedida! Você pode agir novamente antes dos monstros.")
		estado["turno"] = "jogador"
		estado["jogador"] = jogador
		estado["inimigo"] = inimigo
		estado["historico"] = historico.slice(maxi(0, historico.size() - 30))
		return {"ok":true,"estado":estado}
	var inimigo_perdeu_acao := _processar_status_inimigo(inimigo, historico, rng)
	if int(inimigo.get("vida", 0)) <= 0:
		estado["status"] = STATUS_VITORIA
		historico.append("%s foi derrotado pelos efeitos do combo." % inimigo.get("nome", "O inimigo"))
		estado["jogador"] = jogador
		estado["inimigo"] = inimigo
		estado["historico"] = historico
		var invocacao_por_status: Dictionary = estado.get("invocacao", {})
		invocacao_por_status["ativa"] = false
		estado["invocacao"] = invocacao_por_status
		return {"ok":true,"estado":estado}
	var inimigo_magico := int(inimigo["poderMagico"]) > int(inimigo["ataque"]) and int(inimigo["mana"]) >= 5
	var ataque_inimigo := int(inimigo["poderMagico"]) if inimigo_magico else int(inimigo["ataque"])
	ataque_inimigo = maxi(1, int(round(float(ataque_inimigo) * IntegridadeAnatomica.multiplicador_ataque(inimigo))))
	var agilidade_inimigo_efetiva := maxi(0, int(round(float(inimigo.get("agilidade", 0)) * IntegridadeAnatomica.multiplicador_agilidade(inimigo))))
	if not inimigo_perdeu_acao:
		registrar_tendencia_jogador(inimigo, acao)
	var especial := _obter_ataque_especial_para_impacto(inimigo, historico)
	if not inimigo_perdeu_acao:
		_registrar_ataque_especial_executado(estado, inimigo, especial)
	if inimigo_perdeu_acao:
		historico.append("%s perdeu a vez, atordoado pelo combo!" % inimigo.get("nome", "O inimigo"))
	elif bool(especial.get("preparando", false)):
		inimigo["ataqueEspecialPreparando"] = especial.duplicate(true) if especial.has("barraQuebraMaxima") else _iniciar_barra_quebra(especial, inimigo)
		if bool(especial.get("permiteQuebra", false)):
			historico.append("%s prepara %s! Ataque enquanto a barra de ruptura estiver ativa." % [inimigo["nome"], especial.get("nome", "um ataque especial")])
		else:
			historico.append("%s prepara %s! Este golpe não possui barra de ruptura." % [inimigo["nome"], especial.get("nome", "um ataque especial")])
	elif bool(especial.get("interrompido", false)):
		pass # A ruptura já consumiu a ação da criatura neste turno.
	elif especial.has("acaoAerea"):
		# Decolagem e reposicionamento aéreo consomem a ação da criatura, sem golpe gratuito.
		historico.append("%s altera sua posição no ar." % inimigo.get("nome", "A criatura"))
	else:
		ataque_inimigo = maxi(1, int(round(float(ataque_inimigo) * float(especial.get("multiplicador", 1.0)))))
		var protecao_pet := bool(estado.get("invocacao", {}).get("protegendoMestre", false))
		var defesa_alvo := int(round(float(jogador["defesa"]) * (0.5 if bool(jogador["defendendo"]) else 1.0)))
		var esquiva_bonus := 0.35 if bool(jogador["esquivando"]) else 0.0
		var resultado_inimigo := _calcular_dano(ataque_inimigo, defesa_alvo, int(jogador["agilidade"]), agilidade_inimigo_efetiva, rng, esquiva_bonus)
		if protecao_pet:
			resultado_inimigo["dano"] = int(round(float(resultado_inimigo["dano"]) * 0.70))
			var invocacao_protetora: Dictionary = estado.get("invocacao", {})
			invocacao_protetora["protegendoMestre"] = false
			estado["invocacao"] = invocacao_protetora
			historico.append("O companheiro interceptou parte do golpe e reduziu o dano recebido.")
		if inimigo_magico:
			inimigo["mana"] = int(inimigo["mana"]) - 5
		if bool(resultado_inimigo["esquivou"]):
			historico.append("%s esquivou do ataque de %s." % [jogador["nome"], inimigo["nome"]])
		else:
			var escudo_suprema_atual := maxi(0, int(estado.get("escudoSuprema", 0)))
			var dano_apos_escudo := int(resultado_inimigo["dano"])
			if escudo_suprema_atual > 0:
				var dano_absorvido := mini(escudo_suprema_atual, dano_apos_escudo)
				estado["escudoSuprema"] = escudo_suprema_atual - dano_absorvido
				dano_apos_escudo -= dano_absorvido
				historico.append("A barreira Suprema absorveu %d de dano." % dano_absorvido)
			jogador["vida"] = maxi(0, int(jogador["vida"]) - dano_apos_escudo)
			historico.append("%s recebeu %d de dano." % [jogador["nome"], resultado_inimigo["dano"]])
	jogador["defendendo"] = false
	jogador["esquivando"] = false
	if int(jogador["vida"]) <= 0:
		estado["status"] = STATUS_DERROTA
		historico.append("%s foi derrotado." % jogador["nome"])
	if acao != ACAO_SUPREMA and not ACOES_SUPREMAS_CLASSE.has(acao) and not estado.get("suprema", {}).is_empty():
		var suprema_atualizada: Dictionary = estado["suprema"].duplicate(true)
		var extras_pendentes := maxi(0, int(estado.get("acoesExtrasPendentes", 0)))
		if extras_pendentes > 0 or acao_extra_em_uso:
			suprema_atualizada = SistemaSupremas.carregar_por_acao(suprema_atualizada)
		if extras_pendentes > 0:
			estado["acoesExtrasPendentes"] = extras_pendentes - 1
		suprema_atualizada = SistemaSupremas.carregar_por_turno(suprema_atualizada)
		estado["suprema"] = suprema_atualizada
	if not ACOES_SUPREMAS_CLASSE.has(acao) and not estado.get("supremasClasse", {}).is_empty():
		estado["supremasClasse"] = SistemaSupremasClasses.carregar_por_turno(estado["supremasClasse"])
	estado["turno"] = "jogador"
	if acao_extra_em_uso:
		estado["acaoExtraJaConcedida"] = false
	_aplicar_desgaste_defesa_recebido(jogador, acao, maxi(0, vida_inicio_rodada - int(jogador.get("vida", 0))), semente_servidor, historico)
	estado["jogador"] = jogador
	estado["inimigo"] = inimigo
	estado["historico"] = historico.slice(maxi(0, historico.size() - 30))
	return {"ok":true,"estado":estado}

## Resolve uma rodada contra até dez inimigos; cada sobrevivente pode responder.
static func _executar_rodada_grupo(estado_original: Dictionary, acao: String, semente_servidor: int, alvo_solicitado_id: String = "", habilidade_id: String = "", consumivel_efeito: String = "", consumivel_valor: int = 0) -> Dictionary:
	if str(estado_original.get("status", "")) != STATUS_EM_ANDAMENTO or str(estado_original.get("turno", "")) != "jogador":
		return {"ok":false,"erro":"Não existe turno de combate válido."}
	if not [ACAO_ATAQUE, ACAO_MAGIA, ACAO_HABILIDADE, ACAO_DEFENDER, ACAO_ESQUIVAR, ACAO_FUGIR, ACAO_SUPREMA, ACAO_SUPREMA_CLASSE, ACAO_SUPREMA_AVANCADA, ACAO_SUPREMA_COMBINADA, ACAO_CONSUMIVEL].has(acao):
		return {"ok":false,"erro":"Ação de combate inválida."}
	var estado := estado_original.duplicate(true)
	var acao_extra_em_uso := bool(estado.get("acaoExtraDisponivel", false))
	estado.erase("acaoExtraDisponivel")
	estado.erase("efeitoHabilidade")
	estado.erase("supremaExecutada")
	estado.erase("supremaClasseExecutada")
	var habilidade_usada: Dictionary = _buscar_habilidade(estado.get("jogador", {}), habilidade_id) if acao == ACAO_HABILIDADE else {}
	if acao == ACAO_HABILIDADE and habilidade_usada.is_empty():
		return {"ok":false,"erro":"Você não possui essa habilidade."}
	var conceder_acao_extra := acao == ACAO_HABILIDADE and bool(habilidade_usada.get("concedeAcaoExtra", false)) and not bool(estado.get("acaoExtraJaConcedida", false))
	var inimigos: Array = estado.get("inimigos", []).duplicate(true)
	var jogador: Dictionary = estado.get("jogador", {}).duplicate(true)
	estado.erase("efeitoAtaqueArma")
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(semente_servidor) + 1
	var historico: Array = estado.get("historico", []).duplicate()
	var vida_inicio_rodada := int(jogador.get("vida", 0))
	_aplicar_desgaste_arma_acao(jogador, acao, semente_servidor, historico)
	var alvo_id := alvo_solicitado_id if not alvo_solicitado_id.is_empty() else str(estado.get("alvoSelecionadoId", ""))
	var indice_alvo := -1
	for i in range(inimigos.size()):
		if int(inimigos[i].get("vida", 0)) > 0 and (alvo_id.is_empty() or str(inimigos[i].get("id", "")) == alvo_id):
			indice_alvo = i
			break
	if not alvo_solicitado_id.is_empty() and indice_alvo < 0:
		return {"ok":false,"erro":"O alvo selecionado não está mais disponível."}
	if indice_alvo < 0:
		for i in range(inimigos.size()):
			if int(inimigos[i].get("vida", 0)) > 0:
				indice_alvo = i
				break
	if indice_alvo < 0:
		return {"ok":false,"erro":"Não há inimigos vivos neste combate."}
	estado["alvoSelecionadoId"] = str(inimigos[indice_alvo].get("id", ""))
	if not SistemaVooCombate.pode_ser_atingida_por_acao(inimigos[indice_alvo], acao, habilidade_usada):
		return {"ok":false,"erro":"A criatura ganhou altitude ou saiu da arena. Use um ataque à distância ou aguarde seu retorno."}
	if acao == ACAO_FUGIR and _tentar_fuga(jogador, inimigos, rng, historico):
		estado["status"] = STATUS_FUGA
		estado["retornoGrupo"] = "aventura_compartilhada"
		estado["fugaSucesso"] = true
		estado["inimigos"] = inimigos
		estado["inimigo"] = inimigos[indice_alvo].duplicate(true)
		estado["jogador"] = jogador
		var invocacao_fuga: Dictionary = estado.get("invocacao", {}).duplicate(true)
		if not invocacao_fuga.is_empty():
			invocacao_fuga["ativa"] = false
			estado["invocacao"] = invocacao_fuga
		estado["historico"] = historico.slice(maxi(0, historico.size() - 30))
		return {"ok":true,"estado":estado}
	if acao == ACAO_CONSUMIVEL:
		var resultado_pocao_grupo := _aplicar_pocao_ao_jogador(jogador, consumivel_efeito, consumivel_valor, historico)
		if not bool(resultado_pocao_grupo.get("ok", false)):
			return resultado_pocao_grupo
	elif acao == ACAO_SUPREMA:
		var resultado_suprema_grupo := SistemaSupremas.executar(estado.get("suprema", {}), inimigos, alvo_id)
		if not bool(resultado_suprema_grupo.get("ok", false)):
			return resultado_suprema_grupo
		inimigos = registrar_danos_anatomicos(resultado_suprema_grupo["inimigos"], resultado_suprema_grupo.get("danos", []), rng, historico)
		for dano_suprema_grupo in resultado_suprema_grupo.get("danos", []):
			if int(dano_suprema_grupo.get("dano", 0)) <= 0:
				continue
			for indice_quebra in range(inimigos.size()):
				if str(inimigos[indice_quebra].get("id", "")) == str(dano_suprema_grupo.get("id", "")):
					var alvo_quebra: Dictionary = inimigos[indice_quebra]
					_aplicar_dano_barra_quebra(alvo_quebra, int(dano_suprema_grupo.get("dano", 0)), historico)
					inimigos[indice_quebra] = alvo_quebra
					break
		estado["suprema"] = resultado_suprema_grupo["estadoSuprema"]
		estado["supremaExecutada"] = resultado_suprema_grupo["efeitoVisual"].duplicate(true)
		historico.append("%s liberou %s!" % [jogador.get("nome", "Aventureiro"), resultado_suprema_grupo["efeitoVisual"].get("nome", "a Suprema")])
		for dano_suprema_grupo in resultado_suprema_grupo.get("danos", []):
			var nome_alvo_suprema := "Criatura"
			for inimigo_suprema in inimigos:
				if str(inimigo_suprema.get("id", "")) == str(dano_suprema_grupo.get("id", "")):
					nome_alvo_suprema = str(inimigo_suprema.get("nome", "Criatura"))
					break
			historico.append("%s recebeu %d de dano da Suprema." % [nome_alvo_suprema, int(dano_suprema_grupo.get("dano", 0))])
	elif ACOES_SUPREMAS_CLASSE.has(acao):
		var resultado_classe_grupo := SistemaSupremasClasses.executar(estado.get("supremasClasse", {}), acao, inimigos, alvo_id, estado.get("suprema", {}))
		if not bool(resultado_classe_grupo.get("ok", false)):
			return resultado_classe_grupo
		inimigos = registrar_danos_anatomicos(resultado_classe_grupo["inimigos"], resultado_classe_grupo.get("danos", []), rng, historico)
		for dano_classe_grupo in resultado_classe_grupo.get("danos", []):
			if int(dano_classe_grupo.get("dano", 0)) <= 0:
				continue
			for indice_quebra_classe in range(inimigos.size()):
				if str(inimigos[indice_quebra_classe].get("id", "")) == str(dano_classe_grupo.get("id", "")):
					var alvo_quebra_classe: Dictionary = inimigos[indice_quebra_classe]
					_aplicar_dano_barra_quebra(alvo_quebra_classe, int(dano_classe_grupo.get("dano", 0)), historico)
					inimigos[indice_quebra_classe] = alvo_quebra_classe
					break
		estado["supremasClasse"] = resultado_classe_grupo["estadoSupremasClasse"]
		var cura_suprema_grupo := int(round(float(jogador.get("vidaMaxima", 1)) * float(resultado_classe_grupo.get("curaJogador", 0)) / 100.0))
		jogador["vida"] = mini(int(jogador["vidaMaxima"]), int(jogador["vida"]) + cura_suprema_grupo)
		estado["escudoSuprema"] = maxi(int(estado.get("escudoSuprema", 0)), int(round(float(jogador.get("vidaMaxima", 1)) * float(resultado_classe_grupo.get("escudoJogador", 0)) / 100.0)))
		if not resultado_classe_grupo.get("invocacaoSuprema", {}).is_empty():
			estado["invocacaoSuprema"] = resultado_classe_grupo["invocacaoSuprema"].duplicate(true)
		if cura_suprema_grupo > 0:
			historico.append("%s restaurou %d pontos de vida com sua Suprema." % [jogador.get("nome", "Aventureiro"), cura_suprema_grupo])
		if int(estado.get("escudoSuprema", 0)) > 0:
			historico.append("Uma barreira Suprema protege o aventureiro.")
		if acao == ACAO_SUPREMA_COMBINADA:
			estado["suprema"] = resultado_classe_grupo["estadoSupremaArma"]
		estado["supremaClasseExecutada"] = resultado_classe_grupo["efeitoVisual"].duplicate(true)
		historico.append("%s liberou %s!" % [jogador.get("nome", "Aventureiro"), resultado_classe_grupo["efeitoVisual"].get("nome", "uma Suprema de classe")])
		for dano_classe_grupo in resultado_classe_grupo.get("danos", []):
			var nome_alvo_classe := "Criatura"
			for inimigo_classe in inimigos:
				if str(inimigo_classe.get("id", "")) == str(dano_classe_grupo.get("id", "")):
					nome_alvo_classe = str(inimigo_classe.get("nome", "Criatura"))
					break
			historico.append("%s recebeu %d de dano da Suprema." % [nome_alvo_classe, int(dano_classe_grupo.get("dano", 0))])
	elif acao == ACAO_DEFENDER:
		jogador["defendendo"] = true
		historico.append("%s assumiu uma postura defensiva." % jogador["nome"])
	elif acao == ACAO_ESQUIVAR:
		jogador["esquivando"] = true
		historico.append("%s se preparou para esquivar." % jogador["nome"])
	elif acao == ACAO_FUGIR:
		pass # A tentativa falhou; as criaturas ainda terão a resposta desta rodada.
	else:
		var categoria_habilidade := str(habilidade_usada.get("categoria", "")) if acao == ACAO_HABILIDADE else ""
		if categoria_habilidade == "suporte":
			var custo_suporte := int(habilidade_usada.get("custoMana", 0))
			if int(jogador["mana"]) < custo_suporte:
				return {"ok":false,"erro":"Mana insuficiente para usar essa habilidade."}
			var cura := mini(int(jogador["vidaMaxima"]) - int(jogador["vida"]), maxi(0, int(round(float(jogador["vidaMaxima"]) * 0.20)) + int(jogador["espirito"])))
			jogador["mana"] = int(jogador["mana"]) - custo_suporte
			jogador["vida"] = mini(int(jogador["vidaMaxima"]), int(jogador["vida"]) + cura)
			estado["efeitoHabilidade"] = habilidade_usada.duplicate(true)
			estado["efeitoHabilidade"]["tipoEfeito"] = "cura"
			historico.append("%s restaurou %d pontos de vida com %s." % [jogador["nome"], cura, habilidade_usada.get("nome", "uma habilidade")])
		elif categoria_habilidade == "defesa":
			var custo_defesa := int(habilidade_usada.get("custoMana", 0))
			if int(jogador["mana"]) < custo_defesa:
				return {"ok":false,"erro":"Mana insuficiente para usar essa habilidade."}
			jogador["mana"] = int(jogador["mana"]) - custo_defesa
			jogador["defendendo"] = true
			estado["efeitoHabilidade"] = habilidade_usada.duplicate(true)
			estado["efeitoHabilidade"]["tipoEfeito"] = "defesa"
			historico.append("%s ergueu %s e reforçou sua defesa." % [jogador["nome"], habilidade_usada.get("nome", "uma barreira")])
		elif categoria_habilidade == "invocacao":
			var custo_invocacao := int(habilidade_usada.get("custoMana", 5))
			var invocacao: Dictionary = estado.get("invocacao", {})
			if invocacao.is_empty() or str(habilidade_usada.get("invocacaoId", "")) != str(invocacao.get("id", "")):
				return {"ok":false,"erro":"Sua invocação vinculada não está disponível."}
			if int(jogador["mana"]) < custo_invocacao:
				return {"ok":false,"erro":"Mana insuficiente para comandar sua criatura."}
			jogador["mana"] = int(jogador["mana"]) - custo_invocacao
			invocacao["ativa"] = true
			estado["invocacao"] = invocacao
			estado["modoCompanheiro"] = "agressivo"
			estado["ordemCompanheiro"] = "habilidade"
			estado["efeitoHabilidade"] = habilidade_usada.duplicate(true)
			estado["efeitoHabilidade"]["tipoEfeito"] = "invocacao"
			historico.append("%s comandou %s a liberar uma habilidade especial por %d PM." % [jogador["nome"], invocacao.get("nome", "sua criatura"), custo_invocacao])
		else:
			var magico := acao == ACAO_MAGIA or (acao == ACAO_HABILIDADE and str(habilidade_usada.get("categoria", "magica")) != "fisica")
			var custo_mana := int(habilidade_usada.get("custoMana", 0)) if acao == ACAO_HABILIDADE else 8
			if magico and int(jogador["mana"]) < custo_mana:
				return {"ok":false,"erro":"Mana insuficiente para usar essa habilidade."}
			if magico:
				jogador["mana"] = int(jogador["mana"]) - custo_mana
			var alvo: Dictionary = inimigos[indice_alvo]
			var atributo := "inteligencia" if magico else str(jogador["armaAtributo"])
			var poder := int(jogador.get(atributo, jogador["forca"]))
			var dano_base := int(jogador["armaDano"]) + int(round(float(poder) * 0.8))
			if magico:
				dano_base += int(round(float(jogador["espirito"]) * 0.35))
			if acao == ACAO_HABILIDADE:
				var multiplicador := float(habilidade_usada.get("multiplicadorDano", 1.0))
				if categoria_habilidade == "invocacao":
					multiplicador = maxf(multiplicador, 1.15)
				dano_base = maxi(1, int(round(float(dano_base) * multiplicador)))
				estado["efeitoHabilidade"] = habilidade_usada.duplicate(true)
				if categoria_habilidade == "invocacao":
					estado["efeitoHabilidade"]["tipoEfeito"] = "invocacao"
			if not magico:
				dano_base = SistemaMaestriaArmas.aplicar_bonus_dano(dano_base, int(jogador.get("armaMaestria", {}).get("nivel", 1)))
			var dano := _calcular_dano(dano_base, int(alvo["defesa"]), int(alvo["agilidade"]), int(jogador["agilidade"]), rng)
			if bool(dano["esquivou"]):
				historico.append("%s evitou o ataque!" % alvo["nome"])
			else:
				alvo["vida"] = maxi(0, int(alvo["vida"]) - int(dano["dano"]))
				alvo = registrar_impacto_anatomico(alvo, int(dano["dano"]), rng, historico)
				_aplicar_dano_barra_quebra(alvo, int(dano["dano"]), historico)
				if acao == ACAO_ATAQUE:
					var progresso_maestria := SistemaMaestriaArmas.registrar_acerto(jogador.get("maestriaArmas", {}), str(jogador.get("armaId", "")))
					jogador["maestriaArmas"] = progresso_maestria["maestrias"]
					jogador["armaMaestria"] = SistemaMaestriaArmas.progresso(jogador["maestriaArmas"], str(jogador.get("armaId", "")))
					estado["maestriaArmasAtualizada"] = jogador["maestriaArmas"].duplicate(true)
					estado["armaMaestria"] = jogador["armaMaestria"].duplicate(true)
					estado["maestriaSubiuNivel"] = bool(progresso_maestria.get("subiuNivel", false))
					var efeito_arma := _obter_efeito_ataque_arma(str(jogador.get("armaId", "")), jogador.get("armaMaestria", {}))
					if not efeito_arma.is_empty():
						var sequencia_efeito := int(estado.get("sequenciaEfeitoAtaqueArma", 0)) + 1
						estado["sequenciaEfeitoAtaqueArma"] = sequencia_efeito
						efeito_arma["eventoId"] = sequencia_efeito
						estado["efeitoAtaqueArma"] = efeito_arma
				if bool(estado.get("invocacao", {}).get("ativa", false)):
					estado["cargaCombo"] = mini(3, int(estado.get("cargaCombo", 0)) + 1)
				var critico := " CRÍTICO!" if bool(dano["critico"]) else ""
				historico.append("%s causou %d de dano em %s.%s" % [jogador["nome"], dano["dano"], alvo["nome"], critico])
				if acao == ACAO_HABILIDADE:
					historico.append("%s liberou %s, afinidade %s." % [jogador["nome"], habilidade_usada.get("nome", "habilidade"), habilidade_usada.get("elemento", "arcano")])
			if int(alvo["vida"]) <= 0:
				historico.append("%s foi derrotado." % alvo["nome"])
			inimigos[indice_alvo] = alvo
	if bool(estado.get("invocacao", {}).get("ativa", false)):
		var indice_alvo_pet := indice_alvo
		var alvo_pet_id := str(estado.get("alvoCompanheiroId", ""))
		if not alvo_pet_id.is_empty():
			for indice_escolhido in range(inimigos.size()):
				if str(inimigos[indice_escolhido].get("id", "")) == alvo_pet_id and int(inimigos[indice_escolhido].get("vida", 0)) > 0:
					indice_alvo_pet = indice_escolhido
					break
		if int(inimigos[indice_alvo_pet].get("vida", 0)) <= 0:
			for indice_pet in range(inimigos.size()):
				if int(inimigos[indice_pet].get("vida", 0)) > 0:
					indice_alvo_pet = indice_pet
					break
		if int(inimigos[indice_alvo_pet].get("vida", 0)) > 0:
			var alvo_invocacao: Dictionary = inimigos[indice_alvo_pet]
			alvo_invocacao = _ataque_automatico_invocacao(estado, alvo_invocacao, historico, rng)
			inimigos[indice_alvo_pet] = alvo_invocacao
			estado["alvoCompanheiroId"] = ""
			jogador = estado.get("jogador", jogador)

	var vivos := 0
	for inimigo in inimigos:
		if int(inimigo.get("vida", 0)) > 0:
			vivos += 1
	if conceder_acao_extra and vivos > 0:
		estado["acaoExtraDisponivel"] = true
		estado["acaoExtraJaConcedida"] = true
		historico.append("Ação adicional concedida! Você pode agir novamente antes dos monstros.")
		estado["inimigos"] = inimigos
		estado["turno"] = "jogador"
		for inimigo_vivo in inimigos:
			if int(inimigo_vivo.get("vida", 0)) > 0:
				# Se a ação que concedeu o turno extra derrotou o alvo atual,
				# sincroniza também o identificador selecionado para a próxima ação.
				estado["alvoSelecionadoId"] = str(inimigo_vivo.get("id", ""))
				estado["inimigo"] = inimigo_vivo.duplicate(true)
				break
		estado["jogador"] = jogador
		estado["historico"] = historico.slice(maxi(0, historico.size() - 30))
		return {"ok":true,"estado":estado}
	if acao != ACAO_SUPREMA and not estado.get("suprema", {}).is_empty():
		var suprema_atualizada: Dictionary = estado["suprema"].duplicate(true)
		var extras_pendentes := maxi(0, int(estado.get("acoesExtrasPendentes", 0)))
		if extras_pendentes > 0 or acao_extra_em_uso:
			suprema_atualizada = SistemaSupremas.carregar_por_acao(suprema_atualizada)
		if extras_pendentes > 0:
			estado["acoesExtrasPendentes"] = extras_pendentes - 1
		suprema_atualizada = SistemaSupremas.carregar_por_turno(suprema_atualizada)
		estado["suprema"] = suprema_atualizada
	if not ACOES_SUPREMAS_CLASSE.has(acao) and not estado.get("supremasClasse", {}).is_empty():
		estado["supremasClasse"] = SistemaSupremasClasses.carregar_por_turno(estado["supremasClasse"])
	if vivos == 0:
		estado["status"] = STATUS_VITORIA
		historico.append("Todas as criaturas foram derrotadas!")
		var invocacao_fim: Dictionary = estado.get("invocacao", {})
		invocacao_fim["ativa"] = false
		estado["invocacao"] = invocacao_fim
	else:
		var quantidade_vivos := vivos
		var protecao_pet_disponivel := bool(estado.get("invocacao", {}).get("protegendoMestre", false))
		for i in range(inimigos.size()):
			var inimigo: Dictionary = inimigos[i]
			if int(inimigo.get("vida", 0)) <= 0:
				continue
			var magico_inimigo := int(inimigo["poderMagico"]) > int(inimigo["ataque"]) and int(inimigo["mana"]) >= 5
			var ataque := int(inimigo["poderMagico"]) if magico_inimigo else int(inimigo["ataque"])
			ataque = maxi(1, int(round(float(ataque) * IntegridadeAnatomica.multiplicador_ataque(inimigo))))
			var agilidade_efetiva_grupo := maxi(0, int(round(float(inimigo.get("agilidade", 0)) * IntegridadeAnatomica.multiplicador_agilidade(inimigo))))
			registrar_tendencia_jogador(inimigo, acao)
			var especial_grupo := _obter_ataque_especial_para_impacto(inimigo, historico)
			_registrar_ataque_especial_executado(estado, inimigo, especial_grupo)
			if bool(especial_grupo.get("preparando", false)):
				inimigo["ataqueEspecialPreparando"] = especial_grupo.duplicate(true) if especial_grupo.has("barraQuebraMaxima") else _iniciar_barra_quebra(especial_grupo, inimigo)
				if bool(especial_grupo.get("permiteQuebra", false)):
					historico.append("%s prepara %s! Ataque enquanto a barra de ruptura estiver ativa." % [inimigo["nome"], especial_grupo.get("nome", "um ataque especial")])
				else:
					historico.append("%s prepara %s! Este golpe não possui barra de ruptura." % [inimigo["nome"], especial_grupo.get("nome", "um ataque especial")])
				inimigos[i] = inimigo
				continue
			if bool(especial_grupo.get("interrompido", false)):
				inimigos[i] = inimigo
				continue
			if especial_grupo.has("acaoAerea"):
				inimigos[i] = inimigo
				continue
			ataque = maxi(1, int(round(float(ataque) * float(especial_grupo.get("multiplicador", 1.0)))))
			var defesa := int(round(float(jogador["defesa"]) * (0.5 if bool(jogador["defendendo"]) else 1.0)))
			var bonus_esquiva := 0.35 if bool(jogador["esquivando"]) else 0.0
			var resposta := _calcular_dano(ataque, defesa, int(jogador["agilidade"]), agilidade_efetiva_grupo, rng, bonus_esquiva)
			if protecao_pet_disponivel:
				resposta["dano"] = int(round(float(resposta["dano"]) * 0.70))
				protecao_pet_disponivel = false
				var invocacao_protetora_grupo: Dictionary = estado.get("invocacao", {})
				invocacao_protetora_grupo["protegendoMestre"] = false
				estado["invocacao"] = invocacao_protetora_grupo
				historico.append("O companheiro interceptou parte do golpe e reduziu o dano recebido.")
			if magico_inimigo:
				inimigo["mana"] = int(inimigo["mana"]) - 5
			if bool(resposta["esquivou"]):
				historico.append("%s esquivou do ataque de %s." % [jogador["nome"], inimigo["nome"]])
			else:
				var fator_grupo := 1.0 if quantidade_vivos == 1 else 0.72
				var dano_recebido := maxi(1, int(round(float(resposta["dano"]) * fator_grupo)))
				var escudo_suprema_grupo := maxi(0, int(estado.get("escudoSuprema", 0)))
				var dano_grupo_apos_escudo := dano_recebido
				if escudo_suprema_grupo > 0:
					var absorvido_grupo := mini(escudo_suprema_grupo, dano_grupo_apos_escudo)
					estado["escudoSuprema"] = escudo_suprema_grupo - absorvido_grupo
					dano_grupo_apos_escudo -= absorvido_grupo
					historico.append("A barreira Suprema absorveu %d de dano." % absorvido_grupo)
				jogador["vida"] = maxi(0, int(jogador["vida"]) - dano_grupo_apos_escudo)
				historico.append("%s recebeu %d de dano de %s." % [jogador["nome"], dano_recebido, inimigo["nome"]])
			inimigos[i] = inimigo
			if int(jogador["vida"]) <= 0:
				break
		jogador["defendendo"] = false
		jogador["esquivando"] = false
		if int(jogador["vida"]) <= 0:
			estado["status"] = STATUS_DERROTA
			historico.append("%s foi derrotado." % jogador["nome"])
			var invocacao_fim_derrota: Dictionary = estado.get("invocacao", {})
			invocacao_fim_derrota["ativa"] = false
			estado["invocacao"] = invocacao_fim_derrota
	var alvo_atual_vivo := false
	for inimigo in inimigos:
		if int(inimigo.get("vida", 0)) > 0 and str(inimigo.get("id", "")) == str(estado.get("alvoSelecionadoId", "")):
			alvo_atual_vivo = true
			break
	if not alvo_atual_vivo:
		for inimigo in inimigos:
			if int(inimigo.get("vida", 0)) > 0:
				estado["alvoSelecionadoId"] = str(inimigo.get("id", ""))
				break
	estado["inimigos"] = inimigos
	for inimigo in inimigos:
		if int(inimigo.get("vida", 0)) > 0:
			estado["inimigo"] = inimigo.duplicate(true)
			break
	if not estado.has("inimigo") or vivos == 0:
		estado["inimigo"] = inimigos[0].duplicate(true)
	_aplicar_desgaste_defesa_recebido(jogador, acao, maxi(0, vida_inicio_rodada - int(jogador.get("vida", 0))), semente_servidor, historico)
	estado["jogador"] = jogador
	if acao_extra_em_uso:
		estado["acaoExtraJaConcedida"] = false
	estado["historico"] = historico.slice(maxi(0, historico.size() - 30))
	return {"ok":true,"estado":estado}

## A barra mede a estabilidade do golpe carregado. Dano à barra é adicional ao dano normal.
static func _iniciar_barra_quebra(especial: Dictionary, inimigo: Dictionary) -> Dictionary:
	var perfil := especial.duplicate(true)
	if bool(perfil.get("naoInterrompivel", false)) or not bool(perfil.get("permiteQuebra", false)):
		perfil["barraQuebraHabilitada"] = false
		perfil["barraQuebraMaxima"] = 0
		perfil["barraQuebraAtual"] = 0
		return perfil
	perfil["barraQuebraHabilitada"] = true
	var rank := str(inimigo.get("rank", "E")).to_upper()
	var escala := {"E":0.75,"D":0.85,"C":1.0,"B":1.1,"A":1.2,"S":1.35,"SS":1.5,"SSS":1.7}
	var base := int(perfil.get("resistenciaQuebra", 100))
	var resistencia := maxi(25, int(round(float(base) * float(escala.get(rank, 1.0)))))
	perfil["barraQuebraMaxima"] = resistencia
	perfil["barraQuebraAtual"] = resistencia
	perfil["turnosCargaRestantes"] = maxi(1, int(perfil.get("turnosCarga", 1)))
	return perfil

static func _aplicar_dano_barra_quebra(alvo: Dictionary, dano: int, historico: Array) -> void:
	if dano <= 0:
		return
	var pendente: Variant = alvo.get("ataqueEspecialPreparando", {})
	if not pendente is Dictionary or pendente.is_empty():
		return
	if bool(pendente.get("naoInterrompivel", false)):
		return
	var maxima := maxi(0, int(pendente.get("barraQuebraMaxima", 0)))
	if maxima <= 0:
		return
	var atual := clampi(int(pendente.get("barraQuebraAtual", maxima)), 0, maxima)
	var resistencia := maxf(0.25, float(pendente.get("resistenciaAoImpacto", 1.0)))
	var reducao := maxi(1, int(round(float(maxi(0, dano)) * 0.25 / resistencia)))
	atual = maxi(0, atual - reducao)
	pendente["barraQuebraAtual"] = atual
	alvo["ataqueEspecialPreparando"] = pendente
	if atual == 0:
		historico.append("A barra de ruptura de %s chegou a zero!" % pendente.get("nome", "ataque especial"))
	else:
		historico.append("A preparação de %s sofreu %d de ruptura (%d/%d)." % [pendente.get("nome", "o golpe"), reducao, atual, maxima])

## Registra somente golpes especiais que passaram da preparação para a resolução.
## O evento é parte do estado retornado pelo servidor e pode ser reproduzido sem recalcular dano.
static func _registrar_ataque_especial_executado(estado: Dictionary, inimigo: Dictionary, especial: Dictionary) -> void:
	if especial.is_empty() or bool(especial.get("preparando", false)):
		return
	var evento_id := str(especial.get("eventoId", ""))
	var ataque_id := str(especial.get("id", ""))
	if evento_id.is_empty() or ataque_id.is_empty():
		return
	var eventos: Array = estado.get("ataquesEspeciaisExecutados", []) if estado.get("ataquesEspeciaisExecutados", []) is Array else []
	for existente in eventos:
		if existente is Dictionary and str(existente.get("eventoId", "")) == evento_id:
			return
	eventos.append({
		"eventoId": evento_id,
		"origemId": str(inimigo.get("id", inimigo.get("individuoId", ""))),
		"ataqueId": ataque_id,
		"nome": str(especial.get("nome", "ataque especial")),
		"parteAtaque": str(especial.get("parteAtaque", "")),
		"animacaoId": str(especial.get("animacaoId", "")),
		"ataqueAereo": bool(especial.get("ataqueAereo", false)),
		"perfilImpacto": str(especial.get("perfilImpacto", "")),
		"estadoVoo": str(inimigo.get("estadoVoo", SistemaVooCombate.SOLO)),
		"altitudeCombate": float(inimigo.get("altitudeCombate", 0.0)),
		"estadoVooVisual": str(especial.get("estadoVooVisual", inimigo.get("estadoVoo", SistemaVooCombate.SOLO))),
		"altitudeVisual": float(especial.get("altitudeVisual", inimigo.get("altitudeCombate", 0.0))),
		"especieId": str(inimigo.get("especieId", "")),
		"tipoCorpo": str(inimigo.get("tipoCorpo", "")),
		"porte": str(inimigo.get("porte", "medio"))
	})
	if eventos.size() > 10:
		eventos = eventos.slice(eventos.size() - 10)
	estado["ataquesEspeciaisExecutados"] = eventos

## Executa um padrão especial de criaturas geradas a cada segundo turno de resposta.
## O dano combina o multiplicador do golpe com a escala do rank, sem alterar a vida do chefe.
static func _obter_ataque_especial_para_impacto(inimigo: Dictionary, historico: Array) -> Dictionary:
	## A anatomia tem prioridade sobre ataques aéreos anunciados ou novos comandos de voo.
	var adaptacao_anatomica := SistemaComportamentoCriaturas.avaliar_adaptacao_anatomica(inimigo)
	if not bool(adaptacao_anatomica.get("vooDisponivel", true)):
		var ataque_pendente_bruto: Variant = inimigo.get("ataqueEspecialPreparando", {})
		if ataque_pendente_bruto is Dictionary and bool(ataque_pendente_bruto.get("ataqueAereo", false)):
			inimigo.erase("ataqueEspecialPreparando")
			inimigo["ataqueAereoPendente"] = ""
			inimigo["estadoVoo"] = SistemaVooCombate.SOLO
			inimigo["altitudeCombate"] = 0.0
			historico.append("%s abandona o ataque aéreo: suas asas já não sustentam o voo." % inimigo.get("nome", "A criatura"))
	## A falha de sustentação é resolvida antes de qualquer ataque aéreo já anunciado.
	inimigo["turnoAereo"] = int(inimigo.get("turnoAereo", 0)) + 1
	if SistemaVooCombate.deve_falhar_voo(inimigo):
		inimigo.erase("ataqueEspecialPreparando")
		var queda := SistemaVooCombate.aplicar_falha_aerea(inimigo, float(inimigo.get("altitudeCombate", 0.5)))
		inimigo["vida"] = queda.get("vida", inimigo.get("vida", 0))
		inimigo["estadoVoo"] = queda.get("estadoVoo", SistemaVooCombate.ATORDOADO)
		inimigo["altitudeCombate"] = queda.get("altitudeCombate", 0.0)
		inimigo["turnosAtordoado"] = queda.get("turnosAtordoado", 1)
		inimigo["ataqueAereoPendente"] = ""
		var queda_visual_bruta: Variant = queda.get("quedaVisual", {})
		inimigo["quedaVisual"] = queda_visual_bruta.duplicate(true) if queda_visual_bruta is Dictionary else {}
		var efeitos_queda: Array = inimigo.get("efeitosStatus", []) if inimigo.get("efeitosStatus", []) is Array else []
		efeitos_queda.append({"id":"atordoamento","nome":"queda aérea","turnos":maxi(1, int(queda.get("turnosAtordoado", 1))),"danoPorTurno":0})
		inimigo["efeitosStatus"] = efeitos_queda
		var estilo_queda := str(inimigo["quedaVisual"].get("estilo", "queda_descontrolada"))
		var texto_queda := "tenta planar até o chão" if estilo_queda == "planeio_emergencial" else ("abre as asas para um pouso forçado" if estilo_queda == "pouso_forcado" else ("tomba de lado e atinge o solo" if estilo_queda == "queda_lateral" else ("desaba com um impacto colossal" if estilo_queda == "impacto_terreno" else "despenca sem controle")))
		historico.append("%s perde a sustentação, %s! Sofre %d de dano e fica vulnerável." % [inimigo.get("nome", "A criatura"), texto_queda, int(queda.get("danoQueda", 0))])
		return {"preparando":false,"multiplicador":1.0,"acaoAerea":"queda","quedaViolenta":bool(queda.get("quedaViolenta", false)),"quedaVisual":inimigo["quedaVisual"]}
	## Um ataque anunciado na rodada anterior chega agora, após a ação defensiva do jogador.
	if inimigo.has("ataqueEspecialPreparando"):
		var pendente: Dictionary = inimigo.get("ataqueEspecialPreparando", {}).duplicate(true)
		var barra_atual := int(pendente.get("barraQuebraAtual", -1))
		var barra_maxima := int(pendente.get("barraQuebraMaxima", 0))
		if barra_maxima > 0 and barra_atual <= 0:
			inimigo.erase("ataqueEspecialPreparando")
			var contador_quedas := int(inimigo.get("contadorQuedasQuebra", 0)) + 1
			inimigo["contadorQuedasQuebra"] = contador_quedas
			var evento_quebra_id := "%s:quebra:%d" % [str(inimigo.get("individuoId", inimigo.get("id", "criatura"))), contador_quedas]
			var porte_quebra := str(inimigo.get("porte", inimigo.get("porteVisual", "medio"))).to_lower()
			var duracao_quebra := 2.9 if porte_quebra in ["colossal", "gigante", "enorme"] else (2.55 if porte_quebra in ["grande", "medio_grande"] else 2.2)
			inimigo["eventoQuebraVisual"] = {"eventoId":evento_quebra_id,"estilo":"debatendo_chao","duracao":duracao_quebra,"direcao":-1.0 if absi(evento_quebra_id.hash()) % 2 == 0 else 1.0,"criadoEmUnixMs":int(Time.get_unix_time_from_system() * 1000.0)}
			historico.append("%s foi derrubado! O ataque forte foi interrompido e a criatura se debate no chão!" % inimigo.get("nome", "A criatura"))
			return {"preparando":false,"multiplicador":1.0,"interrompido":true,"id":str(pendente.get("id","")),"eventoQuebraVisual":inimigo["eventoQuebraVisual"]}
		var carga_restante := maxi(1, int(pendente.get("turnosCargaRestantes", pendente.get("turnosCarga", 1))))
		if carga_restante > 1:
			pendente["turnosCargaRestantes"] = carga_restante - 1
			pendente["preparando"] = true
			# Persiste o avanço no próprio estado autoritativo. O chamador também
			# recebe o dicionário atualizado, mas não depende de reatribuição externa.
			inimigo["ataqueEspecialPreparando"] = pendente.duplicate(true)
			historico.append("%s continua carregando %s (%d turno(s) de carga restante)." % [inimigo.get("nome", "A criatura"), pendente.get("nome", "o ataque especial"), carga_restante - 1])
			return pendente
		inimigo.erase("ataqueEspecialPreparando")
		var ataque_aereo_pendente := bool(pendente.get("ataqueAereo", false))
		var estado_visual_ataque := str(inimigo.get("estadoVoo", SistemaVooCombate.SOLO))
		var altitude_visual_ataque := float(inimigo.get("altitudeCombate", 0.0))
		if ataque_aereo_pendente:
			# A resolução mecânica encerra o voo; o evento visual ainda reproduz o mergulho de entrada.
			estado_visual_ataque = SistemaVooCombate.MERGULHANDO
			altitude_visual_ataque = 0.25
			inimigo["estadoVoo"] = SistemaVooCombate.SOLO
			inimigo["altitudeCombate"] = 0.0
			inimigo["ataqueAereoPendente"] = ""
		historico.append("%s executa %s!" % [inimigo.get("nome", "A criatura"), pendente.get("nome", "o ataque especial")])
		return {
			"preparando": false,
			"ataqueAereo": ataque_aereo_pendente,
			"estadoVooVisual": estado_visual_ataque,
			"altitudeVisual": altitude_visual_ataque,
			"perfilImpacto": str(pendente.get("perfilImpacto", "")),
			"multiplicador": float(pendente.get("multiplicador", 1.0)),
			"nome": str(pendente.get("nome", "ataque especial")),
			"id": str(pendente.get("id", "")),
			"parteAtaque": str(pendente.get("parteAtaque", pendente.get("parteCorporal", ""))),
			"animacaoId": str(pendente.get("animacaoId", "")),
			"eventoId": "%s:especial:%d:%s" % [
				str(inimigo.get("individuoId", inimigo.get("id", "criatura"))),
				int(inimigo.get("turnoAtaqueEspecial", 0)),
				str(pendente.get("id", "ataque"))
			]
		}
	var comando_aereo := SistemaVooCombate.decidir_comportamento(inimigo)
	if not bool(adaptacao_anatomica.get("vooDisponivel", true)):
		comando_aereo = ""
	if not comando_aereo.is_empty():
		var estado_aereo_anterior := str(inimigo.get("estadoVoo", SistemaVooCombate.SOLO))
		var elemento_aereo := str(inimigo.get("elemento", ""))
		var novo_estado_aereo := SistemaVooCombate.transicionar(inimigo, comando_aereo, elemento_aereo)
		inimigo["estadoVoo"] = novo_estado_aereo.get("estadoVoo", estado_aereo_anterior)
		inimigo["altitudeCombate"] = novo_estado_aereo.get("altitudeCombate", 0.0)
		inimigo["turnosForaDaArena"] = novo_estado_aereo.get("turnosForaDaArena", 0)
		inimigo["ataqueAereoPendente"] = novo_estado_aereo.get("ataqueAereoPendente", "")
		if comando_aereo == "decolar":
			historico.append("%s abre as asas e começa a ganhar altitude!" % inimigo.get("nome", "A criatura"))
			return {"preparando":false,"multiplicador":1.0,"acaoAerea":"decolar"}
		if comando_aereo == "sumir":
			historico.append("%s sobe para fora do campo de visão da arena!" % inimigo.get("nome", "A criatura"))
			return {"preparando":false,"multiplicador":1.0,"acaoAerea":"sumir"}
		if comando_aereo == "retornar":
			var perfil_retorno := SistemaVooCombate.obter_perfil_voo(inimigo)
			var ataque_retorno := str(perfil_retorno.get("ataque", inimigo.get("ataqueAereoPendente", "rasante_alado")))
			# O estado da máquina define a janela; a espécie define a assinatura do golpe.
			inimigo["ataqueAereoPendente"] = ataque_retorno
			var fogo := ataque_retorno == "rajada_fogo"
			var nome_ataque := "Rajada de fogo aérea" if fogo else ("Investida de ave" if ataque_retorno == "rasante_ave" else ("Mergulho planador" if ataque_retorno == "mergulho_planador" else ("Impacto descendente" if ataque_retorno == "impacto_descendente" else "Mergulho aéreo")))
			historico.append("%s retorna dos céus preparando %s!" % [inimigo.get("nome", "A criatura"), nome_ataque])
			return {
				"preparando":true,
				"multiplicador":1.55 if fogo else (1.42 if ataque_retorno == "impacto_descendente" else (1.3 if ataque_retorno == "rasante_ave" else 1.25)),
				"nome":nome_ataque,
				"id":ataque_retorno,
				"parteAtaque":"asas",
				"animacaoId":str(perfil_retorno.get("animacao", "rasante_aereo")),
				"ataqueAereo":true,
				"permiteQuebra":true,
				"resistenciaQuebra":110,
				"perfilImpacto":str(perfil_retorno.get("perfilImpacto", "mergulho_aereo"))
			}
		if comando_aereo == "mergulhar":
			return {"preparando":false,"multiplicador":1.0,"acaoAerea":"mergulhar"}
		if comando_aereo == "pousar":
			return {"preparando":false,"multiplicador":1.0,"acaoAerea":"pousar"}
	## Chefes lunares mudam de fase conforme perdem vida; a fase é parte do estado autoritativo do combate.
	if bool(inimigo.get("chefeMundial", false)) and not str(inimigo.get("eventoCelesteExclusivo", "")).is_empty():
		var vida_maxima_chefe := maxi(1, int(inimigo.get("vidaMaxima", 1)))
		var proporcao_vida_chefe := float(inimigo.get("vida", 0)) / float(vida_maxima_chefe)
		var fase_anterior := maxi(1, int(inimigo.get("faseLunarChefe", 1)))
		var nova_fase := 3 if proporcao_vida_chefe <= 0.35 else (2 if proporcao_vida_chefe <= 0.70 else 1)
		if nova_fase > fase_anterior:
			inimigo["faseLunarChefe"] = nova_fase
			var nomes_fase := {2:"Despertar",3:"Apogeu"}
			historico.append("%s entra na fase %d — %s! Seus ataques ficam mais agressivos." % [inimigo.get("nome", "O chefe lunar"), nova_fase, nomes_fase.get(nova_fase, "Forma final")])
	var padroes: Array = inimigo.get("padroesAtaque", []) if inimigo.get("padroesAtaque", []) is Array else []
	if padroes.is_empty():
		return {"preparando": false, "multiplicador": 1.0}
	var turno := int(inimigo.get("turnoAtaqueEspecial", 0)) + 1
	inimigo["turnoAtaqueEspecial"] = turno
	var fase_chefe := maxi(1, int(inimigo.get("faseLunarChefe", 1))) if bool(inimigo.get("chefeMundial", false)) else 1
	var intervalo_especial := 1 if fase_chefe >= 3 else 2
	if turno % intervalo_especial != 0:
		return {"preparando": false, "multiplicador": 1.0}
	var validos: Array = []
	for padrao in padroes:
		if padrao is Dictionary and not str(padrao.get("id", "")).is_empty() and IntegridadeAnatomica.ataque_disponivel(inimigo, padrao):
			validos.append(padrao)
	if validos.is_empty():
		return {"preparando": false, "multiplicador": 1.0}
	## A criatura favorece movimentos que ainda consegue executar com eficiência.
	## A seleção continua limitada aos padrões originais da espécie; não inventa golpes.
	## Somente o maior multiplicador entre os ataques ainda disponíveis recebe ruptura.
	var pontuacoes: Array[float] = []
	var maior_pontuacao := -INF
	for candidato in validos:
		var pontuacao := _pontuar_ataque_adaptado(inimigo, candidato)
		pontuacoes.append(pontuacao)
		maior_pontuacao = maxf(maior_pontuacao, pontuacao)
	var melhores: Array[int] = []
	for i in range(validos.size()):
		if is_equal_approx(pontuacoes[i], maior_pontuacao):
			melhores.append(i)
	var indice_ciclo := posmod(int(inimigo.get("indicePadraoAtaque", 0)), melhores.size())
	var indice := melhores[indice_ciclo]
	var padrao: Dictionary = validos[indice].duplicate(true)
	var id_ataque_mais_forte := ""
	var maior_poder_ataque := -INF
	for indice_poder in range(validos.size()):
		var candidato_poder: Variant = validos[indice_poder]
		if not candidato_poder is Dictionary or bool(candidato_poder.get("naoInterrompivel", false)):
			continue
		var poder_candidato := maxf(float(candidato_poder.get("danoMultiplicador", candidato_poder.get("multiplicadorDano", 1.0))), float(candidato_poder.get("multiplicador", 1.0)))
		if poder_candidato > maior_poder_ataque:
			maior_poder_ataque = poder_candidato
			id_ataque_mais_forte = str(candidato_poder.get("id", ""))
	var ataque_forte_vulneravel := not id_ataque_mais_forte.is_empty() and str(padrao.get("id", "")) == id_ataque_mais_forte
	padrao["permiteQuebra"] = ataque_forte_vulneravel and bool(padrao.get("preparando", true))
	inimigo["indicePadraoAtaque"] = indice_ciclo + 1
	var escala_rank := {"E":0.85,"D":0.95,"C":1.0,"B":1.08,"A":1.18,"S":1.32,"SS":1.5,"SSS":1.75}
	var rank := str(inimigo.get("rank", "E")).to_upper()
	# Aceita os dois nomes históricos de multiplicador usados nos catálogos de criaturas.
	var multiplicador_padrao := maxf(1.0, float(padrao.get("danoMultiplicador", padrao.get("multiplicadorDano", 1.0))))
	var multiplicador := multiplicador_padrao * float(escala_rank.get(rank, 1.0)) * (1.0 + 0.18 * float(fase_chefe - 1))
	var aviso := str(padrao.get("aviso", ""))
	if not aviso.is_empty():
		historico.append(aviso)
	return {
		"preparando": true,
		"multiplicador": multiplicador,
		"turnosCarga": maxi(1, int(padrao.get("turnosCarga", 1))),
		"permiteQuebra": bool(padrao.get("permiteQuebra", false)),
		"resistenciaQuebra": maxi(0, int(padrao.get("resistenciaQuebra", 100))),
		"resistenciaAoImpacto": maxf(0.25, float(padrao.get("resistenciaAoImpacto", 1.0))),
		"naoInterrompivel": bool(padrao.get("naoInterrompivel", false)),
		"turnosAtordoadoAoInterromper": maxi(1, int(padrao.get("turnosAtordoadoAoInterromper", 1))),
		"nome": str(padrao.get("nome", "ataque especial")),
		"aviso": aviso,
		"id": str(padrao.get("id", "")),
		"parteAtaque": str(padrao.get("parteAtaque", padrao.get("parteCorporal", ""))),
		"animacaoId": str(padrao.get("animacaoId", "")),
		"perfilArenaLunar": inimigo.get("perfilArenaLunar", {}).duplicate(true) if inimigo.get("perfilArenaLunar", {}) is Dictionary else {}
	}


## Mantém uma memória curta da forma como o aventureiro reage durante este encontro.
## A memória pertence à criatura/combate, não é gravada como conhecimento global do mundo.
static func registrar_tendencia_jogador(criatura: Dictionary, acao: String) -> void:
	if acao not in [ACAO_ATAQUE, ACAO_MAGIA, ACAO_HABILIDADE, ACAO_DEFENDER, ACAO_ESQUIVAR, ACAO_SUPREMA, ACAO_SUPREMA_CLASSE, ACAO_SUPREMA_AVANCADA, ACAO_SUPREMA_COMBINADA]:
		return
	var memoria_bruta: Variant = criatura.get("memoriaTaticaJogador", {})
	var memoria: Dictionary = memoria_bruta.duplicate(true) if memoria_bruta is Dictionary else {}
	var recentes_brutos: Variant = memoria.get("acoesRecentes", [])
	var recentes: Array = recentes_brutos.duplicate() if recentes_brutos is Array else []
	recentes.append(acao)
	if recentes.size() > 6:
		recentes = recentes.slice(recentes.size() - 6)
	memoria["acoesRecentes"] = recentes
	criatura["memoriaTaticaJogador"] = memoria


## Só favorece contra-ataques que a própria espécie declarou nos dados do golpe.
## Sem perfil/tags explícitos, a criatura não recebe habilidades ou efeitos inventados.
static func _obter_bonus_tatico_ataque(criatura: Dictionary, ataque: Dictionary) -> float:
	var memoria_bruta: Variant = criatura.get("memoriaTaticaJogador", {})
	var memoria: Dictionary = memoria_bruta if memoria_bruta is Dictionary else {}
	var recentes_brutas: Variant = memoria.get("acoesRecentes", [])
	if not (recentes_brutas is Array) or recentes_brutas.is_empty():
		return 0.0
	var esquivas := 0.0
	var defesas := 0.0
	var magias := 0.0
	for indice in range(recentes_brutas.size()):
		var peso_recencia := 0.65 + 0.35 * float(indice + 1) / float(recentes_brutas.size())
		match str(recentes_brutas[indice]):
			ACAO_ESQUIVAR:
				esquivas += peso_recencia
			ACAO_DEFENDER:
				defesas += peso_recencia
			ACAO_MAGIA:
				magias += peso_recencia
	if esquivas < 1.45 and defesas < 1.45 and magias < 1.45:
		return 0.0
	var perfil := str(ataque.get("perfilTatico", "")).to_lower()
	var tags_brutas: Variant = ataque.get("tagsTaticas", [])
	var tags: Array = tags_brutas if tags_brutas is Array else []
	if perfil.is_empty() and tags.is_empty():
		return 0.0
	var bonus := 0.0
	if esquivas >= 1.45 and (perfil in ["area", "varredura", "rastreador", "perseguicao"] or tags.has("anti_esquiva")):
		bonus = maxf(bonus, 0.35)
	if defesas >= 1.45 and (perfil in ["quebra_guarda", "impacto", "agarrar", "pressao"] or tags.has("anti_defesa")):
		bonus = maxf(bonus, 0.35)
	if magias >= 1.45 and (perfil in ["interrupcao", "aproximacao", "mergulho", "anti_magia"] or tags.has("anti_magia")):
		bonus = maxf(bonus, 0.35)
	return bonus


## Temperamento e condição física mudam preferências, nunca criam ataques novos.
## Só pontua perfis explicitamente declarados pelo catálogo da espécie.
static func _obter_bonus_temperamento_ataque(criatura: Dictionary, ataque: Dictionary) -> float:
	var individuo_bruto: Variant = criatura.get("personalidadeIndividual", {})
	var individuo: Dictionary = individuo_bruto if individuo_bruto is Dictionary else {}
	var grupo_bruto: Variant = criatura.get("personalidadeGrupo", {})
	var grupo: Dictionary = grupo_bruto if grupo_bruto is Dictionary else {}
	var perfil := str(ataque.get("perfilTatico", "")).to_lower()
	var tags_brutas: Variant = ataque.get("tagsTaticas", [])
	var tags: Array = tags_brutas if tags_brutas is Array else []
	if perfil.is_empty() and tags.is_empty():
		return 0.0
	var agressividade := clampf(float(individuo.get("agressividade", grupo.get("agressividade", 1.0))), 0.70, 1.30)
	var prudencia := clampf(float(individuo.get("prudencia", 1.0)), 0.70, 1.30)
	var coragem := clampf(float(individuo.get("coragem", grupo.get("coragem", 1.0))), 0.70, 1.30)
	var territorialidade := clampf(float(grupo.get("territorialidade", 1.0)), 0.70, 1.30)
	var vida_maxima := maxi(1, int(criatura.get("vidaMaxima", criatura.get("vida", 1))))
	var vida_atual := clampi(int(criatura.get("vida", vida_maxima)), 0, vida_maxima)
	var proporcao_vida := float(vida_atual) / float(vida_maxima)
	var bonus := 0.0
	if agressividade >= 1.12 and (perfil in ["impacto", "investida", "quebra_guarda", "pressao", "varredura"] or tags.has("agressivo")):
		bonus = maxf(bonus, 0.18)
	if prudencia >= 1.12 and proporcao_vida <= 0.60 and (perfil in ["distancia", "controle", "area", "rastreador", "interrupcao"] or tags.has("manter_distancia")):
		bonus = maxf(bonus, 0.24)
	if coragem >= 1.15 and proporcao_vida >= 0.50 and (perfil in ["agarrar", "impacto", "investida", "pressao"] or tags.has("confronto_direto")):
		bonus = maxf(bonus, 0.16)
	if coragem <= 0.88 and proporcao_vida <= 0.45 and (perfil in ["distancia", "area", "rastreador"] or tags.has("recuo_seguro")):
		bonus = maxf(bonus, 0.28)
	if territorialidade >= 1.15 and (perfil in ["defesa_territorial", "controle", "zona"] or tags.has("defender_territorio")):
		bonus = maxf(bonus, 0.20)
	return bonus


## Prioriza partes saudáveis e reduz a preferência por movimentos comprometidos.
## Ataques sem parte declarada continuam elegíveis e não recebem requisitos inventados.
static func _pontuar_ataque_adaptado(criatura: Dictionary, ataque: Dictionary) -> float:
	var estados_bruto: Variant = criatura.get("estadoAnatomicoPartes", {})
	var estados: Dictionary = estados_bruto if estados_bruto is Dictionary else {}
	var partes_brutas: Array = []
	for chave in ["parteNecessaria", "parteAtaque", "parteCorporal"]:
		var parte := str(ataque.get(chave, ""))
		if not parte.is_empty():
			partes_brutas.append(parte)
	var multiplas_brutas: Variant = ataque.get("partesNecessarias", [])
	if multiplas_brutas is Array:
		for parte in multiplas_brutas:
			partes_brutas.append(str(parte))
	if partes_brutas.is_empty():
		var texto := (str(ataque.get("id", "")) + " " + str(ataque.get("nome", ""))).to_lower()
		var familias := {
			"cauda":["cauda", "tail"], "cabeca":["cabeca", "cabeça", "mordida", "bite", "jaw"],
			"asa":["asa", "wing", "voo"], "garra":["garra", "claw"],
			"chifre":["chifre", "horn"], "perna":["perna", "pata", "leg"]
		}
		for id_parte in estados:
			var id_texto := str(id_parte).to_lower()
			for familia in familias:
				for termo in familias[familia]:
					if texto.contains(termo) and id_texto.contains(termo):
						partes_brutas.append(str(id_parte))
						break
	var pontuacao := 1.0
	for parte_id in partes_brutas:
		var estado_bruto: Variant = estados.get(str(parte_id), {})
		if not (estado_bruto is Dictionary):
			continue
		var situacao := str(estado_bruto.get("estado", "integro"))
		if situacao in ["destruido", "amputado"]:
			return 0.0
		if situacao == "comprometido":
			pontuacao = minf(pontuacao, 0.45)
		elif situacao == "ferido":
			pontuacao = minf(pontuacao, 0.75)
	pontuacao += _obter_bonus_tatico_ataque(criatura, ataque)
	var memoria_direta_bruta: Variant = criatura.get("aprendizadoAnatomicoIndividual", [])
	var memoria_herdada_bruta: Variant = criatura.get("aprendizadoAnatomicoHerdado", [])
	var memorias_anatomicas: Array = []
	if memoria_direta_bruta is Array:
		memorias_anatomicas.append_array(memoria_direta_bruta)
	if memoria_herdada_bruta is Array:
		memorias_anatomicas.append_array(memoria_herdada_bruta)
	var confianca_lesao := 0.0
	var partes_conhecidas: Array[String] = []
	for memoria in memorias_anatomicas:
		if not (memoria is Dictionary):
			continue
		var parte_memorizada := str(memoria.get("parteId", ""))
		if parte_memorizada.is_empty():
			continue
		var confianca_memoria := clampf(float(memoria.get("confianca", 1.0)), 0.0, 1.0)
		confianca_lesao = maxf(confianca_lesao, confianca_memoria)
		if partes_brutas.has(parte_memorizada) and not partes_conhecidas.has(parte_memorizada):
			partes_conhecidas.append(parte_memorizada)
	if not partes_conhecidas.is_empty():
		pontuacao -= minf(0.18, 0.10 * confianca_lesao * float(partes_conhecidas.size()))
	var perfil_aprendizado := str(ataque.get("perfilTatico", "")).to_lower()
	var tags_aprendizado_brutas: Variant = ataque.get("tagsTaticas", [])
	var tags_aprendizado: Array = tags_aprendizado_brutas if tags_aprendizado_brutas is Array else []
	if confianca_lesao > 0.0 and (perfil_aprendizado in ["distancia", "controle", "interrupcao"] or tags_aprendizado.has("manter_distancia") or tags_aprendizado.has("recuo_seguro")):
		pontuacao += minf(0.16, 0.10 * confianca_lesao)
	pontuacao += _obter_bonus_temperamento_ataque(criatura, ataque)
	return pontuacao


## Teste de fuga por D20: agilidade do aventureiro contra a criatura mais rápida.
## Uma fuga bem-sucedida encerra o encontro sem vitória, derrota ou recompensas.
static func _tentar_fuga(jogador: Dictionary, inimigos: Array, rng: RandomNumberGenerator, historico: Array) -> bool:
	var agilidade_inimigo := 0
	for inimigo in inimigos:
		if inimigo is Dictionary and int(inimigo.get("vida", 0)) > 0:
			agilidade_inimigo = maxi(agilidade_inimigo, int(inimigo.get("agilidade", 0)))
	var bonus_agilidade := clampi(int(floor(float(jogador.get("agilidade", 0)) / 10.0)), 0, 8)
	var dificuldade := clampi(10 + int(floor(float(agilidade_inimigo) / 10.0)), 8, 18)
	var dado := rng.randi_range(1, 20)
	var total := dado + bonus_agilidade
	var sucesso := dado == 20 or (dado != 1 and total >= dificuldade)
	if sucesso:
		historico.append("%s rolou %d no D20 (+%d agilidade) contra dificuldade %d e conseguiu fugir!" % [jogador.get("nome", "Aventureiro"), dado, bonus_agilidade, dificuldade])
	else:
		historico.append("%s rolou %d no D20 (+%d agilidade) contra dificuldade %d e não conseguiu escapar. As criaturas reagem!" % [jogador.get("nome", "Aventureiro"), dado, bonus_agilidade, dificuldade])
	return sucesso


static func _calcular_dano(dano_base: int, defesa: int, agilidade_alvo: int, agilidade_atacante: int, rng: RandomNumberGenerator, bonus_esquiva: float = 0.0) -> Dictionary:
	var chance_esquiva := clampf(0.05 + float(agilidade_alvo) * 0.002 + bonus_esquiva, 0.0, 0.35)
	if rng.randf() < chance_esquiva:
		return {"dano":0,"esquivou":true,"critico":false}
	var chance_critico := clampf(0.05 + float(agilidade_atacante) * 0.002, 0.05, 0.25)
	var critico := rng.randf() < chance_critico
	var dano := maxi(1, int(round(float(dano_base) * (1.75 if critico else 1.0) - float(defesa) * 0.45)))
	return {"dano":dano,"esquivou":false,"critico":critico}


## Efeito curto do ataque normal, enviado somente após acerto confirmado pelo servidor.
static func _obter_efeito_ataque_arma(arma_id: String, maestria: Dictionary = {}) -> Dictionary:
	var arma: Dictionary = CatalogoArmasOnePiece.obter(arma_id)
	if arma.is_empty():
		arma = Equipamentos.obter(arma_id)
	if arma.is_empty() or str(arma.get("tipo", "arma")) != "arma":
		return {}
	var perfil_one_piece := IdentidadeArmasOnePiece.obter_perfil(arma_id)
	var efeito := str(perfil_one_piece.get("efeito", "")) if not perfil_one_piece.is_empty() else ""
	if efeito.is_empty():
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
	var teto_visual := 0.44 if raridade == "comum" else 0.58 if raridade == "rara" else 0.72 if raridade == "lendaria" else 0.92 if raridade == "mitica" else 1.0
	var intensidade_final := clampf(maxf(intensidade, float(perfil_one_piece.get("intensidade", 0.0))), 0.14, teto_visual)
	return {"armaId":arma_id,"nome":str(arma.get("nome", "Arma")),"efeito":efeito,"raridade":raridade,"acabamento":str(perfil_one_piece.get("acabamento", "")),"material":str(perfil_one_piece.get("material", "")),"corAssinatura":str(perfil_one_piece.get("cor", "#d8e4ee")),"passiva":str(perfil_one_piece.get("passiva", "")),"tecnica":str(perfil_one_piece.get("tecnica", "")),"intensidadeVisual":intensidade_final,"nivelMaestria":nivel_maestria,"bonusDanoPercentual":int(round((SistemaMaestriaArmas.multiplicador_dano(nivel_maestria) - 1.0) * 100.0)),"marcoMaestria":SistemaMaestriaArmas.obter_marco(nivel_maestria)}
static func _aplicar_desgaste_arma_acao(jogador: Dictionary, acao: String, semente: int, historico: Array) -> void:
	var acoes_com_desgaste := [ACAO_ATAQUE, ACAO_MAGIA, ACAO_HABILIDADE, ACAO_SUPREMA, ACAO_SUPREMA_CLASSE, ACAO_SUPREMA_AVANCADA, ACAO_SUPREMA_COMBINADA]
	jogador["armaFalhouNestaAcao"] = false
	if not acoes_com_desgaste.has(acao):
		return
	var equipamentos: Dictionary = jogador.get("equipamentos", {})
	var durabilidades: Dictionary = jogador.get("durabilidadeEquipamentos", {}).duplicate(true)
	var arma_id := str(equipamentos.get("mao_principal", ""))
	var arma := Equipamentos.obter(arma_id)
	if not arma_id.is_empty() and str(arma.get("tipo", "")) == "arma":
		var familia := str(arma.get("familiaArma", arma.get("categoria", "espada")))
		var pontos := 2 if familia in ["bisento", "machado", "kanabo"] else (2 if acao in [ACAO_SUPREMA, ACAO_SUPREMA_CLASSE, ACAO_SUPREMA_AVANCADA, ACAO_SUPREMA_COMBINADA] else 1)
		var desgaste := Durabilidade.aplicar_desgaste(durabilidades, "mao_principal", arma_id, pontos, semente + 17, familia)
		durabilidades = desgaste["registros"]
		var estado_arma: Dictionary = desgaste["estado"]
		var fator := Durabilidade.multiplicador_dano(durabilidades, "mao_principal", arma_id)
		var dano_base := float(jogador.get("armaDanoBase", arma.get("dano", 5)))
		var compatibilidade := float(jogador.get("armaCompatibilidade", 1.0))
		jogador["armaDano"] = maxi(1, int(round(dano_base * compatibilidade * fator)))
		jogador["armaDurabilidade"] = int(estado_arma.get("atual", 100))
		if bool(desgaste.get("falhou", false)):
			jogador["armaDano"] = maxi(1, int(round(float(jogador["armaDano"]) * 0.25)))
			jogador["armaFalhouNestaAcao"] = true
			historico.append("A arma falhou no momento do golpe por causa do desgaste! O impacto perdeu grande parte da força.")
		if int(estado_arma.get("atual", 100)) <= 0:
			historico.append("A arma principal está quebrada e precisa ser reparada pelo ferreiro.")
	var arma_secundaria_id := str(equipamentos.get("mao_secundaria", ""))
	var secundaria := Equipamentos.obter(arma_secundaria_id)
	if not arma_secundaria_id.is_empty() and str(secundaria.get("tipo", "")) == "arma":
		var familia_secundaria := str(secundaria.get("familiaArma", secundaria.get("categoria", "espada")))
		var desgaste_secundario := Durabilidade.aplicar_desgaste(durabilidades, "mao_secundaria", arma_secundaria_id, 1, semente + 31, familia_secundaria)
		durabilidades = desgaste_secundario["registros"]
		if bool(desgaste_secundario.get("falhou", false)):
			historico.append("A arma secundária emperrou devido ao desgaste.")
	jogador["durabilidadeEquipamentos"] = durabilidades

static func _aplicar_desgaste_defesa_recebido(jogador: Dictionary, acao: String, dano_recebido: int, semente: int, historico: Array) -> void:
	var equipamentos: Dictionary = jogador.get("equipamentos", {})
	var durabilidades: Dictionary = jogador.get("durabilidadeEquipamentos", {}).duplicate(true)
	var slots_defesa := ["mao_secundaria", "cabeca", "torso", "pernas", "maos", "pes", "costas"]
	if dano_recebido <= 0 and acao != ACAO_DEFENDER:
		return
	var pontos_base := maxi(1, int(ceil(float(dano_recebido) / 18.0))) if dano_recebido > 0 else 0
	for indice in range(slots_defesa.size()):
		var slot: String = slots_defesa[indice]
		var item_id := str(equipamentos.get(slot, ""))
		if item_id.is_empty():
			continue
		var item := Equipamentos.obter(item_id)
		if str(item.get("tipo", "")) not in ["armadura", "escudo"]:
			continue
		var pontos := pontos_base
		if str(item.get("tipo", "")) == "escudo" and acao == ACAO_DEFENDER:
			pontos += 1
		if pontos <= 0:
			continue
		var desgaste := Durabilidade.aplicar_desgaste(durabilidades, slot, item_id, pontos, semente + 101 + indice)
		durabilidades = desgaste["registros"]
		var estado: Dictionary = desgaste["estado"]
		if int(estado.get("atual", 100)) <= 0:
			historico.append("%s quebrou sob a pressão do combate; sua proteção está severamente comprometida." % str(item.get("nome", "Uma peça de armadura")))
	jogador["durabilidadeEquipamentos"] = durabilidades
	var base := {
		"forca":int(jogador.get("forca", 5)),
		"inteligencia":int(jogador.get("inteligencia", 5)),
		"agilidade":int(jogador.get("agilidade", 5)),
		"vitalidade":int(jogador.get("vitalidade", 5)),
		"espirito":int(jogador.get("espirito", 5)),
		"vidaMaxima":int(jogador.get("vidaMaxima", 100)),
		"manaMaxima":int(jogador.get("manaMaxima", 50))
	}
	var efetivos := Equipamentos.calcular_atributos_efetivos(base, equipamentos, str(jogador.get("classeId", "")), durabilidades)
	jogador["defesa"] = maxi(0, int(round((int(efetivos.get("defesaEquipamento", 0)) + float(efetivos.get("vitalidade", 5)) / 3.0) * float(jogador.get("defesaPercentual", 100)) / 100.0)))

static func _buscar_habilidade(jogador: Dictionary, habilidade_id: String) -> Dictionary:
	if habilidade_id.is_empty():
		return {}
	var habilidades: Array = jogador.get("habilidades", [])
	for habilidade in habilidades:
		if habilidade is Dictionary and str(habilidade.get("id", "")) == habilidade_id:
			return habilidade.duplicate(true)
	return {}
