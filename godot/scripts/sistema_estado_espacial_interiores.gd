extends RefCounted
## Modelo autoritativo de presença e movimento dentro dos interiores.
## Não troca cenas: é a camada de estado que o servidor integrará às RPCs.

const TRANSICOES = preload("res://scripts/sistema_transicoes_estabelecimentos.gd")
const LARGURA_INTERIOR := 240.0
const ALTURA_INTERIOR := 200.0
const MARGEM_MOVIMENTO := 24.0
const VELOCIDADE_BASE := 165.0
const TOLERANCIA_MOVIMENTO := 12.0
const POSICAO_INICIAL := Vector2(120.0, 160.0)

## Estados indexados por peer_id e ocupação compartilhada por estabelecimento.
var estados_por_peer: Dictionary = {}
var ocupacao_por_estabelecimento: Dictionary = {}


func entrar(
	peer_id: int,
	uid: String,
	geracao_sessao: int,
	estabelecimento_id: String,
	posicao_exterior_confirmada: Vector2,
	sessao_ativa: bool,
	em_combate: bool
) -> Dictionary:
	if estados_por_peer.has(peer_id):
		return {"ok": false, "erro": "O jogador já possui um estado espacial ativo."}
	var validacao := TRANSICOES.avaliar_entrada(
		estabelecimento_id,
		posicao_exterior_confirmada,
		sessao_ativa,
		em_combate
	)
	if not bool(validacao.get("ok", false)):
		return validacao
	if peer_id <= 0 or uid.strip_edges().is_empty() or geracao_sessao < 1:
		return {"ok": false, "erro": "Identidade de sessão inválida."}
	var id := str(validacao.get("estabelecimento_id", ""))
	var ocupantes: Dictionary = ocupacao_por_estabelecimento.get(id, {})
	if not TRANSICOES.registrar_ocupante(ocupantes, peer_id, uid, geracao_sessao, id):
		return {"ok": false, "erro": "Não foi possível registrar a presença no interior."}
	ocupacao_por_estabelecimento[id] = ocupantes
	var estado := {
		"peer_id": peer_id,
		"uid": uid,
		"geracao_sessao": geracao_sessao,
		"modo": "interior",
		"estabelecimento_id": id,
		"posicao_local": POSICAO_INICIAL,
		"posicao_exterior": posicao_exterior_confirmada
	}
	estados_por_peer[peer_id] = estado
	return {"ok": true, "estado": estado.duplicate(true), "ocupantes": listar_snapshot(id)}


func restaurar(
	peer_id: int,
	uid: String,
	geracao_sessao: int,
	estabelecimento_id: String,
	posicao_exterior_confirmada: Vector2,
	posicao_local_confirmada: Vector2,
	sessao_ativa: bool,
	em_combate: bool
) -> Dictionary:
	if not _posicao_local_valida(posicao_local_confirmada):
		return {"ok": false, "erro": "A última posição interna salva é inválida."}
	var resultado := entrar(peer_id, uid, geracao_sessao, estabelecimento_id, posicao_exterior_confirmada, sessao_ativa, em_combate)
	if not bool(resultado.get("ok", false)):
		return resultado
	var estado: Dictionary = estados_por_peer[peer_id]
	estado["posicao_local"] = posicao_local_confirmada
	estados_por_peer[peer_id] = estado
	resultado["estado"] = estado.duplicate(true)
	return resultado


func _posicao_local_valida(posicao: Vector2) -> bool:
	return is_finite(posicao.x) and is_finite(posicao.y) and posicao.x >= MARGEM_MOVIMENTO and posicao.x <= LARGURA_INTERIOR - MARGEM_MOVIMENTO and posicao.y >= MARGEM_MOVIMENTO and posicao.y <= ALTURA_INTERIOR - MARGEM_MOVIMENTO


func validar_movimento(
	peer_id: int,
	uid: String,
	geracao_sessao: int,
	posicao_solicitada: Vector2,
	decorrido_ms: int,
	em_combate: bool
) -> Dictionary:
	if not _identidade_corresponde(peer_id, uid, geracao_sessao):
		return {"ok": false, "erro": "Sessão não corresponde ao estado espacial."}
	var estado: Dictionary = estados_por_peer[peer_id]
	if str(estado.get("modo", "")) != "interior":
		return {"ok": false, "erro": "O jogador não está em um interior."}
	if em_combate:
		return {"ok": false, "erro": "Movimento bloqueado durante combate."}
	if decorrido_ms < 35 or decorrido_ms > 1000:
		return {"ok": false, "erro": "Intervalo de movimento inválido."}
	if not is_finite(posicao_solicitada.x) or not is_finite(posicao_solicitada.y):
		return {"ok": false, "erro": "Posição local inválida."}
	if posicao_solicitada.x < MARGEM_MOVIMENTO or posicao_solicitada.x > LARGURA_INTERIOR - MARGEM_MOVIMENTO or posicao_solicitada.y < MARGEM_MOVIMENTO or posicao_solicitada.y > ALTURA_INTERIOR - MARGEM_MOVIMENTO:
		return {"ok": false, "erro": "Posição fora dos limites internos."}
	var anterior: Vector2 = estado.get("posicao_local", POSICAO_INICIAL)
	var distancia_maxima := VELOCIDADE_BASE * (float(decorrido_ms) / 1000.0) + TOLERANCIA_MOVIMENTO
	if anterior.distance_to(posicao_solicitada) > distancia_maxima:
		return {"ok": false, "erro": "Movimento excede a velocidade permitida."}
	estado["posicao_local"] = posicao_solicitada
	estados_por_peer[peer_id] = estado
	return {"ok": true, "estado": estado.duplicate(true), "ocupantes": listar_snapshot(str(estado.get("estabelecimento_id", "")))}


func sair(
	peer_id: int,
	uid: String,
	geracao_sessao: int,
	sessao_ativa: bool,
	em_combate: bool
) -> Dictionary:
	if not _identidade_corresponde(peer_id, uid, geracao_sessao):
		return {"ok": false, "erro": "Sessão não corresponde ao estado espacial."}
	var estado: Dictionary = estados_por_peer[peer_id]
	var id := str(estado.get("estabelecimento_id", ""))
	var validacao := TRANSICOES.avaliar_saida(id, id, sessao_ativa, em_combate)
	if not bool(validacao.get("ok", false)):
		return validacao
	_remover_ocupacao(peer_id, uid, geracao_sessao, id)
	estados_por_peer.erase(peer_id)
	return {
		"ok": true,
		"estabelecimento_id": id,
		"posicao_retorno": validacao.get("posicao_retorno", Vector2(INF, INF)),
		"ocupantes": listar_snapshot(id)
	}


func remover_sessao(peer_id: int, uid: String, geracao_sessao: int) -> bool:
	if not _identidade_corresponde(peer_id, uid, geracao_sessao):
		return false
	var estado: Dictionary = estados_por_peer[peer_id]
	_remover_ocupacao(peer_id, uid, geracao_sessao, str(estado.get("estabelecimento_id", "")))
	estados_por_peer.erase(peer_id)
	return true


func listar_snapshot(estabelecimento_id: String) -> Array[Dictionary]:
	var resultado: Array[Dictionary] = []
	var ocupantes: Dictionary = ocupacao_por_estabelecimento.get(estabelecimento_id, {})
	for peer_var in TRANSICOES.listar_ocupantes(ocupantes, estabelecimento_id):
		var peer_id := int(peer_var)
		if not estados_por_peer.has(peer_id):
			continue
		var estado: Dictionary = estados_por_peer[peer_id]
		# Snapshot para replicação: não expõe UID nem geração da sessão.
		resultado.append({
			"peer_id": peer_id,
			"estabelecimento_id": estabelecimento_id,
			"posicao_local": estado.get("posicao_local", POSICAO_INICIAL)
		})
	return resultado


func _identidade_corresponde(peer_id: int, uid: String, geracao_sessao: int) -> bool:
	if not estados_por_peer.has(peer_id):
		return false
	var estado: Dictionary = estados_por_peer[peer_id]
	return str(estado.get("uid", "")) == uid and int(estado.get("geracao_sessao", -1)) == geracao_sessao


func _remover_ocupacao(peer_id: int, uid: String, geracao_sessao: int, estabelecimento_id: String) -> void:
	var ocupantes: Dictionary = ocupacao_por_estabelecimento.get(estabelecimento_id, {})
	TRANSICOES.remover_ocupante(ocupantes, peer_id, uid, geracao_sessao)
	if ocupantes.is_empty():
		ocupacao_por_estabelecimento.erase(estabelecimento_id)
	else:
		ocupacao_por_estabelecimento[estabelecimento_id] = ocupantes
