extends SceneTree
## Confirma que o joystick usado pelo mundo principal alimenta o jogador autoritativo 2D.

const JOYSTICK = preload("res://scenes/controle_joystick.tscn")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	# Carrega a cena depois da inicialização do projeto para resolver o autoload RedeMultiplayer.
	await process_frame
	var cena_jogador := load("res://scenes/jogador.tscn") as PackedScene
	if cena_jogador == null:
		_falhar("A cena autoritativa do jogador não pôde ser carregada.")
		return
	var jogador := cena_jogador.instantiate() as CharacterBody2D
	if jogador == null or not jogador.has_method("definir_direcao_virtual"):
		_falhar("A cena carregada não expôs o controlador real de movimento.")
		return
	var camada := CanvasLayer.new()
	var joystick := JOYSTICK.instantiate() as Control
	root.add_child(camada)
	root.add_child(jogador)
	camada.add_child(joystick)
	await process_frame

	joystick.direcao_alterada.connect(jogador.definir_direcao_virtual)
	var toque := InputEventScreenTouch.new()
	toque.index = 3
	toque.pressed = true
	toque.position = joystick.size * 0.5 + Vector2(45.0, 0.0)
	joystick._gui_input(toque)
	if jogador.direcao_virtual.x < 0.70 or absf(jogador.direcao_virtual.y) > 0.05:
		_falhar("O toque no joystick não chegou ao vetor de movimento do jogador principal.")
		return

	var arrasto_errado := InputEventScreenDrag.new()
	arrasto_errado.index = 4
	arrasto_errado.position = joystick.size * 0.5 + Vector2(0.0, -50.0)
	joystick._gui_input(arrasto_errado)
	if jogador.direcao_virtual.x < 0.70:
		_falhar("Um segundo dedo assumiu indevidamente o joystick já pressionado.")
		return

	var arrasto := InputEventScreenDrag.new()
	arrasto.index = 3
	arrasto.position = joystick.size * 0.5 + Vector2(0.0, -50.0)
	joystick._gui_input(arrasto)
	if jogador.direcao_virtual.y > -0.70:
		_falhar("O arrasto do dedo ativo não atualizou a direção do jogador.")
		return

	var soltar_outro_dedo := InputEventScreenTouch.new()
	soltar_outro_dedo.index = 4
	soltar_outro_dedo.pressed = false
	joystick._gui_input(soltar_outro_dedo)
	if jogador.direcao_virtual.y > -0.70:
		_falhar("Soltar outro dedo cancelou o joystick ativo.")
		return

	var soltar := InputEventScreenTouch.new()
	soltar.index = 3
	soltar.pressed = false
	joystick._gui_input(soltar)
	if jogador.direcao_virtual.length_squared() > 0.0001:
		_falhar("Soltar o dedo ativo não zerou a direção do jogador.")
		return

	joystick.direcao_alterada.emit(Vector2(0.6, 0.8))
	if jogador.direcao_virtual.distance_to(Vector2(0.6, 0.8)) > 0.001:
		_falhar("O sinal público do joystick não alimentou o jogador principal.")
		return

	print("TESTE JOYSTICK PRINCIPAL: toque, arrasto, multitouch, liberação e ligação ao CharacterBody2D aprovados.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE JOYSTICK PRINCIPAL: " + mensagem)
	quit(1)
