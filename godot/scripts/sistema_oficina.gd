extends RefCounted
## Receitas iniciais da oficina da Clareira. Custos e resultados são sempre
## consultados no servidor; o cliente nunca envia materiais ou quantidades.

const POSICAO_BANCADA_VIAJANTES := Vector2(1320.0, 1510.0)
const DISTANCIA_BANCADA_VIAJANTES := 140.0

static func esta_perto_da_bancada(posicao: Vector2) -> bool:
	if not is_finite(posicao.x) or not is_finite(posicao.y):
		return false
	return posicao.distance_to(POSICAO_BANCADA_VIAJANTES) <= DISTANCIA_BANCADA_VIAJANTES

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
	"varinha_luz": {"nome":"Varinha da Luz","descricao":"Uma varinha simples que canaliza energia arcana.","estacao":"bancada_viajantes","materiais":[{"itemId":"madeira_arcana","quantidade":3},{"itemId":"cogumelo_arcano","quantidade":2},{"itemId":"erva_lunar","quantidade":2}],"resultado":{"itemId":"varinha_luz","nome":"Varinha da Luz","categoria":"arma","raridade":"comum","quantidade":1}},
	"machado_carvalho": {"nome":"Machado de Carvalho","descricao":"Receita inicial da oficina da Clareira.","estacao":"bancada_viajantes","materiais":[{"itemId":"madeira_arcana","quantidade":5},{"itemId":"erva_lunar","quantidade":1}],"resultado":{"itemId":"machado_carvalho","nome":"Machado de Carvalho","categoria":"arma","raridade":"comum","quantidade":1}},
	"espada_madeira": {"nome":"Espada de Madeira","descricao":"Receita inicial da oficina da Clareira.","estacao":"bancada_viajantes","materiais":[{"itemId":"madeira_arcana","quantidade":5},{"itemId":"erva_lunar","quantidade":1}],"resultado":{"itemId":"espada_madeira","nome":"Espada de Madeira","categoria":"arma","raridade":"comum","quantidade":1}},
	"lanca_freixo": {"nome":"Lança de Freixo","descricao":"Receita inicial da oficina da Clareira.","estacao":"bancada_viajantes","materiais":[{"itemId":"madeira_arcana","quantidade":6},{"itemId":"erva_lunar","quantidade":1}],"resultado":{"itemId":"lanca_freixo","nome":"Lança de Freixo","categoria":"arma","raridade":"comum","quantidade":1}},
	"adagas_galho": {"nome":"Adagas de Galho","descricao":"Receita inicial da oficina da Clareira.","estacao":"bancada_viajantes","materiais":[{"itemId":"madeira_arcana","quantidade":4},{"itemId":"cogumelo_arcano","quantidade":1}],"resultado":{"itemId":"adagas_galho","nome":"Adagas de Galho","categoria":"arma","raridade":"comum","quantidade":1}},
	"arco_teixo": {"nome":"Arco de Teixo","descricao":"Receita inicial da oficina da Clareira.","estacao":"bancada_viajantes","materiais":[{"itemId":"madeira_arcana","quantidade":6},{"itemId":"erva_lunar","quantidade":1}],"resultado":{"itemId":"arco_teixo","nome":"Arco de Teixo","categoria":"arma","raridade":"comum","quantidade":1}},
	"cajado_raiz": {"nome":"Cajado de Raiz","descricao":"Receita inicial da oficina da Clareira.","estacao":"bancada_viajantes","materiais":[{"itemId":"madeira_arcana","quantidade":5},{"itemId":"cogumelo_arcano","quantidade":2}],"resultado":{"itemId":"cajado_raiz","nome":"Cajado de Raiz","categoria":"arma","raridade":"comum","quantidade":1}},
	"bastao_lunar": {"nome":"Bastão Lunar","descricao":"Receita inicial da oficina da Clareira.","estacao":"bancada_viajantes","materiais":[{"itemId":"madeira_arcana","quantidade":4},{"itemId":"erva_lunar","quantidade":3}],"resultado":{"itemId":"bastao_lunar","nome":"Bastão Lunar","categoria":"arma","raridade":"comum","quantidade":1}},
	"bastao_monge": {"nome":"Bastão do Peregrino","descricao":"Receita inicial da oficina da Clareira.","estacao":"bancada_viajantes","materiais":[{"itemId":"madeira_arcana","quantidade":5},{"itemId":"cogumelo_arcano","quantidade":1}],"resultado":{"itemId":"bastao_monge","nome":"Bastão do Peregrino","categoria":"arma","raridade":"comum","quantidade":1}},
	"cetro_brotos": {"nome":"Cetro dos Brotos","descricao":"Receita inicial da oficina da Clareira.","estacao":"bancada_viajantes","materiais":[{"itemId":"madeira_arcana","quantidade":4},{"itemId":"cogumelo_arcano","quantidade":2},{"itemId":"erva_lunar","quantidade":1}],"resultado":{"itemId":"cetro_brotos","nome":"Cetro dos Brotos","categoria":"arma","raridade":"comum","quantidade":1}},
	"capuz_folhas":{"nome":"Capuz de Folhas","descricao":"Proteção leve feita com folhas resistentes.","estacao":"bancada_viajantes","materiais":[{"itemId":"madeira_arcana","quantidade":2},{"itemId":"erva_lunar","quantidade":2}],"resultado":{"itemId":"capuz_folhas","nome":"Capuz de Folhas","categoria":"equipamento","raridade":"comum","quantidade":1}},
	"peitoral_casca":{"nome":"Peitoral de Casca","descricao":"Peitoral leve reforçado com casca arcana.","estacao":"bancada_viajantes","materiais":[{"itemId":"madeira_arcana","quantidade":5},{"itemId":"erva_lunar","quantidade":2}],"resultado":{"itemId":"peitoral_casca","nome":"Peitoral de Casca","categoria":"equipamento","raridade":"comum","quantidade":1}},
	"calcas_fibra":{"nome":"Calças de Fibra","descricao":"Calças flexíveis trançadas com fibras da floresta.","estacao":"bancada_viajantes","materiais":[{"itemId":"madeira_arcana","quantidade":2},{"itemId":"erva_lunar","quantidade":2}],"resultado":{"itemId":"calcas_fibra","nome":"Calças de Fibra","categoria":"equipamento","raridade":"comum","quantidade":1}},
	"luvas_cipo":{"nome":"Luvas de Cipó","descricao":"Luvas simples que protegem as mãos do aventureiro.","estacao":"bancada_viajantes","materiais":[{"itemId":"madeira_arcana","quantidade":1},{"itemId":"erva_lunar","quantidade":2}],"resultado":{"itemId":"luvas_cipo","nome":"Luvas de Cipó","categoria":"equipamento","raridade":"comum","quantidade":1}},
	"botas_raiz":{"nome":"Botas de Raiz","descricao":"Botas leves com solado de raízes firmes.","estacao":"bancada_viajantes","materiais":[{"itemId":"madeira_arcana","quantidade":3},{"itemId":"erva_lunar","quantidade":1}],"resultado":{"itemId":"botas_raiz","nome":"Botas de Raiz","categoria":"equipamento","raridade":"comum","quantidade":1}},
	"manto_folhas":{"nome":"Manto de Folhas","descricao":"Manto leve trançado com folhas e fibras arcanas.","estacao":"bancada_viajantes","materiais":[{"itemId":"madeira_arcana","quantidade":3},{"itemId":"erva_lunar","quantidade":3}],"resultado":{"itemId":"manto_folhas","nome":"Manto de Folhas","categoria":"equipamento","raridade":"comum","quantidade":1}},
	"pocao_cura": {"nome":"Poção de Cura","descricao":"Receita inicial da oficina da Clareira.","estacao":"bancada_viajantes","materiais":[{"itemId":"erva_lunar","quantidade":2},{"itemId":"cogumelo_arcano","quantidade":1}],"resultado":{"itemId":"pocao_cura","nome":"Poção de Cura","categoria":"consumivel","raridade":"comum","quantidade":1,"efeito":"cura","valor":35}},
	"pocao_mana": {"nome":"Poção de Mana","descricao":"Receita inicial da oficina da Clareira.","estacao":"bancada_viajantes","materiais":[{"itemId":"erva_lunar","quantidade":1},{"itemId":"cogumelo_arcano","quantidade":2}],"resultado":{"itemId":"pocao_mana","nome":"Poção de Mana","categoria":"consumivel","raridade":"comum","quantidade":1,"efeito":"mana","valor":30}},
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
