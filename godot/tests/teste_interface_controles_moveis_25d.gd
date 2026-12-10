extends SceneTree
## Testa a camada de toque e sua ligação ao controlador 3D.

const INTERFACE = preload("res://scripts/interface_controles_moveis_25d.gd")
const CONTROLADOR = preload("res://scripts/jogador_exploracao_25d.gd")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var raiz := Node3D.new()
	root.add_child(raiz)
	var jogador = CONTROLADOR.new()
	jogador.name = "JogadorTeste"
	raiz.add_child(jogador)
	var interface = INTERFACE.new()
	interface.exibir_em_desktop = true
	root.add_child(interface)
	await process_frame

	if interface.joystick == null or interface.botao_interacao == null or interface.botao_esquiva == null:
		_falhar("A interface não criou todos os controles táteis.")
		return
	if not interface.conectar_controlador(jogador):
		_falhar("A interface não conectou ao controlador físico.")
		return

	interface.joystick.direcao_alterada.emit(Vector2(0.5, -0.75))
	if jogador.direcao_virtual.distance_to(Vector2(0.5, -0.75)) > 0.001:
		_falhar("O joystick visual não moveu o controlador.")
		return

	var interacoes := [0]
	jogador.interacao_solicitada.connect(func(): interacoes[0] += 1)
	interface.botao_interacao.pressed.emit()
	if interacoes[0] != 1:
		_falhar("O botão Interagir não chegou ao sinal do personagem.")
		return

	var esquivas := [0]
	interface.esquiva_solicitada.connect(func(): esquivas[0] += 1)
	interface.botao_esquiva.pressed.emit()
	if esquivas[0] != 1:
		_falhar("O botão Esquiva não emitiu seu evento.")
		return

	interface.definir_controles_habilitados(false)
	interface.joystick.direcao_alterada.emit(Vector2.RIGHT)
	interface.botao_interacao.pressed.emit()
	interface.botao_esquiva.pressed.emit()
	if jogador.direcao_virtual.length_squared() > 0.0001 or interacoes[0] != 1 or esquivas[0] != 1:
		_falhar("A interface aceitou entrada durante bloqueio de controle.")
		return

	interface.definir_controles_habilitados(true)
	interface.joystick.direcao_alterada.emit(Vector2.LEFT)
	if jogador.direcao_virtual.distance_to(Vector2.LEFT) > 0.001:
		_falhar("A interface não retomou a entrada após liberar o controle.")
		return

	interface.desconectar_controlador()
	if jogador.direcao_virtual.length_squared() > 0.0001:
		_falhar("Desconectar a interface não limpou o vetor do joystick.")
		return
	interface.queue_free()
	jogador.queue_free()
	raiz.queue_free()
	await process_frame
	print("TESTE INTERFACE 25D: joystick, interação, esquiva, bloqueio, retomada e desconexão aprovados.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE INTERFACE 25D: " + mensagem)
	quit(1)
