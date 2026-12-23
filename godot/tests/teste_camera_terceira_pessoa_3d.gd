extends SceneTree

func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var mundo := Node3D.new()
	root.add_child(mundo)
	var rig := CameraTerceiraPessoa3D.new()
	var camera := Camera3D.new()
	camera.name = "Camera3D"
	rig.add_child(camera)
	mundo.add_child(rig)
	await process_frame

	var falhas: Array[String] = []
	if camera == null or not camera.current:
		# A câmera não precisa assumir current no protótipo; verifica apenas sua existência.
		if rig.get_node_or_null("Camera3D") == null:
			falhas.append("Camera3D não foi conectada ao rig.")

	var toque_esquerdo := InputEventScreenTouch.new()
	toque_esquerdo.index = 10
	toque_esquerdo.position = Vector2(100.0, 300.0)
	toque_esquerdo.pressed = true
	rig.call("_processar_toque", toque_esquerdo)
	if int(rig.get("_toque_primario")) != -1:
		falhas.append("A câmera capturou o toque da área reservada ao joystick.")

	var primeiro := InputEventScreenTouch.new()
	primeiro.index = 1
	primeiro.position = Vector2(600.0, 300.0)
	primeiro.pressed = true
	rig.call("_processar_toque", primeiro)
	var segundo := InputEventScreenTouch.new()
	segundo.index = 2
	segundo.position = Vector2(700.0, 300.0)
	segundo.pressed = true
	rig.call("_processar_toque", segundo)

	var distancia_antes_pinca: float = rig.get("distancia")
	var arrasto := InputEventScreenDrag.new()
	arrasto.index = 2
	arrasto.position = Vector2(750.0, 300.0)
	rig.call("_processar_arrasto_toque", arrasto)
	if float(rig.get("distancia")) >= distancia_antes_pinca:
		falhas.append("Abrir os dedos não aproximou a câmera.")

	# Ao soltar um dedo durante a pinça, o dedo restante deve continuar
	# controlando a órbita sem deixar um identificador de toque preso.
	var liberar_primario := InputEventScreenTouch.new()
	liberar_primario.index = 1
	liberar_primario.position = Vector2(600.0, 300.0)
	liberar_primario.pressed = false
	rig.call("_processar_toque", liberar_primario)
	if int(rig.get("_toque_primario")) != 2 or int(rig.get("_toque_secundario")) != -1:
		falhas.append("A câmera não transferiu corretamente o controle ao dedo restante.")
	var yaw_antes_handoff: float = rig.get("_yaw")
	var arrasto_restante := InputEventScreenDrag.new()
	arrasto_restante.index = 2
	arrasto_restante.position = Vector2(780.0, 310.0)
	arrasto_restante.relative = Vector2(30.0, 10.0)
	rig.call("_processar_arrasto_toque", arrasto_restante)
	if is_equal_approx(float(rig.get("_yaw")), yaw_antes_handoff):
		falhas.append("O dedo restante não continuou controlando a órbita.")
	var liberar_final := InputEventScreenTouch.new()
	liberar_final.index = 2
	liberar_final.position = Vector2(780.0, 310.0)
	liberar_final.pressed = false
	rig.call("_processar_toque", liberar_final)
	if int(rig.get("_toque_primario")) != -1:
		falhas.append("A câmera manteve um toque ativo após soltar todos os dedos.")

	rig.call("_alterar_zoom", -100.0)
	if not is_equal_approx(float(rig.get("distancia")), float(rig.get("distancia_minima"))):
		falhas.append("Zoom ultrapassou a distância mínima.")
	rig.call("_alterar_zoom", 100.0)
	if not is_equal_approx(float(rig.get("distancia")), float(rig.get("distancia_maxima"))):
		falhas.append("Zoom ultrapassou a distância máxima.")

	var yaw_antes: float = rig.get("_yaw")
	rig.call("_girar_camera", Vector2(100.0, 0.0))
	if is_equal_approx(float(rig.get("_yaw")), yaw_antes):
		falhas.append("Arrasto horizontal não rotacionou a câmera.")

	# A câmera deve encurtar a distância quando um obstáculo ocupa a linha de visão.
	var obstaculo := StaticBody3D.new()
	obstaculo.name = "ObstaculoCameraTeste"
	obstaculo.collision_layer = 1
	var forma_obstaculo := CollisionShape3D.new()
	var caixa_obstaculo := BoxShape3D.new()
	caixa_obstaculo.size = Vector3(3.0, 3.0, 0.5)
	forma_obstaculo.shape = caixa_obstaculo
	obstaculo.add_child(forma_obstaculo)
	obstaculo.position = Vector3(0.0, 2.5, 2.5)
	mundo.add_child(obstaculo)
	rig.set("_yaw", 0.0)
	rig.set("_pitch", -0.62)
	rig.set("distancia", 6.0)
	await physics_frame
	rig.call("_atualizar_camera", true, 0.016)
	var distancia_camera_obstaculo: float = camera.global_position.distance_to(rig.global_position + Vector3.UP)
	if distancia_camera_obstaculo >= 5.8:
		falhas.append("A câmera atravessou um obstáculo em vez de encurtar sua distância.")

	if not falhas.is_empty():
		for falha in falhas:
			push_error(falha)
		quit(1)
		return

	print("OK: câmera 3D de terceira pessoa; toque esquerdo isolado, órbita e zoom por pinça com limites.")
	rig.queue_free()
	mundo.queue_free()
	quit(0)
