extends SceneTree
const Ofic = preload("res://scripts/sistema_oficina.gd")

func _initialize() -> void:
	var inventario := [
		{"itemId":"madeira_arcana","categoria":"material","quantidade":7,"raridade":"incomum"},
		{"itemId":"erva_lunar","categoria":"material","quantidade":3,"raridade":"incomum"},
		{"itemId":"cogumelo_arcano","categoria":"material","quantidade":2,"raridade":"rara"}
	]
	var valida := Ofic.validar_inventario(inventario, "varinha_luz")
	if not bool(valida.get("ok", false)):
		_falhar("Receita válida foi recusada."); return
	if not Ofic.consumir_material(inventario, "madeira_arcana", 3):
		_falhar("Não consumiu madeira em pilha parcial."); return
	var madeira := 0
	for item in inventario:
		if str(item.get("itemId", "")) == "madeira_arcana":
			madeira += int(item.get("quantidade", 0))
	if madeira != 4:
		_falhar("Consumo de material não preservou a quantidade restante."); return
	var insuficiente := Ofic.validar_inventario(inventario, "varinha_luz")
	if bool(insuficiente.get("ok", false)):
		_falhar("Fabricou item sem materiais suficientes."); return
	if bool(Ofic.validar_inventario(inventario, "receita_inventada").get("ok", false)):
		_falhar("Aceitou receita desconhecida."); return
	print("TESTE DA OFICINA: receitas, custos, consumo parcial e validação aprovados.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DA OFICINA: " + mensagem)
	quit(1)
