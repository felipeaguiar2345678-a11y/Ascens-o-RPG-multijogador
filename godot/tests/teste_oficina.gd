extends SceneTree
const Ofic = preload("res://scripts/sistema_oficina.gd")
const Equip = preload("res://scripts/sistema_equipamentos.gd")

func _initialize() -> void:
	var inventario := [
		{"itemId":"osso_lobo","familiaMaterialId":"osso","origemCriaturaId":"lobo_arcano","categoria":"material","quantidade":7,"raridade":"incomum"},
		{"itemId":"essencia_lobo","familiaMaterialId":"essencia_arcana","origemCriaturaId":"lobo_arcano","categoria":"material","quantidade":3,"raridade":"comum"},
		{"itemId":"couro_lobo","familiaMaterialId":"couro","origemCriaturaId":"lobo_arcano","categoria":"material","quantidade":2,"raridade":"comum"}
	]
	var valida := Ofic.validar_inventario(inventario, "varinha_luz")
	if not bool(valida.get("ok", false)):
		_falhar("Receita válida foi recusada.")
		return
	if not Ofic.consumir_material(inventario, "osso", 5, true, "comum"):
		_falhar("Não consumiu madeira em pilha parcial.")
		return
	var madeira := 0
	for item in inventario:
		if str(item.get("familiaMaterialId", "")) == "osso":
			madeira += int(item.get("quantidade", 0))
	if madeira != 2:
		_falhar("Consumo de material não preservou a quantidade restante.")
		return
	var insuficiente := Ofic.validar_inventario(inventario, "varinha_luz")
	if bool(insuficiente.get("ok", false)):
		_falhar("Fabricou item sem materiais suficientes.")
		return
	if bool(Ofic.validar_inventario(inventario, "receita_inventada").get("ok", false)):
		_falhar("Aceitou receita desconhecida.")
		return
	var armas_por_classe := {
		"guerreiro":"machado_carvalho",
		"espadachim":"espada_madeira",
		"cavaleiro":"lanca_freixo",
		"assassino":"adagas_galho",
		"arqueiro":"arco_teixo",
		"mago":"cajado_raiz",
		"curandeiro":"bastao_lunar",
		"monge":"bastao_monge",
		"invocador":"cetro_brotos"
	}
	for classe_id in armas_por_classe:
		var arma_id := str(armas_por_classe[classe_id])
		var definicao := Equip.obter(arma_id)
		if definicao.is_empty() or not definicao.get("classesRecomendadas", []).has(classe_id):
			_falhar("Arma inicial ausente ou afinidade incorreta para " + classe_id)
			return
	for receita in Ofic.listar_receitas():
		if str(receita.get("estacao", "")) != "aurelia_ferraria":
			_falhar("Receita não está vinculada à Ferraria de Aurélia: " + str(receita.get("id", "")))
			return
		var resultado: Dictionary = receita.get("resultado", {})
		var categoria := str(resultado.get("categoria", ""))
		if categoria in ["arma", "equipamento"] and Equip.obter(str(resultado.get("itemId", ""))).is_empty():
			_falhar("Receita produz equipamento sem definição: " + str(receita.get("id", "")))
			return
	if not Ofic.esta_perto_da_bancada(Ofic.POSICAO_BANCADA_VIAJANTES):
		_falhar("A bancada não reconhece a própria posição.")
		return
	if Ofic.esta_perto_da_bancada(Ofic.POSICAO_BANCADA_VIAJANTES + Vector2(200.0, 0.0)):
		_falhar("A bancada permite fabricação fora do alcance.")
		return
	if Ofic.esta_perto_da_bancada(Vector2(INF, 0.0)):
		_falhar("A bancada aceitou coordenada inválida.")
		return
	var pocao_cura := Ofic.obter("pocao_cura")
	var pocao_mana := Ofic.obter("pocao_mana")
	if pocao_cura.is_empty() or str(pocao_cura["resultado"].get("efeito", "")) != "cura":
		_falhar("Poção de cura sem efeito configurado.")
		return
	if pocao_mana.is_empty() or str(pocao_mana["resultado"].get("efeito", "")) != "mana":
		_falhar("Poção de mana sem efeito configurado.")
		return
	if int(pocao_cura["resultado"].get("valor", 0)) != 35 or int(pocao_mana["resultado"].get("valor", 0)) != 30:
		_falhar("Percentuais iniciais das poções estão incorretos.")
		return
	print("TESTE DA OFICINA: receitas, custos, consumo parcial, distância, poções e afinidades de classe aprovados.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DA OFICINA: " + mensagem)
	quit(1)
