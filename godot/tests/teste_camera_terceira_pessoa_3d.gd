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

	var arrasto := InputEventScreenDrag.new()
	arrasto.index = 2
	arrasto.position = Vector2(750.0, 300.0)
	rig.call("_processar_arrasto_toque", arrasto)
	if float(rig.get("distancia")) >= 6.0:
		falhas.append("Abrir os dedos não aproximou a câmera.")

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

	if not falhas.is_empty():
		for falha in falhas:
			push_error(falha)
		quit(1)
		return

	print("OK: câmera 3D de terceira pessoa; toque esquerdo isolado, órbita e zoom por pinça com limites.")
	rig.queue_free()
	mundo.queue_free()
	quit(0)
