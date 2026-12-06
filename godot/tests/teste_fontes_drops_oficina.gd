extends SceneTree

const SistemaOficina = preload("res://scripts/sistema_oficina.gd")
const SistemaDrops = preload("res://scripts/sistema_drops.gd")

func _initialize() -> void:
	var catalogo := [
		{"criaturaId":"fera_bosque_teste","criaturaNome":"Fera do Bosque","ecossistemaId":"floresta_arcana","bioma":"bosque","habitat":"clareira","rank":"E","nivel":4,"chefe":false,"itemId":"osso_fera_teste","itemNome":"Osso da Fera","familiaMaterialId":"osso","raridade":"comum","chanceBasePercentual":40.0,"quantidadeMinima":1,"quantidadeMaxima":2},
		{"criaturaId":"fera_bosque_teste","criaturaNome":"Fera do Bosque","ecossistemaId":"floresta_arcana","bioma":"bosque","habitat":"clareira","rank":"E","nivel":4,"chefe":false,"itemId":"couro_fera_teste","itemNome":"Couro da Fera","familiaMaterialId":"couro","raridade":"comum","chanceBasePercentual":30.0,"quantidadeMinima":1,"quantidadeMaxima":1},
		{"criaturaId":"fera_bosque_teste","criaturaNome":"Fera do Bosque","ecossistemaId":"floresta_arcana","bioma":"bosque","habitat":"clareira","rank":"E","nivel":4,"chefe":false,"itemId":"presa_fera_teste","itemNome":"Presa da Fera","familiaMaterialId":"presa","raridade":"comum","chanceBasePercentual":20.0,"quantidadeMinima":1,"quantidadeMaxima":1}
	]
	var fontes := SistemaOficina.listar_fontes_materiais_receita(catalogo, "espada_madeira")
	if fontes.size() != 2:
		_falhar("A receita deve mostrar apenas fontes de osso e couro.")
		return
	var familias: Array = []
	for fonte in fontes:
		familias.append(str(fonte.get("familiaMaterialId", "")))
		if str(fonte.get("criaturaId", "")) != "fera_bosque_teste" or str(fonte.get("bioma", "")) != "bosque":
			_falhar("A fonte perdeu a espécie ou o bioma de origem.")
			return
		if int(fonte.get("quantidadeNecessariaReceita", 0)) < 1:
			_falhar("A fonte não informa a quantidade exigida pela receita.")
			return
	if not familias.has("osso") or not familias.has("couro") or familias.has("presa"):
		_falhar("A oficina não filtrou corretamente as famílias da receita.")
		return
	if not SistemaOficina.listar_fontes_materiais_receita(catalogo, "receita_inexistente").is_empty():
		_falhar("Receita inexistente retornou fontes de materiais.")
		return

	# A receita rara exige osso incomum e essência arcana rara; fontes inferiores não podem aparecer.
	var catalogo_raro := catalogo.duplicate(true)
	catalogo_raro.append_array([
		{"criaturaId":"lobo_arcano_teste","criaturaNome":"Lobo Arcano","ecossistemaId":"floresta_arcana","bioma":"bosque","habitat":"ruinas","rank":"C","nivel":18,"chefe":false,"itemId":"essencia_comum_teste","itemNome":"Essência Fraca","familiaMaterialId":"essencia_arcana","raridade":"comum","chanceBasePercentual":50.0,"quantidadeMinima":1,"quantidadeMaxima":2},
		{"criaturaId":"guardiao_arcano_teste","criaturaNome":"Guardião Arcano","ecossistemaId":"floresta_arcana","bioma":"bosque_arcano","habitat":"ruinas","rank":"B","nivel":32,"chefe":true,"itemId":"essencia_rara_teste","itemNome":"Núcleo do Guardião","familiaMaterialId":"essencia_arcana","raridade":"raro","chanceBasePercentual":12.0,"quantidadeMinima":1,"quantidadeMaxima":1},
		{"criaturaId":"lobo_arcano_teste","criaturaNome":"Lobo Arcano","ecossistemaId":"floresta_arcana","bioma":"bosque","habitat":"ruinas","rank":"C","nivel":18,"chefe":false,"itemId":"osso_incomum_teste","itemNome":"Osso Reforçado","familiaMaterialId":"osso","raridade":"incomum","chanceBasePercentual":30.0,"quantidadeMinima":1,"quantidadeMaxima":2},
		{"criaturaId":"fera_bosque_teste","criaturaNome":"Fera do Bosque","ecossistemaId":"floresta_arcana","bioma":"bosque","habitat":"clareira","rank":"E","nivel":4,"chefe":false,"itemId":"couro_comum_teste","itemNome":"Couro da Fera","familiaMaterialId":"couro","raridade":"comum","chanceBasePercentual":30.0,"quantidadeMinima":1,"quantidadeMaxima":1}
	])
	var fontes_raras := SistemaOficina.listar_fontes_materiais_receita(catalogo_raro, "cetro_brotos")
	var viu_essencia_rara := false
	var viu_osso_incomum := false
	for fonte_rara in fontes_raras:
		var familia_rara := str(fonte_rara.get("familiaMaterialId", ""))
		var raridade_fonte := str(fonte_rara.get("raridade", ""))
		if familia_rara == "essencia_arcana":
			if raridade_fonte == "comum":
				_falhar("Fonte comum de essência apareceu para uma receita que exige raridade rara.")
				return
			if raridade_fonte == "raro":
				viu_essencia_rara = true
		if familia_rara == "osso" and raridade_fonte == "incomum":
			viu_osso_incomum = true
	if not viu_essencia_rara or not viu_osso_incomum:
		_falhar("A receita rara não apresentou fontes que atendem às raridades mínimas.")
		return
	var inventario_insuficiente := [
		{"itemId":"essencia_comum_teste","familiaMaterialId":"essencia_arcana","categoria":"material","raridade":"comum","quantidade":10},
		{"itemId":"osso_incomum_teste","familiaMaterialId":"osso","categoria":"material","raridade":"incomum","quantidade":10},
		{"itemId":"couro_comum_teste","familiaMaterialId":"couro","categoria":"material","raridade":"comum","quantidade":10}
	]
	if bool(SistemaOficina.validar_inventario(inventario_insuficiente, "cetro_brotos").get("ok", false)):
		_falhar("Essência comum foi aceita para fabricar o cetro raro.")
		return
	inventario_insuficiente.append({"itemId":"essencia_rara_teste","familiaMaterialId":"essencia_arcana","categoria":"material","raridade":"raro","quantidade":2})
	if not bool(SistemaOficina.validar_inventario(inventario_insuficiente, "cetro_brotos").get("ok", false)):
		_falhar("Materiais com raridade mínima correta foram recusados para o cetro raro.")
		return

	# Integração real: a oficina recebe fontes produzidas pelo catálogo de drops das criaturas,
	# não uma lista paralela inventada pela receita.
	var criatura_catalogo := {
		"id":"urso_runa_integracao",
		"nome":"Urso Rúnico",
		"ecossistemaId":"floresta_arcana",
		"bioma":"bosque_arcano",
		"habitat":"ruinas_antigas",
		"rank":"C",
		"nivel":22,
		"chefe":false,
		"tabelaDrops":[
			{"itemId":"osso_urso_runa","nome":"Osso Rúnico","categoria":"material","familiaMaterialId":"osso","parteCorporal":"ossos","raridade":"incomum","chance":0.35,"quantidadeMinima":1,"quantidadeMaxima":2},
			{"itemId":"essencia_urso_runa","nome":"Essência Rúnica","categoria":"material","familiaMaterialId":"essencia_arcana","parteCorporal":"nucleo","raridade":"raro","chance":0.12,"quantidadeMinima":1,"quantidadeMaxima":1},
			{"itemId":"couro_urso_runa","nome":"Couro Rúnico","categoria":"material","familiaMaterialId":"couro","parteCorporal":"pele","raridade":"comum","chance":0.45,"quantidadeMinima":1,"quantidadeMaxima":2},
			{"itemId":"presa_urso_runa","nome":"Presa Rúnica","categoria":"material","familiaMaterialId":"presa","parteCorporal":"presas","raridade":"raro","chance":0.08,"quantidadeMinima":1,"quantidadeMaxima":1}
		]
	}
	var catalogo_real := SistemaDrops.catalogar_fontes_materiais([criatura_catalogo])
	var fontes_reais := SistemaOficina.listar_fontes_materiais_receita(catalogo_real, "cetro_brotos")
	if fontes_reais.size() != 3:
		_falhar("A Ferraria não filtrou os três materiais reais exigidos pela receita rara.")
		return
	var encontrou_origem_completa := false
	for fonte_real in fontes_reais:
		if str(fonte_real.get("criaturaId", "")) != "urso_runa_integracao":
			_falhar("O catálogo real perdeu o identificador da criatura de origem.")
			return
		if str(fonte_real.get("bioma", "")) != "bosque_arcano" or str(fonte_real.get("habitat", "")) != "ruinas_antigas":
			_falhar("O catálogo real perdeu bioma ou habitat da criatura.")
			return
		if str(fonte_real.get("familiaMaterialId", "")) == "essencia_arcana" and str(fonte_real.get("parteCorporal", "")) == "nucleo":
			if str(fonte_real.get("raridade", "")) == "raro" and float(fonte_real.get("chanceBasePercentual", 0.0)) == 12.0:
				encontrou_origem_completa = true
	if not encontrou_origem_completa:
		_falhar("A origem anatômica e a chance do drop raro não chegaram à Ferraria.")
		return

	# Fontes inválidas nunca devem aparecer como materiais caçáveis na Ferraria.
	var catalogo_malformado := [{
		"id":"criatura_com_drops_malformados", "nome":"Criatura de Teste",
		"tabelaDrops":[
			{"itemId":"", "categoria":"material", "familiaMaterialId":"osso", "raridade":"comum", "parteCorporal":"ossos", "chance":0.5},
			{"itemId":"raridade_invalida", "categoria":"material", "familiaMaterialId":"osso", "raridade":"impossivel", "parteCorporal":"ossos", "chance":0.5},
			{"itemId":"parte_incompativel", "categoria":"material", "familiaMaterialId":"couro", "raridade":"comum", "parteCorporal":"chifres", "chance":0.5},
			{"itemId":"chance_invalida", "categoria":"material", "familiaMaterialId":"osso", "raridade":"comum", "parteCorporal":"ossos", "chance":1.5},
			{"itemId":"quantidade_invalida", "categoria":"material", "familiaMaterialId":"osso", "raridade":"comum", "parteCorporal":"ossos", "chance":0.5, "quantidadeMinima":4, "quantidadeMaxima":2},
			{"itemId":"drop_valido", "categoria":"material", "familiaMaterialId":"osso", "raridade":"comum", "parteCorporal":"ossos", "chance":0.5, "quantidadeMinima":1, "quantidadeMaxima":2},
			{"itemId":"drop_rank_e_invalido", "categoria":"material", "familiaMaterialId":"osso", "raridade":"incomum", "parteCorporal":"ossos", "chance":0.5}
		]
	}, {
		"id":"criatura_rank_c_teste", "nome":"Criatura Rank C", "rank":"C",
		"tabelaDrops":[{"itemId":"drop_rank_c_epico_invalido", "categoria":"material", "familiaMaterialId":"osso", "raridade":"epico", "parteCorporal":"ossos", "chance":0.5}]
	}]
	var fontes_malformadas := SistemaDrops.catalogar_fontes_materiais(catalogo_malformado)
	if fontes_malformadas.size() != 1 or str(fontes_malformadas[0].get("itemId", "")) != "drop_valido":
		_falhar("O catálogo de oficina exibiu fontes de drop inválidas.")
		return
	var criatura_sem_id := [{
		"nome":"Criatura sem ID",
		"tabelaDrops":[{"itemId":"drop_sem_origem", "categoria":"material", "familiaMaterialId":"osso", "raridade":"comum", "parteCorporal":"ossos", "chance":0.5}]
	}]
	if not SistemaDrops.catalogar_fontes_materiais(criatura_sem_id).is_empty():
		_falhar("O catálogo aceitou material sem criatura de origem identificável.")
		return

	# Quando a criatura declara anatomia, a fonte precisa existir nela e combinar com a família.
	var criatura_anatomia_invalida := [{
		"id":"criatura_anatomia_teste", "nome":"Criatura Anatômica",
		"anatomia":{"partesCorporais":["pele", "ossos"]},
		"tabelaDrops":[
			{"itemId":"osso_ausente","categoria":"material","familiaMaterialId":"osso","raridade":"comum","parteCorporal":"presas","chance":0.5},
			{"itemId":"couro_sem_parte","categoria":"material","familiaMaterialId":"couro","raridade":"comum","parteCorporal":"","chance":0.5},
			{"itemId":"couro_valido","categoria":"material","familiaMaterialId":"couro","raridade":"comum","parteCorporal":"pele","chance":0.5}
		]
	}]
	var fontes_anatomia := SistemaDrops.catalogar_fontes_materiais(criatura_anatomia_invalida)
	if fontes_anatomia.size() != 1 or str(fontes_anatomia[0].get("itemId", "")) != "couro_valido":
		_falhar("O catálogo aceitou uma parte ausente ou incompatível com a anatomia declarada.")
		return
	if SistemaDrops.validar_tabela([{"itemId":"couro_de_chifre","categoria":"material","familiaMaterialId":"couro","raridade":"comum","parteCorporal":"chifres","chance":0.5}]):
		_falhar("A validação da tabela aceitou couro originado de chifres.")
		return

	print("TESTE DE FONTES DE DROPS DA OFICINA: aprovado.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE FONTES DE DROPS DA OFICINA: " + mensagem)
	quit(1)
