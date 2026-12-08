extends SceneTree

const CATALOGO = preload("res://scripts/catalogo_familias_criaturas_25d.gd")
const ECOLOGIA = preload("res://scripts/sistema_ecologia_familias_criaturas.gd")
const DROPS = preload("res://scripts/sistema_drops.gd")
const VARIACOES = preload("res://scripts/sistema_variacoes_ecossistema.gd")
const REPOSITORIO_CRIATURAS = preload("res://scripts/repositorio_criaturas_servidor.gd")


func _initialize() -> void:
	_validar_familias_completas()
	_validar_chances_por_habitat()
	_validar_plano_sem_familias_repetidas()
	_validar_anatomia_atributos_e_drops()
	_validar_atributos_alteram_rendimento()
	print("OK: 49 famílias com chance ecológica, atributos próprios e drops anatômicos válidos.")
	quit(0)


func _validar_familias_completas() -> void:
	var familias := CATALOGO.listar_familias()
	if familias.size() != 49:
		_falhar("O catálogo deve conter exatamente 49 famílias.")
		return
	for familia in familias:
		if not ECOLOGIA.GRUPO_POR_FAMILIA.has(familia):
			_falhar("Família sem grupo anatômico/ecológico: " + familia)
			return
		if not ECOLOGIA.PESO_BASE.has(familia) or float(ECOLOGIA.PESO_BASE[familia]) <= 0.0:
			_falhar("Família sem peso de aparição válido: " + familia)
			return
		var grupo := str(ECOLOGIA.GRUPO_POR_FAMILIA[familia])
		if not ECOLOGIA.ATRIBUTOS_POR_GRUPO.has(grupo) or not ECOLOGIA.DROPS_POR_GRUPO.has(grupo) or not ECOLOGIA.PARTES_POR_GRUPO.has(grupo):
			_falhar("Perfil incompleto para a família: " + familia)
			return
		var aparece_em_habitat := false
		for habitat_id in ECOLOGIA.GRUPOS_POR_HABITAT:
			if habitat_id == "qualquer":
				continue
			var grupos_habitat: Array = ECOLOGIA.GRUPOS_POR_HABITAT[habitat_id]
			if grupos_habitat.has(grupo):
				aparece_em_habitat = true
				break
		if not aparece_em_habitat:
			_falhar("Família sem habitat com chance de aparição: " + familia)
			return


func _validar_chances_por_habitat() -> void:
	var contexto := {
		"ecossistemaId":"floresta_arcana",
		"bioma":"floresta_umida",
		"habitat":"bosque",
		"variationSlot":"teste_slot_deterministico",
		"agua":false
	}
	var primeiro: Dictionary = ECOLOGIA.selecionar_familia(contexto)
	var segundo: Dictionary = ECOLOGIA.selecionar_familia(contexto)
	if primeiro.is_empty() or segundo.is_empty():
		_falhar("A seleção ecológica não encontrou famílias para a floresta.")
		return
	if str(primeiro.get("familiaVisualId", "")) != str(segundo.get("familiaVisualId", "")):
		_falhar("A seleção da família mudou para o mesmo slot persistente.")
		return
	var chance := float(primeiro.get("chanceAparicaoPercentual", 0.0))
	if chance <= 0.0 or chance > 100.0:
		_falhar("A chance percentual de aparição não é válida.")
		return
	var caverna := contexto.duplicate(true)
	caverna["habitat"] = "caverna_subterranea"
	caverna["variationSlot"] = "teste_caverna"
	var perfil_caverna: Dictionary = ECOLOGIA.selecionar_familia(caverna)
	if perfil_caverna.is_empty() or str(perfil_caverna.get("categoriaHabitat", "")) != "caverna":
		_falhar("A classificação de habitat subterrâneo falhou.")
		return


func _validar_plano_sem_familias_repetidas() -> void:
	var resultado: Dictionary = VARIACOES.criar_plano({
		"ecosystemId":"floresta_arcana",
		"biome":"floresta_umida",
		"habitat":"bosque",
		"rank":"E",
		"danger":5,
		"terreno":"floresta",
		"agua":false
	}, 7)
	if not bool(resultado.get("ok", false)):
		_falhar("O plano de fauna não foi criado com famílias ecológicas.")
		return
	var vistas := {}
	for slot in resultado.get("plano", []):
		var familia := str(slot.get("familiaVisualPreferida", ""))
		if familia.is_empty() or vistas.has(familia):
			_falhar("O plano repetiu uma família ou deixou um slot sem anatomia.")
			return
		vistas[familia] = true
		var chance := float(slot.get("chanceAparicaoPercentual", 0.0))
		if chance <= 0.0 or chance > 100.0:
			_falhar("O plano não registrou a chance real da família escolhida.")
			return


func _validar_anatomia_atributos_e_drops() -> void:
	for familia in CATALOGO.listar_familias():
		var criatura := {
			"id":"teste_" + familia,
			"nome":"Criatura " + familia,
			"rank":"E",
			"vida":100,
			"ataque":20,
			"defesa":10,
			"agilidade":20,
			"poderMagico":10,
			"manaMaxima":20,
			"tabelaDrops":[],
			"anatomia":{}
		}
		var preparada: Dictionary = ECOLOGIA.aplicar_perfil(criatura, {
			"familiaVisualPreferida":familia,
			"chanceAparicaoPercentual":2.5
		})
		if preparada.is_empty():
			_falhar("Não foi possível aplicar o perfil de " + familia)
			return
		if str(preparada.get("familiaVisualId", "")) != familia:
			_falhar("A família visual não foi preservada para " + familia)
			return
		if not ECOLOGIA.validar_perfil_familia(preparada):
			_falhar("A anatomia não corresponde ao perfil de " + familia)
			return
		var tabela: Array = preparada.get("tabelaDrops", [])
		if not DROPS.validar_tabela_criatura(tabela):
			_falhar("A tabela de drops anatômicos é inválida para " + familia)
			return
		var anatomia: Dictionary = preparada.get("anatomia", {})
		var partes: Array = anatomia.get("partesCorporais", [])
		for drop in tabela:
			if str(drop.get("categoria", "material")) != "material":
				continue
			var parte := str(drop.get("parteCorporal", ""))
			if parte.is_empty() or not partes.has(parte):
				_falhar("Drop sem parte corporal real em " + familia)
				return
			if not DROPS.familia_compativel_com_parte(str(drop.get("familiaMaterialId", "")), parte):
				_falhar("Material incompatível com a parte corporal em " + familia)
				return
		if float(preparada.get("chanceAparicaoPercentual", 0.0)) != 2.5:
			_falhar("A chance de aparição não foi persistida em " + familia)
			return
		var ficha: Dictionary = preparada.duplicate(true)
		ficha.merge({
			"id":"teste_registro_" + familia,
			"nome":"Criatura de teste " + familia,
			"descricao":"Ficha de validação da família anatômica.",
			"rank":"E",
			"raridade":"comum",
			"nivel":1,
			"vidaMaxima":100,
			"ataque":20,
			"defesa":10,
			"manaMaxima":20,
			"agilidade":20,
			"poderMagico":10,
			"experienciaBase":1,
			"perigo":1,
			"ecossistemaId":"floresta_arcana",
			"bioma":"floresta_umida",
			"habitat":"bosque",
			"habilidades":[],
			"ecologia":null
		}, true)
		var repositorio = REPOSITORIO_CRIATURAS.new("user://teste_ecologia_familias.json")
		if not repositorio.validar_criatura(ficha):
			_falhar("O repositório do servidor rejeitou a ficha da família " + familia)
			return


func _validar_atributos_alteram_rendimento() -> void:
	var base := {
		"id":"teste_atributos",
		"nome":"Criatura de teste",
		"rank":"E",
		"vida":100,
		"vidaMaxima":100,
		"ataque":100,
		"defesa":100,
		"agilidade":100,
		"poderMagico":100,
		"manaMaxima":100,
		"tabelaDrops":[],
		"anatomia":{}
	}
	var gigante: Dictionary = ECOLOGIA.aplicar_perfil(base, {"familiaVisualPreferida":"gigante"})
	var aviano: Dictionary = ECOLOGIA.aplicar_perfil(base, {"familiaVisualPreferida":"aviano"})
	if int(gigante.get("vida", 0)) <= int(aviano.get("vida", 0)):
		_falhar("O perfil gigante não recebeu sua resistência superior.")
		return
	if int(aviano.get("agilidade", 0)) <= int(gigante.get("agilidade", 0)):
		_falhar("O perfil aviano não recebeu sua agilidade superior.")
		return
	var drops_gigante: Array = gigante.get("tabelaDrops", [])
	var drops_aviano: Array = aviano.get("tabelaDrops", [])
	if int(drops_gigante[0].get("quantidadeMaxima", 0)) <= int(drops_aviano[0].get("quantidadeMaxima", 0)):
		_falhar("O rendimento do material não refletiu os atributos de resistência.")
		return
	if float(drops_gigante[0].get("chance", 0.0)) <= float(drops_aviano[0].get("chance", 0.0)):
		_falhar("A chance de obtenção do material não refletiu a robustez anatômica.")
		return


func _falhar(mensagem: String) -> void:
	push_error("TESTE ECOLOGIA DAS FAMÍLIAS: " + mensagem)
	quit(1)
