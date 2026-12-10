extends SceneTree
## Exercita um combate cooperativo pelos RPCs reais de produção:
## dois clientes ENet, estado autoritativo, turnos, rejeição fora de turno e reconexão.

const Fixture = preload("res://tests/fixture_rede_ally_enet.gd")

class RepositorioPerfilTeste:
	extends RefCounted
	var perfis: Dictionary = {}

	func salvar_maestria_armas(uid: String, maestrias: Dictionary) -> Dictionary:
		if not perfis.has(uid):
			return {"ok":false,"erro":"Perfil de teste não encontrado."}
		var perfil: Dictionary = perfis[uid].duplicate(true)
		perfil["maestriaArmas"] = maestrias.duplicate(true)
		perfis[uid] = perfil.duplicate(true)
		return {"ok":true,"perfil":perfil}

	func processar_derrota_cooperativa(uid: String, encontro_id: String) -> Dictionary:
		if not perfis.has(uid) or encontro_id.strip_edges().is_empty():
			return {"ok":false,"erro":"Perfil ou encontro inválido no fixture."}
		var perfil: Dictionary = perfis[uid].duplicate(true)
		var recibos: Array = perfil.get("derrotasCooperativasProcessadas", []).duplicate()
		if not recibos.has(encontro_id):
			recibos.append(encontro_id)
		perfil["derrotasCooperativasProcessadas"] = recibos
		perfil["experiencia"] = int(floor(float(perfil.get("experiencia", 0)) * 0.5))
		perfil["pontoMundoId"] = "clareira_inicial"
		perfil["x"] = 1190.0
		perfil["y"] = 1520.0
		perfis[uid] = perfil.duplicate(true)
		return {"ok":true,"perfil":perfil}

	func registrar_recursos_combate(uid: String, vida: int, mana: int, derrotado: bool = false) -> bool:
		if not perfis.has(uid):
			return false
		var perfil: Dictionary = perfis[uid].duplicate(true)
		perfil["vida"] = int(perfil.get("vidaMaxima", 100)) if derrotado else clampi(vida, 0, int(perfil.get("vidaMaxima", 100)))
		perfil["mana"] = int(perfil.get("manaMaxima", 50)) if derrotado else clampi(mana, 0, int(perfil.get("manaMaxima", 50)))
		perfis[uid] = perfil.duplicate(true)
		return true

	func carregar_ou_criar(uid: String) -> Dictionary:
		return perfis.get(uid, {}).duplicate(true)

var _servidor: Variant
var _cliente_a: Variant
var _cliente_b: Variant
var _cliente_b_api: SceneMultiplayer
var _servidor_api: SceneMultiplayer
var _cliente_a_api: SceneMultiplayer
var _porta := -1
var _uid_a := "uid-enet-combate-a"
var _uid_b := "uid-enet-combate-b"
var _peer_a := -1
var _peer_b := -1
var _peer_servidor: ENetMultiplayerPeer

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	_servidor_api = SceneMultiplayer.new()
	_cliente_a_api = SceneMultiplayer.new()
	_cliente_b_api = SceneMultiplayer.new()
	_servidor = _criar_rede(_servidor_api, "ServidorCombateENet")
	_cliente_a = _criar_rede(_cliente_a_api, "ClienteACombateENet")
	_cliente_b = _criar_rede(_cliente_b_api, "ClienteBCombateENet")

	_peer_servidor = ENetMultiplayerPeer.new()
	for candidata in range(24640, 24670):
		if _peer_servidor.create_server(candidata, 8) == OK:
			_porta = candidata
			break
	if _porta < 0:
		_falhar("Não foi possível abrir uma porta UDP local para o teste cooperativo.")
		return
	_servidor_api.multiplayer_peer = _peer_servidor
	_servidor.estado = 3 # EstadoConexao.SERVIDOR

	_cliente_a.token_firebase = "token-de-teste-sem-credencial"
	_cliente_b.token_firebase = "token-de-teste-sem-credencial"
	var peer_cliente_a := ENetMultiplayerPeer.new()
	var peer_cliente_b := ENetMultiplayerPeer.new()
	if peer_cliente_a.create_client("127.0.0.1", _porta) != OK or peer_cliente_b.create_client("127.0.0.1", _porta) != OK:
		_falhar("Não foi possível iniciar os dois clientes ENet.")
		return
	_cliente_a_api.multiplayer_peer = peer_cliente_a
	_cliente_b_api.multiplayer_peer = peer_cliente_b
	if not await _aguardar(func() -> bool:
		return _servidor_api.get_peers().size() == 2 and _cliente_a_api.get_unique_id() > 1 and _cliente_b_api.get_unique_id() > 1
	, 5000):
		_falhar("Os dois clientes não conectaram ao servidor ENet.")
		return

	_peer_a = _cliente_a_api.get_unique_id()
	_peer_b = _cliente_b_api.get_unique_id()
	if _peer_a == _peer_b or not _servidor_api.get_peers().has(_peer_a) or not _servidor_api.get_peers().has(_peer_b):
		_falhar("Os clientes não receberam identificadores ENet distintos.")
		return
	_cliente_a.estado = 2 # EstadoConexao.CONECTADO
	_cliente_b.estado = 2 # EstadoConexao.CONECTADO
	# O fixture simula a etapa posterior à autenticação Firebase real.
	# Sem UID local, o RPC de perfil corretamente encerraria a sessão por divergência.
	_cliente_a.uid_autenticado = _uid_a
	_cliente_b.uid_autenticado = _uid_b

	var repositorio_teste := RepositorioPerfilTeste.new()
	repositorio_teste.perfis[_uid_a] = {"uid":_uid_a,"nome":"Aventureiro A","personagemCriado":true,"maestriaArmas":{}}
	repositorio_teste.perfis[_uid_b] = {"uid":_uid_b,"nome":"Aventureiro B","personagemCriado":true,"maestriaArmas":{}}
	_servidor._repositorio_perfis = repositorio_teste
	_servidor._uid_por_peer = {_peer_a:_uid_a,_peer_b:_uid_b}
	_servidor._geracao_sessao_por_peer = {_peer_a:101,_peer_b:202}
	_servidor._perfil_por_peer = {
		_peer_a:{"uid":_uid_a,"nome":"Aventureiro A","personagemCriado":true,"nivel":10,"vida":100,"vidaMaxima":100,"mana":50,"manaMaxima":50},
		_peer_b:{"uid":_uid_b,"nome":"Aventureiro B","personagemCriado":true,"nivel":10,"vida":100,"vidaMaxima":100,"mana":50,"manaMaxima":50}
	}
	_servidor._jogadores_no_mundo = {_peer_a:Vector2(100,100),_peer_b:Vector2(120,100)}

	var sala_criada: Dictionary = _servidor._salas_publicas.criar_sala(_peer_a, _uid_a, "CUPA57")
	if not bool(sala_criada.get("sucesso", false)):
		_falhar("Não foi possível criar a sala do combate: " + str(sala_criada.get("erro","")))
		return
	var entrada_b: Dictionary = _servidor._salas_publicas.entrar_sala(_peer_b, _uid_b, "CUPA57")
	if not bool(entrada_b.get("sucesso", false)):
		_falhar("O segundo cliente não entrou na sala cooperativa.")
		return

	var criatura := {
		"id":"criatura-enet-coop","nome":"Guardião ENet","rank":"E","nivel":1,
		"vidaMaxima":50000,"ataque":1,"defesa":0,"experienciaBase":0,"tabelaDrops":[]
	}
	var participantes := [
		{"uid":_uid_a,"nome":"Aventureiro A","vida":100,"vidaMaxima":100,"ataque":20,"defesa":100},
		{"uid":_uid_b,"nome":"Aventureiro B","vida":100,"vidaMaxima":100,"ataque":20,"defesa":100}
	]
	var encontro: Dictionary = _servidor._salas_publicas.registrar_encontro(_peer_a, criatura, participantes)
	if not bool(encontro.get("sucesso", false)):
		_falhar("O servidor recusou o encontro cooperativo de rede: " + str(encontro.get("erro","")))
		return

	var snapshots_a: Array = []
	var snapshots_b: Array = []
	var erros_b: Array[String] = []
	var erros_a: Array[String] = []
	_cliente_a.erro_combate.connect(func(mensagem: String) -> void:
		erros_a.append(mensagem)
	)
	_cliente_a.aventura_sala_atualizada.connect(func(dados: Dictionary) -> void:
		snapshots_a.append(dados.duplicate(true))
	)
	_cliente_b.aventura_sala_atualizada.connect(func(dados: Dictionary) -> void:
		snapshots_b.append(dados.duplicate(true))
	)
	_cliente_b.erro_combate.connect(func(mensagem: String) -> void:
		erros_b.append(mensagem)
	)
	_servidor._publicar_estado_aventura_codigo("CUPA57")
	if not await _aguardar(func() -> bool: return not snapshots_a.is_empty() and not snapshots_b.is_empty(), 5000):
		_falhar("Os dois clientes não receberam o snapshot inicial da batalha por RPC.")
		return
	var inicial_a := _combate(snapshots_a.back())
	var inicial_b := _combate(snapshots_b.back())
	if not bool(snapshots_a.back().get("participanteDoCombate", false)) or not bool(snapshots_b.back().get("participanteDoCombate", false)):
		_falhar("Um dos clientes não foi reconhecido como participante da batalha.")
		return
	if not bool(inicial_a.get("turnoDoCliente", false)) or bool(inicial_b.get("turnoDoCliente", true)):
		_falhar("O primeiro turno não foi entregue exclusivamente ao primeiro jogador.")
		return
	if JSON.stringify(snapshots_a.back()).contains(_uid_a) or JSON.stringify(snapshots_a.back()).contains(_uid_b):
		_falhar("O snapshot público da luta expôs os UIDs internos.")
		return
	if (inicial_a.get("participantes", []) as Array).size() != 2:
		_falhar("O snapshot público não preservou os dois participantes da equipe.")
		return

	# Injeta um evento de ruptura no estado autoritativo e prova que o RPC o replica
	# sem alterar identidade entre os dois clientes conectados.
	var sala_quebra_enet: Dictionary = _servidor._salas_publicas.obter_sala("CUPA57")
	var estado_quebra_enet: Dictionary = sala_quebra_enet.get("estadoAventura", {}).duplicate(true)
	var encontro_quebra_enet: Dictionary = estado_quebra_enet.get("encontro", {}).duplicate(true)
	var combate_quebra_enet: Dictionary = encontro_quebra_enet.get("combate", {}).duplicate(true)
	var criatura_quebra_enet: Dictionary = combate_quebra_enet.get("criatura", {}).duplicate(true)
	var evento_quebra_enet := {
		"eventoId":"enet-ruptura-compartilhada-001",
		"estilo":"debatendo_chao",
		"duracao":2.7,
		"direcao":-1.0,
		"criadoEmUnixMs":int(Time.get_unix_time_from_system() * 1000.0)
	}
	criatura_quebra_enet["eventoQuebraVisual"] = evento_quebra_enet.duplicate(true)
	combate_quebra_enet["criatura"] = criatura_quebra_enet
	var inimigos_quebra_enet: Array = combate_quebra_enet.get("inimigos", []).duplicate(true)
	if not inimigos_quebra_enet.is_empty():
		inimigos_quebra_enet[0]["eventoQuebraVisual"] = evento_quebra_enet.duplicate(true)
		combate_quebra_enet["inimigos"] = inimigos_quebra_enet
	encontro_quebra_enet["combate"] = combate_quebra_enet
	estado_quebra_enet["encontro"] = encontro_quebra_enet
	var salvo_quebra_enet: Dictionary = _servidor._salas_publicas.atualizar_estado_aventura_por_codigo("CUPA57", estado_quebra_enet, int(sala_quebra_enet.get("revisaoAventura", 0)))
	if not bool(salvo_quebra_enet.get("sucesso", false)):
		_falhar("Não foi possível persistir o evento de ruptura no estado autoritativo ENet.")
		return
	var snapshots_quebra_a := snapshots_a.size()
	var snapshots_quebra_b := snapshots_b.size()
	_servidor._publicar_estado_aventura_codigo("CUPA57")
	if not await _aguardar(func() -> bool: return snapshots_a.size() > snapshots_quebra_a and snapshots_b.size() > snapshots_quebra_b, 5000):
		_falhar("O evento de ruptura não chegou aos dois clientes pelo RPC confiável.")
		return
	var criatura_snapshot_quebra_a: Dictionary = _combate(snapshots_a.back()).get("criatura", {})
	var criatura_snapshot_quebra_b: Dictionary = _combate(snapshots_b.back()).get("criatura", {})
	var evento_snapshot_quebra_a: Dictionary = criatura_snapshot_quebra_a.get("eventoQuebraVisual", {})
	var evento_snapshot_quebra_b: Dictionary = criatura_snapshot_quebra_b.get("eventoQuebraVisual", {})
	if str(evento_snapshot_quebra_a.get("eventoId", "")) != "enet-ruptura-compartilhada-001" or str(evento_snapshot_quebra_b.get("eventoId", "")) != str(evento_snapshot_quebra_a.get("eventoId", "")):
		_falhar("Os dois clientes não receberam o mesmo evento de ruptura e sua identidade estável.")
		return
	if str(evento_snapshot_quebra_a.get("estilo", "")) != "debatendo_chao" or not is_equal_approx(float(evento_snapshot_quebra_b.get("duracao", 0.0)), 2.7):
		_falhar("O RPC alterou o estilo ou a duração da reação corporal da criatura.")
		return

	# Ação do primeiro cliente: os dois clientes devem receber o mesmo HP e a troca de turno.
	var contagem_a := snapshots_a.size()
	var contagem_b := snapshots_b.size()
	_cliente_a.solicitar_acao_encontro_cooperativo("ataque")
	if not await _aguardar(func() -> bool: return snapshots_a.size() > contagem_a and snapshots_b.size() > contagem_b, 5000):
		_falhar("O ataque do primeiro cliente não foi sincronizado aos dois participantes.")
		return
	var apos_ataque_a := _combate(snapshots_a.back())
	var apos_ataque_b := _combate(snapshots_b.back())
	var vida_apos_a := int(apos_ataque_a.get("criatura", {}).get("vida", 50000))
	if vida_apos_a >= 50000 or vida_apos_a != int(apos_ataque_b.get("criatura", {}).get("vida", -1)):
		_falhar("O dano do primeiro jogador não ficou igual nos dois clientes.")
		return
	if bool(apos_ataque_a.get("turnoDoCliente", true)) or not bool(apos_ataque_b.get("turnoDoCliente", false)):
		_falhar("O servidor não transferiu o turno para o segundo jogador após o primeiro ataque.")
		return

	# Ação do segundo cliente: o estado volta sincronizado ao primeiro.
	contagem_a = snapshots_a.size()
	contagem_b = snapshots_b.size()
	_cliente_b.solicitar_acao_encontro_cooperativo("ataque")
	if not await _aguardar(func() -> bool: return snapshots_a.size() > contagem_a and snapshots_b.size() > contagem_b, 5000):
		_falhar("O ataque do segundo cliente não foi sincronizado.")
		return
	var estado_apos_segundo_ataque := _combate(snapshots_b.back())
	var vida_apos_b := int(estado_apos_segundo_ataque.get("criatura", {}).get("vida", 50000))
	if vida_apos_b >= vida_apos_a or vida_apos_b != int(_combate(snapshots_a.back()).get("criatura", {}).get("vida", -1)):
		_falhar("O segundo ataque não atualizou o mesmo HP autoritativo nos dois clientes.")
		return
	if not bool(_combate(snapshots_a.back()).get("turnoDoCliente", false)) or bool(estado_apos_segundo_ataque.get("turnoDoCliente", true)):
		_falhar("O turno não retornou ao primeiro jogador após o segundo ataque.")
		return

	# O servidor deve rejeitar B tentando agir fora do turno, sem alterar o estado.
	await create_timer(0.4).timeout
	var contagem_erros := erros_b.size()
	_cliente_b.solicitar_acao_encontro_cooperativo("ataque")
	if not await _aguardar(func() -> bool: return erros_b.size() > contagem_erros, 5000):
		_falhar("O cliente que agiu fora de turno não recebeu a rejeição do servidor.")
		return
	var estado_servidor_antes_desconexao: Dictionary = _servidor._salas_publicas.obter_sala("CUPA57").get("estadoAventura", {}).get("encontro", {}).get("combate", {})
	if int(estado_servidor_antes_desconexao.get("criatura", {}).get("vida", -1)) != vida_apos_b or int(estado_servidor_antes_desconexao.get("indiceTurno", -1)) != 0:
		_falhar("A tentativa fora de turno alterou HP ou turno no estado autoritativo.")
		return

	# A desconexão real precisa marcar B offline sem encerrar a luta nem perder o turno A.
	_cliente_b_api.multiplayer_peer.close()
	_cliente_b_api.multiplayer_peer = null
	contagem_a = snapshots_a.size()
	if not await _aguardar(func() -> bool:
		var combate_servidor: Dictionary = _servidor._salas_publicas.obter_sala("CUPA57").get("estadoAventura", {}).get("encontro", {}).get("combate", {})
		return not _servidor._uid_por_peer.has(_peer_b) and snapshots_a.size() > contagem_a and not bool(combate_servidor.get("participantes", [])[1].get("conectado", true))
	, 5000):
		_falhar("A desconexão ENet não foi refletida na equipe ou no snapshot do aliado.")
		return
	var combate_offline := _combate(snapshots_a.back())
	if str(combate_offline.get("status", "")) != "em_andamento" or int(combate_offline.get("indiceTurno", -1)) != 0:
		_falhar("A luta não continuou com o aliado conectado após a desconexão.")
		return
	if int(combate_offline.get("criatura", {}).get("vida", -1)) != vida_apos_b:
		_falhar("A desconexão perdeu o dano já aplicado ao inimigo.")
		return

	# O mesmo UID reconecta por outro socket/peer_id; o servidor reata a conta à equipe original.
	_cliente_b_api = SceneMultiplayer.new()
	_cliente_b = _criar_rede(_cliente_b_api, "ClienteBReconectadoCombateENet")
	_cliente_b.token_firebase = "token-de-teste-sem-credencial"
	_cliente_b.estado = 2
	_cliente_b.uid_autenticado = _uid_b
	var peer_cliente_b3 := ENetMultiplayerPeer.new()
	if peer_cliente_b3.create_client("127.0.0.1", _porta) != OK:
		_falhar("Não foi possível abrir o novo transporte ENet do segundo jogador.")
		return
	_cliente_b_api.multiplayer_peer = peer_cliente_b3
	if not await _aguardar(func() -> bool:
		var peer_id := _cliente_b_api.get_unique_id()
		return peer_id > 1 and _servidor_api.get_peers().has(peer_id)
	, 5000):
		_falhar("O novo transporte ENet não reconectou ao servidor.")
		return
	var peer_b3 := _cliente_b_api.get_unique_id()
	if peer_b3 == _peer_b:
		_falhar("A reconexão deveria receber um novo peer_id.")
		return
	_servidor._uid_por_peer[peer_b3] = _uid_b
	_servidor._geracao_sessao_por_peer[peer_b3] = 303
	_servidor._perfil_por_peer[peer_b3] = {"uid":_uid_b,"nome":"Aventureiro B","personagemCriado":true,"nivel":10,"vida":100,"vidaMaxima":100,"mana":50,"manaMaxima":50}
	_servidor._jogadores_no_mundo[peer_b3] = Vector2(120,100)
	var entrada_reconectada: Dictionary = _servidor._salas_publicas.entrar_sala(peer_b3, _uid_b, "CUPA57")
	if not bool(entrada_reconectada.get("sucesso", false)):
		_falhar("O mesmo UID não conseguiu retornar à batalha ativa: " + str(entrada_reconectada.get("erro","")))
		return
	var snapshots_b3: Array = []
	_cliente_b.aventura_sala_atualizada.connect(func(dados: Dictionary) -> void:
		snapshots_b3.append(dados.duplicate(true))
	)
	contagem_a = snapshots_a.size()
	_servidor._publicar_estado_aventura_codigo("CUPA57")
	if not await _aguardar(func() -> bool: return snapshots_a.size() > contagem_a and not snapshots_b3.is_empty(), 5000):
		_falhar("Os dois clientes não receberam o snapshot atualizado após a reconexão.")
		return
	var evento_reconexao: Dictionary = _combate(snapshots_b3.back()).get("criatura", {}).get("eventoQuebraVisual", {})
	if str(evento_reconexao.get("eventoId", "")) != "enet-ruptura-compartilhada-001":
		_falhar("O cliente que reconectou não recebeu o evento de ruptura ainda persistido na sala.")
		return
	var combate_reconectado := _combate(snapshots_b3.back())
	var combate_reconectado_a := _combate(snapshots_a.back())
	if not bool(combate_reconectado.get("participantes", [])[1].get("conectado", false)) or int(combate_reconectado.get("indiceTurno", -1)) != 0:
		_falhar("A reconexão não restaurou a participação sem roubar o turno atual.")
		return
	if not bool(combate_reconectado_a.get("participantes", [])[1].get("conectado", false)) or int(combate_reconectado_a.get("criatura", {}).get("vida", -1)) != int(combate_reconectado.get("criatura", {}).get("vida", -2)):
		_falhar("O primeiro cliente não recebeu o mesmo estado de reconexão e HP do segundo.")
		return
	if bool(combate_reconectado.get("turnoDoCliente", false)):
		_falhar("O jogador reconectado recebeu um turno que ainda pertence ao companheiro.")
		return
	if JSON.stringify(snapshots_b3.back()).contains(_uid_a) or JSON.stringify(snapshots_b3.back()).contains(_uid_b):
		_falhar("O snapshot após reconexão expôs UIDs internos.")
		return

	# Depois do ataque A, o turno passa ao peer B3; seu ataque volta a sincronizar ambos.
	contagem_a = snapshots_a.size()
	var contagem_b3 := snapshots_b3.size()
	_cliente_a.solicitar_acao_encontro_cooperativo("ataque")
	if not await _aguardar(func() -> bool: return snapshots_a.size() > contagem_a and snapshots_b3.size() > contagem_b3, 5000):
		_falhar("O combate não avançou após a reconexão do segundo jogador.")
		return
	if not bool(_combate(snapshots_b3.back()).get("turnoDoCliente", false)):
		_falhar("O servidor não devolveu o turno ao jogador que reconectou.")
		return
	contagem_a = snapshots_a.size()
	contagem_b3 = snapshots_b3.size()
	_cliente_b.solicitar_acao_encontro_cooperativo("ataque")
	if not await _aguardar(func() -> bool: return snapshots_a.size() > contagem_a and snapshots_b3.size() > contagem_b3, 5000):
		_falhar("O jogador reconectado não conseguiu atacar pelo RPC.")
		return
	var combate_final_a := _combate(snapshots_a.back())
	var combate_final_b := _combate(snapshots_b3.back())
	var vida_final := int(combate_final_a.get("criatura", {}).get("vida", -1))
	if vida_final >= vida_apos_b or vida_final != int(combate_final_b.get("criatura", {}).get("vida", -2)):
		_falhar("Os dois clientes não terminaram com o mesmo HP após a reconexão.")
		return
	if not bool(combate_final_a.get("turnoDoCliente", false)) or bool(combate_final_b.get("turnoDoCliente", true)):
		_falhar("A ordem de turnos não foi preservada depois da reconexão.")
		return

	# Um membro pode cair sem encerrar a luta enquanto outro continua vivo.
	var sala_ultimo_ciclo: Dictionary = _servidor._salas_publicas.obter_sala("CUPA57")
	var estado_ultimo_ciclo: Dictionary = sala_ultimo_ciclo.get("estadoAventura", {}).duplicate(true)
	var encontro_ultimo_ciclo: Dictionary = estado_ultimo_ciclo.get("encontro", {}).duplicate(true)
	var combate_ultimo_ciclo: Dictionary = encontro_ultimo_ciclo.get("combate", {}).duplicate(true)
	var participantes_ultimo_ciclo: Array = combate_ultimo_ciclo.get("participantes", []).duplicate(true)
	if participantes_ultimo_ciclo.size() != 2:
		_falhar("O encontro reconectado perdeu um dos participantes antes do teste de sobrevivência.")
		return
	participantes_ultimo_ciclo[0]["vida"] = int(participantes_ultimo_ciclo[0].get("vidaMaxima", 100))
	participantes_ultimo_ciclo[0]["defesa"] = 100
	participantes_ultimo_ciclo[1]["vida"] = 1
	participantes_ultimo_ciclo[1]["defesa"] = 0
	combate_ultimo_ciclo["participantes"] = participantes_ultimo_ciclo
	var criatura_ultimo_ciclo: Dictionary = combate_ultimo_ciclo.get("criatura", {}).duplicate(true)
	criatura_ultimo_ciclo["ataque"] = 150
	combate_ultimo_ciclo["criatura"] = criatura_ultimo_ciclo
	encontro_ultimo_ciclo["combate"] = combate_ultimo_ciclo
	estado_ultimo_ciclo["encontro"] = encontro_ultimo_ciclo
	var salvo_preparacao_morte: Dictionary = _servidor._salas_publicas.atualizar_estado_aventura_por_codigo("CUPA57", estado_ultimo_ciclo, int(sala_ultimo_ciclo.get("revisaoAventura", 0)))
	if not bool(salvo_preparacao_morte.get("sucesso", false)):
		_falhar("Não foi possível preparar o cenário de sobrevivência cooperativa no estado autoritativo.")
		return
	contagem_a = snapshots_a.size()
	contagem_b3 = snapshots_b3.size()
	_servidor._publicar_estado_aventura_codigo("CUPA57")
	if not await _aguardar(func() -> bool: return snapshots_a.size() > contagem_a and snapshots_b3.size() > contagem_b3, 5000):
		_falhar("Os dois clientes não receberam a preparação do teste de sobrevivência.")
		return
	if int(_combate(snapshots_a.back()).get("participantes", [])[1].get("vida", -1)) != 1 or int(_combate(snapshots_b3.back()).get("participantes", [])[1].get("vida", -1)) != 1:
		_falhar("O HP crítico do segundo participante não foi sincronizado aos dois clientes.")
		return

	# A ataca e entrega o turno a B; B ataca, recebe o contra-ataque e cai.
	await create_timer(0.4).timeout
	contagem_a = snapshots_a.size()
	contagem_b3 = snapshots_b3.size()
	_cliente_a.solicitar_acao_encontro_cooperativo("ataque")
	if not await _aguardar(func() -> bool: return snapshots_a.size() > contagem_a and snapshots_b3.size() > contagem_b3, 5000):
		_falhar("O combate não avançou para o turno do aliado com HP crítico.")
		return
	if not bool(_combate(snapshots_b3.back()).get("turnoDoCliente", false)):
		_falhar("O turno do segundo participante não foi preservado no teste de sobrevivência.")
		return
	await create_timer(0.4).timeout
	contagem_a = snapshots_a.size()
	contagem_b3 = snapshots_b3.size()
	_cliente_b.solicitar_acao_encontro_cooperativo("ataque")
	if not await _aguardar(func() -> bool: return snapshots_a.size() > contagem_a and snapshots_b3.size() > contagem_b3, 5000):
		_falhar("O aliado com HP crítico não conseguiu agir antes de ser derrotado.")
		return
	var combate_apos_morte_a := _combate(snapshots_a.back())
	var combate_apos_morte_b := _combate(snapshots_b3.back())
	var membros_apos_morte: Array = combate_apos_morte_a.get("participantes", [])
	if str(combate_apos_morte_a.get("status", "")) != "em_andamento" or int(combate_apos_morte_a.get("indiceTurno", -1)) != 0:
		_falhar("A morte de um integrante encerrou a luta ou impediu o aliado vivo de continuar.")
		return
	if membros_apos_morte.size() != 2 or int(membros_apos_morte[1].get("vida", -1)) != 0 or int(membros_apos_morte[0].get("vida", 0)) <= 0:
		_falhar("O servidor não preservou corretamente os estados de vida após a morte individual.")
		return
	if int(_combate(snapshots_b3.back()).get("participantes", [])[1].get("vida", -1)) != 0 or int(combate_apos_morte_b.get("criatura", {}).get("vida", -1)) != int(combate_apos_morte_a.get("criatura", {}).get("vida", -2)):
		_falhar("O cliente reconectado não recebeu o mesmo resultado da morte individual e HP do inimigo.")
		return

	# A luta só termina e restaura os dois perfis quando toda a equipe cai.
	var sala_derrota_total: Dictionary = _servidor._salas_publicas.obter_sala("CUPA57")
	var estado_derrota_total: Dictionary = sala_derrota_total.get("estadoAventura", {}).duplicate(true)
	var encontro_derrota_total: Dictionary = estado_derrota_total.get("encontro", {}).duplicate(true)
	var combate_derrota_total: Dictionary = encontro_derrota_total.get("combate", {}).duplicate(true)
	var participantes_derrota_total: Array = combate_derrota_total.get("participantes", []).duplicate(true)
	if participantes_derrota_total.size() != 2:
		_falhar("A equipe não preservou os dois participantes para a validação de derrota total.")
		return
	participantes_derrota_total[0]["vida"] = 1
	participantes_derrota_total[0]["defesa"] = 0
	participantes_derrota_total[1]["vida"] = 0
	combate_derrota_total["participantes"] = participantes_derrota_total
	var criatura_derrota_total: Dictionary = combate_derrota_total.get("criatura", {}).duplicate(true)
	criatura_derrota_total["ataque"] = 150
	combate_derrota_total["criatura"] = criatura_derrota_total
	encontro_derrota_total["combate"] = combate_derrota_total
	estado_derrota_total["encontro"] = encontro_derrota_total
	var salvo_derrota_total: Dictionary = _servidor._salas_publicas.atualizar_estado_aventura_por_codigo("CUPA57", estado_derrota_total, int(sala_derrota_total.get("revisaoAventura", 0)))
	if not bool(salvo_derrota_total.get("sucesso", false)):
		_falhar("Não foi possível preparar o cenário de derrota total.")
		return
	contagem_a = snapshots_a.size()
	contagem_b3 = snapshots_b3.size()
	_servidor._publicar_estado_aventura_codigo("CUPA57")
	if not await _aguardar(func() -> bool: return snapshots_a.size() > contagem_a and snapshots_b3.size() > contagem_b3, 5000):
		_falhar("Os dois clientes não receberam o estado antes da derrota total.")
		return
	await create_timer(0.4).timeout
	contagem_a = snapshots_a.size()
	contagem_b3 = snapshots_b3.size()
	_cliente_a.solicitar_acao_encontro_cooperativo("ataque")
	if not await _aguardar(func() -> bool: return snapshots_a.size() > contagem_a and snapshots_b3.size() > contagem_b3, 5000):
		var sala_timeout: Dictionary = _servidor._salas_publicas.obter_sala("CUPA57")
		var estado_timeout: Dictionary = sala_timeout.get("estadoAventura", {}).get("encontro", {}).get("combate", {})
		_falhar("Derrota ENet não sincronizou os dois clientes. status=%s turno=%d HP_A=%d HP_B=%d; peers=%s; snapshots_A=%d B=%d; erros_A=%s B=%s" % [
			str(estado_timeout.get("status", "")),
			int(estado_timeout.get("indiceTurno", -99)),
			int(estado_timeout.get("participantes", [])[0].get("vida", -1)),
			int(estado_timeout.get("participantes", [])[1].get("vida", -1)),
			JSON.stringify(_servidor_api.get_peers()),
			snapshots_a.size(), snapshots_b3.size(),
			JSON.stringify(erros_a), JSON.stringify(erros_b)
		])
		return
	var combate_derrota_a := _combate(snapshots_a.back())
	var combate_derrota_b := _combate(snapshots_b3.back())
	if str(combate_derrota_a.get("status", "")) != "derrota" or str(combate_derrota_a.get("retornoGrupo", "")) != "ponto_renascimento":
		_falhar("A derrota total não encerrou a luta nem marcou o retorno ao ponto de renascimento.")
		return
	if str(combate_derrota_b.get("status", "")) != "derrota" or int(combate_derrota_b.get("criatura", {}).get("vida", -1)) != int(combate_derrota_a.get("criatura", {}).get("vida", -2)):
		_falhar("Os clientes não receberam o mesmo estado de derrota total.")
		return
	var sala_derrota_confirmada: Dictionary = _servidor._salas_publicas.obter_sala("CUPA57")
	var encontro_derrota_confirmada: Dictionary = sala_derrota_confirmada.get("estadoAventura", {}).get("encontro", {})
	if not bool(encontro_derrota_confirmada.get("recursosDerrotaConcluidos", false)):
		_falhar("O servidor não confirmou a restauração dos recursos após a derrota total.")
		return
	for uid_derrotado in [_uid_a, _uid_b]:
		var perfil_derrotado: Dictionary = repositorio_teste.carregar_ou_criar(uid_derrotado)
		if int(perfil_derrotado.get("vida", 0)) != int(perfil_derrotado.get("vidaMaxima", 100)) or int(perfil_derrotado.get("mana", 0)) != int(perfil_derrotado.get("manaMaxima", 50)):
			_falhar("O perfil de um participante não foi restaurado após a derrota total.")
			return
		if not (perfil_derrotado.get("derrotasCooperativasProcessadas", []) as Array).has(str(encontro_derrota_confirmada.get("idRecompensa", ""))):
			_falhar("A penalidade da derrota não recebeu recibo idempotente para todos os participantes.")
			return

	print("OK: combate cooperativo ENet real, estado único, turnos, ação fora de turno rejeitada, desconexão e reconexão do mesmo UID com novo peer_id.")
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

func _combate(snapshot: Dictionary) -> Dictionary:
	return snapshot.get("estado", {}).get("encontro", {}).get("combate", {})

func _aguardar(condicao: Callable, timeout_ms: int = 4000) -> bool:
	var inicio := Time.get_ticks_msec()
	while Time.get_ticks_msec() - inicio < timeout_ms:
		if condicao.call():
			return true
		await process_frame
	return condicao.call()

func _falhar(mensagem: String) -> void:
	push_error("TESTE COMBATE COOPERATIVO ENET: " + mensagem)
	quit(1)
