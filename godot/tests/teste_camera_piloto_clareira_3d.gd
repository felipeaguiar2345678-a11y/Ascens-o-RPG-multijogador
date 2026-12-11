extends SceneTree

const CENA_PILOTO := preload("res://scenes/prototipo_clareira_25d.tscn")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var piloto := CENA_PILOTO.instantiate()
	root.add_child(piloto)
	await physics_frame
	await physics_frame

	var falhas: Array[String] = []
	var rig := piloto.get_node_or_null("RigCameraTerceiraPessoa")
	if rig == null:
		falhas.append("O piloto não criou o rig de câmera de terceira pessoa.")
	else:
		if rig.get_script() != load("res://scripts/3d/camera_3d.gd"):
			falhas.append("O rig não usa o controlador reutilizável camera_3d.gd.")
		var camera := rig.get_node_or_null("Camera3D") as Camera3D
		if camera == null:
			falhas.append("O rig não contém Camera3D.")
		elif camera.projection != Camera3D.PROJECTION_PERSPECTIVE:
			falhas.append("A câmera do piloto não está em perspectiva.")
		if piloto.get("_camera_rig_3d") != rig:
			falhas.append("A referência do rig no piloto está inconsistente.")

	if not falhas.is_empty():
		for falha in falhas:
			push_error(falha)
		piloto.queue_free()
		quit(1)
		return

	print("OK: clareira 3D utiliza câmera em perspectiva com controlador de terceira pessoa.")
	piloto.queue_free()
	quit(0)
