extends SceneTree

const CATALOGO = preload("res://scripts/sistema_estabelecimentos_aurelia.gd")
const APRESENTACAO = preload("res://scripts/apresentacao_interior_estabelecimento.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	for id in CATALOGO.listar_ids():
		var jogador := CharacterBody2D.new()
		jogador.name = "JogadorTeste_" + id
		var camera := Camera2D.new()
		camera.name = "Camera2D"
		jogador.add_child(camera)
		jogador.global_position = Vector2(120.0, 150.0)
		root.add_child(jogador)
		var apresentacao := APRESENTACAO.new() as CanvasLayer
		root.add_child(apresentacao)
		if not bool(apresentacao.call("configurar", id, jogador)):
			_falhar("Não foi possível montar a apresentação do interior: " + id)
			return
		await process_frame
		var camera_interior := apresentacao.get("camera_interior") as Camera3D
		if not is_instance_valid(camera_interior):
			_falhar("Câmera do interior não foi criada: " + id)
			return
		if not is_equal_approx(camera_interior.size, 11.2):
			_falhar("O enquadramento do interior precisa preservar margem para os atores: " + id)
			return
		var container := apresentacao.get("container_interior") as SubViewportContainer
		if not is_instance_valid(container):
			_falhar("O contêiner do SubViewport não foi criado: " + id)
			return
		var retangulo := container.get_global_rect()
		var escala_esperada := retangulo.size / Vector2(1280.0, 720.0)
		var posicao_projetada: Vector2 = apresentacao.call("_projetar_posicao", Vector2(120.0, 112.0))
		var posicao_referencia := retangulo.position + camera_interior.unproject_position(Vector3(0.0, 0.025, 0.6)) * escala_esperada
		if posicao_projetada.distance_to(posicao_referencia) > 0.5:
			_falhar("Ator não coincide com a área real do SubViewport no interior: " + id)
			return
		if not retangulo.grow(-24.0).has_point(posicao_projetada):
			_falhar("NPC projetado fora da área visível do interior: " + id)
			return
		var avatar := apresentacao.get("avatar_npc") as Node2D
		var nome := apresentacao.get_node_or_null("AtoresProjetados/NomeNPC") as Label
		var perfil: Dictionary = APRESENTACAO.obter_perfil_visual_npc(id)
		if not is_instance_valid(avatar) or not is_instance_valid(nome):
			_falhar("NPC não foi instanciado e rotulado no interior: " + id)
			return
		if str(avatar.get("raca_id")) != str(perfil.get("racaId")) or str(avatar.get("sexo")) != str(perfil.get("sexo")) or str(avatar.get("aparencia_id")) != str(perfil.get("aparenciaId")):
			_falhar("Avatar visível não recebeu a identidade visual de " + id)
			return
		if nome.text.is_empty():
			_falhar("NPC sem nome visível no interior: " + id)
			return
		apresentacao.call("desmontar")
		apresentacao.queue_free()
		jogador.queue_free()
		await process_frame
	print("OK: os oito interiores instanciam NPCs visíveis com nome e perfil visual próprios.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
