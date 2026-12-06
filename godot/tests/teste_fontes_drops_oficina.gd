extends SceneTree

const SistemaOficina = preload("res://scripts/sistema_oficina.gd")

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

	print("TESTE DE FONTES DE DROPS DA OFICINA: aprovado.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE FONTES DE DROPS DA OFICINA: " + mensagem)
	quit(1)
