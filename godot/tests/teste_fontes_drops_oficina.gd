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
	if not SistemaOficina.listar_fontes_materiais_receita(criaturas, "receita_inexistente").is_empty():
		_falhar("Receita inexistente retornou fontes de materiais.")
		return
	print("TESTE DE FONTES DE DROPS DA OFICINA: aprovado.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE FONTES DE DROPS DA OFICINA: " + mensagem)
	quit(1)
