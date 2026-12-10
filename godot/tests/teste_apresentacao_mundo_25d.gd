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
	var arquivo_script_mundo := FileAccess.open("res://scripts/mundo_principal.gd", FileAccess.READ)
	if arquivo_script_mundo == null:
		_falhar("Não foi possível ler o script do mundo para validar a ativação controlada.")
		return
	var texto_script_mundo := arquivo_script_mundo.get_as_text()
	arquivo_script_mundo.close()
	if not texto_script_mundo.contains("func definir_apresentacao_25d_ativa(ativa: bool, usar_mapa_regional: bool = false)"):
		_falhar("O mundo principal precisa oferecer um ponto único de ativação controlada do 2.5D.")
		return
	if not texto_script_mundo.contains("if estabelecimento_atual_id.is_empty():") or not texto_script_mundo.contains("definir_apresentacao_25d_ativa(true, true)"):
		_falhar("A entrada no mundo externo precisa solicitar a apresentação regional 2.5D automaticamente.")
		return
	if not texto_script_mundo.contains("if definir_apresentacao_25d_ativa(true, true):"):
		_falhar("A ativação automática precisa verificar o resultado e preservar o caminho de segurança.")
		return
	var inicio_ataque_autonomo := texto_script_mundo.find("func _ao_receber_ataque_autonomo_criatura")
	var fim_ataque_autonomo := texto_script_mundo.find("\nfunc ", inicio_ataque_autonomo + 1)
	if inicio_ataque_autonomo < 0 or fim_ataque_autonomo < 0:
		_falhar("O fluxo de eventos de ataque autônomo precisa continuar identificável no mundo principal.")
		return
	var bloco_ataque_autonomo := texto_script_mundo.substr(inicio_ataque_autonomo, fim_ataque_autonomo - inicio_ataque_autonomo)
	if not bloco_ataque_autonomo.contains("executar_ataque_autonomo") or not bloco_ataque_autonomo.contains("atualizar_criatura_persistente_2d"):
		_falhar("O ataque autônomo confirmado precisa ser propagado imediatamente à representação 2.5D.")
		return
	if not texto_script_mundo.contains("if not estabelecimento_atual_id.is_empty():"):
		_falhar("A ativação 2.5D precisa impedir a cobertura de interiores.")
		return
	if not texto_script_mundo.contains("_mostrar_erro_mundo_25d()") or not texto_script_mundo.contains("func _tentar_ativar_mundo_25d()"):
		_falhar("Falhas de inicialização precisam bloquear o mundo antigo e oferecer retentativa.")
		return
	if not texto_script_mundo.contains("O mundo antigo não será exibido como alternativa."):
		_falhar("O mundo antigo não pode ser apresentado como fallback visual.")
		return
	var inicio_falha_regional := texto_script_mundo.find("if not bool(apresentacao_mundo_25d.call(\"definir_mapa_regional_25d\", true)):")
	if inicio_falha_regional < 0:
		_falhar("A ativação regional precisa ter um caminho de falha verificável.")
		return
	var reversao_regional := texto_script_mundo.find("call(\"definir_mapa_regional_25d\", false)", inicio_falha_regional)
	if reversao_regional < inicio_falha_regional:
		_falhar("Uma falha regional precisa reverter o terreno parcialmente ativado.")
		return
	var ocultacao_segura := texto_script_mundo.find("call(\"definir_apresentacao_ativa\", false)", reversao_regional)
	if ocultacao_segura < reversao_regional:
		_falhar("O 2.5D só deve ser ocultado depois de reverter o mapa regional.")
		return

	var apresentacao := APRESENTACAO.instantiate()
	if apresentacao == null or not apresentacao is CanvasLayer:
		_falhar("O componente de apresentação precisa instanciar como CanvasLayer.")
		return
	root.add_child(apresentacao)
	await process_frame
	var container_25d := apresentacao.get_node_or_null("ContainerVisual25D") as SubViewportContainer
	if container_25d == null:
		_falhar("A camada precisa criar um SubViewportContainer para compor o mundo 3D.")
		return
	if container_25d.size.x < 640.0 or container_25d.size.y < 360.0:
		_falhar("O SubViewportContainer precisa ocupar a área visível, não um retângulo zero.")
		return
	if container_25d.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		_falhar("O SubViewportContainer não pode interceptar os toques do joystick e do HUD.")
		return
	if apresentacao.layer <= 0:
		_falhar("A camada 2.5D precisa renderizar acima do canvas antigo.")
		return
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
	var camera_25d := viewport.get_camera_3d()
	var alvo_visual_3d := piloto.get_node("Personagem_2_5D") as Node3D
	if camera_25d == null or alvo_visual_3d == null or camera_25d.global_position.distance_to(alvo_visual_3d.global_position + Vector3(0.0, 23.0, 24.0)) > 0.01:
		_falhar("A câmera 2.5D precisa acompanhar o personagem autoritativo durante a exploração.")
		return

	# Simula deslocamento real do ator de origem (como movimento, teleporte ou
	# atualização de rede) e confirma que avatar e câmera avançam juntos.
	ator.global_position = Vector2(1510.0, 1605.0)
	await process_frame
	await process_frame
	if apresentacao.obter_posicao_visual_jogador().distance_to(ator.global_position) > 0.001:
		_falhar("O avatar 2.5D não acompanhou o deslocamento do ator autoritativo.")
		return
	var camera_esperada := alvo_visual_3d.global_position + Vector3(0.0, 23.0, 24.0)
	if camera_25d.global_position.distance_to(camera_esperada) > 0.01:
		_falhar("A câmera 2.5D não acompanhou o personagem após sua movimentação.")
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
	if not _validar_modo_viewport_por_visibilidade(piloto, visual_criatura, viewport_criatura, "criatura"):
		return

	# A ponte deve transportar a identidade anatômica completa, não só nome e espécie.
	criatura.set("tipo_corpo", "quadrupede")
	criatura.set("porte_visual", "grande")
	criatura.set("ecossistema_id", "floresta_arcana")
	criatura.set("estado_anatomico_partes", {"pata_dianteira_esquerda": "ferida"})
	criatura.set("_estado_voo_visual", "solo")
	criatura.set("_velocidade_visual", Vector2(32.0, -14.0))
	criatura.set("_tempo_reacao_anatomica", 0.61)
	criatura.set("_tipo_reacao_anatomica", "desequilibrio")
	criatura.set("_tempo_ataque_autonomo", 0.37)
	criatura.set("_parte_preparacao_ataque", "cauda")
	criatura.set("_evento_preparacao_ataque", "ataque-teste-01")
	criatura.set("_tempo_impacto_especial", 0.29)
	criatura.set("_parte_impacto_especial", "cabeca")
	criatura.set("_animacao_impacto_especial", "mordida_pesada")
	var marcas_pisadas_origem: Array[Dictionary] = [{"tempo": 0.8, "forma": "pata"}]
	criatura.set("_marcas_pisadas_visuais", marcas_pisadas_origem)
	criatura.set("_distancia_passo_visual", 12.5)
	criatura.set("_indice_pata_passo_visual", 2)
	if not piloto.atualizar_criatura_persistente_2d("teste-lobo"):
		_falhar("A atualização visual da criatura persistente falhou.")
		return
	if proxy_criatura.get("tipo_corpo") != "quadrupede" or proxy_criatura.get("porte_visual") != "grande":
		_falhar("A representação 2.5D perdeu tipo corporal ou porte da criatura.")
		return
	if proxy_criatura.get("ecossistema_id") != "floresta_arcana":
		_falhar("A representação 2.5D perdeu o ecossistema de origem.")
		return
	if proxy_criatura.get("estado_anatomico_partes") != {"pata_dianteira_esquerda": "ferida"}:
		_falhar("A representação 2.5D perdeu o estado anatômico persistente.")
		return
	if proxy_criatura.get("_velocidade_visual") != Vector2(32.0, -14.0):
		_falhar("A representação 2.5D perdeu o vetor de movimento visual da criatura.")
		return
	if not is_equal_approx(float(proxy_criatura.get("_tempo_reacao_anatomica")), 0.61) or str(proxy_criatura.get("_tipo_reacao_anatomica")) != "desequilibrio":
		_falhar("A representação 2.5D perdeu a reação visual causada por dano anatômico.")
		return
	if not is_equal_approx(float(proxy_criatura.get("_tempo_ataque_autonomo")), 0.37) or str(proxy_criatura.get("_parte_preparacao_ataque")) != "cauda" or str(proxy_criatura.get("_evento_preparacao_ataque")) != "ataque-teste-01":
		_falhar("A representação 2.5D perdeu a preparação telegráfica do ataque.")
		return
	if not is_equal_approx(float(proxy_criatura.get("_tempo_impacto_especial")), 0.29) or str(proxy_criatura.get("_parte_impacto_especial")) != "cabeca" or str(proxy_criatura.get("_animacao_impacto_especial")) != "mordida_pesada":
		_falhar("A representação 2.5D perdeu a animação corporal do impacto especial.")
		return
	var marcas_pisadas: Array = proxy_criatura.get("_marcas_pisadas_visuais")
	if marcas_pisadas.size() != 1 or str(marcas_pisadas[0].get("forma", "")) != "pata" or not is_equal_approx(float(proxy_criatura.get("_distancia_passo_visual")), 12.5) or int(proxy_criatura.get("_indice_pata_passo_visual")) != 2:
		_falhar("A representação 2.5D perdeu os rastros e o ciclo de passos da criatura.")
		return
	# O proxy é apenas visual: alterações locais em coleções não podem vazar
	# de volta para a entidade que continua sendo autoridade do mundo.
	var anatomia_proxy: Dictionary = proxy_criatura.get("estado_anatomico_partes")
	anatomia_proxy["pata_dianteira_esquerda"] = "amputada"
	proxy_criatura.set("estado_anatomico_partes", anatomia_proxy)
	marcas_pisadas.append({"tempo": 1.0, "forma": "teste"})
	proxy_criatura.set("_marcas_pisadas_visuais", marcas_pisadas)
	if str(criatura.get("estado_anatomico_partes").get("pata_dianteira_esquerda", "")) != "ferida":
		_falhar("O proxy visual modificou a anatomia da criatura autoritativa.")
		return
	var marcas_origem: Array = criatura.get("_marcas_pisadas_visuais")
	if marcas_origem.size() != 1:
		_falhar("O proxy visual compartilhou e alterou o histórico de pegadas autoritativo.")
		return
	var remotos: Dictionary = piloto.get("_jogadores_remotos_25d")
	var registro_remoto: Dictionary = remotos.get("42", {})
	var viewport_remoto := registro_remoto.get("viewport") as SubViewport
	if viewport_remoto == null:
		_falhar("O SubViewport do jogador remoto não foi criado.")
		return
	if not _validar_modo_viewport_por_visibilidade(piloto, registro_remoto.get("visual") as Node3D, viewport_remoto, "jogador remoto"):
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
	# NPC conserva a origem/interação 2D, mas recebe avatar independente no mundo 3D.
	var npc := Node2D.new()
	npc.name = "NPCIrenTeste"
	npc.global_position = Vector2(1320.0, 1490.0)
	root.add_child(npc)
	var avatar_npc_script = load("res://scripts/avatar_personagem.gd")
	var avatar_npc := avatar_npc_script.new() as Node2D
	avatar_npc.configurar(perfil_remoto)
	npc.add_child(avatar_npc)
	if not piloto.registrar_npc_2d("iren_teste", npc, avatar_npc, "Iren • Viajante"):
		_falhar("O NPC não recebeu representação 2.5D mantendo sua origem de interação.")
		return
	if ponte.obter_quantidade_atores() != 4 or ponte.obter_posicao_mundo_2d("npc:iren_teste").distance_to(npc.global_position) > 0.001:
		_falhar("A posição do NPC 2.5D não acompanha a origem autoritativa.")
		return
	piloto.remover_npc_2d("iren_teste")
	if ponte.obter_quantidade_atores() != 3:
		_falhar("A remoção do NPC não limpou sua representação 2.5D.")
		return
	npc.queue_free()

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
	await process_frame
	if not _validar_modo_viewport_por_visibilidade(piloto, registro_remoto.get("visual") as Node3D, viewport_remoto, "jogador remoto após reativação"):
		return
	if not _validar_modo_viewport_por_visibilidade(piloto, visual_criatura, viewport_criatura, "criatura após reativação"):
		return
	apresentacao.definir_apresentacao_ativa(false)
	apresentacao.remover_jogador_remoto_2d("42")
	if ponte.obter_quantidade_atores() != 2:
		_falhar("A saída do jogador remoto não removeu seu registro visual.")
		return

	# O mesmo ID pode retornar com um Node2D novo após reconexão.
	var visual_remoto_antigo := registro_remoto.get("visual") as Node3D
	var remoto_reconectado := Node2D.new()
	remoto_reconectado.name = "JogadorRemotoReconectado"
	remoto_reconectado.global_position = Vector2(980.0, 1460.0)
	root.add_child(remoto_reconectado)
	if not apresentacao.registrar_jogador_remoto_2d("42", remoto_reconectado, perfil_remoto):
		_falhar("O jogador não conseguiu reconstruir sua representação após reconectar.")
		return
	await process_frame
	if is_instance_valid(visual_remoto_antigo):
		_falhar("A representação da sessão anterior permaneceu no cenário após reconectar.")
		return
	if ponte.obter_quantidade_atores() != 3 or ponte.obter_posicao_mundo_2d("jogador_remoto:42").distance_to(remoto_reconectado.global_position) > 0.001:
		_falhar("A reconexão não registrou a nova origem e posição autoritativa do mesmo jogador.")
		return
	apresentacao.remover_jogador_remoto_2d("42")
	await process_frame
	if ponte.obter_quantidade_atores() != 2:
		_falhar("A nova sessão remota não pôde ser removida corretamente.")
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
	remoto_reconectado.queue_free()
	criatura.queue_free()
	apresentacao.queue_free()
	await process_frame
	print("TESTE APRESENTACAO 2.5D: carregamento sob demanda, jogadores, NPCs, criaturas persistentes, movimento, aparência, remoção, SubViewport e suspensão aprovados.")
	quit(0)



func _validar_modo_viewport_por_visibilidade(piloto: Node3D, visual: Node3D, viewport: SubViewport, descricao: String) -> bool:
	if not is_instance_valid(visual) or not is_instance_valid(viewport):
		_falhar("O visual ou SubViewport da entidade (" + descricao + ") foi invalidado.")
		return false
	var camera := piloto.get("_camera_25d") as Camera3D
	if not is_instance_valid(camera):
		_falhar("A câmera 2.5D não está disponível para validar " + descricao + ".")
		return false
	# A política de produção usa histerese: um viewport já ativo permanece
	# renderizando até o ator ultrapassar 144 px da borda; um inativo só reativa
	# ao entrar na margem de 96 px. O teste precisa reproduzir o mesmo estado.
	var atualmente_ativo := viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS
	var margem := 144.0 if atualmente_ativo else 96.0
	var retangulo := piloto.get_viewport().get_visible_rect().grow(margem)
	var visivel := not camera.is_position_behind(visual.global_position)
	if visivel:
		visivel = retangulo.has_point(camera.unproject_position(visual.global_position))
	var modo_esperado := SubViewport.UPDATE_ALWAYS if visivel else SubViewport.UPDATE_DISABLED
	if viewport.render_target_update_mode != modo_esperado:
		_falhar("O SubViewport de " + descricao + " não corresponde à visibilidade real na câmera.")
		return false
	return true

func _falhar(mensagem: String) -> void:
	push_error("TESTE APRESENTACAO 2.5D: " + mensagem)
	quit(1)
