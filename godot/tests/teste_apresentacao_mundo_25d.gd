extends SceneTree
## Testa a apresentação 2.5D sob demanda, sem ativá-la na cena de produção.

const APRESENTACAO: PackedScene = preload("res://scenes/apresentacao_mundo_25d.tscn")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	# A cena principal depende do autoload RedeMultiplayer. Como este teste
	# roda via --script (sem inicializar autoloads), inspecionamos o arquivo
	# da cena sem carregar o script do mundo e sem gerar falso erro de compilação.
	var arquivo_mundo := FileAccess.open("res://scenes/mundo_principal.tscn", FileAccess.READ)
	if arquivo_mundo == null:
		_falhar("Não foi possível ler a cena principal para verificar a integração 2.5D.")
		return
	var texto_mundo := arquivo_mundo.get_as_text()
	arquivo_mundo.close()
	if not texto_mundo.contains("path=\\"res://scenes/apresentacao_mundo_25d.tscn\\") or not texto_mundo.contains('[node name="ApresentacaoMundo25D"'):
		_falhar("A cena principal precisa conter a camada 2.5D integrada, porém oculta.")
		return

	var apresentacao := APRESENTACAO.instantiate()
	if apresentacao == null or not apresentacao is CanvasLayer:
		_falhar("O componente de apresentação precisa instanciar como CanvasLayer.")
		return
	root.add_child(apresentacao)
	await process_frame
	if apresentacao.visible:
		_falhar("A camada deve iniciar oculta para não cobrir o mapa 2D.")
		return
	var viewport := apresentacao.get("viewport_mundo") as SubViewport
	if viewport == null:
		_falhar("O componente não criou o SubViewport.")
		return
	if apresentacao.get("piloto") != null:
		_falhar("O piloto pesado deve permanecer sem instanciar enquanto a apresentação estiver oculta.")
		return
	if viewport.render_target_update_mode != SubViewport.UPDATE_DISABLED:
		_falhar("O SubViewport oculto deve suspender a renderização.")
		return
	if viewport.size.x < 640 or viewport.size.y < 360:
		_falhar("A resolução mínima do SubViewport não foi respeitada.")
		return

	var ator := CharacterBody2D.new()
	ator.name = "AtorAutoritativoTeste"
	ator.global_position = Vector2(1360.0, 1490.0)
	root.add_child(ator)
	if not apresentacao.conectar_ator_jogador_2d(ator):
		_falhar("O componente não aceitou o ator autoritativo antes da criação tardia do piloto.")
		return
	ator.global_position = Vector2(1420.0, 1530.0)
	apresentacao.definir_apresentacao_ativa(true)
	await process_frame
	await process_frame
	var piloto := apresentacao.get("piloto") as Node3D
	if not apresentacao.visible or piloto == null or viewport.get_camera_3d() == null:
		_falhar("A ativação não instanciou a cena 3D e sua câmera.")
		return
	if viewport.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
		_falhar("A renderização deve ser retomada ao ativar a apresentação.")
		return
	if piloto.process_mode != Node.PROCESS_MODE_INHERIT:
		_falhar("A árvore 3D deve retomar os processos ao ativar.")
		return
	var viewport_avatar := piloto.get("_viewport_avatar_personagem_25d") as SubViewport
	if viewport_avatar == null or viewport_avatar.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
		_falhar("O SubViewport interno do avatar deve ser ativado junto com a cena.")
		return
	if apresentacao.obter_posicao_visual_jogador().distance_to(ator.global_position) > 0.001:
		_falhar("A posição visual não acompanhou o ator autoritativo.")
		return
	if ator.global_position != Vector2(1420.0, 1530.0):
		_falhar("A camada visual alterou a posição autoritativa.")
		return

	apresentacao.definir_apresentacao_ativa(false)
	if viewport.render_target_update_mode != SubViewport.UPDATE_DISABLED:
		_falhar("A renderização deve ser suspensa novamente ao ocultar.")
		return
	if piloto.process_mode != Node.PROCESS_MODE_DISABLED or viewport_avatar.render_target_update_mode != SubViewport.UPDATE_DISABLED:
		_falhar("A árvore 3D e o avatar devem pausar ao ocultar.")
		return
	apresentacao.desconectar_ator_jogador_2d()
	if apresentacao.get("_ator_autoritativo") != null:
		_falhar("O componente não limpou a referência do ator ao desconectar.")
		return
	ator.queue_free()
	apresentacao.queue_free()
	await process_frame
	print("TESTE APRESENTACAO 2.5D: integração na cena principal, carregamento sob demanda, SubViewport, sincronização e suspensão aprovados.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE APRESENTACAO 2.5D: " + mensagem)
	quit(1)
