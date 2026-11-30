extends RefCounted
## Receitas iniciais da oficina da Clareira. Custos e resultados são sempre
## consultados no servidor; o cliente nunca envia materiais ou quantidades.

const RECEITAS := {
	"escudo_madeira": {
		"nome":"Escudo de Madeira",
		"descricao":"Um escudo simples, firme e leve para os primeiros combates.",
		"estacao":"bancada_viajantes",
		"materiais":[
			{"itemId":"madeira_arcana","quantidade":5},
			{"itemId":"erva_lunar","quantidade":1}
		],
		"resultado":{"itemId":"escudo_madeira","nome":"Escudo de Madeira","categoria":"equipamento","raridade":"comum","quantidade":1}
	},
	"varinha_luz": {
		"nome":"Varinha da Luz",
		"descricao":"Uma varinha simples que canaliza energia arcana.",
		"estacao":"bancada_viajantes",
		"materiais":[
			{"itemId":"madeira_arcana","quantidade":3},
			{"itemId":"cogumelo_arcano","quantidade":2},
			{"itemId":"erva_lunar","quantidade":2}
		],
		"resultado":{"itemId":"varinha_luz","nome":"Varinha da Luz","categoria":"arma","raridade":"comum","quantidade":1}
	}
}

static func listar_receitas() -> Array:
	var saida: Array = []
	for id in RECEITAS:
		var receita: Dictionary = RECEITAS[id].duplicate(true)
		receita["id"] = id
		saida.append(receita)
	return saida

static func obter(receita_id: String) -> Dictionary:
	if not RECEITAS.has(receita_id):
		return {}
	var receita: Dictionary = RECEITAS[receita_id].duplicate(true)
	receita["id"] = receita_id
	return receita

static func validar_inventario(inventario: Array, receita_id: String) -> Dictionary:
	var receita := obter(receita_id)
	if receita.is_empty():
		return {"ok":false,"erro":"Receita desconhecida."}
	for material in receita["materiais"]:
		var total := 0
		for item in inventario:
			if str(item.get("itemId", "")) == str(material["itemId"]) and str(item.get("categoria", "")) == "material":
				total += int(item.get("quantidade", 0))
		if total < int(material["quantidade"]):
			return {"ok":false,"erro":"Materiais insuficientes para fabricar %s." % str(receita["nome"]),"faltando":str(material["itemId"])}
	return {"ok":true,"receita":receita}

static func consumir_material(inventario: Array, item_id: String, quantidade: int) -> bool:
	var total := 0
	for item in inventario:
		if str(item.get("itemId", "")) == item_id and str(item.get("categoria", "")) == "material":
			total += int(item.get("quantidade", 0))
	if quantidade < 1 or total < quantidade:
		return false
	var restante := quantidade
	for i in range(inventario.size()-1,-1,-1):
		var item: Dictionary = inventario[i]
		if str(item.get("itemId", "")) != item_id or str(item.get("categoria", "")) != "material":
			continue
		var atual := int(item.get("quantidade", 0))
		var retirar := mini(atual, restante)
		atual -= retirar
		restante -= retirar
		if atual <= 0:
			inventario.remove_at(i)
		else:
			item["quantidade"] = atual
		if restante == 0:
			break
	return restante == 0
