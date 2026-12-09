extends SceneTree
## Verifica IDs, distribuição e rotas de interação dos NPCs 3D migrados.

const SCRIPT_NPCS = preload("res://scripts/gerenciador_npcs_25d.gd")
const LOJA = preload("res://scripts/sistema_loja_aurelia.gd")
const GUARDA = preload("res://scripts/sistema_guarda_aurelia.gd")
const ESTABELECIMENTOS = preload("res://scripts/sistema_estabelecimentos_aurelia.gd")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var gerenciador := Node3D.new()
	gerenciador.name = "GerenciadorNPCsTeste"
	gerenciador.set_script(SCRIPT_NPCS)
	root.add_child(gerenciador)
	await process_frame

	if int(gerenciador.call("obter_quantidade_npcs")) != 9:
		_falhar("A população migrada não contém os NPCs ativos e seis representantes de serviços de Aurélia, sem a personagem removida.")
		return
	if gerenciador.call("obter_npc", "iren_viajante") != null:
		_falhar("A personagem removida ainda foi criada no catálogo 2.5D.")
		return

	var guarda: Area3D = gerenciador.call("obter_npc", "guarda_aurelia")
	var mercador: Area3D = gerenciador.call("obter_npc", "aurelia_mercado_armas")
	var orven: Area3D = gerenciador.call("obter_npc", "orven_guilda")
	if guarda == null or mercador == null or orven == null:
		_falhar("Um dos IDs de NPC não foi preservado.")
		return

	if str(orven.get("tipo_interacao")) != "npc":
		_falhar("Orven não está ligado à rota NPC de contratos.")
		return
	if str(mercador.get("tipo_interacao")) != "estabelecimento" or str(mercador.get("identificador_persistente")) != "aurelia_mercado_armas":
		_falhar("O mercador não usa o identificador autoritativo do estabelecimento.")
		return
	if str(guarda.get("tipo_interacao")) != "objeto":
		_falhar("A interação especial do guarda não foi mantida separada da rota de missões.")
		return

	if Vector2(guarda.position.x, guarda.position.z).distance_to(Vector2((GUARDA.POSICAO_GUARDA.x - 1190.0) / 20.0, (GUARDA.POSICAO_GUARDA.y - 1400.0) / 20.0)) > 0.0001:
		_falhar("A posição do guarda não corresponde ao catálogo de Aurélia.")
		return
	if Vector2(mercador.position.x, mercador.position.z).distance_to(Vector2((LOJA.POSICAO_MERCADOR.x - 1190.0) / 20.0, (LOJA.POSICAO_MERCADOR.y - 1400.0) / 20.0)) > 0.0001:
		_falhar("A posição do mercador não corresponde ao catálogo da loja.")
		return
	var porta_guilda := ESTABELECIMENTOS.obter_posicao_porta_mundo_2d("aurelia_guilda")
	if Vector2(orven.position.x, orven.position.z).distance_to(Vector2((porta_guilda.x - 1190.0) / 20.0, (porta_guilda.y - 1400.0) / 20.0)) > 0.0001:
		_falhar("Orven não foi colocado na entrada real da guilda.")
		return

	for npc in [guarda, mercador, orven]:
		if npc.get_node_or_null("FormaInteracao") == null or npc.get_node_or_null("CorpoProvisorio") == null:
			_falhar("Um NPC não possui área de interação ou representação 3D.")
			return
		if not bool(npc.get_meta("visual_provisorio", false)):
			_falhar("Um visual provisório não está marcado corretamente.")
			return

	var servicos := [
		"aurelia_ferraria",
		"aurelia_clinica",
		"aurelia_mercado_armaduras",
		"aurelia_alquimia",
		"aurelia_biblioteca",
		"aurelia_estalagem"
	]
	for id in servicos:
		var representante: Area3D = gerenciador.call("obter_npc", id)
		if representante == null:
			_falhar("Falta o representante 3D do serviço " + id + ".")
			return
		if str(representante.get("tipo_interacao")) != "estabelecimento" or str(representante.get("identificador_persistente")) != id:
			_falhar("O representante não encaminha ao estabelecimento autoritativo: " + id)
			return
		var porta := ESTABELECIMENTOS.obter_posicao_porta_mundo_2d(id)
		var esperado := Vector2((porta.x - 1190.0) / 20.0, (porta.y - 1400.0) / 20.0)
		if Vector2(representante.position.x, representante.position.z).distance_to(esperado) > 0.0001:
			_falhar("O representante não está alinhado à entrada cadastrada: " + id)
			return

	gerenciador.queue_free()
	print("OK: NPCs 3D com IDs, posições de catálogo e rotas de interação preservados.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE NPCS 25D: " + mensagem)
	quit(1)
