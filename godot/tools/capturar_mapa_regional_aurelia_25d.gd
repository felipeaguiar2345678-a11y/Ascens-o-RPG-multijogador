extends SceneTree

func _initialize() -> void:
	call_deferred("_capturar")


func _capturar() -> void:
	var packed := load("res://scenes/mapa_regional_aurelia_25d.tscn") as PackedScene
	if packed == null:
		push_error("Não foi possível carregar o mapa regional 2.5D.")
		quit(1)
		return
	var mapa := packed.instantiate() as Node3D
	if mapa == null or mapa.get_script() == null:
		push_error("O script do mapa regional não foi carregado.")
		quit(1)
		return
	root.add_child(mapa)
	for _i in range(12):
		await process_frame

	if mapa.get_node_or_null("Continente_imperio/Superficie") == null:
		push_error("A superfície central de Aurélia não foi criada; captura cancelada.")
		quit(1)
		return
	var imagem := root.get_texture().get_image()
	if imagem.is_empty():
		push_error("A captura do mapa regional ficou vazia.")
		quit(1)
		return
	var workspace := OS.get_environment("GITHUB_WORKSPACE")
	if workspace.is_empty():
		workspace = "artifacts"
	DirAccess.make_dir_recursive_absolute(workspace.path_join("artifacts"))
	var destino := workspace.path_join("artifacts/ascensao-mapa-regional-aurelia-25d.png")
	var erro := imagem.save_png(destino)
	if erro != OK:
		push_error("Falha ao salvar o panorama regional: %s" % erro)
		quit(1)
		return
	print("CAPTURA_MAPA_REGIONAL_AURELIA_25D=%s" % destino)

	mapa.atualizar_contexto_visual({"periodo": "noite"})
	await create_timer(1.5).timeout
	var imagem_noite := root.get_texture().get_image()
	if imagem_noite.is_empty():
		push_error("A captura noturna do mapa regional ficou vazia.")
		quit(1)
		return
	var destino_noite := workspace.path_join("artifacts/ascensao-mapa-regional-aurelia-25d-noite.png")
	var erro_noite := imagem_noite.save_png(destino_noite)
	if erro_noite != OK:
		push_error("Falha ao salvar o panorama noturno: %s" % erro_noite)
		quit(1)
		return
	print("CAPTURA_MAPA_REGIONAL_AURELIA_25D_NOITE=%s" % destino_noite)
	quit(0)
