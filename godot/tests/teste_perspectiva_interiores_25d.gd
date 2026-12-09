extends SceneTree
## Garante que os interiores usam perspectiva 3D, não câmera ortográfica superior.

const APRESENTACAO = preload("res://scripts/apresentacao_interior_estabelecimento.gd")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var jogador := CharacterBody2D.new()
	jogador.name = "JogadorTesteInterior"
	root.add_child(jogador)

	var apresentacao := APRESENTACAO.new() as CanvasLayer
	root.add_child(apresentacao)
	if not apresentacao.configurar("aurelia_ferraria", jogador):
		_falhar("A apresentação 2.5D não conseguiu montar a ferraria.")
		return
	for _i in range(3):
		await process_frame

	var camera := apresentacao.get("camera_interior") as Camera3D
	if not is_instance_valid(camera):
		_falhar("A ferraria não criou uma câmera 3D.")
		return
	if camera.projection != Camera3D.PROJECTION_PERSPECTIVE:
		_falhar("O interior ainda está usando projeção ortográfica superior.")
		return
	if absf(camera.fov - 48.0) > 0.01:
		_falhar("O campo de visão da perspectiva 2.5D saiu do padrão validado.")
		return
	if camera.position.y >= 10.0 or camera.position.z <= 0.0:
		_falhar("A câmera continua alta demais para revelar a profundidade do salão.")
		return
	var direcao := -camera.global_basis.z
	var alvo := Vector3(0.0, 1.0, -0.65)
	if direcao.dot((alvo - camera.global_position).normalized()) < 0.999:
		_falhar("A câmera não está enquadrando o espaço de interação do interior.")
		return

	apresentacao.desmontar()
	apresentacao.queue_free()
	jogador.queue_free()
	print("OK: interiores usam perspectiva 2.5D baixa, com enquadramento de paredes, balcões e NPC.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
