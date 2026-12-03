extends SceneTree

const PONTE = preload("res://scripts/ponte_atores_25d.gd")
const AVATAR = preload("res://scripts/avatar_personagem.gd")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var ponte = PONTE.new()
	ponte.origem_mundo_2d = Vector2(1190.0, 1400.0)
	ponte.pixels_por_unidade = 20.0
	root.add_child(ponte)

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
		Callable(self, "_altura_teste")
	):
		_falhar("Não foi possível registrar o jogador local.")
		return
	if visual_local.global_position.distance_to(Vector3(0.0, 0.0, 0.0)) > 0.001:
		_falhar("A posição inicial do jogador local não coincide com a âncora 2D.")
		return

	origem_local.global_position = Vector2(1290.0, 1300.0)
	if not ponte.sincronizar_ator("jogador_local", 0.1):
		_falhar("Não foi possível sincronizar o jogador local.")
		return
	if visual_local.global_position.distance_to(Vector3(5.0, 10.0, -5.0)) > 0.001:
		_falhar("A posição 2D, o relevo amostrado ou a conversão de escala estão incorretos.")
		return
	if float(avatar.get("_intensidade_movimento")) <= 0.0:
		_falhar("O movimento 2D não atualizou a animação do avatar.")
		return
	var recuperada := ponte.obter_posicao_mundo_2d("jogador_local")
	if recuperada.distance_to(Vector2(1290.0, 1300.0)) > 0.001:
		_falhar("A conversão inversa do jogador local perdeu coordenadas.")

	var origem_remota := Node2D.new()
	origem_remota.position = Vector2(1090.0, 1500.0)
	root.add_child(origem_remota)
	var visual_remoto := Node3D.new()
	root.add_child(visual_remoto)
	if not ponte.registrar_ator("jogador_remoto:45", origem_remota, visual_remoto):
		_falhar("Não foi possível registrar um jogador remoto.")
		return
	if visual_remoto.global_position.distance_to(Vector3(-5.0, 0.0, 5.0)) > 0.001:
		_falhar("O jogador remoto não recebeu sua posição visual independente.")
		return

	var origem_criatura := Node2D.new()
	origem_criatura.position = Vector2(1230.0, 1420.0)
	root.add_child(origem_criatura)
	var visual_criatura := Node3D.new()
	root.add_child(visual_criatura)
	if not ponte.registrar_ator("criatura:bosque:001", origem_criatura, visual_criatura):
		_falhar("Não foi possível registrar uma criatura do mundo.")
		return
	if ponte.obter_quantidade_atores() != 3:
		_falhar("A ponte não manteve os três atores registrados.")
		return

	origem_remota.global_position = Vector2(1110.0, 1480.0)
	origem_criatura.global_position = Vector2(1250.0, 1440.0)
	ponte.sincronizar_todos(0.1)
	if visual_remoto.global_position.distance_to(Vector3(-4.0, 0.0, 4.0)) > 0.001:
		_falhar("A atualização em lote não sincronizou o jogador remoto.")
		return
	if visual_criatura.global_position.distance_to(Vector3(3.0, 0.0, 2.0)) > 0.001:
		_falhar("A atualização em lote não sincronizou a criatura.")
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
	if ponte.obter_quantidade_atores() != 0:
		_falhar("A limpeza global não removeu todos os atores.")
		return
	await process_frame
	if is_instance_valid(visual_local) or is_instance_valid(visual_criatura):
		_falhar("A limpeza global deixou representações 3D órfãs.")
		return

	print("TESTE PONTE 2.5D: jogador local, jogador remoto e criatura sincronizados; conversão inversa, relevo, movimento e remoção aprovados.")
	quit(0)


func _altura_teste(x: float, z: float) -> float:
	return x - z


func _falhar(mensagem: String) -> void:
	push_error("TESTE PONTE 2.5D: " + mensagem)
	quit(1)
