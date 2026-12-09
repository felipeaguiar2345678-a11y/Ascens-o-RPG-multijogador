extends SceneTree

const INTERIOR = preload("res://scripts/interior_estabelecimento_aurelia.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var interior := INTERIOR.new()
	interior.estabelecimento_id = "aurelia_estalagem"
	root.add_child(interior)
	await process_frame
	var eixo := interior.get_node_or_null("Eixo_Porta") as Node3D
	var folha := interior.get_node_or_null("Eixo_Porta/Porta_Saida") as MeshInstance3D
	if not is_instance_valid(eixo) or not is_instance_valid(folha):
		_falhar("A porta precisa de eixo articulado e folha visual independente.")
		return
	if not interior.has_method("definir_porta_aberta"):
		_falhar("O interior não oferece controle de abertura da porta.")
		return
	interior.definir_porta_aberta(true)
	await create_timer(0.4).timeout
	if not is_equal_approx(eixo.rotation.y, deg_to_rad(-82.0)):
		_falhar("A porta não completou a animação de abertura.")
		return
	interior.definir_porta_aberta(false)
	await create_timer(0.4).timeout
	if not is_zero_approx(eixo.rotation.y):
		_falhar("A porta não completou a animação de fechamento.")
		return
	interior.queue_free()
	print("OK: porta articulada abre e fecha por animação no interior.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
