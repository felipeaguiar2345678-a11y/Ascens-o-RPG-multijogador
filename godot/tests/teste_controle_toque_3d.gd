extends SceneTree

const CONTROLES: PackedScene = preload("res://scenes/3d/controles_mundo_3d.tscn")
const JOGADOR: PackedScene = preload("res://scenes/3d/jogador_mundo_3d.tscn")


func _initialize() -> void:
	_testar()


func _testar() -> void:
	var falhas: Array[String] = []
	var jogador := JOGADOR.instantiate() as JogadorMundo3D
	var camada := CONTROLES.instantiate() as CanvasLayer
	if jogador == null or camada == null:
		push_error("Não foi possível instanciar jogador ou camada de controles 3D.")
		quit(1)
		return
	root.add_child(jogador)
	root.add_child(camada)
	await process_frame
	var joystick := camada.get_node_or_null("Joystick") as ControleToqueMovimento3D
	if joystick == null:
		falhas.append("Joystick virtual não foi instanciado como Control.")
	else:
		joystick.definir_jogador(jogador)
		var centro: Vector2 = joystick.get("_centro")
		var raio := float(joystick.get("_raio"))
		joystick.call("_atualizar_joystick", centro + Vector2(raio * 0.05, 0.0))
		if not jogador.direcao_virtual.is_zero_approx():
			falhas.append("A zona morta não filtrou microdeslocamentos do toque.")
		joystick.call("_atualizar_joystick", centro + Vector2(10000.0, 0.0))
		if jogador.direcao_virtual.length() > 1.001:
			falhas.append("Joystick permitiu vetor de movimento maior que 1.")
		# Um segundo dedo não pode assumir nem cancelar o controle do primeiro.
		var toque_primario := InputEventScreenTouch.new()
		toque_primario.index = 3
		toque_primario.position = centro
		toque_primario.pressed = true
		joystick.call("_input", toque_primario)
		var toque_secundario := InputEventScreenTouch.new()
		toque_secundario.index = 4
		toque_secundario.position = centro
		toque_secundario.pressed = true
		joystick.call("_input", toque_secundario)
		if int(joystick.get("_toque_ativo")) != 3:
			falhas.append("Um segundo dedo tomou o controle do joystick.")
		toque_secundario.pressed = false
		joystick.call("_input", toque_secundario)
		if int(joystick.get("_toque_ativo")) != 3:
			falhas.append("Soltar outro dedo cancelou o joystick principal.")
		toque_primario.pressed = false
		joystick.call("_input", toque_primario)
		if not jogador.direcao_virtual.is_zero_approx():
			falhas.append("Soltar o dedo principal não zerou a direção do personagem.")
	if camada.get_node_or_null("Joystick") == null:
		falhas.append("Camada CanvasLayer não contém o controle visual.")
	camada.queue_free()
	jogador.queue_free()
	await process_frame
	if not falhas.is_empty():
		for falha in falhas:
			push_error(falha)
		quit(1)
		return
	print("OK: joystick móvel 2D envia direção limitada ao personagem físico 3D e zera ao soltar.")
	quit(0)
