extends SceneTree

const PILOTO = preload("res://scenes/prototipo_clareira_25d.tscn")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var piloto := PILOTO.instantiate()
	root.add_child(piloto)
	await process_frame
	await process_frame
	if not is_instance_valid(piloto) or not piloto.has_method("conectar_ator_jogador_2d"):
		_falhar("A cena do piloto 2.5D não carregou seus métodos de integração.")
		return

	var ator_real := Node2D.new()
	ator_real.name = "AtorAutoritativoTeste"
	ator_real.global_position = Vector2(1320.0, 1460.0)
	root.add_child(ator_real)

	if not piloto.conectar_ator_jogador_2d(ator_real):
		_falhar("O piloto recusou um ator 2D autoritativo válido.")
		return
	if piloto.obter_posicao_mundo_2d_do_avatar().distance_to(ator_real.global_position) > 0.001:
		_falhar("A representação 2.5D não iniciou na posição global do ator real.")
		return

	ator_real.global_position = Vector2(1410.0, 1515.0)
	await process_frame
	if piloto.obter_posicao_mundo_2d_do_avatar().distance_to(ator_real.global_position) > 0.001:
		_falhar("A representação 2.5D não acompanhou o movimento do ator real.")
		return

	# A chamada legada não pode sobrescrever a posição quando há vínculo vivo.
	piloto.sincronizar_posicao_jogador_2d(Vector2(900.0, 900.0))
	if piloto.obter_posicao_mundo_2d_do_avatar().distance_to(ator_real.global_position) > 0.001:
		_falhar("A sincronização legada sobrescreveu a posição autoritativa.")
		return

	piloto.desconectar_ator_jogador_2d()
	piloto.sincronizar_posicao_jogador_2d(Vector2(1200.0, 1400.0))
	if piloto.obter_posicao_mundo_2d_do_avatar().distance_to(Vector2(1200.0, 1400.0)) > 0.001:
		_falhar("O piloto não restaurou o modo isolado após desconectar o ator.")
		return

	ator_real.queue_free()
	piloto.queue_free()
	await process_frame
	print("TESTE INTEGRACAO 2.5D: ator 2D vivo, movimento autoritativo, proteção contra sobrescrita e desconexão aprovados.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE INTEGRACAO 2.5D: " + mensagem)
	quit(1)
