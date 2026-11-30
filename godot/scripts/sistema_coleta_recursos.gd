extends RefCounted
## Catálogo fixo de pontos de coleta da Clareira e Floresta Arcana.
## A posição e a recompensa são definidas no servidor; o cliente só envia o ID.

const DISTANCIA_COLETA := 82.0
const NOS := [
	{"id":"madeira_arcana_01","tipo":"madeira","nome":"Árvore Arcana","itemId":"madeira_arcana","itemNome":"Madeira Arcana","quantidade":2,"raridade":"incomum","x":520.0,"y":1140.0,"respawnSegundos":900},
	{"id":"madeira_arcana_02","tipo":"madeira","nome":"Árvore Arcana","itemId":"madeira_arcana","itemNome":"Madeira Arcana","quantidade":2,"raridade":"incomum","x":760.0,"y":1000.0,"respawnSegundos":900},
	{"id":"madeira_arcana_03","tipo":"madeira","nome":"Árvore Arcana","itemId":"madeira_arcana","itemNome":"Madeira Arcana","quantidade":3,"raridade":"incomum","x":920.0,"y":1220.0,"respawnSegundos":900},
	{"id":"erva_lunar_01","tipo":"erva","nome":"Erva Lunar","itemId":"erva_lunar","itemNome":"Erva Lunar","quantidade":2,"raridade":"incomum","x":680.0,"y":1330.0,"respawnSegundos":600},
	{"id":"erva_lunar_02","tipo":"erva","nome":"Erva Lunar","itemId":"erva_lunar","itemNome":"Erva Lunar","quantidade":2,"raridade":"incomum","x":840.0,"y":1440.0,"respawnSegundos":600},
	{"id":"cogumelo_arcano_01","tipo":"fungo","nome":"Cogumelo Arcano","itemId":"cogumelo_arcano","itemNome":"Cogumelo Arcano","quantidade":1,"raridade":"rara","x":990.0,"y":1300.0,"respawnSegundos":1200}
]

static func listar_nos() -> Array:
	return NOS.duplicate(true)

static func obter_no(no_id: String) -> Dictionary:
	for no in NOS:
		if str(no.get("id", "")) == no_id:
			return no.duplicate(true)
	return {}

static func validar_coleta(no_id: String, posicao_jogador: Vector2, ultima_coleta_unix: int, agora_unix: int) -> Dictionary:
	var no := obter_no(no_id)
	if no.is_empty():
		return {"ok":false,"erro":"Este recurso não existe nesta região."}
	var posicao_no := Vector2(float(no["x"]), float(no["y"]))
	if not is_finite(posicao_jogador.x) or not is_finite(posicao_jogador.y) or posicao_jogador.distance_to(posicao_no) > DISTANCIA_COLETA:
		return {"ok":false,"erro":"Aproxime-se do recurso para coletá-lo."}
	if ultima_coleta_unix < 0 or agora_unix < ultima_coleta_unix:
		return {"ok":false,"erro":"Não foi possível validar o tempo de recuperação do recurso."}
	var restante := int(no["respawnSegundos"]) - (agora_unix - ultima_coleta_unix)
	if ultima_coleta_unix > 0 and restante > 0:
		return {"ok":false,"erro":"Este recurso ainda está se recuperando.","segundosRestantes":restante}
	return {"ok":true,"no":no,"drop":{"itemId":str(no["itemId"]),"nome":str(no["itemNome"]),"categoria":"material","raridade":str(no["raridade"]),"quantidade":int(no["quantidade"])}}
