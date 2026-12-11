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
	if not texto_mundo.contains("res://scenes/apresentacao_mundo_25d.tscn") or not texto_mundo.contains("ApresentacaoMundo25D"):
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

	# O relógio global pode atualizar enquanto o piloto está oculto e ainda não existe.
	var contexto_global := {"periodo": "noite", "eventoLunar": "lua_cheia", "cicloId": "teste-42"}
	if not apresentacao.has_method("atualizar_contexto_visual"):
		_falhar("A apresentação precisa receber o contexto do relógio global.")
		return
	apresentacao.atualizar_contexto_visual(contexto_global)

	var ator := CharacterBody2D.new()
	ator.name = "AtorAutoritativoTeste"
	ator.global_position = Vector2(1360.0, 1490.0)
	root.add_child(ator)
	if not apresentacao.conectar_ator_jogador_2d(ator):
		_falhar("O componente não aceitou o ator autoritativo antes da criação tardia do piloto.")
		return

	var remoto := Node2D.new()
	remoto.name = "JogadorRemotoTeste"
	remoto.global_position = Vector2(1100.0, 1450.0)
	root.add_child(remoto)
	var perfil_remoto := {"racaId": "humano", "sexo": "masculino", "aparenciaId": "", "anatomiaRacial": {"altura": 1.0, "porte": "medio", "orelhas": "humanas"}, "equipamentos": {}}
	if not apresentacao.registrar_jogador_remoto_2d("42", remoto, perfil_remoto):
		_falhar("A apresentação oculta não armazenou o jogador remoto para registro tardio.")
		return

	var script_criatura = load("res://scripts/criatura_errante_visual.gd")
	var criatura := script_criatura.new() as Node2D
	criatura.configurar({"id": "teste-lobo", "nome": "Lobo Arcano", "especieId": "lobo", "posicao": Vector2(1250.0, 1510.0), "lider": true, "identidadeVisual": {"auraAtiva": true}})
	root.add_child(criatura)
	if not apresentacao.registrar_criatura_persistente_2d("teste-lobo", criatura):
		_falhar("A apresentação oculta não armazenou a criatura persistente.")
		return
	ator.global_position = Vector2(1420.0, 1530.0)
	apresentacao.definir_apresentacao_ativa(true)
	await process_frame
	await process_frame
	var piloto := apresentacao.get("piloto") as Node3D
	if not apresentacao.visible or piloto == null or viewport.get_camera_3d() == null:
		_falhar("A ativação não instanciou a cena 3D e sua câmera.")
		return
	if piloto.get("contexto_ciclo_visual") != contexto_global:
		_falhar("O piloto 2.5D não recebeu o último contexto global acumulado enquanto estava oculto.")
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
	var camera_3d := viewport.get_camera_3d()
	var rig_camera := piloto.get_node_or_null("RigCameraTerceiraPessoa") as Node3D
	var alvo_visual_3d := piloto.get_node("Personagem_2_5D") as Node3D
	if camera_3d == null or rig_camera == null or alvo_visual_3d == null:
		_falhar("A câmera em perspectiva, o rig e o avatar 3D precisam existir durante a exploração.")
		return
	if camera_3d.projection != Camera3D.PROJECTION_PERSPECTIVE:
		_falhar("A apresentação precisa utilizar projeção em perspectiva.")
		return
	if rig_camera.global_position.distance_to(alvo_visual_3d.global_position) > 0.01:
		_falhar("O rig de terceira pessoa precisa acompanhar o personagem autoritativo.")
		return

	# Simula deslocamento real do ator de origem (como movimento, teleporte ou
	# atualização de rede) e confirma que avatar e rig avançam juntos.
	ator.global_position = Vector2(1510.0, 1605.0)
	await process_frame
	await process_frame
	if apresentacao.obter_posicao_visual_jogador().distance_to(ator.global_position) > 0.001:
		_falhar("O avatar 3D não acompanhou o deslocamento do ator autoritativo.")
		return
	if rig_camera.global_position.distance_to(alvo_visual_3d.global_position) > 0.01:
		_falhar("O rig de terceira pessoa não acompanhou o personagem após sua movimentação.")
		return

	var ponte = piloto.get("_ponte_atores_25d")
	if ponte == null or ponte.obter_quantidade_atores() != 3:
		_falhar("A ativação não registrou jogador local, jogador remoto e criatura na ponte.")
		return
	if ponte.obter_posicao_mundo_2d("criatura:teste-lobo").distance_to(criatura.global_position) > 0.001:
		_falhar("A posição da criatura persistente não foi sincronizada no cenário 3D.")
		return
	var criaturas_25d: Dictionary = piloto.get("_criaturas_persistentes_25d")
	var registro_criatura: Dictionary = criaturas_25d.get("teste-lobo", {})
	var visual_criatura := registro_criatura.get("visual") as Node3D
	var viewport_criatura := registro_criatura.get("viewport") as SubViewport
	var proxy_criatura := registro_criatura.get("proxy") as Node2D
	if not is_instance_valid(visual_criatura) or not is_instance_valid(viewport_criatura) or not is_instance_valid(proxy_criatura):
		_falhar("A criatura persistente precisa possuir visual 3D, SubViewport e proxy de desenho.")
		return
	if viewport_criatura.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
		_falhar("O SubViewport da criatura deve renderizar enquanto a apresentação está ativa.")
		return
	var remotos: Dictionary = piloto.get("_jogadores_remotos_25d")
	var registro_remoto: Dictionary = remotos.get("42", {})
	var viewport_remoto := registro_remoto.get("viewport") as SubViewport
	if viewport_remoto == null or viewport_remoto.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
		_falhar("O SubViewport do jogador remoto deve renderizar enquanto a apresentação está ativa.")
		return
	var sprite_criatura := visual_criatura.get_node_or_null("CriaturaPersistente3D") as Sprite3D
	if sprite_criatura == null or sprite_criatura.texture == null or sprite_criatura.texture != viewport_criatura.get_texture():
		_falhar("O Sprite3D da criatura não está ligado à textura renderizada pelo SubViewport.")
		return
	if str(proxy_criatura.get("nome_criatura")) != "Lobo Arcano" or not bool(proxy_criatura.get("eh_lider")) or not bool(proxy_criatura.get("aura_lider")):
		_falhar("A identidade, liderança e aura da criatura não chegaram ao proxy visual 3D.")
		return
	if ponte.obter_posicao_mundo_2d("jogador_remoto:42").distance_to(remoto.global_position) > 0.001:
		_falhar("A posição do jogador remoto não foi sincronizada no cenário 3D.")
		return
	remoto.global_position = Vector2(1140.0, 1480.0)
	await process_frame
	if ponte.obter_posicao_mundo_2d("jogador_remoto:42").distance_to(remoto.global_position) > 0.001:
		_falhar("O movimento remoto não atualizou sua representação 3D.")
		return
	perfil_remoto["racaId"] = "orc"
	if not apresentacao.atualizar_perfil_jogador_remoto_2d("42", perfil_remoto):
		_falhar("A atualização de aparência do jogador remoto falhou.")
		return
	var avatar_remoto := registro_remoto.get("avatar") as Node2D
	if not is_instance_valid(avatar_remoto) or str(avatar_remoto.get("raca_id")) != "orc":
		_falhar("A aparência recebida não chegou ao avatar 3D remoto.")
		return
	criatura.definir_lider(false)
	criatura.configurar({"id": "teste-lobo", "nome": "Lobo Arcano", "especieId": "lobo", "posicao": criatura.global_position, "lider": false})
	if not apresentacao.atualizar_criatura_persistente_2d("teste-lobo"):
		_falhar("A atualização visual da criatura persistente falhou.")
		return
	if ator.global_position != Vector2(1510.0, 1605.0):
		_falhar("A camada visual alterou a posição autoritativa durante a movimentação.")
		return

	apresentacao.definir_apresentacao_ativa(false)
	if viewport.render_target_update_mode != SubViewport.UPDATE_DISABLED:
		_falhar("A renderização deve ser suspensa novamente ao ocultar.")
		return
	if piloto.process_mode != Node.PROCESS_MODE_DISABLED or viewport_avatar.render_target_update_mode != SubViewport.UPDATE_DISABLED:
		_falhar("A árvore 3D e o avatar devem pausar ao ocultar.")
		return
	if viewport_remoto.render_target_update_mode != SubViewport.UPDATE_DISABLED or viewport_criatura.render_target_update_mode != SubViewport.UPDATE_DISABLED:
		_falhar("Os SubViewports dos jogadores remotos e das criaturas devem pausar ao ocultar.")
		return
	apresentacao.definir_apresentacao_ativa(true)
	if viewport_remoto.render_target_update_mode != SubViewport.UPDATE_ALWAYS or viewport_criatura.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
		_falhar("Os SubViewports dos jogadores remotos e das criaturas não retomaram ao reativar.")
		return
	apresentacao.definir_apresentacao_ativa(false)
	apresentacao.remover_jogador_remoto_2d("42")
	if ponte.obter_quantidade_atores() != 2:
		_falhar("A saída do jogador remoto não removeu seu registro visual.")
		return
	apresentacao.remover_criatura_persistente_2d("teste-lobo")
	if ponte.obter_quantidade_atores() != 1:
		_falhar("A remoção da criatura persistente não limpou sua representação 3D.")
		return
	apresentacao.desconectar_ator_jogador_2d()
	if apresentacao.get("_ator_autoritativo") != null:
		_falhar("O componente não limpou a referência do ator ao desconectar.")
		return
	ator.queue_free()
	remoto.queue_free()
	criatura.queue_free()
	apresentacao.queue_free()
	await process_frame
	print("TESTE APRESENTACAO 2.5D: carregamento sob demanda, jogadores, criaturas persistentes, movimento, aparência, remoção, SubViewport e suspensão aprovados.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE APRESENTACAO 2.5D: " + mensagem)
	quit(1)
