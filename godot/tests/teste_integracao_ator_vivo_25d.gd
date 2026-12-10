extends SceneTree

const PILOTO = preload("res://scenes/prototipo_clareira_25d.tscn")
const APRESENTACAO_SCRIPT = preload("res://scripts/apresentacao_mundo_25d.gd")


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

	# A política de visibilidade deve funcionar também para viewports de
	# criaturas, sem depender do tipo de entidade que os registrou.
	var camera_teste := piloto.get("_camera_25d") as Camera3D
	if not is_instance_valid(camera_teste):
		_falhar("A câmera 2.5D não foi inicializada para testar visibilidade.")
		return
	var visual_teste := Node3D.new()
	piloto.add_child(visual_teste)
	var viewport_teste := SubViewport.new()
	piloto.add_child(viewport_teste)
	var registro_visual := {"visual": visual_teste, "viewport": viewport_teste}
	visual_teste.global_position = camera_teste.project_position(piloto.get_viewport().get_visible_rect().size * 0.5, 5.0)
	piloto.call("_atualizar_viewport_por_visibilidade", registro_visual, piloto.get_viewport().get_visible_rect().grow(96.0))
	if viewport_teste.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
		_falhar("O SubViewport de uma entidade visível não foi reativado.")
		return
	visual_teste.global_position = camera_teste.global_position + camera_teste.global_basis.z * 5.0
	piloto.call("_atualizar_viewport_por_visibilidade", registro_visual, piloto.get_viewport().get_visible_rect().grow(96.0))
	if viewport_teste.render_target_update_mode != SubViewport.UPDATE_DISABLED:
		_falhar("O SubViewport de uma entidade atrás da câmera não foi suspenso.")
		return
	visual_teste.queue_free()
	viewport_teste.queue_free()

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

	# A desconexão também precisa limpar a apresentação mesmo quando o
	# nó de origem é liberado sem chamar remover_jogador_remoto_2d.
	var origem_remota := Node2D.new()
	origem_remota.name = "OrigemRemotaDescartavel"
	origem_remota.global_position = Vector2(1360.0, 1490.0)
	root.add_child(origem_remota)
	if not piloto.registrar_jogador_remoto_2d("peer_descartavel", origem_remota, {"nome": "Remoto Teste", "classeId": "espadachim"}):
		_falhar("O piloto recusou registrar um avatar remoto válido.")
		return
	if piloto.obter_quantidade_jogadores_remotos_25d() != 1:
		_falhar("O avatar remoto não foi contabilizado após o registro.")
		return
	var ponte_sincronizacao: Node = piloto.get("_ponte_atores_25d")
	origem_remota.global_position = Vector2(1395.0, 1525.0)
	await process_frame
	if ponte_sincronizacao.call("obter_posicao_mundo_2d", "jogador_remoto:peer_descartavel").distance_to(origem_remota.global_position) > 0.001:
		_falhar("A posição do avatar remoto não acompanhou o ator 2D autoritativo.")
		return
	# Atualizações repetidas do mesmo peer devem alterar o perfil sem duplicar
	# o visual, inclusive quando o identificador chega com espaços externos.
	var perfil_atualizado := {"racaId": "orc", "sexo": "feminino", "aparenciaId": "ruivo", "equipamentos": {"arma": "espada_teste"}}
	if not piloto.registrar_jogador_remoto_2d(" peer_descartavel ", origem_remota, perfil_atualizado):
		_falhar("A atualização do perfil do mesmo peer foi recusada.")
		return
	if piloto.obter_quantidade_jogadores_remotos_25d() != 1:
		_falhar("A atualização de perfil duplicou a representação do mesmo peer.")
		return
	var viewport_remoto := piloto.get_node_or_null("ViewportAvatarRemoto_peer_descartavel") as SubViewport
	if not is_instance_valid(viewport_remoto):
		_falhar("O SubViewport do avatar remoto desapareceu durante a atualização.")
		return
	var avatar_raiz: Node = null
	if viewport_remoto.get_child_count() > 0:
		avatar_raiz = viewport_remoto.get_child(0)
	var avatar_remoto: Node = null
	if is_instance_valid(avatar_raiz) and avatar_raiz.get_child_count() > 0:
		avatar_remoto = avatar_raiz.get_child(0)
	if not is_instance_valid(avatar_remoto) or str(avatar_remoto.get("raca_id")) != "orc":
		_falhar("A aparência do avatar remoto não refletiu o perfil atualizado.")
		return
	# Uma reconexão com o mesmo ID, mas uma nova entidade de origem,
	# deve substituir a apresentação anterior em vez de duplicá-la.
	var origem_reconectada := Node2D.new()
	origem_reconectada.name = "OrigemRemotaReconectada"
	origem_reconectada.global_position = Vector2(1510.0, 1580.0)
	root.add_child(origem_reconectada)
	if not piloto.registrar_jogador_remoto_2d("peer_descartavel", origem_reconectada, {"racaId": "elfo", "sexo": "masculino"}):
		_falhar("A reconexão do mesmo peer não substituiu a origem anterior.")
		return
	if piloto.obter_quantidade_jogadores_remotos_25d() != 1:
		_falhar("A reconexão criou mais de uma representação para o mesmo peer.")
		return
	origem_remota.queue_free()
	await process_frame
	if piloto.obter_quantidade_jogadores_remotos_25d() != 1:
		_falhar("A limpeza da origem antiga removeu indevidamente o avatar da reconexão.")
		return
	origem_reconectada.queue_free()
	await process_frame
	await process_frame
	if piloto.obter_quantidade_jogadores_remotos_25d() != 0:
		_falhar("O avatar remoto ou seu SubViewport permaneceu registrado após a origem ser liberada.")
		return

	# A camada oculta mantém peers pendentes até o piloto ser ativado.
	# Se a origem desaparecer nesse intervalo, a referência também deve sair.
	var camada: Node = APRESENTACAO_SCRIPT.new()
	root.add_child(camada)
	await process_frame
	var origem_pendente := Node2D.new()
	origem_pendente.name = "OrigemPendente"
	root.add_child(origem_pendente)
	if not bool(camada.call("registrar_jogador_remoto_2d", "pending_peer", origem_pendente, {"racaId": "humano"})):
		_falhar("A apresentação oculta recusou registrar um jogador pendente válido.")
		return
	if not bool(camada.call("atualizar_perfil_jogador_remoto_2d", " pending_peer ", {"racaId": "anao"})):
		_falhar("A apresentação oculta não normalizou o ID ao atualizar o perfil pendente.")
		return
	# A reconexão deve sobreviver à saída tardia da origem antiga.
	var origem_pendente_reconectada := Node2D.new()
	origem_pendente_reconectada.name = "OrigemPendenteReconectada"
	root.add_child(origem_pendente_reconectada)
	if not bool(camada.call("registrar_jogador_remoto_2d", "pending_peer", origem_pendente_reconectada, {"racaId": "elfo"})):
		_falhar("A apresentação oculta recusou substituir a origem pendente após reconexão.")
		return
	origem_pendente.queue_free()
	await process_frame
	var pendentes: Dictionary = camada.get("_jogadores_remotos_pendentes")
	if int(pendentes.get("pending_peer", {}).get("origem_id", 0)) != origem_pendente_reconectada.get_instance_id():
		_falhar("A saída da origem pendente antiga apagou o registro da reconexão.")
		return
	origem_pendente_reconectada.queue_free()
	await process_frame
	pendentes = camada.get("_jogadores_remotos_pendentes")
	if not pendentes.is_empty():
		_falhar("O callback tree_exiting não removeu o jogador pendente liberado.")
		return

	# Criaturas persistentes também precisam limpar o registro oculto ao sair.
	var criatura_pendente := Node2D.new()
	criatura_pendente.name = "CriaturaPendente"
	root.add_child(criatura_pendente)
	if not bool(camada.call("registrar_criatura_persistente_2d", "creature_pending", criatura_pendente)):
		_falhar("A apresentação oculta recusou registrar uma criatura persistente válida.")
		return
	criatura_pendente.queue_free()
	await process_frame
	var criaturas_pendentes: Dictionary = camada.get("_criaturas_persistentes_pendentes")
	if not criaturas_pendentes.is_empty():
		_falhar("O callback tree_exiting não removeu a criatura persistente pendente liberada.")
		return
	# A ativação precisa transferir registros pendentes ao piloto real,
	# sem perder entidades ao ocultar e reativar a apresentação.
	var jogador_transferido := Node2D.new()
	jogador_transferido.name = "JogadorTransferido"
	root.add_child(jogador_transferido)
	var criatura_transferida := Node2D.new()
	criatura_transferida.name = "CriaturaTransferida"
	root.add_child(criatura_transferida)
	if not bool(camada.call("registrar_jogador_remoto_2d", "peer_transferido", jogador_transferido, {"racaId": "elfo"})):
		_falhar("Não foi possível manter jogador pendente antes da ativação.")
		return
	if not bool(camada.call("registrar_criatura_persistente_2d", "creature_transferida", criatura_transferida)):
		_falhar("Não foi possível manter criatura pendente antes da ativação.")
		return
	camada.call("definir_apresentacao_ativa", true)
	await process_frame
	await process_frame
	var piloto_transferido: Node = camada.get("piloto")
	if not is_instance_valid(piloto_transferido):
		_falhar("A ativação não criou o piloto 2.5D para receber entidades pendentes.")
		return
	if int(piloto_transferido.call("obter_quantidade_jogadores_remotos_25d")) != 1:
		_falhar("O jogador pendente não foi transferido ao piloto 2.5D.")
		return
	if int(piloto_transferido.call("obter_quantidade_criaturas_persistentes_25d")) != 1:
		_falhar("A criatura persistente pendente não foi transferida ao piloto 2.5D.")
		return
	# Reconectar a criatura com o mesmo ID deve trocar a origem no piloto,
	# não apenas atualizar o proxy antigo.
	var criatura_transferida_reconectada := Node2D.new()
	criatura_transferida_reconectada.name = "CriaturaTransferidaReconectada"
	root.add_child(criatura_transferida_reconectada)
	if not bool(camada.call("registrar_criatura_persistente_2d", "creature_transferida", criatura_transferida_reconectada)):
		_falhar("A apresentação recusou a reconexão de criatura persistente com o mesmo ID.")
		return
	var registros_criatura: Dictionary = piloto_transferido.get("_criaturas_persistentes_25d")
	var registro_criatura: Dictionary = registros_criatura.get("creature_transferida", {})
	if registro_criatura.get("origem") != criatura_transferida_reconectada:
		_falhar("O piloto manteve a origem antiga após reconectar uma criatura persistente.")
		return
	criatura_transferida.queue_free()
	await process_frame
	if int(piloto_transferido.call("obter_quantidade_criaturas_persistentes_25d")) != 1:
		_falhar("A saída da criatura antiga removeu a representação da criatura reconectada.")
		return

	# A sincronização periódica deve transportar estados visuais da origem
	# autoritativa para o proxy, além de manter a posição 2D/3D alinhada.
	var script_criatura = preload("res://scripts/criatura_errante_visual.gd")
	var criatura_estado := script_criatura.new() as Node2D
	criatura_estado.name = "CriaturaEstadoSincronizado"
	criatura_estado.global_position = Vector2(1470.0, 1540.0)
	root.add_child(criatura_estado)
	criatura_estado.configurar({
		"id": "criatura_estado_sync",
		"nome": "Aranha de Teste",
		"especieId": "aranha_gigante",
		"estadoAnatomicoPartes": {"pata_dianteira": "ferida"}
	})
	if not bool(camada.call("registrar_criatura_persistente_2d", "criatura_estado_sync", criatura_estado)):
		_falhar("O piloto recusou registrar a criatura para sincronização de estados.")
		return
	var registros_estado: Dictionary = piloto_transferido.get("_criaturas_persistentes_25d")
	var registro_estado: Dictionary = registros_estado.get("criatura_estado_sync", {})
	var proxy_estado := registro_estado.get("proxy") as Node2D
	if not is_instance_valid(proxy_estado):
		_falhar("O proxy visual da criatura não foi criado.")
		return
	var viewport_estado := registro_estado.get("viewport") as SubViewport
	if not is_instance_valid(viewport_estado) or viewport_estado.render_target_update_mode != SubViewport.UPDATE_ONCE:
		_falhar("O viewport da criatura não recebeu a renderização inicial sob demanda.")
		return
	if not bool(proxy_estado.get("_estado_visual_controlado_externamente")):
		_falhar("O proxy não foi colocado em modo de apresentação controlada pela origem.")
		return
	# Todos os temporizadores visuais pertencem à origem: o proxy pode
	# redesenhar, mas não pode encurtar ataques, impactos, reações ou quedas.
	var temporizadores_controlados := {
		"_tempo_reacao_anatomica": 0.61,
		"_tempo_ataque_autonomo": 0.52,
		"_tempo_impacto_especial": 0.43,
		"_tempo_quebra_visual": 0.7
	}
	for propriedade_tempo in temporizadores_controlados:
		proxy_estado.set(propriedade_tempo, float(temporizadores_controlados[propriedade_tempo]))
	proxy_estado.call("_process", 0.2)
	for propriedade_tempo in temporizadores_controlados:
		var esperado_tempo := float(temporizadores_controlados[propriedade_tempo])
		if absf(float(proxy_estado.get(propriedade_tempo)) - esperado_tempo) > 0.001:
			_falhar("O proxy avançou localmente um temporizador autoritativo: " + propriedade_tempo)
			return
	# O relógio de apresentação continua local para manter animações suaves,
	# embora os temporizadores de combate permaneçam sob autoridade da origem.
	if absf(float(proxy_estado.get("_tempo_animacao")) - 0.2) > 0.001:
		_falhar("O proxy congelou o relógio de animação ao receber controle visual externo.")
		return
	# Fora do modo de proxy, o comportamento local normal precisa continuar disponível.
	proxy_estado.call("definir_controle_visual_externo", false)
	proxy_estado.set("_tempo_reacao_anatomica", 0.3)
	proxy_estado.call("_process", 0.1)
	if absf(float(proxy_estado.get("_tempo_reacao_anatomica")) - 0.2) > 0.001:
		_falhar("A criatura não retomou o avanço local de temporizadores ao sair do modo externo.")
		return
	proxy_estado.call("definir_controle_visual_externo", true)
	# A ponte deve transportar apenas propriedades de apresentação. Atributos
	# de combate, progressão e decisões da IA permanecem no ator autoritativo.
	var propriedades_visuais_proxy: Array = registro_estado.get("propriedades_visuais", [])
	for propriedade_visual in ["identidade_visual", "estado_anatomico_partes", "_velocidade_visual", "_estado_voo_visual"]:
		if propriedade_visual not in propriedades_visuais_proxy:
			_falhar("A lista de sincronização deixou de incluir uma propriedade visual essencial: " + propriedade_visual)
			return
	for propriedade_autoritativa in ["vida", "vida_atual", "hp", "dano", "experiencia", "inventario", "decisao_ia", "alvo_ia"]:
		if propriedade_autoritativa in propriedades_visuais_proxy:
			_falhar("A lista visual passou a transportar estado autoritativo de jogo: " + propriedade_autoritativa)
			return
	criatura_estado.set("estado_anatomico_partes", {"pata_dianteira": "fraturada", "cauda": "ausente"})
	criatura_estado.set("_tipo_reacao_anatomica", "desequilibrio")
	criatura_estado.set("_tempo_quebra_visual", 0.8)
	criatura_estado.set("_duracao_quebra_visual", 1.0)
	criatura_estado.set("_direcao_quebra_visual", -1.0)
	criatura_estado.set("_eventos_quebra_visual", {"queda_001": true, "queda_002": {"instante": 123}})
	criatura_estado.set("_eventos_ataque_autonomo", {"ataque_001": true})
	criatura_estado.set("_eventos_impacto_especial", {"impacto_001": {"parte": "cauda"}})
	criatura_estado.set("_velocidade_visual", Vector2(72.0, 18.0))
	criatura_estado.set("_tem_alvo_posicao_visual", true)
	criatura_estado.set("_alvo_posicao_visual", Vector2(1600.0, 1620.0))
	criatura_estado.set("identidade_visual", {"paleta": {"cor_primaria": "#7b426d"}})
	criatura_estado.set("mutacoes", [{"id": "cristalizacao", "dados": {"intensidade": 2}}])
	criatura_estado.get("_marcas_pisadas_visuais").append({"x": 1492.0, "y": 1551.0})
	criatura_estado.global_position = Vector2(1492.0, 1551.0)
	await create_timer(0.16).timeout
	var anatomia_proxy: Dictionary = proxy_estado.get("estado_anatomico_partes")
	if anatomia_proxy.get("pata_dianteira") != "fraturada" or anatomia_proxy.get("cauda") != "ausente":
		_falhar("A sincronização periódica não copiou as alterações anatômicas da criatura.")
		return
	if str(proxy_estado.get("_tipo_reacao_anatomica")) != "desequilibrio":
		_falhar("A sincronização periódica não copiou o tipo de reação anatômica.")
		return
	if float(proxy_estado.get("_tempo_quebra_visual")) <= 0.0 or absf(float(proxy_estado.get("_tempo_quebra_visual")) - float(criatura_estado.get("_tempo_quebra_visual"))) > 0.14:
		_falhar("O temporizador de queda não acompanhou a origem sem avançar em dobro no proxy.")
		return
	if float(proxy_estado.get("_duracao_quebra_visual")) != 1.0 or float(proxy_estado.get("_direcao_quebra_visual")) != -1.0:
		_falhar("Os parâmetros de duração e direção da queda não foram sincronizados.")
		return
	for propriedade_eventos in ["_eventos_quebra_visual", "_eventos_ataque_autonomo", "_eventos_impacto_especial"]:
		var eventos_origem: Dictionary = criatura_estado.get(propriedade_eventos)
		var eventos_proxy: Dictionary = proxy_estado.get(propriedade_eventos)
		if eventos_proxy != eventos_origem:
			_falhar("O histórico de deduplicação não foi sincronizado: " + propriedade_eventos)
			return
		eventos_proxy["mutacao_teste"] = true
		proxy_estado.set(propriedade_eventos, eventos_proxy)
		if criatura_estado.get(propriedade_eventos).has("mutacao_teste"):
			_falhar("O histórico de eventos autoritativo foi compartilhado com o proxy: " + propriedade_eventos)
			return
	# A origem está em _process enquanto aguardamos o ciclo periódico e pode
	# recalcular sua velocidade. Reaplica os vetores após a espera para isolar
	# a cópia da ponte do cálculo legítimo de locomoção da origem.
	criatura_estado.set("_velocidade_visual", Vector2(72.0, 18.0))
	criatura_estado.set("_tem_alvo_posicao_visual", true)
	criatura_estado.set("_alvo_posicao_visual", Vector2(1600.0, 1620.0))
	# A sincronização de dados não pode sobrescrever a política de visibilidade:
	# entidades visíveis renderizam continuamente; entidades fora da câmera ficam suspensas.
	viewport_estado.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	piloto_transferido.call("atualizar_criatura_persistente_2d", "criatura_estado_sync")
	if viewport_estado.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
		_falhar("A sincronização interrompeu a renderização contínua da criatura visível.")
		return
	viewport_estado.render_target_update_mode = SubViewport.UPDATE_DISABLED
	piloto_transferido.call("atualizar_criatura_persistente_2d", "criatura_estado_sync")
	if viewport_estado.render_target_update_mode != SubViewport.UPDATE_DISABLED:
		_falhar("A sincronização reativou a renderização de uma criatura fora da câmera.")
		return
	if proxy_estado.get("_velocidade_visual") != Vector2(72.0, 18.0) or not bool(proxy_estado.get("_tem_alvo_posicao_visual")) or proxy_estado.get("_alvo_posicao_visual") != Vector2(1600.0, 1620.0):
		_falhar("A sincronização visual não copiou os vetores de locomoção e alvo.")
		return
	var identidade_proxy: Dictionary = proxy_estado.get("identidade_visual")
	var paleta_proxy: Dictionary = identidade_proxy.get("paleta", {})
	if paleta_proxy.get("cor_primaria") != "#7b426d":
		_falhar("A sincronização periódica não copiou a identidade visual aninhada da criatura.")
		return
	var mutacoes_proxy: Array = proxy_estado.get("mutacoes")
	if mutacoes_proxy.size() != 1:
		_falhar("A sincronização periódica não copiou a lista de mutações visuais.")
		return
	var mutacao_proxy: Dictionary = mutacoes_proxy[0]
	var dados_mutacao_proxy: Dictionary = mutacao_proxy.get("dados", {})
	dados_mutacao_proxy["intensidade"] = 9
	mutacao_proxy["dados"] = dados_mutacao_proxy
	mutacoes_proxy[0] = mutacao_proxy
	proxy_estado.set("mutacoes", mutacoes_proxy)
	identidade_proxy["paleta"] = {"cor_primaria": "#000000"}
	proxy_estado.set("identidade_visual", identidade_proxy)
	if criatura_estado.get("identidade_visual").get("paleta", {}).get("cor_primaria") != "#7b426d":
		_falhar("O dicionário visual aninhado foi compartilhado entre proxy e origem autoritativa.")
		return
	if criatura_estado.get("mutacoes")[0].get("dados", {}).get("intensidade") != 2:
		_falhar("O array de mutações ou seus dicionários internos foi compartilhado com o proxy.")
		return
	var marcas_proxy: Array = proxy_estado.get("_marcas_pisadas_visuais")
	if marcas_proxy.size() != 1:
		_falhar("A sincronização periódica não copiou o histórico visual de pegadas.")
		return
	marcas_proxy.append({"x": 1.0, "y": 1.0})
	if criatura_estado.get("_marcas_pisadas_visuais").size() != 1:
		_falhar("O proxy compartilhou o array de pegadas com a criatura autoritativa.")
		return
	var ponte_criaturas: Node = piloto_transferido.get("_ponte_atores_25d")
	# O teste retoma após um timer, no mesmo frame em que a origem pode ter
	# avançado. Sincroniza explicitamente antes de comparar as duas posições,
	# isolando a conversão 2D/3D da ordem de processamento dos nós.
	ponte_criaturas.call("sincronizar_ator", "criatura:criatura_estado_sync", 1.0 / 60.0)
	if ponte_criaturas.call("obter_posicao_mundo_2d", "criatura:criatura_estado_sync").distance_to(criatura_estado.global_position) > 0.001:
		_falhar("A posição 2.5D da criatura não acompanhou a origem autoritativa.")
		return
	criatura_estado.queue_free()
	await process_frame
	if int(piloto_transferido.call("obter_quantidade_criaturas_persistentes_25d")) != 1:
		_falhar("A limpeza da criatura de teste afetou outro registro persistente.")
		return
	# Uma origem sem campos visuais específicos produz uma lista vazia válida.
	# O cache deve lembrar esse resultado em vez de consultar propriedades a cada ciclo.
	var criatura_sem_propriedades := Node2D.new()
	criatura_sem_propriedades.name = "CriaturaSemPropriedadesVisuais"
	root.add_child(criatura_sem_propriedades)
	if not bool(camada.call("registrar_criatura_persistente_2d", "criatura_sem_propriedades", criatura_sem_propriedades)):
		_falhar("O piloto recusou registrar uma origem Node2D genérica.")
		return
	var registros_sem_propriedades: Dictionary = piloto_transferido.get("_criaturas_persistentes_25d")
	var registro_sem_propriedades: Dictionary = registros_sem_propriedades.get("criatura_sem_propriedades", {})
	if not registro_sem_propriedades.has("propriedades_visuais") or not registro_sem_propriedades.get("propriedades_visuais", []).is_empty():
		_falhar("O resultado vazio da descoberta de propriedades visuais não foi armazenado no cache.")
		return
	for ciclo in range(3):
		if not bool(piloto_transferido.call("atualizar_criatura_persistente_2d", "criatura_sem_propriedades")):
			_falhar("A atualização repetida de uma origem sem propriedades visuais falhou.")
			return
	criatura_sem_propriedades.queue_free()
	await process_frame
	if int(piloto_transferido.call("obter_quantidade_criaturas_persistentes_25d")) != 1:
		_falhar("A remoção da origem genérica deixou uma representação 2.5D órfã.")
		return
	camada.call("definir_apresentacao_ativa", false)
	camada.call("definir_apresentacao_ativa", true)
	await process_frame
	if int(piloto_transferido.call("obter_quantidade_jogadores_remotos_25d")) != 1 or int(piloto_transferido.call("obter_quantidade_criaturas_persistentes_25d")) != 1:
		_falhar("Ocultar e reativar a apresentação perdeu entidades já sincronizadas.")
		return
	jogador_transferido.queue_free()
	criatura_transferida_reconectada.queue_free()
	await process_frame
	if int(piloto_transferido.call("obter_quantidade_jogadores_remotos_25d")) != 0 or int(piloto_transferido.call("obter_quantidade_criaturas_persistentes_25d")) != 0:
		_falhar("A saída de entidades transferidas não limpou os registros do piloto.")
		return
	camada.queue_free()
	await process_frame

	ator_real.queue_free()
	piloto.queue_free()
	await process_frame
	print("TESTE INTEGRACAO 2.5D: ator 2D vivo, movimento autoritativo, proteção contra sobrescrita e desconexão aprovados.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE INTEGRACAO 2.5D: " + mensagem)
	quit(1)
