extends SceneTree

class RedeTeste:
	extends "res://scripts/rede_multiplayer.gd"

	var notificacoes: Array = []

	func _enviar_resultado_convite_ally(peer_id: int, sucesso: bool, mensagem: String) -> void:
		notificacoes.append({"peer": peer_id, "sucesso": sucesso, "mensagem": mensagem})

func _initialize() -> void:
	var rede = RedeTeste.new()
	# Desconectar a origem ou o alvo deve selecionar o convite; terceiros ficam intactos.
	rede._convites_ally = {
		"origem_saiu": {"uidOrigem": "uid_saiu", "uidAlvo": "uid_a"},
		"alvo_saiu": {"uidOrigem": "uid_b", "uidAlvo": "uid_saiu"},
		"nao_relacionado": {"uidOrigem": "uid_c", "uidAlvo": "uid_d"},
		"registro_invalido": "dados_invalidos"
	}
	var convites_cancelar: Array = rede._ids_convites_ally_para_cancelar_por_uid("uid_saiu")
	if convites_cancelar.size() != 2 or not convites_cancelar.has("origem_saiu") or not convites_cancelar.has("alvo_saiu"):
		_falhar("A desconexão deve selecionar convites em que o UID é origem ou alvo.")
		return
	if rede._ids_convites_ally_para_cancelar_por_uid("").size() != 0:
		_falhar("UID vazio não pode cancelar convites Ally.")
		return
	if rede._ids_convites_ally_para_cancelar_por_uid("uid_terceiro").size() != 0:
		_falhar("A desconexão não pode selecionar convites de terceiros.")
		return
	rede._convites_ally = {
		"expirado": {"peerOrigem": 2, "peerAlvo": 3, "expiraEm": 99, "uidOrigem": "uid2", "uidAlvo": "uid3"},
		"no_limite": {"peerOrigem": 4, "peerAlvo": 5, "expiraEm": 100, "uidOrigem": "uid4", "uidAlvo": "uid5"},
		"ativo": {"peerOrigem": 6, "peerAlvo": 7, "expiraEm": 101, "uidOrigem": "uid6", "uidAlvo": "uid7"}
	}
	rede._limpar_convites_ally_expirados(100)
	if rede._convites_ally.has("expirado") or rede._convites_ally.has("no_limite"):
		_falhar("Convites Ally vencidos, inclusive no instante limite, precisam ser removidos.")
		return
	if not rede._convites_ally.has("ativo") or rede._convites_ally.size() != 1:
		_falhar("A limpeza removeu um convite Ally ainda válido.")
		return

	# A rotina de cancelamento por desconexão deve preservar os outros convites.
	var convite_terceiros: Dictionary = {"peerOrigem": 8, "peerAlvo": 9}
	rede._notificar_cancelamento_convite_ally(convite_terceiros, 10)
	if rede._convites_ally.size() != 1 or not rede._convites_ally.has("ativo"):
		_falhar("A notificação de desconexão alterou convites não relacionados.")
		return

	# A desconexão deve avisar somente o outro participante, qualquer que seja o lado.
	rede._uid_por_peer = {2: "uid_origem", 3: "uid_alvo"}
	rede._notificar_cancelamento_convite_ally({"peerOrigem": 2, "peerAlvo": 3}, 2)
	if rede.notificacoes.size() != 1 or int(rede.notificacoes[0].get("peer", -1)) != 3 or bool(rede.notificacoes[0].get("sucesso", true)):
		_falhar("Ao desconectar a origem, somente o alvo conectado deve ser notificado.")
		return
	rede._notificar_cancelamento_convite_ally({"peerOrigem": 2, "peerAlvo": 3}, 3)
	if rede.notificacoes.size() != 2 or int(rede.notificacoes[1].get("peer", -1)) != 2:
		_falhar("Ao desconectar o alvo, somente a origem conectada deve ser notificada.")
		return
	# Se o outro participante também perdeu a sessão, não há destinatário válido.
	rede._uid_por_peer.erase(3)
	rede._notificar_cancelamento_convite_ally({"peerOrigem": 2, "peerAlvo": 3}, 2)
	if rede.notificacoes.size() != 2:
		_falhar("Um peer sem sessão ativa não pode receber notificação de cancelamento.")
		return

	# A aceitação de um convite pendente não pode anexar o alvo a uma Ally
	# que deixou de existir ou cujo mapa de membros ficou inconsistente.
	# Convites guardam o vínculo da origem; sair ou trocar de Ally invalida o convite.
	var convite_sem_ally: Dictionary = {"uidOrigem":"uid_solo", "allyIdOrigem":""}
	if not rede._convite_ally_origem_inalterada(convite_sem_ally, "uid_solo"):
		_falhar("Um convite de jogador sem Ally deve manter o vínculo original.")
		return
	var convite_com_ally: Dictionary = {"uidOrigem":"uid_origem", "allyIdOrigem":"ALLY_OK"}
	rede._ally_por_uid = {"uid_origem":"ALLY_OK"}
	if not rede._convite_ally_origem_inalterada(convite_com_ally, "uid_origem"):
		_falhar("O convite deve continuar válido enquanto a origem permanece na mesma Ally.")
		return
	rede._ally_por_uid.erase("uid_origem")
	if rede._convite_ally_origem_inalterada(convite_com_ally, "uid_origem"):
		_falhar("Sair da Ally deve invalidar o convite já enviado.")
		return
	rede._ally_por_uid["uid_origem"] = "ALLY_NOVA"
	if rede._convite_ally_origem_inalterada(convite_com_ally, "uid_origem"):
		_falhar("Trocar de Ally deve invalidar o convite já enviado.")
		return

	rede._ally_por_uid = {"uid_origem":"ALLY_OK", "uid_colega":"ALLY_OK"}
	rede._ally_ativa = {"ALLY_OK":{"id":"ALLY_OK","membros":["uid_origem","uid_colega"]}}
	if not rede._origem_tem_ally_consistente("uid_origem"):
		_falhar("Uma Ally de origem válida deve continuar aceitando novos membros.")
		return
	# Todos os membros precisam apontar de volta para a mesma Ally.
	rede._ally_por_uid.erase("uid_colega")
	if rede._origem_tem_ally_consistente("uid_origem"):
		_falhar("Uma Ally com índice reverso ausente precisa ser considerada inconsistente.")
		return
	rede._ally_por_uid["uid_colega"] = "ALLY_OUTRA"
	if rede._origem_tem_ally_consistente("uid_origem"):
		_falhar("Um membro vinculado a outra Ally precisa invalidar a consistência.")
		return
	rede._ally_por_uid["uid_colega"] = "ALLY_OK"
	# Uma Ally completa ainda é íntegra; a capacidade é validada separadamente.
	rede._ally_ativa["ALLY_OK"]["membros"] = ["uid_origem", "uid_b", "uid_c", "uid_d"]
	rede._ally_por_uid["uid_b"] = "ALLY_OK"
	rede._ally_por_uid["uid_c"] = "ALLY_OK"
	rede._ally_por_uid["uid_d"] = "ALLY_OK"
	if not rede._origem_tem_ally_consistente("uid_origem"):
		_falhar("Uma Ally com quatro membros deve ser íntegra, embora não aceite outro integrante.")
		return
	rede._ally_ativa["ALLY_OK"]["membros"] = ["uid_origem", "uid_b", "uid_b"]
	if rede._origem_tem_ally_consistente("uid_origem"):
		_falhar("Uma Ally com membro duplicado precisa ser considerada inconsistente.")
		return
	rede._ally_por_uid["uid_b"] = "ALLY_OK"
	rede._ally_ativa.clear()
	if rede._origem_tem_ally_consistente("uid_origem"):
		_falhar("Um convite pendente não pode usar uma Ally que foi removida.")
		return
	rede._ally_ativa = {"ALLY_OK":{"id":"ALLY_OK","membros":["uid_colega","uid_terceiro"]}}
	if rede._origem_tem_ally_consistente("uid_origem"):
		_falhar("O convite deve ser recusado se a origem não consta mais na própria Ally.")
		return

	rede.queue_free()
	print("TESTE MULTIPLAYER: expiração, cancelamento e consistência de Ally aprovados.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE MULTIPLAYER: " + mensagem)
	quit(1)
