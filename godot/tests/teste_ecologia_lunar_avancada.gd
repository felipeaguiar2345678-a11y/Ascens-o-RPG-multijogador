extends SceneTree

const LUNAR = preload("res://scripts/sistema_ecologia_lunar.gd")
const CICLO = preload("res://scripts/sistema_ciclo_noturno.gd")
const DESCOBERTAS = preload("res://scripts/sistema_descobertas_lunares.gd")

func _initialize() -> void:
	_validar_mecanicas_independentes()
	_validar_catalogo_e_respawn()
	_validar_peso_por_ecossistema()
	_validar_populacao_lunar()
	_validar_sorteio_por_noite()
	_validar_chefe_pistas_e_persistencia()
	print("OK: oito ecologias lunares independentes, exclusividade, densidade e respawn.")
	quit(0)

func _validar_mecanicas_independentes() -> void:
	var tipos := {}
	for evento_id in LUNAR.PERFIS_LUNARES.keys():
		var mecanica: Dictionary = LUNAR.obter_mecanica_evento(str(evento_id))
		if mecanica.is_empty():
			_falhar("Fenômeno sem mecânica própria: " + str(evento_id))
			return
		var tipo := str(mecanica.get("tipo", ""))
		if tipo.is_empty() or tipos.has(tipo):
			_falhar("Mecânica lunar vazia ou repetida: " + str(evento_id))
			return
		tipos[tipo] = true
		if float(mecanica.get("densidadeMaxima", 0.0)) <= 0.0 or float(mecanica.get("respawnHoras", 0.0)) <= 0.0:
			_falhar("Densidade ou respawn inválidos: " + str(evento_id))
			return
	if tipos.size() != 8:
		_falhar("Nem todos os oito fenômenos possuem comportamento independente.")

func _validar_catalogo_e_respawn() -> void:
	var contexto := LUNAR.criar_contexto_lunar("noite", {"eventos":["lua_cheia"]}, 12)
	var criaturas: Array = LUNAR.listar_criaturas_lunares("floresta_arcana", "bosque", contexto)
	if criaturas.size() != 4:
		_falhar("Catálogo da Lua Cheia deve retornar três espécies e um chefe.")
		return
	for criatura in criaturas:
		if not criatura.has("ecologiaLunar") or not bool(criatura.get("exclusivaNoturna", false)):
			_falhar("Ficha lunar não recebeu sua ecologia própria.")
			return
	var eclipse := LUNAR.obter_mecanica_evento("eclipse")
	var agora := 200000
	if LUNAR.pode_reaparecer({"proximoRespawnUnix":agora + 100,"exemplarVivo":false}, agora, "eclipse"):
		_falhar("Exemplar de Eclipse reapareceu antes do prazo.")
		return
	if LUNAR.pode_reaparecer({"proximoRespawnUnix":agora - 1,"exemplarVivo":true}, agora, "eclipse"):
		_falhar("Exemplar único de Eclipse reapareceu enquanto ainda está vivo.")
		return
	if not LUNAR.pode_reaparecer({"proximoRespawnUnix":agora - 1,"exemplarVivo":false}, agora, "eclipse"):
		_falhar("Exemplar de Eclipse não pode retornar após seu prazo.")

func _validar_peso_por_ecossistema() -> void:
	var criatura := {"eventoCelesteExclusivo":"lua_negra","somenteDuranteEventoLunar":true}
	var contexto := {"periodo":"noite","eventosAtivos":["lua_negra"],"ecossistemaId":"sombras"}
	if LUNAR.calcular_peso_aparicao(criatura, contexto, "pantano") <= 0.0:
		_falhar("Lua Negra não gerou peso em seu ecossistema permitido.")
		return
	contexto["ecossistemaId"] = "floresta_arcana"
	if LUNAR.calcular_peso_aparicao(criatura, contexto, "pantano") != 0.0:
		_falhar("Lua Negra vazou para ecossistema não permitido.")
		return
	contexto["ecossistemaId"] = "sombras"
	contexto["periodo"] = "dia"
	if LUNAR.calcular_peso_aparicao(criatura, contexto, "pantano") != 0.0:
		_falhar("Criatura lunar recebeu peso durante o dia.")

func _validar_populacao_lunar() -> void:
	var populacao = preload("res://scripts/sistema_populacao_criaturas.gd")
	var criatura := {
		"id":"eclipse_unico",
		"familiaVisualId":"cosmico",
		"eventoCelesteExclusivo":"eclipse",
		"capacidadePopulacionalLunar":0.005,
		"intervaloRespawnHorasLunar":72.0,
		"limiteGrupoLunar":1,
		"ecologiaLunar":{"densidadeMaxima":0.005}
	}
	var config := {"quantidadeInicial":20,"minima":5,"maxima":80,"nascimentosPorDia":4.0,"mortesPorDia":1.0}
	var ajustada: Dictionary = populacao.configurar_por_criatura(config, criatura)
	if ajustada.is_empty() or int(ajustada.maxima) != 1 or int(ajustada.quantidadeInicial) != 1:
		_falhar("Espécie de Eclipse não recebeu população singular.")
		return
	var morte := 300000
	if populacao.calcular_proximo_respawn(criatura, morte) != morte + 72 * 3600:
		_falhar("Respawn lunar não respeitou o ciclo de 3 dias.")

func _validar_sorteio_por_noite() -> void:
	var soma := 0.0
	if not is_equal_approx(LUNAR.probabilidade_noite("eclipse"), 0.30):
		_falhar("A chance do Eclipse deve ser 0,30% por noite.")
		return
	for evento_id in LUNAR.CHANCES_POR_NOITE:
		var chance := LUNAR.probabilidade_noite(str(evento_id))
		if chance <= 0.0 or chance > 100.0:
			_falhar("Probabilidade noturna inválida: " + str(evento_id))
			return
		soma += chance
	if soma >= 100.0:
		_falhar("As chances lunares precisam reservar espaço para noites comuns.")
		return
	var a: Array = LUNAR.sortear_eventos_inicio_noite(987654, 42)
	var b: Array = LUNAR.sortear_eventos_inicio_noite(987654, 42)
	if a != b or a.size() > 1:
		_falhar("Sorteio lunar não é determinístico ou selecionou vários fenômenos.")
		return
	var contexto := CICLO.criar_contexto_por_tempo_unix(987654321, 987654)
	if contexto.is_empty() or not contexto.has("eventoCeleste"):
		_falhar("Relógio não integrou o sorteio lunar noturno.")

func _validar_chefe_pistas_e_persistencia() -> void:
	for evento_id in LUNAR.PERFIS_LUNARES:
		var chefe := LUNAR.obter_chefe_lunar(str(evento_id))
		if chefe.is_empty() or str(chefe.get("habilidade", "")).is_empty():
			_falhar("Fenômeno sem chefe ou habilidade assinatura: " + str(evento_id))
			return
		var pista := LUNAR.gerar_pista_ambiental(str(evento_id), 0, 77)
		if pista.is_empty() or bool(pista.get("localizacaoRevelada", true)):
			_falhar("Pista ambiental revelou localização ou não foi gerada.")
			return
	var estado := DESCOBERTAS.criar_documento()
	estado = DESCOBERTAS.registrar_pista(estado, "chefe_teste", {"pista":"uivos_distantes","estagio":1}, 500000)
	estado = DESCOBERTAS.atualizar_chefe(estado, "chefe_teste", "vivo", 500100)
	estado = DESCOBERTAS.atualizar_chefe(estado, "chefe_teste", "derrotado", 500200)
	estado = DESCOBERTAS.registrar_pista(estado, "chefe_teste", {"pista":"pegadas_prateadas","estagio":2}, 500300)
	estado = DESCOBERTAS.registrar_pista(estado, "chefe_teste", {"pista":"ramos_arranhados","estagio":3}, 500400)
	if not DESCOBERTAS.documento_valido(estado) or str(estado.chefes.chefe_teste.estado) != "derrotado":
		_falhar("Novas pistas não podem apagar o estado de derrota do chefe.")
		return
	if int(estado.pistas.chefe_teste.estagio) != 3 or estado.chefes.chefe_teste.pistas.size() != 3:
		_falhar("As três etapas de pistas ambientais não foram preservadas.")
		return
	estado = DESCOBERTAS.registrar_descoberta(estado, "lunar_leviata_eclipse", "uid_teste", 99, 500300)
	if DESCOBERTAS.obter_descoberta(estado, "lunar_leviata_eclipse").is_empty():
		_falhar("Descoberta da criatura não foi persistida.")

func _falhar(mensagem: String) -> void:
	push_error("TESTE ECOLOGIA LUNAR AVANÇADA: " + mensagem)
	quit(1)
