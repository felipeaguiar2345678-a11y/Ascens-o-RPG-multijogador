extends SceneTree
## Verifica a camada de apresentação 3D separada sem alterar a árvore Node2D
## nem substituir a autoridade de movimento do personagem.

const PILOTO = preload("res://scenes/prototipo_clareira_25d.tscn")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var apresentacao := Control.new()
	apresentacao.name = "Apresentacao2D"
	apresentacao.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(apresentacao)

	var container := SubViewportContainer.new()
	container.name = "CamadaVisual3D"
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	container.stretch = true
	apresentacao.add_child(container)

	var viewport := SubViewport.new()
	viewport.name = "ViewportMundo25D"
	viewport.size = Vector2i(1280, 720)
	viewport.transparent_bg = false
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(viewport)

	var piloto := PILOTO.instantiate()
	if not piloto is Node3D:
		_falhar("O piloto não instancia como Node3D.")
		return
	viewport.add_child(piloto)
	await process_frame
	await process_frame

	if piloto.get_parent() != viewport:
		_falhar("O cenário 3D não está isolado dentro do SubViewport.")
		return
	if viewport.get_camera_3d() == null:
		_falhar("O SubViewport não recebeu a câmera 3D do piloto.")
		return
	if viewport.get_texture() == null:
		_falhar("O SubViewport não forneceu textura de apresentação.")
		return
	if viewport.size.x <= 0 or viewport.size.y <= 0:
		_falhar("O SubViewport recebeu uma resolução inválida.")
		return
	var proporcao := float(viewport.size.x) / float(viewport.size.y)
	if absf(proporcao - (16.0 / 9.0)) > 0.04:
		_falhar("A proporção da camada visual foi alterada: %.3f." % proporcao)
		return
	if not piloto.has_method("conectar_ator_jogador_2d"):
		_falhar("A camada 3D não expõe o vínculo com o ator 2D autoritativo.")
		return

	var ator_real := Node2D.new()
	ator_real.name = "Ator2DAutoritativo"
	ator_real.global_position = Vector2(1330.0, 1470.0)
	root.add_child(ator_real)
	if not piloto.conectar_ator_jogador_2d(ator_real):
		_falhar("A camada de apresentação não aceitou o ator 2D real.")
		return
	ator_real.global_position = Vector2(1400.0, 1510.0)
	await process_frame
	if piloto.obter_posicao_mundo_2d_do_avatar().distance_to(ator_real.global_position) > 0.001:
		_falhar("A apresentação no SubViewport perdeu a sincronização do ator real.")
		return

	piloto.desconectar_ator_jogador_2d()
	ator_real.queue_free()
	apresentacao.queue_free()
	await process_frame
	print("TESTE SUBVIEWPORT 2.5D: cena 3D isolada, câmera, textura e vínculo com ator 2D autoritativo aprovados.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE SUBVIEWPORT 2.5D: " + mensagem)
	quit(1)
