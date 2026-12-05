extends SceneTree
## Testa o invólucro reutilizável sem ativá-lo sobre a cena de produção.

const APRESENTACAO: PackedScene = preload("res://scenes/apresentacao_mundo_25d.tscn")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var apresentacao := APRESENTACAO.instantiate()
	if apresentacao == null or not apresentacao is CanvasLayer:
		_falhar("O componente de apresentação precisa instanciar como CanvasLayer.")
		return
	root.add_child(apresentacao)
	await process_frame
	await process_frame
	if apresentacao.visible:
		_falhar("A camada deve iniciar oculta para não cobrir o mapa 2D.")
		return
	var viewport := apresentacao.get("viewport_mundo") as SubViewport
	var piloto := apresentacao.get("piloto") as Node3D
	if viewport == null or piloto == null or viewport.get_camera_3d() == null:
		_falhar("O componente não montou SubViewport, piloto e câmera.")
		return
	if viewport.render_target_update_mode != SubViewport.UPDATE_DISABLED:
		_falhar("O SubViewport oculto deve suspender a renderização para poupar GPU.")
		return
	if piloto.process_mode != Node.PROCESS_MODE_DISABLED:
		_falhar("A árvore 3D deve pausar vento, partículas e sincronização quando oculta.")
		return
	var viewport_avatar := piloto.get("_viewport_avatar_personagem_25d") as SubViewport
	if viewport_avatar == null or viewport_avatar.render_target_update_mode != SubViewport.UPDATE_DISABLED:
		_falhar("O SubViewport interno do avatar deve pausar junto com a cena.")
		return
	if viewport.size.x < 640 or viewport.size.y < 360:
		_falhar("A resolução mínima do SubViewport não foi respeitada.")
		return
	var ator := CharacterBody2D.new()
	ator.name = "AtorAutoritativoTeste"
	ator.global_position = Vector2(1360.0, 1490.0)
	root.add_child(ator)
	if not apresentacao.conectar_ator_jogador_2d(ator):
		_falhar("O componente não encaminhou o ator autoritativo ao piloto.")
		return
	ator.global_position = Vector2(1420.0, 1530.0)
	await process_frame
	if apresentacao.obter_posicao_visual_jogador().distance_to(ator.global_position) > 0.001:
		_falhar("A posição visual não acompanhou o ator autoritativo.")
		return
	if ator.global_position != Vector2(1420.0, 1530.0):
		_falhar("A camada visual alterou a posição autoritativa.")
		return
	apresentacao.definir_apresentacao_ativa(true)
	if not apresentacao.visible:
		_falhar("A ativação explícita da camada não funcionou.")
		return
	if viewport.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
		_falhar("A renderização deve ser retomada ao ativar a apresentação.")
		return
	if piloto.process_mode != Node.PROCESS_MODE_INHERIT or viewport_avatar.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
		_falhar("A árvore 3D e o avatar devem retomar os processos ao ativar.")
		return
	apresentacao.definir_apresentacao_ativa(false)
	if viewport.render_target_update_mode != SubViewport.UPDATE_DISABLED:
		_falhar("A renderização deve ser suspensa novamente ao ocultar a apresentação.")
		return
	if piloto.process_mode != Node.PROCESS_MODE_DISABLED or viewport_avatar.render_target_update_mode != SubViewport.UPDATE_DISABLED:
		_falhar("A árvore 3D e o avatar devem pausar novamente ao ocultar.")
		return
	apresentacao.desconectar_ator_jogador_2d()
	if apresentacao.get("_ator_autoritativo") != null:
		_falhar("O componente não limpou a referência do ator ao desconectar.")
		return
	ator.queue_free()
	apresentacao.queue_free()
	await process_frame
	print("TESTE APRESENTACAO 2.5D: SubViewport reutilizável, início oculto, ativação explícita, sincronização e desconexão aprovados.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE APRESENTACAO 2.5D: " + mensagem)
	quit(1)
