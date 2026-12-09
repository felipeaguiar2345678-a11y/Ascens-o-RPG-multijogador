extends SceneTree
## Verifica que o palco 2.5D está conectado ao palco de combate real.

const PALCO_2D = preload("res://scripts/palco_combate.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var palco := PALCO_2D.new()
	root.add_child(palco)
	await process_frame
	var stage := palco.get_node_or_null("ApresentacaoCombate25D/ViewportCombate25D/Palco3D")
	if not is_instance_valid(stage):
		_falhar("O viewport 3D não foi integrado ao palco de combate.")
		return
	palco.configurar_grupo(
		{"nome":"Aventureiro"},
		[{
			"id":"lobo_teste_25d",
			"nome":"Lobo de teste",
			"vida":100,
			"vidaMaxima":100,
			"porte":"grande",
			"modelo3D":"res://assets/criaturas/teste_modelo_criatura_25d.tscn"
		}],
		"lobo_teste_25d"
	)
	await process_frame
	var criatura_2d := palco._visuais_criaturas_compartilhados.get("lobo_teste_25d") as Node2D
	if not is_instance_valid(criatura_2d) or criatura_2d.visible:
		_falhar("O marcador 2D duplicado não foi ocultado quando há modelo 3D.")
		return
	if stage.quantidade_modelos != 1:
		_falhar("O snapshot de combate não chegou ao palco 3D.")
		return
	palco.queue_free()
	print("OK: interface de combate encaminha snapshot ao palco 3D e evita duplicar criatura 2D.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)