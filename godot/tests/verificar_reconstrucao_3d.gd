extends Node

const CENA_MUNDO_3D: PackedScene = preload("res://scenes/3d/mundo_3d.tscn")

func _ready() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var mundo := CENA_MUNDO_3D.instantiate() as Node3D
	if mundo == null:
		_falhar("A cena do mundo 3D não instancia como Node3D.")
		return
	add_child(mundo)
	var jogador_spawn_inicial := mundo.get_node_or_null("Jogador3D") as CharacterBody3D
	var posicao_spawn_inicial := jogador_spawn_inicial.global_position if jogador_spawn_inicial != null else Vector3.ZERO
	await get_tree().process_frame
	await get_tree().process_frame

	if mundo.get_node_or_null("Ambiente") == null:
		_falhar("O WorldEnvironment não foi criado.")
		return
	if mundo.get_node_or_null("LuzSolar") == null:
		_falhar("A luz direcional do mundo não foi criada.")
		return
	var container_terreno := mundo.get_node_or_null("TerrenoNatural3D") as Node3D
	var container_colisao := mundo.get_node_or_null("ColisaoTerreno") as Node3D
	if container_terreno == null or container_colisao == null:
		_falhar("Os containers do terreno 3D precisam existir.")
		return
	if mundo.call("obter_quantidade_chunks_terreno") != 9:
		_falhar("O streaming inicial deve carregar somente os nove chunks próximos.")
		return
	if container_terreno.get_child_count() != 9 or container_colisao.get_child_count() != 9:
		_falhar("Cada chunk ativo precisa ter malha e colisão próprias.")
		return

	var jogador := mundo.get_node_or_null("Jogador3D") as CharacterBody3D
	if jogador == null:
		_falhar("O jogador 3D não foi criado.")
		return
	if jogador.get_node_or_null("Colisao") == null:
		_falhar("O jogador precisa ter colisão física.")
		return
	var camera := jogador.get_node_or_null("CameraRig/Camera3D") as Camera3D
	if camera == null or not camera.current:
		_falhar("A câmera de terceira pessoa não está ativa.")
		return

	var spawn_esperado := AdaptadorCoordenadas3D.mundo_2d_para_3d(Vector2(1190.0, 1520.0))
	if Vector2(mundo.posicao_spawn_inicial_3d.x, mundo.posicao_spawn_inicial_3d.z).distance_to(Vector2(spawn_esperado.x, spawn_esperado.z)) > 0.05:
		_falhar("A conversão do ponto inicial legado para o mundo 3D está incorreta.")
		return

	var chunks_antes: Array = mundo.call("obter_chunks_terreno_ativos")
	jogador.global_position.x = 45.0
	mundo.call("atualizar_streaming_terreno", true)
	var chunks_depois: Array = mundo.call("obter_chunks_terreno_ativos")
	if chunks_depois.size() != 9 or chunks_depois == chunks_antes:
		_falhar("O streaming precisa substituir chunks quando o jogador muda de setor.")
		return
	if chunks_depois.has(Vector2i(0, 1)) or not chunks_depois.has(Vector2i(3, 1)):
		_falhar("Os chunks distantes devem ser descarregados e os próximos carregados.")
		return

	if jogador.find_child("MeshInstance3D", true, false) == null:
		push_warning("A fundação ainda não possui malha visual de personagem; a cápsula é somente colisão e não atende ao aceite visual.")
	print("TESTE RECONSTRUÇÃO 3D: mundo, terreno em chunks, colisões locais, streaming, jogador, câmera e spawn verificados.")
	get_tree().quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE RECONSTRUÇÃO 3D: " + mensagem)
	get_tree().quit(1)
