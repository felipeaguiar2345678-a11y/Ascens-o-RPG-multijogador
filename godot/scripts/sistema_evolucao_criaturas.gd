extends RefCounted
## Evolução persistente e limitada de criaturas que sobrevivem aos encontros.

const SEGUNDOS_POR_DIA := 86400
const MAX_DIAS_EVOLUCAO := 15
const BONUS_POR_DIA := 2.0
const BONUS_MAXIMO_VITORIAS := 20.0
const MAX_MUTACOES := 3

const ATRIBUTOS_BASE := [
	"vidaMaxima", "ataque", "defesa", "manaMaxima", "agilidade", "poderMagico"
]

const MUTACOES := [
	{"id":"carapaca_reforcada","nome":"Carapaça reforçada","atributo":"defesa"},
	{"id":"olhos_arcanos","nome":"Olhos arcanos","atributo":"poderMagico"},
	{"id":"membros_predatorios","nome":"Membros predatórios","atributo":"agilidade"},
	{"id":"chifres_de_guerra","nome":"Chifres de guerra","atributo":"ataque"},
	{"id":"coracao_vital","nome":"Coração vital","atributo":"vidaMaxima"},
	{"id":"nucleo_mistico","nome":"Núcleo místico","atributo":"manaMaxima"}
]

static func preparar(criatura: Dictionary, agora_unix: int = -1) -> Dictionary:
	var resultado := criatura.duplicate(true)
	var agora := agora_unix if agora_unix >= 0 else int(Time.get_unix_time_from_system())
	var evolucao: Dictionary = resultado.get("evolucao", {})
	if evolucao.is_empty():
		var base := {}
		for atributo in ATRIBUTOS_BASE:
			base[atributo] = maxi(0, int(resultado.get(atributo, 0)))
		evolucao = {
			"inicioUnix":agora,
			"ultimoCalculoUnix":agora,
			"diasAplicados":0,
			"vitoriasSobreJogadores":0,
			"jogadoresDerrotados":[],
			"mutacoes":[],
			"mutacoesPorTempo":0,
			"mutacoesPorVitorias":0,
			"atributosBase":base
		}
	resultado["evolucao"] = evolucao
	_recalcular_atributos(resultado)
	return resultado

static func registrar_vitoria(criatura: Dictionary, uid: String, agora_unix: int = -1) -> Dictionary:
	if uid.strip_edges().is_empty() or uid.length() > 128:
		return {"ok":false,"erro":"Jogador inválido."}
	var resultado := preparar(criatura, agora_unix)
	var evolucao: Dictionary = resultado["evolucao"]
	var derrotados: Array = evolucao.get("jogadoresDerrotados", [])
	var novas_vitorias := int(evolucao.get("vitoriasSobreJogadores", 0)) + 1
	evolucao["vitoriasSobreJogadores"] = novas_vitorias
	if not derrotados.has(uid):
		derrotados.append(uid)
	evolucao["jogadoresDerrotados"] = derrotados
	while int(evolucao.get("mutacoesPorVitorias", 0)) < 3 and novas_vitorias >= (int(evolucao.get("mutacoesPorVitorias", 0)) + 1) * 5 and (evolucao.get("mutacoes", []) as Array).size() < MAX_MUTACOES:
		_adicionar_mutacao(evolucao, str(resultado.get("id", "")))
		evolucao["mutacoesPorVitorias"] = int(evolucao.get("mutacoesPorVitorias", 0)) + 1
	resultado["evolucao"] = evolucao
	_recalcular_atributos(resultado)
	return {"ok":true,"criatura":resultado,"vitoriasSobreJogadores":novas_vitorias}

static func aplicar_tempo(criatura: Dictionary, agora_unix: int = -1) -> Dictionary:
	var agora := agora_unix if agora_unix >= 0 else int(Time.get_unix_time_from_system())
	var resultado := preparar(criatura, agora)
	var evolucao: Dictionary = resultado["evolucao"]
	var inicio := int(evolucao.get("inicioUnix", agora))
	var dias := clampi(int(maxi(0, agora - inicio) / SEGUNDOS_POR_DIA), 0, MAX_DIAS_EVOLUCAO)
	var dias_anteriores := int(evolucao.get("diasAplicados", 0))
	var alterou := dias > dias_anteriores
	evolucao["diasAplicados"] = maxi(dias_anteriores, dias)
	evolucao["ultimoCalculoUnix"] = maxi(int(evolucao.get("ultimoCalculoUnix", 0)), agora)
	while int(evolucao.get("mutacoesPorTempo", 0)) < 3 and dias >= (int(evolucao.get("mutacoesPorTempo", 0)) + 1) * 7 and (evolucao.get("mutacoes", []) as Array).size() < MAX_MUTACOES:
		_adicionar_mutacao(evolucao, str(resultado.get("id", "")))
		evolucao["mutacoesPorTempo"] = int(evolucao.get("mutacoesPorTempo", 0)) + 1
		alterou = true
	resultado["evolucao"] = evolucao
	_recalcular_atributos(resultado)
	return {"ok":true,"alterou":alterou,"criatura":resultado}

static func _adicionar_mutacao(evolucao: Dictionary, criatura_id: String) -> void:
	var mutacoes: Array = evolucao.get("mutacoes", [])
	if mutacoes.size() >= MAX_MUTACOES:
		return
	var indice := int(abs(hash(criatura_id)) + mutacoes.size() * 7) % MUTACOES.size()
	mutacoes.append(MUTACOES[indice].duplicate(true))
	evolucao["mutacoes"] = mutacoes

static func _recalcular_atributos(criatura: Dictionary) -> void:
	var evolucao: Dictionary = criatura.get("evolucao", {})
	var base: Dictionary = evolucao.get("atributosBase", {})
	var dias := mini(MAX_DIAS_EVOLUCAO, int(evolucao.get("diasAplicados", 0)))
	var vitorias := int(evolucao.get("vitoriasSobreJogadores", 0))
	var bonus_total := minf(50.0, float(dias) * BONUS_POR_DIA + minf(BONUS_MAXIMO_VITORIAS, float(vitorias) * 0.5))
	var bonus_mutacoes: Dictionary = {}
	for mutacao in evolucao.get("mutacoes", []):
		var atributo := str(mutacao.get("atributo", ""))
		bonus_mutacoes[atributo] = float(bonus_mutacoes.get(atributo, 0.0)) + 8.0
	for atributo in ATRIBUTOS_BASE:
		var valor_base := int(base.get(atributo, criatura.get(atributo, 0)))
		var multiplicador := 1.0 + (bonus_total + float(bonus_mutacoes.get(atributo, 0.0))) / 100.0
		criatura[atributo] = maxi(0, int(round(float(valor_base) * multiplicador)))
	criatura["evolucao"] = evolucao


## Transformação de batalha configurada por espécie/forma.
## Cada forma pode declarar sua própria sequência visual e suas fases bloqueantes.
static func iniciar_transformacao_batalha(criatura: Dictionary, forma_id: String, turnos_sequencia: int = -1) -> Dictionary:
	var resultado := criatura.duplicate(true)
	var id_forma := forma_id.strip_edges()
	if id_forma.is_empty():
		return {"ok":false,"erro":"Forma de transformação inválida."}
	var formas: Variant = resultado.get("formasCombate", [])
	if not (formas is Array):
		return {"ok":false,"erro":"A criatura não possui formas de combate registradas."}
	var forma_encontrada: Dictionary = {}
	for forma in formas:
		if forma is Dictionary and str(forma.get("id", "")) == id_forma:
			forma_encontrada = forma.duplicate(true)
			break
	if forma_encontrada.is_empty():
		return {"ok":false,"erro":"A forma solicitada não pertence à identidade desta criatura."}
	var estado_atual: Dictionary = resultado.get("transformacaoBatalha", {})
	if not estado_atual.is_empty() and bool(estado_atual.get("concluida", false)):
		return {"ok":false,"erro":"Esta transformação já foi concluída."}
	if not estado_atual.is_empty() and bool(estado_atual.get("emAndamento", false)):
		return {"ok":false,"erro":"Esta criatura já está transformando."}
	var sequencia: Dictionary = forma_encontrada.get("sequenciaTransformacao", resultado.get("sequenciaTransformacao", {})).duplicate(true)
	if sequencia.is_empty():
		return {"ok":false,"erro":"A forma precisa declarar sua própria sequência de transformação; não existe animação genérica obrigatória."}
	for campo_obrigatorio in ["id", "estadoInicial", "eventoInicio", "eventoContinua", "eventoFinal", "animacaoId", "bloqueiaAcao", "faseBloqueante", "turnos"]:
		if not sequencia.has(campo_obrigatorio):
			return {"ok":false,"erro":"A sequência específica não declarou o campo obrigatório: " + campo_obrigatorio}
	for campo_texto in ["id", "estadoInicial", "eventoInicio", "eventoContinua", "eventoFinal", "animacaoId", "faseBloqueante"]:
		if str(sequencia.get(campo_texto, "")).strip_edges().is_empty():
			return {"ok":false,"erro":"A sequência específica contém um identificador ou estado vazio: " + campo_texto}
	if not (sequencia.get("bloqueiaAcao") is bool) or int(sequencia.get("turnos", 0)) < 1 or int(sequencia.get("turnos", 0)) > 4:
		return {"ok":false,"erro":"A sequência específica possui bloqueio ou duração inválidos."}
	var estado_inicial := str(sequencia.get("estadoInicial", "preparando"))
	var duracao_configurada := int(sequencia.get("turnos", 1))
	var turnos := clampi(turnos_sequencia if turnos_sequencia > 0 else duracao_configurada, 1, 4)
	if estado_inicial.is_empty():
		return {"ok":false,"erro":"A sequência de transformação não possui estado inicial."}
	var individuo_id := str(resultado.get("individuoId", resultado.get("id", "criatura")))
	var turno_atual := int(resultado.get("turnoBatalha", 0))
	var evento_id := "%s:%s:%d" % [individuo_id, id_forma, turno_atual]
	resultado["transformacaoBatalha"] = {
		"id":str(sequencia.get("id", "transformacao_especie")),
		"estado":estado_inicial,
		"estadoInicial":estado_inicial,
		"faseBloqueante":str(sequencia.get("faseBloqueante", estado_inicial)),
		"bloqueiaAcao":bool(sequencia.get("bloqueiaAcao", true)),
		"emAndamento":true,
		"concluida":false,
		"formaAlvoId":id_forma,
		"turnosRestantes":turnos,
		"turnosTotais":turnos,
		"eventoId":evento_id,
		"eventoInicio":str(sequencia.get("eventoInicio", "inicio_transformacao")),
		"eventoContinua":str(sequencia.get("eventoContinua", "transformacao_continua")),
		"eventoFinal":str(sequencia.get("eventoFinal", "transformacao_concluida")),
		"animacaoId":str(sequencia.get("animacaoId", "transformacao_" + id_forma)),
		"efeitosVisuais":sequencia.get("efeitosVisuais", []).duplicate(true) if sequencia.get("efeitosVisuais", []) is Array else [],
		"formaAlvo":forma_encontrada
	}
	return {"ok":true,"criatura":resultado,"evento":str(resultado["transformacaoBatalha"]["eventoInicio"]),"eventoId":evento_id,"animacaoId":str(resultado["transformacaoBatalha"]["animacaoId"])}


## Avança uma etapa por turno. A sequência decide o evento e se a criatura perde a ação.
static func avancar_transformacao_batalha(criatura: Dictionary) -> Dictionary:
	var resultado := criatura.duplicate(true)
	var transformacao: Dictionary = resultado.get("transformacaoBatalha", {})
	if not bool(transformacao.get("emAndamento", false)):
		return {"ok":false,"erro":"A criatura não está em transformação."}
	var restantes := maxi(0, int(transformacao.get("turnosRestantes", 0)) - 1)
	transformacao["turnosRestantes"] = restantes
	if restantes > 0:
		resultado["transformacaoBatalha"] = transformacao
		return {
			"ok":true,"criatura":resultado,
			"evento":str(transformacao.get("eventoContinua", "transformacao_continua")),
			"eventoId":str(transformacao.get("eventoId", "")),
			"animacaoId":str(transformacao.get("animacaoId", "")),
			"turnosRestantes":restantes,
			"criaturaPodeAtacar":not bool(transformacao.get("bloqueiaAcao", true))
		}
	var forma: Dictionary = transformacao.get("formaAlvo", {})
	if forma.is_empty():
		return {"ok":false,"erro":"A forma de evolução não está registrada."}
	for chave in ["nome", "vidaMaxima", "ataque", "defesa", "agilidade", "poderMagico", "manaMaxima", "elemento", "imagemId", "identidadeVisual", "anatomia", "partesCorporais", "padroesAtaque", "habilidades", "porte", "tipoCorpo"]:
		if forma.has(chave):
			resultado[chave] = forma[chave].duplicate(true) if forma[chave] is Array or forma[chave] is Dictionary else forma[chave]
	if forma.has("vidaMaxima"):
		resultado["vida"] = mini(maxi(1, int(forma["vidaMaxima"])), maxi(1, int(resultado.get("vida", 1))))
	resultado["formaAtualId"] = str(forma.get("id", ""))
	var evento_final := str(transformacao.get("eventoFinal", "transformacao_concluida"))
	transformacao["estado"] = "concluida"
	transformacao["emAndamento"] = false
	transformacao["concluida"] = true
	transformacao["turnosRestantes"] = 0
	transformacao["formaAlvo"] = {}
	resultado["transformacaoBatalha"] = transformacao
	resultado["turnoBatalha"] = int(resultado.get("turnoBatalha", 0)) + 1
	return {
		"ok":true,"criatura":resultado,"evento":evento_final,
		"eventoId":str(transformacao.get("eventoId", "")),
		"animacaoId":str(transformacao.get("animacaoId", "")),
		"criaturaPodeAtacar":true
	}


static func criatura_pode_agir_na_batalha(criatura: Dictionary) -> bool:
	var transformacao: Dictionary = criatura.get("transformacaoBatalha", {})
	if not bool(transformacao.get("emAndamento", false)):
		return true
	if not bool(transformacao.get("bloqueiaAcao", true)):
		return true
	return str(transformacao.get("estado", "")) != str(transformacao.get("faseBloqueante", ""))
