extends SceneTree

const LUNAR = preload("res://scripts/sistema_ecologia_lunar.gd")

func _initialize() -> void:
	_validar_mecanicas_independentes()
	_validar_catalogo_e_respawn()
	_validar_peso_por_ecossistema()
	_validar_populacao_lunar()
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
	if criaturas.size() != 2:
		_falhar("Catálogo da Lua Cheia não retornou suas duas espécies.")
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
  "intervaloRespawnHorasLunar":720.0,
  "limiteGrupoLunar":1,
  "ecologiaLunar":{"densidadeMaxima":0.005}
 }
 var config := {"quantidadeInicial":20,"minima":5,"maxima":80,"nascimentosPorDia":4.0,"mortesPorDia":1.0}
 var ajustada: Dictionary = populacao.configurar_por_criatura(config, criatura)
 if ajustada.is_empty() or int(ajustada.maxima) != 1 or int(ajustada.quantidadeInicial) != 1:
  _falhar("Espécie de Eclipse não recebeu população singular.")
  return
 var morte := 300000
 if populacao.calcular_proximo_respawn(criatura, morte) != morte + 720 * 3600:
  _falhar("Respawn lunar não respeitou o ciclo de 30 dias.")

func _falhar(mensagem: String) -> void:
	push_error("TESTE ECOLOGIA LUNAR AVANÇADA: " + mensagem)
	quit(1)
