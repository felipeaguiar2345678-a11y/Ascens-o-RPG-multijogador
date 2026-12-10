extends SceneTree

const APRESENTACAO = preload("res://scripts/apresentacao_mundo_25d.gd")


func _initialize() -> void:
	var apresentacao = APRESENTACAO.new()
	var jogador_antigo := Node2D.new()
	var jogador_novo := Node2D.new()
	root.add_child(jogador_antigo)
	root.add_child(jogador_novo)

	if not apresentacao.registrar_jogador_remoto_2d("jogador-teste", jogador_antigo, {"raca": "humano"}):
		_falhar("Registro inicial do jogador remoto falhou.")
		return
	var geracao_jogador := int(apresentacao._jogadores_remotos_pendentes["jogador-teste"]["geracao"])
	if not apresentacao.registrar_jogador_remoto_2d("jogador-teste", jogador_antigo, {"raca": "elfo"}):
		_falhar("Snapshot repetido do jogador foi rejeitado.")
		return
	if int(apresentacao._jogadores_remotos_pendentes["jogador-teste"]["geracao"]) != geracao_jogador:
		_falhar("Snapshot repetido criou uma geração nova para o mesmo jogador.")
		return
	var perfil_atualizado: Dictionary = apresentacao._registro_entidades_visuais.obter_registro("jogador:jogador-teste").get("perfil_visual", {})
	if perfil_atualizado.get("raca", "") != "elfo":
		_falhar("Snapshot repetido não atualizou o perfil visual do jogador.")
		return
	if jogador_antigo.get_signal_connection_list("tree_exiting").size() != 1:
		_falhar("Snapshot repetido acumulou callbacks de saída do jogador.")
		return
	if not apresentacao.registrar_jogador_remoto_2d("jogador-teste", jogador_novo, {"raca": "anao"}):
		_falhar("Reconexão do jogador com nova origem falhou.")
		return
	var geracao_nova_jogador := int(apresentacao._jogadores_remotos_pendentes["jogador-teste"]["geracao"])
	if geracao_nova_jogador != geracao_jogador + 1:
		_falhar("A troca real de origem não incrementou exatamente uma geração.")
		return
	jogador_antigo.free()
	var pendente_jogador: Dictionary = apresentacao._jogadores_remotos_pendentes["jogador-teste"]
	if int(pendente_jogador.get("origem_id", 0)) != jogador_novo.get_instance_id():
		_falhar("Saída da origem antiga apagou a reconexão atual do jogador.")
		return
	if apresentacao._registro_entidades_visuais.obter_origem("jogador:jogador-teste") != jogador_novo:
		_falhar("Registro visual não preservou a nova origem do jogador.")
		return

	var criatura_antiga := Node2D.new()
	var criatura_nova := Node2D.new()
	root.add_child(criatura_antiga)
	root.add_child(criatura_nova)
	if not apresentacao.registrar_criatura_persistente_2d("criatura-teste", criatura_antiga):
		_falhar("Registro inicial da criatura falhou.")
		return
	var geracao_criatura := int(apresentacao._criaturas_persistentes_pendentes["criatura-teste"]["geracao"])
	if not apresentacao.registrar_criatura_persistente_2d("criatura-teste", criatura_antiga):
		_falhar("Snapshot repetido da criatura foi rejeitado.")
		return
	if int(apresentacao._criaturas_persistentes_pendentes["criatura-teste"]["geracao"]) != geracao_criatura:
		_falhar("Snapshot repetido criou geração nova para a mesma criatura.")
		return
	if criatura_antiga.get_signal_connection_list("tree_exiting").size() != 1:
		_falhar("Snapshot repetido acumulou callbacks de saída da criatura.")
		return
	if not apresentacao.registrar_criatura_persistente_2d("criatura-teste", criatura_nova):
		_falhar("Substituição da origem da criatura falhou.")
		return
	criatura_antiga.free()
	var pendente_criatura: Dictionary = apresentacao._criaturas_persistentes_pendentes["criatura-teste"]
	if int(pendente_criatura.get("origem_id", 0)) != criatura_nova.get_instance_id():
		_falhar("Saída da criatura antiga apagou a origem atual.")
		return

	print("TESTE DE APRESENTAÇÃO 2.5D: snapshots idempotentes, gerações e reconexões aprovados.")
	apresentacao.free()
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE DE APRESENTAÇÃO 2.5D: " + mensagem)
	quit(1)
