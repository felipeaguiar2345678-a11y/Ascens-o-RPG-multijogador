extends SceneTree

func _initialize() -> void:
	call_deferred("_capturar")


func _capturar() -> void:
	var packed := load("res://scenes/prototipo_clareira_25d.tscn") as PackedScene
	if packed == null:
		push_error("Não foi possível carregar o piloto 2.5D.")
		quit(1)
		return
	var piloto := packed.instantiate() as Node3D
	if piloto == null or piloto.get_script() == null:
		push_error("O script Node3D do piloto 2.5D não foi carregado; captura cancelada.")
		quit(1)
		return
	root.add_child(piloto)
	for _i in range(60):
		await process_frame

	# Nunca publicar uma captura vazia ou sem os componentes reais da cena.
	if piloto.get_node_or_null("Camera3D") == null:
		push_error("A câmera 3D do piloto não foi criada; captura cancelada.")
		quit(1)
		return
	if piloto.get_node_or_null("Terreno") == null:
		push_error("A malha de terreno não foi criada; captura cancelada.")
		quit(1)
		return
	if piloto.get_child_count() < 25:
		push_error("A cena do piloto está incompleta; captura cancelada.")
		quit(1)
		return

	var imagem := root.get_texture().get_image()
	if imagem.is_empty():
		push_error("A captura do piloto 2.5D ficou vazia.")
		quit(1)
		return
	var pixels_visiveis := 0
	var pixels_amostrados := 0
	for y in range(0, imagem.get_height(), 12):
		for x in range(0, imagem.get_width(), 12):
			pixels_amostrados += 1
			if imagem.get_pixel(x, y).get_luminance() > 0.10:
				pixels_visiveis += 1
	if pixels_amostrados == 0 or float(pixels_visiveis) / float(pixels_amostrados) < 0.12:
		push_error("A captura do piloto ficou escura ou vazia; PNG não será publicado.")
		quit(1)
		return

	var workspace := OS.get_environment("GITHUB_WORKSPACE")
	if workspace.is_empty():
		workspace = "artifacts"
	DirAccess.make_dir_recursive_absolute(workspace.path_join("artifacts"))
	var destino := workspace.path_join("artifacts/ascensao-piloto-clareira-25d.png")
	var erro := imagem.save_png(destino)
	if erro != OK:
		push_error("Falha ao salvar captura do piloto 2.5D: %s" % erro)
		quit(1)
		return
	print("CAPTURA_PILOTO_25D=%s" % destino)
	print("CAPTURA_PILOTO_PIXELS_VISIVEIS=%d/%d" % [pixels_visiveis, pixels_amostrados])
	quit(0)
