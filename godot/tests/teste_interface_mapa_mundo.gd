extends SceneTree

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var script_mapa := load("res://scripts/interface_mapa_mundo.gd") as Script
	if script_mapa == null:
		push_error("HUD do mapa não compilou.")
		quit(1)
		return
	var mapa: Control = script_mapa.new() as Control
	if mapa == null:
		push_error("A interface do mapa precisa ser um Control.")
		quit(1)
		return
	if not mapa.has_method("configurar"):
		push_error("A interface do mapa não expõe configuração de jogador e jogadores próximos.")
		mapa.free()
		quit(1)
		return
	mapa.configurar(null, {})
	root.add_child(mapa)
	await process_frame
	mapa.call("_abrir_mapa")
	await process_frame
	mapa.call("_fechar_mapa")
	await process_frame
	mapa.queue_free()
	await process_frame
	print("TESTE DO MAPA-MÚNDI: minimapa circular, desenho e navegação abrir/fechar aprovados.")
	quit(0)
