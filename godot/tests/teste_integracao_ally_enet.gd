extends SceneTree
## Dois clientes e um servidor ENet reais, no mesmo processo de teste.
## Exercita os RPCs de produção para convite, recusa e aceitação entre salas técnicas distintas.
## Firebase/D1 são isolados no fixture; o transporte e os métodos RPC não são simulados.

const Fixture = preload("res://tests/fixture_rede_ally_enet.gd")

var _falha := ""

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var servidor_api := SceneMultiplayer.new()
	var cliente_a_api := SceneMultiplayer.new()
	var cliente_b_api := SceneMultiplayer.new()
	var servidor: Variant = _criar_rede(servidor_api, "ServidorENet")
	var cliente_a: Variant = _criar_rede(cliente_a_api, "ClienteA")
	var cliente_b: Variant = _criar_rede(cliente_b_api, "ClienteB")

	var peer_servidor := ENetMultiplayerPeer.new()
	var porta := -1
	for candidata in range(24620, 24640):
		if peer_servidor.create_server(candidata, 8) == OK:
			porta = candidata
			break
	if porta < 0:
		_falhar("Não foi possível abrir uma porta UDP local para o servidor ENet.")
		return
	servidor_api.multiplayer_peer = peer_servidor
	servidor.estado = 3 # EstadoConexao.SERVIDOR

	# Evita que o callback de conexão local desconecte os clientes antes do teste.
	# O servidor rejeita esse token de teste; nenhuma autenticação Firebase é simulada.
	cliente_a.token_firebase = "token-de-teste-sem-credencial"
	cliente_b.token_firebase = "token-de-teste-sem-credencial"
	var peer_cliente_a := ENetMultiplayerPeer.new()
	var peer_cliente_b := ENetMultiplayerPeer.new()
	if peer_cliente_a.create_client("127.0.0.1", porta) != OK or peer_cliente_b.create_client("127.0.0.1", porta) != OK:
		_falhar("Não foi possível iniciar os dois clientes ENet.")
		return
	cliente_a_api.multiplayer_peer = peer_cliente_a
	cliente_b_api.multiplayer_peer = peer_cliente_b

	if not await _aguardar(func() -> bool:
		return servidor_api.get_peers().size() == 2 and cliente_a_api.get_unique_id() > 1 and cliente_b_api.get_unique_id() > 1
	, 5000):
		_falhar("Os dois clientes não estabeleceram conexões ENet com o servidor.")
		return

	var peer_a := cliente_a_api.get_unique_id()
	var peer_b := cliente_b_api.get_unique_id()
	if peer_a == peer_b or not servidor_api.get_peers().has(peer_a) or not servidor_api.get_peers().has(peer_b):
		_falhar("O servidor não identificou dois peers ENet distintos.")
		return

	cliente_a.estado = 2 # EstadoConexao.CONECTADO
	cliente_b.estado = 2 # EstadoConexao.CONECTADO
	var uid_a := "uid-enet-ally-a"
	var uid_b := "uid-enet-ally-b"
	servidor._uid_por_peer = {peer_a:uid_a, peer_b:uid_b}
	servidor._geracao_sessao_por_peer = {peer_a:101, peer_b:202}
	servidor._perfil_por_peer = {
		peer_a: {"nome":"Aventureiro A", "nivel":12, "vida":100, "vidaMaxima":100, "mana":50, "manaMaxima":50},
		peer_b: {"nome":"Aventureiro B", "nivel":14, "vida":100, "vidaMaxima":100, "mana":50, "manaMaxima":50}
	}
	servidor._jogadores_no_mundo = {peer_a:Vector2(100, 100), peer_b:Vector2(120, 100)}
	# Prova que os dois peers estão em salas cooperativas diferentes. O convite Ally
	# deve atravessar essa separação sem fundir as salas.
	var sala_a: Dictionary = servidor._salas_publicas.criar_sala(peer_a, uid_a, "ENETA2")
	var sala_b: Dictionary = servidor._salas_publicas.criar_sala(peer_b, uid_b, "ENETB3")
	if not bool(sala_a.get("sucesso", false)) or not bool(sala_b.get("sucesso", false)):
		_falhar("Não foi possível preparar duas salas técnicas distintas: A=" + str(sala_a) + " B=" + str(sala_b))
		return
	if str(sala_a.get("codigo", "")) == str(sala_b.get("codigo", "")):
		_falhar("Os clientes de teste acabaram na mesma sala técnica.")
		return

	var convites_b: Array = []
	var resultados_a: Array = []
	var estados_a: Array = []
	var estados_b: Array = []
	cliente_b.convite_ally_recebido.connect(func(convite: Dictionary) -> void:
		convites_b.append(convite.duplicate(true))
	)
	cliente_a.resultado_convite_ally.connect(func(sucesso: bool, mensagem: String) -> void:
		resultados_a.append({"sucesso":sucesso, "mensagem":mensagem})
	)
	cliente_a.ally_atualizada.connect(func(ally: Dictionary) -> void:
		estados_a.append(ally.duplicate(true))
	)
	cliente_b.ally_atualizada.connect(func(ally: Dictionary) -> void:
		estados_b.append(ally.duplicate(true))
	)

	# Primeiro ciclo: o convite atravessa ENet e a recusa retorna ao remetente.
	cliente_a.solicitar_convidar_para_ally(peer_b)
	if not await _aguardar(func() -> bool: return convites_b.size() == 1 and resultados_a.size() >= 1):
		_falhar("O convite não chegou ao segundo cliente via RPC ENet.")
		return
	var convite_recusado := str(convites_b[0].get("id", ""))
	if convite_recusado.is_empty():
		_falhar("O cliente recebeu um convite sem identificador.")
		return
	cliente_b.responder_convite_ally(convite_recusado, false)
	if not await _aguardar(func() -> bool: return resultados_a.size() >= 2):
		_falhar("A recusa não retornou ao remetente pelo servidor.")
		return
	if bool(resultados_a[1].get("sucesso", true)) or not str(resultados_a[1].get("mensagem", "")).contains("recusou"):
		_falhar("O servidor não confirmou a recusa do convite.")
		return
	if not servidor._convites_ally.is_empty() or not servidor._ally_ativa.is_empty():
		_falhar("A recusa deixou convite pendente ou criou uma Ally indevidamente.")
		return

	# Segundo ciclo: novo convite e aceitação com confirmação de persistência isolada.
	servidor._ultimo_convite_ally_ms.erase(peer_a)
	cliente_a.solicitar_convidar_para_ally(peer_b)
	if not await _aguardar(func() -> bool: return convites_b.size() == 2 and resultados_a.size() >= 3):
		_falhar("O segundo convite não chegou ao cliente convidado.")
		return
	var convite_aceito := str(convites_b[1].get("id", ""))
	cliente_b.responder_convite_ally(convite_aceito, true)
	if not await _aguardar(func() -> bool:
		return servidor._ally_por_uid.has(uid_a) and servidor._ally_por_uid.has(uid_b) and estados_a.size() >= 1 and estados_b.size() >= 1
	, 5000):
		_falhar("A aceitação não formou e publicou a Ally pelos RPCs ENet.")
		return

	var ally_id := str(servidor._ally_por_uid.get(uid_a, ""))
	if ally_id.is_empty() or str(servidor._ally_por_uid.get(uid_b, "")) != ally_id:
		_falhar("Os dois UIDs não foram associados à mesma Ally no servidor.")
		return
	var snapshot_a: Dictionary = estados_a.back()
	var snapshot_b: Dictionary = estados_b.back()
	if (snapshot_a.get("membros", []) as Array).size() != 2 or (snapshot_b.get("membros", []) as Array).size() != 2:
		_falhar("Os dois clientes não receberam a composição completa da Ally.")
		return
	if JSON.stringify(snapshot_a).contains(uid_a) or JSON.stringify(snapshot_a).contains(uid_b):
		_falhar("O snapshot enviado via ENet expôs UID privado.")
		return
	if not servidor._convites_ally.is_empty():
		_falhar("O convite aceito não foi removido da fila pendente.")
		return

	# Reconexão: a Ally permanece vinculada ao UID quando B perde o transporte.
	cliente_b_api.multiplayer_peer.close()
	cliente_b_api.multiplayer_peer = null
	if not await _aguardar(func() -> bool:
		return not servidor._uid_por_peer.has(peer_b) and servidor._ally_por_uid.get(uid_b, "") == ally_id
	, 5000):
		_falhar("A desconexão removeu a sessão ou dissolveu indevidamente a Ally.")
		return
	if servidor._ally_ativa.get(ally_id, {}).get("membros", []).size() != 2:
		_falhar("A Ally persistida perdeu o membro desconectado.")
		return

	# Novo transporte ENet para a mesma conta. A autenticação Firebase/D1 é
	# isolada no fixture; a associação UID/sessão é montada como após autenticar.
	var cliente_b2_api := SceneMultiplayer.new()
	var cliente_b2: Variant = _criar_rede(cliente_b2_api, "ClienteBReconectado")
	# O callback connected_to_server encerra clientes sem token; usar o mesmo
	# token fictício dos clientes iniciais mantém o transporte aberto no teste.
	cliente_b2.token_firebase = "token-de-teste-sem-credencial"
	cliente_b2.estado = 2
	var eventos_cliente_b2: Array[String] = []
	cliente_b2_api.connected_to_server.connect(func() -> void:
		eventos_cliente_b2.append("connected_to_server")
	)
	cliente_b2_api.connection_failed.connect(func() -> void:
		eventos_cliente_b2.append("connection_failed")
	)
	cliente_b2_api.server_disconnected.connect(func() -> void:
		eventos_cliente_b2.append("server_disconnected")
	)
	var peer_cliente_b2 := ENetMultiplayerPeer.new()
	if peer_cliente_b2.create_client("127.0.0.1", porta) != OK:
		_falhar("Não foi possível iniciar o transporte ENet da reconexão.")
		return
	cliente_b2_api.multiplayer_peer = peer_cliente_b2
	if not await _aguardar(func() -> bool:
		if cliente_b2_api.multiplayer_peer == null or servidor_api.multiplayer_peer == null:
			return false
		var peer_id_cliente := cliente_b2_api.get_unique_id()
		return peer_id_cliente > 1 and servidor_api.get_peers().has(peer_id_cliente)
	, 5000):
		var estado_api_servidor := "sem MultiplayerPeer" if servidor_api.multiplayer_peer == null else "MultiplayerPeer atribuído"
		var estado_api_cliente := "sem MultiplayerPeer" if cliente_b2_api.multiplayer_peer == null else "MultiplayerPeer atribuído"
		var api_do_no: MultiplayerAPI = cliente_b2.get_multiplayer()
		var api_do_no_estado := "sem MultiplayerPeer" if api_do_no.multiplayer_peer == null else "MultiplayerPeer atribuído"
		_falhar("A reconexão ENet não foi estabelecida. API servidor: %s; ENet servidor: %s; API cliente B2: %s; ENet cliente B2: %s; API vinculada ao nó: %s; sinais: %s." % [
			estado_api_servidor,
			str(peer_servidor.get_connection_status()),
			estado_api_cliente,
			str(peer_cliente_b2.get_connection_status()),
			api_do_no_estado,
			", ".join(eventos_cliente_b2)
		])
		return
	var peer_b2 := cliente_b2_api.get_unique_id()
	if peer_b2 == peer_b:
		_falhar("A reconexão deveria usar um novo peer_id.")
		return
	servidor._uid_por_peer[peer_b2] = uid_b
	servidor._geracao_sessao_por_peer[peer_b2] = 303
	servidor._perfil_por_peer[peer_b2] = {"nome":"Aventureiro B", "nivel":14, "vida":100, "vidaMaxima":100, "mana":50, "manaMaxima":50}
	servidor._jogadores_no_mundo[peer_b2] = Vector2(120, 100)
	var sala_reconectada: Dictionary = servidor._salas_publicas.criar_sala(peer_b2, uid_b, "ENETC4")
	if not bool(sala_reconectada.get("sucesso", false)):
		_falhar("Não foi possível preparar a sala técnica da sessão reconectada.")
		return
	var estados_b2: Array = []
	cliente_b2.ally_atualizada.connect(func(ally: Dictionary) -> void:
		estados_b2.append(ally.duplicate(true))
	)
	servidor._publicar_estado_ally(ally_id)
	if not await _aguardar(func() -> bool: return not estados_b2.is_empty(), 5000):
		_falhar("O novo peer ENet não recebeu o snapshot da Ally do mesmo UID.")
		return
	var snapshot_reconectado: Dictionary = estados_b2.back()
	var membros_reconectados: Array = snapshot_reconectado.get("membros", [])
	var membro_b_reconectado := false
	for membro in membros_reconectados:
		if int(membro.get("peerId", -1)) == peer_b2:
			membro_b_reconectado = true
	if membros_reconectados.size() != 2 or not membro_b_reconectado:
		_falhar("O snapshot não restaurou os dois membros com o novo peer_id.")
		return
	if JSON.stringify(snapshot_reconectado).contains(uid_a) or JSON.stringify(snapshot_reconectado).contains(uid_b):
		_falhar("O snapshot após reconexão expôs UID privado.")
		return

	# Novo convite pendente: desconectar o alvo deve cancelar o convite.
	servidor._ally_ativa.clear()
	servidor._ally_por_uid.clear()
	servidor._ultimo_convite_ally_ms.erase(peer_a)
	var convites_b2: Array = []
	cliente_b2.convite_ally_recebido.connect(func(convite: Dictionary) -> void:
		convites_b2.append(convite.duplicate(true))
	)
	cliente_a.solicitar_convidar_para_ally(peer_b2)
	if not await _aguardar(func() -> bool: return convites_b2.size() == 1 and resultados_a.size() >= 5):
		_falhar("O convite de desconexão não chegou ao alvo reconectado.")
		return
	cliente_b2_api.multiplayer_peer.close()
	cliente_b2_api.multiplayer_peer = null
	if not await _aguardar(func() -> bool:
		return not servidor._uid_por_peer.has(peer_b2) and servidor._convites_ally.is_empty() and resultados_a.size() >= 6
	, 5000):
		_falhar("A desconexão não invalidou a sessão reconectada e o convite pendente.")
		return
	var resultado_cancelamento: Dictionary = resultados_a.back()
	if bool(resultado_cancelamento.get("sucesso", true)) or not str(resultado_cancelamento.get("mensagem", "")).contains("desconectou"):
		_falhar("O remetente não recebeu a notificação correta do cancelamento por desconexão.")
		return

	print("OK: ENet real com dois clientes, convite/recusa/aceitação, desconexão, reconexão do mesmo UID com novo peer_id, snapshot Ally restaurado, cancelamento de convite e ausência de UIDs privados.")
	quit(0)

func _criar_rede(api: SceneMultiplayer, nome_ramo: String):
	var ramo := Node.new()
	ramo.name = nome_ramo
	root.add_child(ramo)
	set_multiplayer(api, ramo.get_path())
	var rede = Fixture.new()
	rede.name = "RedeMultiplayer"
	ramo.add_child(rede)
	return rede

func _aguardar(condicao: Callable, timeout_ms: int = 4000) -> bool:
	var inicio := Time.get_ticks_msec()
	while Time.get_ticks_msec() - inicio < timeout_ms:
		if condicao.call():
			return true
		await process_frame
	return condicao.call()

func _falhar(mensagem: String) -> void:
	push_error("TESTE ENET ALLY: " + mensagem)
	quit(1)
