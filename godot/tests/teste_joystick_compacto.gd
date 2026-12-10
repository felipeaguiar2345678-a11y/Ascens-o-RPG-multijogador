extends SceneTree

const JOYSTICK_SCRIPT = preload("res://scripts/controle_joystick.gd")

func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var joystick := Control.new()
	joystick.set_script(JOYSTICK_SCRIPT)
	root.add_child(joystick)
	await process_frame

	if not is_equal_approx(float(joystick.get("raio")), 46.0):
		_falhar("Joystick deve manter raio compacto de 46 px.")
		return
	var tamanho_esperado := Vector2(128.8, 128.8)
	if joystick.custom_minimum_size.distance_to(tamanho_esperado) > 0.01:
		_falhar("Área de toque não acompanhou o tamanho compacto do joystick.")
		joystick.queue_free()
		return
	if joystick.mouse_filter != Control.MOUSE_FILTER_STOP:
		_falhar("Joystick deixou de capturar os próprios eventos de toque.")
		joystick.queue_free()
		return

	joystick.size = tamanho_esperado
	var direcoes_emitidas: Array[Vector2] = []
	joystick.direcao_alterada.connect(func(nova_direcao: Vector2) -> void: direcoes_emitidas.append(nova_direcao))
	joystick.call("_atualizar_direcao", joystick.size * 0.5 + Vector2(100.0, 0.0))
	if (joystick.get("direcao") as Vector2).distance_to(Vector2.RIGHT) > 0.01:
		_falhar("Joystick compacto não limita corretamente a direção ao raio.")
		joystick.queue_free()
		return

	if direcoes_emitidas.is_empty() or direcoes_emitidas.back().distance_to(Vector2.RIGHT) > 0.01:
		_falhar("Joystick não notificou a direção calculada pela interface.")
		joystick.queue_free()
		return

	joystick.call("_finalizar_toque")
	if joystick.get("direcao") != Vector2.ZERO or bool(joystick.get("pressionado")):
		_falhar("Joystick não zerou a direção ao terminar o toque.")
		joystick.queue_free()
		return

	if direcoes_emitidas.back() != Vector2.ZERO:
		_falhar("Joystick não emitiu direção zero ao liberar o controle.")
		joystick.queue_free()
		return

	joystick.queue_free()
	print("OK: joystick compacto, área de toque, direção limitada, sinal e liberação validados.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
