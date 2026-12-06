extends SceneTree

const SistemaOficina = preload("res://scripts/sistema_oficina.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var inventario := [
		{"itemId":"osso_lobo","familiaMaterialId":"osso","categoria":"material","raridade":"incomum","quantidade":5,"origemCriaturaId":"lobo_arcano"},
		{"itemId":"essencia_lobo","familiaMaterialId":"essencia_arcana","categoria":"material","raridade":"comum","quantidade":8,"origemCriaturaId":"lobo_arcano"},
		{"itemId":"essencia_guardiao","familiaMaterialId":"essencia_arcana","categoria":"material","raridade":"raro","quantidade":2,"origemCriaturaId":"guardiao_arcano"},
		{"itemId":"couro_lobo","familiaMaterialId":"couro","categoria":"material","raridade":"comum","quantidade":1,"origemCriaturaId":"lobo_arcano"}
	]
	var receita_comum := SistemaOficina.validar_inventario(inventario, "escudo_madeira")
	if not bool(receita_comum.get("ok", false)):
		_falhar("Drops de osso e couro de monstros não liberaram a receita comum.")
		return
	var receita_rara := SistemaOficina.validar_inventario(inventario, "cetro_brotos")
	if not bool(receita_rara.get("ok", false)):
		_falhar("A receita rara não reconheceu a essência rara e os ossos incomuns.")
		return
	var somente_comuns := inventario.duplicate(true)
	somente_comuns[2]["raridade"] = "comum"
	var bloqueada := SistemaOficina.validar_inventario(somente_comuns, "cetro_brotos")
	if bool(bloqueada.get("ok", false)):
		_falhar("A receita rara aceitou essência comum.")
		return
	var raridade_invalida := inventario.duplicate(true)
	raridade_invalida[2]["raridade"] = "raridade_inexistente"
	var bloqueada_por_raridade_invalida := SistemaOficina.validar_inventario(raridade_invalida, "cetro_brotos")
	if bool(bloqueada_por_raridade_invalida.get("ok", false)):
		_falhar("A receita rara aceitou um material com raridade inválida.")
		return
	if not SistemaOficina.consumir_material(inventario, "essencia_arcana", 2, true, "raro"):
		_falhar("Não conseguiu consumir a essência rara exigida.")
		return
	if int(inventario[1]["quantidade"]) != 8 or inventario.size() != 3:
		_falhar("A fabricação consumiu essência comum em vez do drop raro.")
		return
	print("OK: ferraria valida família, raridade mínima e consumo dos drops corretos.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
