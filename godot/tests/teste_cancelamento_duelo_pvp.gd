extends SceneTree

const RedeMultiplayer = preload("res://scripts/rede_multiplayer.gd")

func _initialize() -> void:
	var rede = RedeMultiplayer.new()
	var duelo_id := "duelo_desconexao_teste"
	rede._duelos_pvp[duelo_id] = {
		"id": duelo_id,
		"peerA": 12,
		"peerB": 13,
		"status": "em_andamento"
	}
	rede._duelo_por_peer[12] = duelo_id
	rede._duelo_por_peer[13] = duelo_id
	rede._combates_por_peer[12] = {"tipo":"pvp","dueloId":duelo_id}
	rede._combates_por_peer[13] = {"tipo":"pvp","dueloId":duelo_id}

	rede._cancelar_duelo_pvp(12)
	if rede._duelos_pvp.has(duelo_id):
		_falhar("O duelo permaneceu ativo após a desconexão.")
		return
	if rede._duelo_por_peer.has(12) or rede._duelo_por_peer.has(13):
		_falhar("Um dos participantes permaneceu bloqueado no índice de duelo.")
		return
	if rede._combates_por_peer.has(12) or rede._combates_por_peer.has(13):
		_falhar("Um dos participantes permaneceu marcado em combate.")
		return

	# A limpeza repetida deve ser segura e não recriar nem liquidar o duelo.
	rede._cancelar_duelo_pvp(12)
	if not rede._duelos_pvp.is_empty() or not rede._duelo_por_peer.is_empty() or not rede._combates_por_peer.is_empty():
		_falhar("A segunda limpeza alterou incorretamente o estado dos duelos.")
		return

	rede.queue_free()
	print("TESTE PvP: cancelamento por desconexão e liberação dos dois participantes aprovados.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE PvP: " + mensagem)
	quit(1)
