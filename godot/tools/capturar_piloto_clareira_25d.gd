extends SceneTree

func _initialize() -> void:
	call_deferred("_capturar")


func _capturar() -> void:
	var packed := load("res://scenes/prototipo_clareira_25d.tscn") as PackedScene
	if packed == null:
		push_error("Não foi possível carregar o piloto 2.5D.")
		quit(1)
		return
	var piloto := packed.instantiate()
	root.add_child(piloto)
	for _i in range(60):
		await process_frame
	var imagem := root.get_texture().get_image()
	if imagem.is_empty():
		push_error("A captura do piloto 2.5D ficou vazia.")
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
	quit(0)
