extends SceneTree
## Verifica carregamento de criatura 3D e câmera proporcional ao porte.

const PALCO = preload("res://scripts/palco_combate_25d.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var palco := PALCO.new()
	root.add_child(palco)
	await process_frame
	palco.sincronizar_criaturas([{
		"id":"teste_colossal",
		"vida":100,
		"porte":"colossal",
		"modelo3D":"res://assets/criaturas/teste_modelo_criatura_25d.tscn"
	}], "teste_colossal")
	await process_frame
	if palco.quantidade_modelos != 1:
		_falhar("O palco não instanciou o modelo local da criatura.")
		return
	var distancia_colossal := palco.distancia_camera_atual
	if distancia_colossal < 17.0:
		_falhar("A criatura colossal não afastou suficientemente a câmera.")
		return
	palco.sincronizar_criaturas([{
		"id":"teste_pequeno",
		"vida":100,
		"porte":"pequeno",
		"modelo3D":"res://assets/criaturas/teste_modelo_criatura_25d.tscn"
	}], "teste_pequeno")
	await process_frame
	if palco.distancia_camera_atual >= distancia_colossal:
		_falhar("A câmera não aproximou o enquadramento para a criatura pequena.")
		return
	if palco.camera.projection != Camera3D.PROJECTION_PERSPECTIVE:
		_falhar("O palco de combate não está usando perspectiva.")
		return
	print("OK: combate 3D carrega modelo local e ajusta distância da câmera ao porte.")
	palco.queue_free()
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
