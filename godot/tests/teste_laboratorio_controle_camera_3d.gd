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
	await process_frame
	await physics_frame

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

	if not falhas.is_empty():
		for falha in falhas:
			push_error(falha)
		quit(1)
		return

	print("OK: laboratório 3D instanciado; CharacterBody3D, câmera em perspectiva, rampa, patamar e degraus presentes.")
	laboratorio.queue_free()
	quit(0)
