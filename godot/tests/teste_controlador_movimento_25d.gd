extends SceneTree
## Valida o controlador físico 3D isoladamente, sem substituir o jogador de produção.

const CONTROLADOR = preload("res://scripts/jogador_exploracao_25d.gd")
const INTERFACE_MOVEIS = preload("res://scripts/interface_controles_moveis_25d.gd")
const CONTRATO_TESTE = preload("res://scripts/contrato_coordenadas_mundo_25d.gd")


class RedeMultiplayerTeste extends Node:
	signal jogador_atualizou_posicao_3d(id_jogador: int, snapshot: Dictionary)
	var snapshots_recebidos: Array[Dictionary] = []

	func enviar_snapshot_posicao_3d(snapshot: Dictionary) -> void:
		snapshots_recebidos.append(snapshot.duplicate(true))


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var mundo := Node3D.new()
	mundo.name = "MundoTeste25D"
	root.add_child(mundo)

	var piso := StaticBody3D.new()
	piso.name = "PisoTeste"
	piso.collision_layer = 2
	piso.collision_mask = 0
	var forma_piso := CollisionShape3D.new()
	var caixa_piso := BoxShape3D.new()
	caixa_piso.size = Vector3(80.0, 1.0, 80.0)
	forma_piso.shape = caixa_piso
	forma_piso.position.y = -0.5
	piso.add_child(forma_piso)
	mundo.add_child(piso)

	# Parede física independente do piso: o personagem não pode atravessá-la.
	var parede := StaticBody3D.new()
	parede.name = "ParedeTeste"
	parede.collision_layer = 2
	parede.collision_mask = 0
	var forma_parede := CollisionShape3D.new()
	var caixa_parede := BoxShape3D.new()
	caixa_parede.size = Vector3(0.5, 4.0, 8.0)
	forma_parede.shape = caixa_parede
	forma_parede.position = Vector3(3.5, 2.0, 0.0)
	parede.add_child(forma_parede)
	mundo.add_child(parede)

	var jogador = CONTROLADOR.new()
	jogador.name = "JogadorExploracao25D"
	mundo.add_child(jogador)
	await process_frame
	await physics_frame

	# Botão de interação móvel e tecla devem chegar ao mesmo sinal de gameplay.
	var total_interacoes := [0]
	jogador.interacao_solicitada.connect(func(): total_interacoes[0] += 1)
	var botao_interacao := Button.new()
	mundo.add_child(botao_interacao)
	if not jogador.conectar_botao_interacao(botao_interacao):
		_falhar("O controlador recusou o botão móvel de interação.")
		return
	botao_interacao.pressed.emit()
	if total_interacoes[0] != 1:
		_falhar("O botão móvel não acionou a interação compartilhada.")
		return
	jogador.definir_controle_ativo(false)
	botao_interacao.pressed.emit()
	if total_interacoes[0] != 1:
		_falhar("O botão de interação funcionou durante bloqueio de diálogo/combate.")
		return
	jogador.definir_controle_ativo(true)
	botao_interacao.pressed.emit()
	if total_interacoes[0] != 2:
		_falhar("A interação não foi retomada após liberar os controles.")
		return
	botao_interacao.queue_free()

	# O joystick móvel alimenta a mesma entrada virtual do personagem.
	var joystick := Control.new()
	joystick.set_script(load("res://scripts/controle_joystick.gd"))
	mundo.add_child(joystick)
	await process_frame
	if not jogador.conectar_joystick_virtual(joystick):
		_falhar("O controlador recusou o joystick móvel.")
		return
	joystick.direcao_alterada.emit(Vector2(0.6, -0.8))
	if jogador.direcao_virtual.distance_to(Vector2(0.6, -0.8)) > 0.001:
		_falhar("O joystick não alimentou a entrada compartilhada do personagem.")
		return
	jogador.definir_controle_ativo(false)
	joystick.direcao_alterada.emit(Vector2.RIGHT)
	if jogador.direcao_virtual.length_squared() > 0.0001:
		_falhar("O joystick manteve movimento durante bloqueio de controle.")
		return
	jogador.definir_controle_ativo(true)
	joystick.direcao_alterada.emit(Vector2.RIGHT)
	if jogador.direcao_virtual.distance_to(Vector2.RIGHT) > 0.001:
		_falhar("O joystick não retomou o controle após liberar diálogo/combate.")
		return
	jogador.desconectar_joystick_virtual()
	if jogador.direcao_virtual.length_squared() > 0.0001:
		_falhar("Desconectar o joystick não zerou a entrada virtual.")
		return
	joystick.queue_free()

	# A ponte de rede é opt-in e encaminha snapshots sem substituir a autoridade.
	var rede_teste := RedeMultiplayerTeste.new()
	rede_teste.name = "RedeMultiplayerTeste"
	mundo.add_child(rede_teste)
	if not jogador.conectar_rede_multiplayer(rede_teste):
		_falhar("O controlador recusou o transporte multiplayer compatível.")
		return
	var snapshot_transporte := CONTRATO_TESTE.criar_snapshot(Vector3(4.0, 0.35, -7.0), 0.4, Vector3(1.0, 0.0, 0.0))
	jogador.snapshot_espacial_produzido.emit(snapshot_transporte)
	if rede_teste.snapshots_recebidos.size() != 1:
		_falhar("O snapshot 3D não chegou ao transporte multiplayer conectado.")
		return
	var snapshot_recebido: Dictionary = rede_teste.snapshots_recebidos[0]
	if int(snapshot_recebido.get("coordVersion", -1)) != 3 or absf(float(snapshot_recebido.get("worldY", NAN)) - 0.35) > 0.001:
		_falhar("A ponte de transporte alterou o contrato ou a altura do snapshot.")
		return
	jogador.definir_controle_ativo(false)
	jogador.gravidade_ativa = false
	# Isola a reconciliação gradual do limite de teleporte imediato.
	# O teste seguinte valida separadamente a divergência grande.
	jogador.distancia_correcao_imediata = 20.0
	# O piso termina em Y=0; manter o corpo a 0.35 evita que a resolução
	# física do chão anule a altura autoritativa que este bloco precisa testar.
	jogador.global_position = Vector3(0.0, 0.35, 0.0)
	jogador.velocity = Vector3.ZERO
	jogador.rotation.y = 0.0
	var posicao_antes_snapshot_remoto: Vector3 = jogador.global_position
	var snapshot_remoto := CONTRATO_TESTE.criar_snapshot(Vector3(30.0, 4.0, 30.0))
	rede_teste.jogador_atualizou_posicao_3d.emit(2, snapshot_remoto)
	if jogador.global_position.distance_to(posicao_antes_snapshot_remoto) > 0.001:
		_falhar("O controlador local aplicou indevidamente a posição de outro jogador.")
		return
	var destino_autoritativo := Vector3(1.2, 0.35, -0.8)
	var snapshot_autoritativo := CONTRATO_TESTE.criar_snapshot(destino_autoritativo, 0.7, Vector3.ZERO)
	rede_teste.jogador_atualizou_posicao_3d.emit(rede_teste.multiplayer.get_unique_id(), snapshot_autoritativo)
	if jogador.global_position.distance_to(posicao_antes_snapshot_remoto) > 0.001:
		_falhar("A confirmação de rede alterou a física fora do tick de física.")
		return
	await physics_frame
	await process_frame # Aguarda o _physics_process do controlador após o sinal physics_frame.
	var primeira_correcao: float = jogador.global_position.distance_to(posicao_antes_snapshot_remoto)
	print("DIAGNOSTICO RECONCILIACAO: posicao=", jogador.global_position, " antes=", posicao_antes_snapshot_remoto, " destino=", destino_autoritativo, " deslocamento=", primeira_correcao, " distancia_final=", jogador.global_position.distance_to(destino_autoritativo), " pendente=", jogador.get("_ha_snapshot_autoritativo_pendente"), " rede_valida=", is_instance_valid(jogador.get("_rede_multiplayer")))
	if primeira_correcao <= 0.01 or jogador.global_position.distance_to(destino_autoritativo) <= 0.1:
		_falhar("Uma divergência pequena não foi corrigida gradualmente no tick de física.")
		return
	for _i in range(12):
		rede_teste.jogador_atualizou_posicao_3d.emit(rede_teste.multiplayer.get_unique_id(), snapshot_autoritativo)
		await physics_frame
		await process_frame
	if jogador.global_position.distance_to(destino_autoritativo) > 0.03:
		_falhar("A correção gradual não convergiu para a posição confirmada.")
		return
	if absf(wrapf(jogador.rotation.y - 0.7, -PI, PI)) > 0.01:
		_falhar("A correção gradual não convergiu para a orientação confirmada.")
		return
	var destino_correcao_imediata := Vector3(20.0, 0.35, 20.0)
	var snapshot_correcao_imediata := CONTRATO_TESTE.criar_snapshot(destino_correcao_imediata, 1.1, Vector3.ZERO)
	rede_teste.jogador_atualizou_posicao_3d.emit(rede_teste.multiplayer.get_unique_id(), snapshot_correcao_imediata)
	await physics_frame
	await process_frame
	if jogador.global_position.distance_to(destino_correcao_imediata) > 0.001:
		_falhar("Uma divergência grande não recebeu correção autoritativa imediata.")
		return
	jogador.desconectar_rede_multiplayer()
	jogador.snapshot_espacial_produzido.emit(snapshot_transporte)
	if rede_teste.snapshots_recebidos.size() != 1:
		_falhar("O transporte continuou recebendo snapshots após desconexão explícita.")
		return
	if jogador.conectar_rede_multiplayer(Node.new()):
		_falhar("O controlador aceitou um nó sem a API de transporte 3D.")
		return
	rede_teste.queue_free()

	if not jogador is CharacterBody3D:
		_falhar("O controlador novo não instancia como CharacterBody3D.")
		return
	if jogador.collision_layer != 1 or jogador.collision_mask != 2:
		_falhar("As camadas de colisão não isolam o corpo do piso regional.")
		return
	if jogador.get_node_or_null("ColisaoCorpo25D") == null:
		_falhar("O personagem 3D não criou sua cápsula física.")
		return

	# Queda real: reativa a gravidade isolada para a reconciliação e valida a cápsula no piso.
	jogador.gravidade_ativa = true
	jogador.velocity = Vector3.ZERO
	jogador.global_position = Vector3(-8.0, 6.0, 0.0)
	for _i in range(48):
		await physics_frame
	if not jogador.is_on_floor():
		_falhar("O personagem não aterrissou sobre o piso físico após a queda.")
		return
	if jogador.global_position.y < -0.05 or jogador.global_position.y > 0.18:
		_falhar("A cápsula não estabilizou na altura do piso.")
		return

	# Movimento horizontal contra uma parede deve ser resolvido pelo motor físico.
	# A etapa anterior valida bloqueio de controle; reabilitar explicitamente
	# a entrada antes de medir a colisão para não testar movimento desativado.
	jogador.definir_controle_ativo(true)
	jogador.global_position = Vector3(0.0, 0.0, 0.0)
	jogador.velocity = Vector3.ZERO
	jogador.definir_direcao_virtual(Vector2.RIGHT)
	for _i in range(60):
		await physics_frame
	var x_antes_parede: float = float(jogador.global_position.x)
	if x_antes_parede < 1.0 or x_antes_parede >= 3.2:
		_falhar("O personagem não avançou corretamente ou atravessou a parede física.")
		return
	jogador.definir_direcao_virtual(Vector2.ZERO)

	if not jogador.definir_posicao_mundo_2d(Vector2(1190.0, 1400.0), 0.0):
		_falhar("O controlador recusou uma posição válida do mundo persistido.")
		return
	var posicao_inicial := jogador.obter_posicao_mundo_2d()
	if posicao_inicial.distance_to(Vector2(1190.0, 1400.0)) > 0.001:
		_falhar("A conversão inicial entre mundo 2D e posição física 3D não fechou.")
		return
	if jogador.definir_posicao_mundo_2d(Vector2(INF, 1400.0), 0.0):
		_falhar("O controlador aceitou coordenada não finita.")
		return

	jogador.definir_velocidade_por_pixels(165.0)
	if absf(float(jogador.get("velocidade_metros_por_segundo")) - 8.25) > 0.001:
		_falhar("A velocidade antiga em pixels não foi convertida para unidades 3D.")
		return
	jogador.definir_direcao_virtual(Vector2(1.0, 0.0))
	for _i in range(18):
		await physics_frame
	var posicao_movida := jogador.obter_posicao_mundo_2d()
	if posicao_movida.x <= 1190.5:
		_falhar("O CharacterBody3D não avançou fisicamente no eixo X.")
		return
	if absf(posicao_movida.y - 1400.0) > 0.25:
		_falhar("O movimento horizontal alterou indevidamente o eixo Z persistido.")
		return

	# A esquiva usa a direção atual e respeita recarga e bloqueio de controles.
	jogador.definir_direcao_virtual(Vector2(0.0, -1.0))
	jogador.velocity = Vector3.ZERO
	if not jogador.solicitar_esquiva():
		_falhar("O controlador recusou uma esquiva válida durante a exploração.")
		return
	if jogador.velocity.z >= -1.0 or jogador._tempo_esquiva <= 0.0:
		_falhar("A esquiva não aplicou impulso físico na direção solicitada.")
		return
	if jogador.solicitar_esquiva():
		_falhar("O controlador permitiu repetir a esquiva durante a recarga.")
		return
	jogador.definir_controle_ativo(false)
	if jogador.solicitar_esquiva():
		_falhar("O controlador permitiu esquiva com os controles bloqueados.")
		return
	jogador.definir_controle_ativo(true)

	jogador.definir_controle_ativo(false)
	var interface_moveis := INTERFACE_MOVEIS.new()
	mundo.add_child(interface_moveis)
	await process_frame
	if not interface_moveis.conectar_controlador(jogador):
		_falhar("A interface móvel não conectou o controlador de exploração.")
		return
	interface_moveis.joystick.direcao_alterada.emit(Vector2(0.0, -1.0))
	jogador.velocity = Vector3.ZERO
	# A esquiva direta anterior ainda pode estar em recarga; isolar o teste da interface.
	jogador._tempo_esquiva = 0.0
	jogador._recarga_esquiva_restante = 0.0
	interface_moveis.botao_esquiva.pressed.emit()
	if jogador._tempo_esquiva <= 0.0 or jogador.velocity.z >= -1.0:
		_falhar("O botão visual de esquiva não acionou a esquiva física do personagem.")
		return
	var sinais_esquiva := [0]
	interface_moveis.esquiva_solicitada.connect(func(): sinais_esquiva[0] += 1)
	jogador._tempo_esquiva = 0.0
	jogador._recarga_esquiva_restante = 0.0
	interface_moveis.botao_esquiva.pressed.emit()
	if sinais_esquiva[0] != 1:
		_falhar("O botão móvel não emitiu o sinal público de esquiva.")
		return
	interface_moveis.definir_controles_habilitados(false)
	jogador._tempo_esquiva = 0.0
	jogador._recarga_esquiva_restante = 0.0
	interface_moveis.botao_esquiva.pressed.emit()
	if sinais_esquiva[0] != 1 or jogador._tempo_esquiva > 0.0:
		_falhar("A interface móvel permitiu esquiva durante bloqueio dos controles.")
		return
	interface_moveis.desconectar_controlador()
	interface_moveis.queue_free()
	await process_frame
	jogador.definir_controle_ativo(false)
	var posicao_bloqueada := jogador.obter_posicao_mundo_2d()
	for _i in range(4):
		await physics_frame
	if jogador.obter_posicao_mundo_2d().distance_to(posicao_bloqueada) > 0.08:
		_falhar("O controlador continuou recebendo movimento após bloquear o controle.")
		return
	if not jogador.definir_altura_terreno(0.35):
		_falhar("O controlador não aceitou uma amostra válida de altura do terreno.")
		return

	# O caminho nativo deve preservar altura, orientação e velocidade sem projeção 2D.
	var posicao_nativa := Vector3(14.5, 6.25, -9.75)
	if not jogador.definir_posicao_autoritativa_3d(posicao_nativa):
		_falhar("O controlador recusou uma posição 3D autoritativa válida.")
		return
	if jogador.global_position.distance_to(posicao_nativa) > 0.001:
		_falhar("A posição autoritativa perdeu altura ou profundidade.")
		return
	if jogador.definir_posicao_autoritativa_3d(Vector3(0.0, NAN, 0.0)):
		_falhar("O controlador aceitou altura não finita.")
		return
	var snapshot := CONTRATO_TESTE.criar_snapshot(
		Vector3(21.0, 8.5, -12.0),
		1.15,
		Vector3(2.0, -0.75, 3.0)
	)
	if not jogador.aplicar_snapshot_espacial_3d(snapshot):
		_falhar("O controlador recusou um snapshot espacial válido.")
		return
	if jogador.global_position.distance_to(Vector3(21.0, 8.5, -12.0)) > 0.001:
		_falhar("A aplicação do snapshot não preservou a posição 3D.")
		return
	if absf(wrapf(jogador.rotation.y - 1.15, -PI, PI)) > 0.001:
		_falhar("A aplicação do snapshot perdeu a orientação.")
		return
	if jogador.velocity.distance_to(Vector3(2.0, -0.75, 3.0)) > 0.001:
		_falhar("A aplicação do snapshot perdeu a velocidade tridimensional.")
		return
	var snapshot_emitido: Dictionary = jogador.criar_snapshot_espacial_3d()
	if int(snapshot_emitido.get("coordVersion", -1)) != 3:
		_falhar("O controlador não produziu o contrato espacial versão 3.")
		return
	if absf(float(snapshot_emitido.get("worldY", NAN)) - 8.5) > 0.001:
		_falhar("O snapshot emitido não preservou a altura real.")
		return
	if jogador.aplicar_snapshot_espacial_3d({"coordVersion":3,"worldX":1.0,"worldZ":2.0}):
		_falhar("O controlador aceitou snapshot 3D incompleto.")
		return

	jogador.queue_free()
	mundo.queue_free()
	await process_frame
	print("TESTE CONTROLADOR 25D: CharacterBody3D, joystick móvel, botão de interação, esquiva física, integração do botão móvel, recarga e bloqueio de controle, transporte multiplayer opt-in, filtro de snapshots remotos, reconciliação gradual e imediata, tick de física, desconexão, queda, aterrissagem, bloqueio por parede, movimento, altura, snapshots 3D, orientação, velocidade e contrato aprovados.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE CONTROLADOR 25D: " + mensagem)
	quit(1)
