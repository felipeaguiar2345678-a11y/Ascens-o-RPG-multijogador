extends SceneTree

func _initialize() -> void:
	var script_mapa := load("res://scripts/interface_mapa_mundo.gd") as Script
	if script_mapa == null:
		push_error("HUD do mapa não compilou.")
		quit(1)
		return
	var mapa: Control = script_mapa.new() as Control
	if not mapa is Control:
		push_error("A interface do mapa precisa ser um Control.")
		quit(1)
		return
	if not mapa.has_method("configurar"):
		push_error("A interface do mapa não expõe configuração de jogador e jogadores próximos.")
		quit(1)
		return
	mapa.configurar(null, {})
	mapa.free()
	print("TESTE DO MAPA-MÚNDI: minimapa circular e interface de navegação carregados.")
	quit(0)
