extends RefCounted
## Contrato puro de entrada/saída dos interiores de Aurélia.
## A posição recebida deve ser sempre a posição já validada pelo servidor.

const CATALOGO = preload("res://scripts/sistema_estabelecimentos_aurelia.gd")
const DISTANCIA_MAXIMA_PORTA_2D := 58.0
const DISTANCIA_RETORNO_PORTA_2D := 34.0


static func avaliar_entrada(
	estabelecimento_id: String,
	posicao_confirmada: Vector2,
	sessao_ativa: bool,
	em_combate: bool,
	interior_atual: String = ""
) -> Dictionary:
	var id := estabelecimento_id.strip_edges()
	if not sessao_ativa:
		return {"ok": false, "erro": "Sessão do jogador não está ativa."}
	if em_combate:
		return {"ok": false, "erro": "Não é possível entrar durante um combate."}
	if not interior_atual.is_empty():
		return {"ok": false, "erro": "O jogador já está dentro de um estabelecimento."}
	if CATALOGO.obter_estabelecimento(id).is_empty():
		return {"ok": false, "erro": "Estabelecimento inválido."}
	if not is_finite(posicao_confirmada.x) or not is_finite(posicao_confirmada.y):
		return {"ok": false, "erro": "Posição confirmada inválida."}
	var porta := CATALOGO.obter_posicao_porta_mundo_2d(id)
	if not is_finite(porta.x) or not is_finite(porta.y):
		return {"ok": false, "erro": "Porta do estabelecimento não possui coordenadas válidas."}
	var distancia := posicao_confirmada.distance_to(porta)
	if distancia > DISTANCIA_MAXIMA_PORTA_2D:
		return {"ok": false, "erro": "Aproxime-se da porta para entrar."}
	return {"ok": true, "estabelecimento_id": id, "distancia_porta": distancia}


static func avaliar_saida(
	estabelecimento_id: String,
	interior_atual: String,
	sessao_ativa: bool,
	em_combate: bool
) -> Dictionary:
	var id := estabelecimento_id.strip_edges()
	if not sessao_ativa:
		return {"ok": false, "erro": "Sessão do jogador não está ativa."}
	if em_combate:
		return {"ok": false, "erro": "Não é possível sair durante um combate."}
	if CATALOGO.obter_estabelecimento(id).is_empty():
		return {"ok": false, "erro": "Estabelecimento inválido."}
	if interior_atual != id:
		return {"ok": false, "erro": "O jogador não está dentro deste estabelecimento."}
	return {"ok": true, "estabelecimento_id": id, "posicao_retorno": obter_posicao_retorno(id)}


static func obter_posicao_retorno(estabelecimento_id: String) -> Vector2:
	var porta := CATALOGO.obter_posicao_porta_mundo_2d(estabelecimento_id)
	if not is_finite(porta.x) or not is_finite(porta.y):
		return Vector2(INF, INF)
	var centro := CATALOGO.CENTRO_CIDADE_MUNDO_2D
	var direcao_exterior := (porta - centro).normalized()
	if direcao_exterior.length_squared() <= 0.0001:
		return Vector2(INF, INF)
	return porta + direcao_exterior * DISTANCIA_RETORNO_PORTA_2D


## A ocupação é indexada por peer, mas vinculada à identidade e geração da sessão.
## Assim, uma desconexão antiga não pode remover a presença de uma reconexão nova.
static func registrar_ocupante(
	ocupacao: Dictionary,
	peer_id: int,
	uid: String,
	geracao_sessao: int,
	estabelecimento_id: String
) -> bool:
	var id := estabelecimento_id.strip_edges()
	if peer_id <= 0 or uid.strip_edges().is_empty() or geracao_sessao < 1:
		return false
	if CATALOGO.obter_estabelecimento(id).is_empty():
		return false
	ocupacao[peer_id] = {
		"uid": uid,
		"geracao_sessao": geracao_sessao,
		"estabelecimento_id": id
	}
	return true


static func remover_ocupante(
	ocupacao: Dictionary,
	peer_id: int,
	uid: String,
	geracao_sessao: int
) -> bool:
	if not ocupacao.has(peer_id):
		return false
	var registro: Dictionary = ocupacao[peer_id]
	if str(registro.get("uid", "")) != uid or int(registro.get("geracao_sessao", -1)) != geracao_sessao:
		return false
	ocupacao.erase(peer_id)
	return true


static func listar_ocupantes(ocupacao: Dictionary, estabelecimento_id: String) -> Array[int]:
	var resultado: Array[int] = []
	if CATALOGO.obter_estabelecimento(estabelecimento_id).is_empty():
		return resultado
	for peer_var in ocupacao.keys():
		var registro: Variant = ocupacao[peer_var]
		if registro is Dictionary and str(registro.get("estabelecimento_id", "")) == estabelecimento_id:
			resultado.append(int(peer_var))
	resultado.sort()
	return resultado
