extends RefCounted
## Catálogo fixo da primeira loja de Aurélia.
## Preços e recompensas são lidos no servidor; o cliente envia somente o ID e a quantidade.

const POSICAO_MERCADOR := Vector2(1314.0, 1022.0)
const DISTANCIA_LOJA := 105.0

const VALORES_VENDA_BRONZE := {
	"madeira_arcana": 2,
	"erva_lunar": 4,
	"cogumelo_arcano": 8
}

const PRODUTOS := {
	"pocao_cura": {
		"nome": "Poção de Cura",
		"descricao": "Restaura 35% da vida máxima.",
		"categoria": "consumivel",
		"raridade": "comum",
		"quantidade": 1,
		"efeito": "cura",
		"valor": 35,
		"precoBronze": 35
	},
	"pocao_mana": {
		"nome": "Poção de Mana",
		"descricao": "Restaura 30% da mana máxima.",
		"categoria": "consumivel",
		"raridade": "comum",
		"quantidade": 1,
		"efeito": "mana",
		"valor": 30,
		"precoBronze": 35
	},
	"espada_madeira": {
		"nome": "Espada de Madeira",
		"descricao": "Arma simples para os primeiros passos.",
		"categoria": "arma",
		"raridade": "comum",
		"quantidade": 1,
		"precoBronze": 90
	},
	"capuz_folhas": {
		"nome": "Capuz de Folhas",
		"descricao": "Proteção leve feita com folhas resistentes.",
		"categoria": "equipamento",
		"raridade": "comum",
		"quantidade": 1,
		"precoBronze": 75
	},
	"peitoral_casca": {
		"nome": "Peitoral de Casca",
		"descricao": "Peitoral leve reforçado com casca arcana.",
		"categoria": "equipamento",
		"raridade": "comum",
		"quantidade": 1,
		"precoBronze": 130
	}
}

static func listar_produtos() -> Array:
	var saida: Array = []
	for item_id in PRODUTOS:
		var produto: Dictionary = PRODUTOS[item_id].duplicate(true)
		produto["itemId"] = item_id
		saida.append(produto)
	return saida


static func obter_produto(item_id: String) -> Dictionary:
	if not PRODUTOS.has(item_id):
		return {}
	var produto: Dictionary = PRODUTOS[item_id].duplicate(true)
	produto["itemId"] = item_id
	return produto


static func esta_perto_da_loja(posicao: Vector2) -> bool:
	if not is_finite(posicao.x) or not is_finite(posicao.y):
		return false
	return posicao.distance_to(POSICAO_MERCADOR) <= DISTANCIA_LOJA

static func preco_venda_unitario(item_id: String) -> int:
	return int(VALORES_VENDA_BRONZE.get(item_id, 0))


static func listar_itens_venda(inventario: Array) -> Array:
	var saida: Array = []
	for item in inventario:
		if not (item is Dictionary):
			continue
		var item_id := str(item.get("itemId", ""))
		var preco := preco_venda_unitario(item_id)
		var quantidade := int(item.get("quantidade", 0))
		if preco <= 0 or quantidade <= 0 or str(item.get("categoria", "")) != "material":
			continue
		saida.append({
			"itemId":item_id,
			"nome":str(item.get("nome", item_id)),
			"quantidade":quantidade,
			"precoUnitarioBronze":preco,
			"valorTotalBronze":preco * quantidade
		})
	return saida


