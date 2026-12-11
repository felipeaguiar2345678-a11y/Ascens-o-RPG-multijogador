extends SceneTree

func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var recurso: PackedScene = load("res://scenes/laboratorio_controle_camera_3d.tscn")
	if recurso == null:
		push_error("Não foi possível carregar a cena do laboratório 3D.")
		quit(1)
		return
	var laboratorio := recurso.instantiate()
	root.add_child(laboratorio)
	for _i in range(12):
		await physics_frame
		await process_frame

	var jogador := laboratorio.get_node_or_null("Jogador3D") as CharacterBody3D
	var camera := laboratorio.get_node_or_null("CameraPerspectiva") as Camera3D
	var rampa := laboratorio.get_node_or_null("Rampa_Teste") as StaticBody3D
	var patamar := laboratorio.get_node_or_null("Patamar_Elevado") as StaticBody3D
	var degrau_baixo := laboratorio.get_node_or_null("Degrau_Baixo") as StaticBody3D
	var degrau_alto := laboratorio.get_node_or_null("Degrau_Alto") as StaticBody3D

	var falhas: Array[String] = []
	if jogador == null:
		falhas.append("CharacterBody3D do jogador ausente.")
	if camera == null:
		falhas.append("Camera3D ausente.")
	elif camera.projection != Camera3D.PROJECTION_PERSPECTIVE:
		falhas.append("A câmera não está em perspectiva.")
	if rampa == null:
		falhas.append("Rampa de teste ausente.")
	if patamar == null:
		falhas.append("Patamar elevado ausente.")
	if degrau_baixo == null or degrau_alto == null:
		falhas.append("Conjunto de degraus ausente.")
	if jogador != null and not jogador.is_on_floor():
		falhas.append("Jogador de teste não estabilizou sobre o chão após a gravidade.")
	if camera != null and jogador != null and camera.global_position.distance_to(jogador.global_position) < 1.0:
		falhas.append("Câmera não manteve distância de terceira pessoa do jogador.")

	if laboratorio.has_method("_orbitar_camera"):
		laboratorio.call("_orbitar_camera", Vector2(120.0, -100000.0))
		var pitch_superior: float = laboratorio.get("pitch_camera")
		if pitch_superior > deg_to_rad(55.0) + 0.001:
			falhas.append("Inclinação vertical ultrapassou o limite superior.")
		laboratorio.call("_orbitar_camera", Vector2(-40.0, 100000.0))
		var pitch_inferior: float = laboratorio.get("pitch_camera")
		if pitch_inferior < deg_to_rad(-5.0) - 0.001:
			falhas.append("Inclinação vertical ultrapassou o limite inferior.")
	else:
		falhas.append("Método de órbita da câmera ausente.")

	if laboratorio.has_method("_ajustar_zoom"):
		laboratorio.call("_ajustar_zoom", -100.0)
		if not is_equal_approx(float(laboratorio.get("distancia_camera")), 2.2):
			falhas.append("Zoom ultrapassou a distância mínima permitida.")
		laboratorio.call("_ajustar_zoom", 100.0)
		if not is_equal_approx(float(laboratorio.get("distancia_camera")), 10.0):
			falhas.append("Zoom ultrapassou a distância máxima permitida.")
		laboratorio.set("distancia_camera", 6.0)
	else:
		falhas.append("Método de ajuste de zoom ausente.")

	if laboratorio.has_method("_atualizar_zoom_por_pinca"):
		laboratorio.set("id_toque_camera_primario", 1)
		laboratorio.set("id_toque_camera_secundario", 2)
		laboratorio.set("posicao_toque_camera_primario", Vector2(100.0, 100.0))
		laboratorio.set("posicao_toque_camera_secundario", Vector2(200.0, 100.0))
		laboratorio.set("distancia_pinca_anterior", 100.0)
		laboratorio.set("distancia_camera", 6.0)
		laboratorio.set("posicao_toque_camera_secundario", Vector2(250.0, 100.0))
		laboratorio.call("_atualizar_zoom_por_pinca")
		if float(laboratorio.get("distancia_camera")) >= 6.0:
			falhas.append("Pinça abrindo os dedos não aproximou a câmera.")
		laboratorio.set("distancia_camera", 2.3)
		laboratorio.set("distancia_pinca_anterior", 100.0)
		laboratorio.set("posicao_toque_camera_secundario", Vector2(1200.0, 100.0))
		laboratorio.call("_atualizar_zoom_por_pinca")
		if not is_equal_approx(float(laboratorio.get("distancia_camera")), 2.2):
			falhas.append("Zoom por pinça ultrapassou a distância mínima permitida.")
	else:
		falhas.append("Método de zoom por pinça ausente.")

	if camera != null and jogador != null:
		laboratorio.set("yaw_camera", 0.0)
		laboratorio.set("pitch_camera", deg_to_rad(16.0))
		laboratorio.call("_atualizar_camera")
		await process_frame
		var alvo_camera: Vector3 = jogador.global_position + Vector3.UP * 1.45
		var distancia_sem_obstaculo: float = camera.global_position.distance_to(alvo_camera)
		var bloqueio := StaticBody3D.new()
		bloqueio.name = "Obstaculo_Teste_Camera"
		bloqueio.collision_layer = 1
		var forma_bloqueio := CollisionShape3D.new()
		var caixa_bloqueio := BoxShape3D.new()
		caixa_bloqueio.size = Vector3(2.0, 2.0, 1.0)
		forma_bloqueio.shape = caixa_bloqueio
		bloqueio.add_child(forma_bloqueio)
		bloqueio.position = alvo_camera.lerp(camera.global_position, 0.5)
		laboratorio.add_child(bloqueio)
		for _i in range(20):
			await physics_frame
			await process_frame
		var distancia_com_obstaculo: float = camera.global_position.distance_to(alvo_camera)
		if distancia_com_obstaculo >= distancia_sem_obstaculo - 0.25:
			falhas.append("Câmera não recuou ao encontrar um obstáculo no raio de visão.")

	if not falhas.is_empty():
		for falha in falhas:
			push_error(falha)
		quit(1)
		return

	print("OK: laboratório 3D; personagem no chão, câmera em perspectiva, órbita limitada, zoom por roda/pinça limitado e recuo por colisão.")
	laboratorio.queue_free()
	quit(0)
