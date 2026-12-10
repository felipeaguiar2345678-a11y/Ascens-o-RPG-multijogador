extends SceneTree

const INTERFACE_SCRIPT = preload("res://scripts/interface_coleta_recursos.gd")

func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var mundo := Node2D.new()
	root.add_child(mundo)
	var elementos: Dictionary = INTERFACE_SCRIPT.criar(mundo, Callable(self, "_callback"))

	var camada := mundo.get_node_or_null("InterfaceColetaRecursos") as CanvasLayer
	if not is_instance_valid(camada):
		_falhar("Camada da interface de coleta não foi criada.")
		return
	if camada.layer != 18:
		_falhar("Camada da coleta deve permanecer acima do cenário sem dominar o HUD.")
		mundo.queue_free()
		return
	var painel := elementos["painel"] as PanelContainer
	if not is_instance_valid(painel):
		_falhar("Painel de coleta não foi criado.")
		mundo.queue_free()
		return
	if not is_equal_approx(painel.offset_left, -136.0) or not is_equal_approx(painel.offset_right, -14.0):
		_falhar("Painel de coleta não respeitou a largura compacta atual.")
		mundo.free()
		return
	if not is_equal_approx(painel.offset_top, -58.0) or not is_equal_approx(painel.offset_bottom, -18.0):
		_falhar("Painel de coleta não respeitou a altura compacta atual.")
		mundo.free()
		return

	if painel.visible:
		_falhar("Painel de coleta deve iniciar oculto até existir um recurso próximo.")
		mundo.free()
		return
	var linha := painel.get_child(0) as HBoxContainer
	if not is_instance_valid(linha) or linha.get_child_count() != 2:
		_falhar("Linha de coleta precisa manter texto e ação separados.")
		mundo.free()
		return
	var botao := linha.get_child(1) as Button
	if botao.text != "Coletar":
		_falhar("A ação de coleta perdeu o rótulo esperado.")
		mundo.free()
		return
	if botao.custom_minimum_size.distance_to(Vector2(42.0, 20.0)) > 0.01:
		_falhar("Botão de coleta não respeitou o tamanho compacto atual.")
		mundo.free()
		return

	mundo.free()
	print("OK: painel de coleta compacto, limites de tela e botão mobile validados.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)


func _callback() -> void:
	pass
