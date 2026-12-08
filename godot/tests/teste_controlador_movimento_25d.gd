extends SceneTree
## Valida o controlador físico 3D isoladamente, sem substituir o jogador de produção.

const CONTROLADOR = preload("res://scripts/jogador_exploracao_25d.gd")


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

	var jogador = CONTROLADOR.new()
	jogador.name = "JogadorExploracao25D"
	mundo.add_child(jogador)
	await process_frame
	await physics_frame

	if not jogador is CharacterBody3D:
		_falhar("O controlador novo não instancia como CharacterBody3D.")
		return
	if jogador.collision_layer != 1 or jogador.collision_mask != 2:
		_falhar("As camadas de colisão não isolam o corpo do piso regional.")
		return
	if jogador.get_node_or_null("ColisaoCorpo25D") == null:
		_falhar("O personagem 3D não criou sua cápsula física.")
		return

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

	jogador.queue_free()
	mundo.queue_free()
	await process_frame
	print("TESTE CONTROLADOR 25D: CharacterBody3D, cápsula, camadas de colisão, conversão de coordenadas, velocidade, movimento físico, bloqueio de controle e altura aprovados.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE CONTROLADOR 25D: " + mensagem)
	quit(1)
