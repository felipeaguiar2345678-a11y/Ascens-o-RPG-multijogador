extends RefCounted
## Regras puras de acesso aos comerciantes que atendem dentro dos prédios.

const POSICAO_NPC_LOCAL := Vector2(120.0, 78.0)
const DISTANCIA_INTERACAO := 58.0
const MERCADOS := ["aurelia_mercado_armas", "aurelia_mercado_armaduras"]
const LOJAS := ["aurelia_mercado_armas", "aurelia_mercado_armaduras", "aurelia_alquimia"]


static func avaliar_acesso(
	estabelecimento_id: String,
	posicao_local: Vector2,
	item_id: String,
	venda: bool,
	produto: Dictionary = {}
) -> Dictionary:
	if estabelecimento_id not in LOJAS:
		return {"ok": false, "erro": "Este estabelecimento não possui comércio de mercadorias."}
	if not is_finite(posicao_local.x) or not is_finite(posicao_local.y):
		return {"ok": false, "erro": "Posição interna inválida."}
	if posicao_local.distance_to(POSICAO_NPC_LOCAL) > DISTANCIA_INTERACAO:
		return {"ok": false, "erro": "Aproxime-se do comerciante dentro do estabelecimento."}
	if item_id.strip_edges().is_empty():
		return {"ok": false, "erro": "Item não identificado."}
	if venda:
		if estabelecimento_id not in MERCADOS:
			return {"ok": false, "erro": "A venda de materiais só está disponível nos mercados de armas e armaduras."}
		return {"ok": true}
	if produto.is_empty():
		return {"ok": false, "erro": "Produto não encontrado."}
	var esperado := ""
	match str(produto.get("categoria", "")):
		"arma":
			esperado = "aurelia_mercado_armas"
		"equipamento":
			esperado = "aurelia_mercado_armaduras"
		"consumivel":
			esperado = "aurelia_alquimia"
		_:
			return {"ok": false, "erro": "Este produto não é vendido por um comerciante de Aurélia."}
	if estabelecimento_id != esperado:
		return {"ok": false, "erro": "Esse produto pertence a outro estabelecimento."}
	return {"ok": true}
