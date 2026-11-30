extends SceneTree

const RedeMultiplayer = preload("res://scripts/rede_multiplayer.gd")

func _initialize() -> void:
	_testar_cancelamento_normal()
	_testar_liquidacao_em_andamento_nao_cancelada()
	_testar_limpeza_apos_reutilizacao_de_peer()
	_testar_liberacao_apos_falha_de_liquidacao()
	print("TESTE PvP: cancelamento, liquidação protegida, peer reutilizado e liberação após falha aprovados.")
	quit(0)

func _novo_duelo(rede, duelo_id: String) -> void:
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

func _testar_cancelamento_normal() -> void:
	var rede = RedeMultiplayer.new()
	var duelo_id := "duelo_desconexao_teste"
	_novo_duelo(rede, duelo_id)

	# Exercita a desconexão iniciada por cada lado do duelo em execuções separadas.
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

	_novo_duelo(rede, "duelo_desconexao_lado_b")
	rede._cancelar_duelo_pvp(13)
	if not rede._duelos_pvp.is_empty() or not rede._duelo_por_peer.is_empty() or not rede._combates_por_peer.is_empty():
		_falhar("A desconexão do segundo participante não limpou os dois lados.")
		return
	rede.queue_free()

func _testar_liquidacao_em_andamento_nao_cancelada() -> void:
	var rede = RedeMultiplayer.new()
	var duelo_id := "duelo_liquidacao_protegida"
	_novo_duelo(rede, duelo_id)
	rede._duelos_pvp_liquidando[duelo_id] = true

	# Uma transação que já iniciou confirmação global não pode ser anunciada
	# como cancelada; deve permanecer sob responsabilidade da rotina de liquidação.
	rede._cancelar_duelo_pvp(12)
	if not rede._duelos_pvp.has(duelo_id):
		_falhar("A desconexão apagou um duelo cuja liquidação já havia começado.")
		return
	if str(rede._duelo_por_peer.get(12, "")) != duelo_id or str(rede._duelo_por_peer.get(13, "")) != duelo_id:
		_falhar("A desconexão removeu índices durante a confirmação global.")
		return
	if not rede._combates_por_peer.has(12) or not rede._combates_por_peer.has(13):
		_falhar("A desconexão liberou os participantes antes da liquidação terminar.")
		return
	rede.queue_free()

func _testar_limpeza_apos_reutilizacao_de_peer() -> void:
	var rede = RedeMultiplayer.new()
	var duelo_antigo := "duelo_antigo"
	_novo_duelo(rede, duelo_antigo)
	# Simula o peer 12 sendo reutilizado por outra conexão/duelo enquanto a
	# finalização antiga aguardava persistência global.
	rede._duelo_por_peer[12] = "duelo_novo"
	rede._combates_por_peer[12] = {"tipo":"pvp","dueloId":"duelo_novo"}
	rede._limpar_indices_duelo_pvp(duelo_antigo, [12, 13])
	if str(rede._duelo_por_peer.get(12, "")) != "duelo_novo":
		_falhar("A limpeza antiga apagou o duelo da nova sessão que reutilizou o peer.")
		return
	if str(rede._combates_por_peer.get(12, {}).get("dueloId", "")) != "duelo_novo":
		_falhar("A limpeza antiga apagou o combate da nova sessão.")
		return
	if rede._duelo_por_peer.has(13) or rede._combates_por_peer.has(13):
		_falhar("Os índices antigos do participante desconectado não foram removidos.")
		return
	rede.queue_free()

func _testar_liberacao_apos_falha_de_liquidacao() -> void:
	var rede = RedeMultiplayer.new()
	var duelo_id := "duelo_falha_liquidacao"
	_novo_duelo(rede, duelo_id)
	rede._duelos_pvp_liquidando[duelo_id] = true
	rede._liberar_duelo_pvp_bloqueado(duelo_id, 12, 13, "uid_a", "uid_b", 1, 1, "Falha simulada")
	if rede._duelos_pvp.has(duelo_id) or rede._duelos_pvp_liquidando.has(duelo_id):
		_falhar("O duelo ou o bloqueio permaneceu após falha de liquidação.")
		return
	if not rede._duelo_por_peer.is_empty() or not rede._combates_por_peer.is_empty():
		_falhar("Os participantes continuaram presos após falha de liquidação.")
		return
	rede.queue_free()

func _falhar(mensagem: String) -> void:
	push_error("TESTE PvP: " + mensagem)
	quit(1)
