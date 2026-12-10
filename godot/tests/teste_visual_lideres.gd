extends SceneTree

const Visual = preload("res://scripts/criatura_errante_visual.gd")

func _initialize() -> void:
	var lider := Visual.new()
	lider.configurar({
		"id":"lider_visual_teste",
		"nome":"Sentinela",
		"lider":true,
		"titulo":"Líder do grupo",
		"auraLider":true,
		"identidadeVisual":{
			"tipo":"lider_comum",
			"padraoCorporal":"listras de liderança",
			"marcaDistintiva":"marca na testa",
			"aderecoNatural":"crista elevada",
			"auraAtiva":true,
			"auraTipo":"halo pulsante",
			"auraCor":"#75D6C6",
			"auraIntensidade":1.0,
			"auraEscala":1.0
		}
	})
	root.add_child(lider)
	if not lider.aura_lider or lider.identidade_visual.is_empty():
		_falhar("O líder comum não recebeu a aura e a identidade visual.")
		return
	if not lider.eh_lider:
		_falhar("O marcador visual não reconheceu a liderança.")
		return
	lider.definir_lider(false)
	if lider.aura_lider:
		_falhar("A aura deve desaparecer quando o indivíduo deixa de ser líder.")
		return
	lider.definir_lider(true, {"auraAtiva":true,"auraCor":"#F2A65A","auraIntensidade":1.35,"auraEscala":1.25})
	if not lider.aura_lider or str(lider.identidade_visual.get("auraCor", "")) != "#F2A65A":
		_falhar("A identidade visual não foi atualizada após sucessão.")
		return
	var mutante := Visual.new()
	mutante.configurar({
		"id":"criatura_mutante_teste",
		"nome":"Predador Mutante",
		"lider":false,
		"mutacoes":[
			{"id":"carapaca_reforcada","nome":"Carapaça reforçada"},
			{"id":"olhos_arcanos","nome":"Olhos arcanos"},
			{"id":"chifres_de_guerra","nome":"Chifres de guerra"},
			{"id":"nucleo_mistico","nome":"Núcleo místico"}
		]
	})
	root.add_child(mutante)
	if mutante.mutacoes.size() != 4 or mutante.eh_lider:
		_falhar("As mutações persistentes não foram carregadas separadamente da liderança.")
		return
	var aracnideo := Visual.new()
	aracnideo.configurar({
		"id":"grupo:aranha_arcana_01",
		"nome":"Aranha Arcana",
		"especieId":"aranha_arcana",
		"ecossistemaId":"floresta_arcana",
		"bioma":"bosque_nevoento",
		"habitat":"copa_arvores",
		"raridade":"raro",
		"rank":"C"
	})
	root.add_child(aracnideo)
	if aracnideo.especie_id != "aranha_arcana" or aracnideo.obter_familia_visual() != "inseto" or aracnideo.habitat != "copa_arvores" or aracnideo.bioma != "bosque_nevoento":
		_falhar("O visual não preservou a identidade ecológica recebida no snapshot do grupo.")
		return
	var elemental := Visual.new()
	elemental.configurar({"id":"grupo:golem_cristal","nome":"Golem de Cristal","especieId":"golem_cristal","habitat":"caverna","bioma":"montanha"})
	root.add_child(elemental)
	if elemental.obter_familia_visual() != "mineral":
		_falhar("A espécie mineral foi reduzida à silhueta quadrúpede genérica.")
		return
	var predador_caverna := Visual.new()
	predador_caverna.configurar({"id":"predador_caverna","nome":"Predador da Caverna","especieId":"predador_caverna","habitat":"caverna","bioma":"montanha"})
	root.add_child(predador_caverna)
	if predador_caverna.obter_familia_visual() != "quadrupede":
		_falhar("A palavra caverna foi confundida com a família ave.")
		return
	var ave_fenix := Visual.new()
	ave_fenix.configurar({"id":"ave_fenix","nome":"Fênix","especieId":"ave_de_fogo","habitat":"ninho_aereo","bioma":"montanha"})
	root.add_child(ave_fenix)
	if ave_fenix.obter_familia_visual() != "ave":
		_falhar("A classificação por token não reconheceu uma espécie explicitamente aviária.")
		return
	var planador := Visual.new()
	planador.configurar({"id":"planador_do_ninho","nome":"Planador","especieId":"planador_arcano","habitat":"ninho_aereo","bioma":"montanha"})
	root.add_child(planador)
	if planador.obter_familia_visual() != "ave":
		_falhar("A pista de habitat aéreo deixou de reconhecer uma espécie sem nome aviário.")
		return
	await process_frame
	print("TESTE VISUAL DE LÍDERES, AURAS E MUTAÇÕES: aprovado.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE VISUAL DE LÍDERES E AURAS: " + mensagem)
	quit(1)
