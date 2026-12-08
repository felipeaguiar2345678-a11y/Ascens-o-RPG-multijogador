extends SceneTree
const POP = preload("res://scripts/sistema_populacao_criaturas.gd")
const GEAR = preload("res://scripts/gerador_equipamentos_criaturas.gd")
const LUNAR = preload("res://scripts/sistema_ecologia_lunar.gd")
const DROPS = preload("res://scripts/sistema_drops.gd")
const EQUIPAMENTOS = preload("res://scripts/sistema_equipamentos.gd")
func _initialize() -> void:
	_validar_populacao()
	_validar_equipamento_anatomico()
	_validar_exclusividade_lunar()
	print("OK: densidade ecológica, equipamentos temáticos e exclusividade lunar.")
	quit(0)
func _validar_populacao() -> void:
	var base := {"quantidadeInicial":20,"minima":5,"maxima":80,"nascimentosPorDia":4.0,"mortesPorDia":1.0}
	var comum := POP.configurar_por_familia(base, "bestial")
	var raro := POP.configurar_por_familia(base, "cosmico")
	if comum.is_empty() or raro.is_empty() or int(comum.maxima) <= int(raro.maxima):
		_falhar("Famílias comuns não receberam capacidade maior que famílias raras.")
		return
	var criatura_comum := {"familiaVisualId":"bestial"}
	var criatura_rara := {"familiaVisualId":"cosmico"}
	if POP.fator_frequencia_encontro(criatura_comum) <= POP.fator_frequencia_encontro(criatura_rara):
		_falhar("A frequência de encontros não respeita o peso ecológico.")
func _validar_equipamento_anatomico() -> void:
	var criatura := {"id":"dragao_teste","nome":"Dragão das Cinzas","rank":"S","elemento":"fogo","familiaVisualId":"draconico","anatomia":{"partesCorporais":["escamas","chifres","garras","asas","cauda"]}}
	var item: Dictionary = GEAR.criar_projeto(criatura, 20, 123, "armadura")
	if item.is_empty() or not str(item.get("materialOrigem","")).contains("escamas") or str(item.get("familiaVisualOrigem","")) != "draconico":
		_falhar("O equipamento do dragão perdeu a identidade anatômica.")
		return
	var entrada := GEAR.criar_entrada_drop(criatura,20,124,"armadura")
	entrada["chance"] = 1.0
	var rolagem := DROPS.resolver_tabela([entrada],str(criatura.id),{"semente":123,"periodo":"dia"})
	if rolagem.size() != 1 or not bool(rolagem[0].get("obtido",false)) or rolagem[0].get("equipamentoGerado",{}).is_empty():
		_falhar("A rolagem de loot não preservou o projeto de equipamento.")
		return
	var equipamento_persistido := EQUIPAMENTOS.obter(str(entrada.get("itemId","")))
	if equipamento_persistido.is_empty() or str(equipamento_persistido.get("familiaVisualOrigem","")) != "draconico":
		_falhar("O equipamento gerado não pode ser resolvido pelo catálogo de equipamentos.")
func _validar_exclusividade_lunar() -> void:
	var criatura := {"eventoCelesteExclusivo":"lua_negra","somenteDuranteEventoLunar":true,"periodoAtividade":"noturna"}
	if LUNAR.criatura_disponivel_no_evento(criatura, "dia", {"eventosAtivos":["lua_negra"]}):
		_falhar("Criatura lunar apareceu durante o dia.")
	if LUNAR.criatura_disponivel_no_evento(criatura, "noite", {"eventosAtivos":["lua_azul"]}):
		_falhar("Criatura da Lua Negra apareceu em outro fenômeno.")
	if not LUNAR.criatura_disponivel_no_evento(criatura, "noite", {"eventosAtivos":["lua_negra"]}):
		_falhar("Criatura não apareceu durante sua própria lua.")
func _falhar(mensagem: String) -> void:
	push_error("TESTE ECOLOGIA AVANÇADA: " + mensagem)
	quit(1)
