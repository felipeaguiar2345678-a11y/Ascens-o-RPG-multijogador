extends SceneTree

const PONTE = preload("res://scripts/ponte_atores_25d.gd")
const AVATAR = preload("res://scripts/avatar_personagem.gd")
const GERENCIADOR = preload("res://scripts/gerenciador_regioes_terreno_25d.gd")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var suporte_visual := Node3D.new()
	suporte_visual.name = "SuporteVisualTransformado"
	suporte_visual.position = Vector3(12.0, 3.0, -7.0)
	suporte_visual.rotation.y = 0.37
	suporte_visual.scale = Vector3(1.2, 1.0, 0.8)
	root.add_child(suporte_visual)

	var gerenciador = GERENCIADOR.new()
	root.add_child(gerenciador)
	await process_frame

	var ponte = PONTE.new()
	ponte.origem_mundo_2d = Vector2(1190.0, 1400.0)
	ponte.pixels_por_unidade = 20.0
	suporte_visual.add_child(ponte)

	var origem_local := Node2D.new()
	origem_local.position = Vector2(1190.0, 1400.0)
	root.add_child(origem_local)
	var visual_local := Node3D.new()
	root.add_child(visual_local)
	var avatar := AVATAR.new() as Node2D
	origem_local.add_child(avatar)

	if not ponte.registrar_ator(
		"jogador_local",
		origem_local,
		visual_local,
		avatar,
		Callable(gerenciador, "obter_altura_local_3d")
	):
		_falhar("Não foi possível registrar o jogador local.")
		return
	var altura_inicial := gerenciador.obter_altura_local_3d(Vector2.ZERO)
	if visual_local.global_position.distance_to(ponte.to_global(Vector3(0.0, altura_inicial, 0.0))) > 0.001:
		_falhar("A posição inicial do jogador local não respeitou a transformação do cenário 3D.")
		return

	origem_local.global_position = Vector2(1290.0, 1300.0)
	if not ponte.sincronizar_ator("jogador_local", 0.1):
		_falhar("Não foi possível sincronizar o jogador local.")
		return
	var altura_segunda := gerenciador.obter_altura_local_3d(Vector2(5.0, -5.0))
	if visual_local.global_position.distance_to(ponte.to_global(Vector3(5.0, altura_segunda, -5.0))) > 0.001:
		_falhar("A posição 2D, o relevo ou a transformação global do cenário 3D estão incorretos.")
		return
	if float(avatar.get("_intensidade_movimento")) <= 0.0:
		_falhar("O movimento 2D não atualizou a animação do avatar.")
		return
	var recuperada := ponte.obter_posicao_mundo_2d("jogador_local")
	if recuperada.distance_to(Vector2(1290.0, 1300.0)) > 0.001:
		_falhar("A conversão inversa do jogador local perdeu coordenadas.")

	# Correção autoritativa/teleporte reposiciona o visual sem disparar corrida.
	origem_local.global_position = Vector2(2000.0, 1500.0)
	if not ponte.sincronizar_ator("jogador_local", 0.1):
		_falhar("A ponte não aplicou o teleporte autoritativo.")
		return
	var altura_teleporte := gerenciador.obter_altura_local_3d(Vector2(40.5, 5.0))
	if visual_local.global_position.distance_to(ponte.to_global(Vector3(40.5, altura_teleporte, 5.0))) > 0.001:
		_falhar("O teleporte não reposicionou imediatamente o visual 3D.")
		return
	if float(avatar.get("_intensidade_movimento")) > 0.001:
		_falhar("O teleporte foi interpretado como corrida pelo avatar 2D.")
		return
	origem_local.global_position = Vector2(1290.0, 1300.0)
	ponte.sincronizar_ator("jogador_local", 0.1)

	# Atravessa uma fronteira de região (24 unidades) sem salto de altura.
	# O mundo 2D continua autoritativo; a amostra de altura deve permanecer contínua.
	origem_local.global_position = Vector2(1669.8, 1500.0)
	if not ponte.sincronizar_ator("jogador_local", 0.1):
		_falhar("Não foi possível sincronizar o ator antes da fronteira regional.")
		return
	var posicao_antes_fronteira := visual_local.global_position
	var altura_antes := gerenciador.obter_altura_local_3d(Vector2(23.99, 5.0))
	if posicao_antes_fronteira.distance_to(ponte.to_global(Vector3(23.99, altura_antes, 5.0))) > 0.001:
		_falhar("A altura do ator antes da fronteira regional está incorreta.")
		return
	origem_local.global_position = Vector2(1670.2, 1500.0)
	if not ponte.sincronizar_ator("jogador_local", 0.1):
		_falhar("Não foi possível sincronizar o ator depois da fronteira regional.")
		return
	var posicao_depois_fronteira := visual_local.global_position
	var altura_depois := gerenciador.obter_altura_local_3d(Vector2(24.01, 5.0))
	if posicao_depois_fronteira.distance_to(ponte.to_global(Vector3(24.01, altura_depois, 5.0))) > 0.001:
		_falhar("A altura do ator depois da fronteira regional está incorreta.")
		return
	if absf(altura_depois - altura_antes) > 0.03:
		_falhar("A representação visual do ator sofreu um salto ao cruzar a fronteira regional.")
		return
	origem_local.global_position = Vector2(1290.0, 1300.0)
	ponte.sincronizar_ator("jogador_local", 0.1)

	var origem_remota := Node2D.new()
	origem_remota.position = Vector2(1090.0, 1500.0)
	root.add_child(origem_remota)
	var visual_remoto := Node3D.new()
	root.add_child(visual_remoto)
	if not ponte.registrar_ator("jogador_remoto:45", origem_remota, visual_remoto, null, Callable(gerenciador, "obter_altura_local_3d")):
		_falhar("Não foi possível registrar um jogador remoto.")
		return
	var altura_remoto := gerenciador.obter_altura_local_3d(Vector2(-5.0, 5.0))
	if visual_remoto.global_position.distance_to(ponte.to_global(Vector3(-5.0, altura_remoto, 5.0))) > 0.001:
		_falhar("O jogador remoto não recebeu posição e altura do terreno regional.")
		return

	var origem_criatura := Node2D.new()
	origem_criatura.position = Vector2(1230.0, 1420.0)
	root.add_child(origem_criatura)
	var visual_criatura := Node3D.new()
	root.add_child(visual_criatura)
	if not ponte.registrar_ator("criatura:bosque:001", origem_criatura, visual_criatura, null, Callable(gerenciador, "obter_altura_local_3d")):
		_falhar("Não foi possível registrar uma criatura do mundo.")
		return
	var altura_criatura := gerenciador.obter_altura_local_3d(Vector2(2.0, 1.0))
	if visual_criatura.global_position.distance_to(ponte.to_global(Vector3(2.0, altura_criatura, 1.0))) > 0.001:
		_falhar("A criatura não recebeu a altura do terreno regional.")
		return
	if ponte.obter_quantidade_atores() != 3:
		_falhar("A ponte não manteve os três atores registrados.")
		return

	origem_remota.global_position = Vector2(1110.0, 1480.0)
	origem_criatura.global_position = Vector2(1250.0, 1440.0)
	ponte.sincronizar_todos(0.1)
	var altura_remoto_lote := gerenciador.obter_altura_local_3d(Vector2(-4.0, 4.0))
	if visual_remoto.global_position.distance_to(ponte.to_global(Vector3(-4.0, altura_remoto_lote, 4.0))) > 0.001:
		_falhar("A atualização em lote não sincronizou a altura do jogador remoto.")
		return
	var altura_criatura_lote := gerenciador.obter_altura_local_3d(Vector2(3.0, 2.0))
	if visual_criatura.global_position.distance_to(ponte.to_global(Vector3(3.0, altura_criatura_lote, 2.0))) > 0.001:
		_falhar("A atualização em lote não sincronizou a altura da criatura.")
		return

	ponte.remover_ator("jogador_remoto:45")
	if ponte.obter_quantidade_atores() != 2 or ponte.sincronizar_ator("jogador_remoto:45"):
		_falhar("A remoção de um ator não limpou o registro.")
		return
	await process_frame
	if is_instance_valid(visual_remoto):
		_falhar("A remoção do ator deixou sua representação 3D no cenário.")
		return
	if ponte.registrar_ator("", origem_remota, visual_criatura):
		_falhar("A ponte aceitou um identificador vazio.")
		return
	ponte.limpar_atores()
	gerenciador.queue_free()
	if ponte.obter_quantidade_atores() != 0:
		_falhar("A limpeza global não removeu todos os atores.")
		return
	await process_frame
	if is_instance_valid(visual_local) or is_instance_valid(visual_criatura):
		_falhar("A limpeza global deixou representações 3D órfãs.")
		return

	print("TESTE PONTE 2.5D: jogador local, jogador remoto e criatura sincronizados; conversão inversa, relevo, movimento e remoção aprovados.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE PONTE 2.5D: " + mensagem)
	quit(1)
