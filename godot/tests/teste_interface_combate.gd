extends SceneTree

const SistemaCombate = preload("res://scripts/sistema_combate.gd")
const SistemaDueloPvP = preload("res://scripts/sistema_duelo_pvp.gd")
const PalcoCombate = preload("res://scripts/palco_combate.gd")
const VisualCriaturaMapa = preload("res://scripts/criatura_errante_visual.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var script_interface := load("res://scripts/interface_combate.gd") as Script
	if script_interface == null:
		_falhar("A interface de combate não pôde ser carregada.")
		return
	var interface := script_interface.new() as CanvasLayer
	if interface == null:
		_falhar("A interface de combate precisa ser uma CanvasLayer.")
		return
	var mundo_teste := Node2D.new()
	mundo_teste.name = "MundoPrincipalTeste"
	root.add_child(mundo_teste)
	var jogador_teste := Node2D.new()
	jogador_teste.name = "Jogador"
	mundo_teste.add_child(jogador_teste)
	var camera_teste := Camera2D.new()
	camera_teste.name = "Camera2D"
	jogador_teste.add_child(camera_teste)
	mundo_teste.add_child(interface)
	await process_frame

	var painel := interface.get_node_or_null("PainelCombate")
	if painel == null:
		_falhar("O painel principal de combate não foi criado.")
		return
	var painel_inimigos := interface.get("painel_inimigos") as VBoxContainer
	var inimigo_carregando := {"id":"chefe_teste","nome":"Chefe de Teste","vida":800,"vidaMaxima":1000,"ataqueEspecialPreparando":{"nome":"Ruptura do Eclipse","barraQuebraMaxima":180,"barraQuebraAtual":90,"turnosCargaRestantes":2}}
	interface.call("_atualizar_painel_inimigos", [inimigo_carregando])
	if painel_inimigos == null or painel_inimigos.get_child_count() != 1:
		_falhar("O painel de inimigos não foi atualizado com o chefe carregando.")
		return
	var grupo_chefe := painel_inimigos.get_child(0) as VBoxContainer
	if grupo_chefe == null or grupo_chefe.get_child_count() < 2:
		_falhar("O chefe precisa exibir uma segunda linha para o golpe carregado.")
		return
	var linha_quebra := grupo_chefe.get_child(1) as HBoxContainer
	var barras_quebra := linha_quebra.find_children("*", "ProgressBar", true, false)
	if barras_quebra.is_empty() or int((barras_quebra[0] as ProgressBar).max_value) != 180 or int((barras_quebra[0] as ProgressBar).value) != 90:
		_falhar("A barra visual precisa refletir resistência máxima e ruptura atual do chefe.")
		return
	var inimigo_sem_quebra := {"id":"criatura_comum","nome":"Criatura Comum","vida":100,"vidaMaxima":100,"ataqueEspecialPreparando":{"nome":"Mordida comum","barraQuebraMaxima":0,"barraQuebraAtual":0,"barraQuebraHabilitada":false}}
	interface.call("_atualizar_painel_inimigos", [inimigo_sem_quebra])
	var grupo_comum := painel_inimigos.get_child(0) as VBoxContainer
	var linha_ataque_comum := grupo_comum.get_child(1) as HBoxContainer
	if not linha_ataque_comum.find_children("*", "ProgressBar", true, false).is_empty() or grupo_comum.find_children("*", "Label", true, false).any(func(label): return str((label as Label).text) == "INEVITÁVEL"):
		_falhar("Ataques carregados comuns não podem exibir barra nem rótulo de inevitabilidade.")
		return
	var palco := painel.find_child("PalcoVisualCombate", true, false) as Control
	if palco == null or palco.custom_minimum_size.y < 160.0:
		_falhar("A arena precisa reservar altura suficiente para a perspectiva cinematográfica.")
		return
	var overlay: ColorRect = interface.get_node_or_null("TransicaoCinematograficaCombate") as ColorRect
	if overlay == null or overlay.visible:
		_falhar("A camada de transição cinematográfica deve existir e começar oculta.")
		return
	if interface.call("_obter_camera_mundo") != camera_teste:
		_falhar("A transição deve localizar a câmera do personagem no mundo.")
		return
	var camadas_vazias: Dictionary = PalcoCombate.obter_camadas_equipadas({"equipamentos": {}})
	if not camadas_vazias.is_empty():
		_falhar("Um personagem sem equipamentos não pode receber camadas de roupa genéricas.")
		return
	var camadas_peitoral: Dictionary = PalcoCombate.obter_camadas_equipadas({"equipamentos": {"torso": "peitoral_placas"}})
	if camadas_peitoral.size() != 1 or str(camadas_peitoral.get("torso", "")) != "peitoral_placas":
		_falhar("Ao equipar apenas o peitoral, somente essa peça pode aparecer.")
		return
	var camadas_separadas: Dictionary = PalcoCombate.obter_camadas_equipadas({"equipamentos": {"torso": "peitoral_couro", "costas": "manto_folhas", "mao_principal": "espada_ferro", "cinto": "cinto_viajante"}})
	if camadas_separadas.size() != 4 or not camadas_separadas.has("torso") or not camadas_separadas.has("costas") or not camadas_separadas.has("mao_principal") or str(camadas_separadas.get("cinto", "")) != "cinto_viajante":
		_falhar("Peitoral, manto, arma e cinto devem aparecer somente quando seus próprios slots estiverem preenchidos.")
		return
	var anatomia_draconiana: Dictionary = PalcoCombate.obter_tracos_raciais({"anatomiaRacial": {"asas": "draconicas_recolhidas", "cauda": "draconica", "chifres": "draconicos"}})
	if str(anatomia_draconiana.get("asas", "")) != "draconicas_recolhidas" or str(anatomia_draconiana.get("cauda", "")) != "draconica" or str(anatomia_draconiana.get("chifres", "")) != "draconicos":
		_falhar("Asas, cauda e chifres precisam seguir a anatomia racial recebida do servidor.")
		return
	var perfil_visual := {
		"personagemCriado": true,
		"nome": "Aventureiro de Teste",
		"racaId": "elfo",
		"sexo": "feminino",
		"aparenciaId": "cabelo_prateado",
		"anatomiaRacial": {"orelhas": "elficas_pontudas"},
		"vida": 100, "vidaMaxima": 100, "mana": 50, "manaMaxima": 50,
		"forca": 12, "inteligencia": 10, "agilidade": 10, "vitalidade": 10, "espirito": 10,
		"equipamentos": {"torso": "peitoral_placas", "mao_principal": "espada_ferro"}
	}
	var criatura_teste := {
		"id": "criatura_visual_teste", "nome": "Criatura de Teste", "vidaMaxima": 120,
		"ataque": 1, "defesa": 0, "agilidade": 0, "especieId": "aranha_arcana",
		"tipoCorpo": "inseto", "raridade": "epico", "nivel": 18,
		"mutacoes": [{"id":"olhos_arcanos"}],
		"identidadeVisual": {"corBase":"#9b65bd","auraAtiva":true,"auraCor":"#75D6C6"},
		"anatomia": {"porte":"grande","partesCorporais":["carapaca","garras","olhos"]}
	}
	var criatura_bioma := {
		"id": "criatura_floresta_teste", "nome": "Guardião Musgoso", "vidaMaxima": 120,
		"ataque": 12, "defesa": 4, "agilidade": 6,
		"ecossistemaId": "floresta_arcana", "bioma": "Floresta Arcana",
		"habitat": "Bosque antigo", "elemento": "natureza", "tipoCorpo": "quadrupede"
	}
	var estado_bioma: Dictionary = SistemaCombate.criar_estado(perfil_visual, criatura_bioma, {"periodo": "noite"})
	var inimigo_bioma: Dictionary = estado_bioma.get("inimigo", {})
	if str(inimigo_bioma.get("ecossistemaId", "")) != "floresta_arcana" or str(inimigo_bioma.get("habitat", "")) != "Bosque antigo" or str(estado_bioma.get("periodo", "")) != "noite":
		_falhar("O combate deve preservar ecossistema, habitat e período celeste da criatura.")
		return
	for ecossistema in ["montanhas_gelidas", "floresta_arcana", "imperio", "central", "sombras", "deserto_ancestral", "mar_eternal"]:
		if PalcoCombate.obter_ecossistema_arena({"ecossistemaId": ecossistema}) != ecossistema:
			_falhar("A arena não reconheceu o cenário do ecossistema %s." % ecossistema)
			return
	var palco_superior: Control = PalcoCombate.new()
	if not palco_superior.has_method("_desenhar_cenario_superior") or not palco_superior.has_method("_desenhar_luz_celeste_superior"):
		_falhar("A arena de combate precisa usar chão e elementos com perspectiva superior, preservando o ciclo celeste.")
		return
	palco_superior.free()
	if PalcoCombate.obter_ecossistema_arena({"bioma": "Cordilheira Gelada", "habitat": "Picos nevados"}) != "montanhas_gelidas":
		_falhar("A arena deve reconhecer biomas por nome quando não houver ID explícito.")
		return
	var estado_criatura: Dictionary = SistemaCombate.criar_estado(perfil_visual, criatura_teste, {"periodo": "dia"})
	var inimigo_visual: Dictionary = estado_criatura.get("inimigo", {})
	if str(inimigo_visual.get("especieId", "")) != "aranha_arcana" or str(inimigo_visual.get("raridade", "")) != "epico" or inimigo_visual.get("mutacoes", []).size() != 1:
		_falhar("A identidade de espécie, raridade e mutações precisa sobreviver à entrada no combate.")
		return
	if str(inimigo_visual.get("identidadeVisual", {}).get("corBase", "")) != "#9b65bd" or str(inimigo_visual.get("anatomia", {}).get("porte", "")) != "grande":
		_falhar("A aparência individual e o porte anatômico não podem ser descartados no estado de batalha.")
		return
	if PalcoCombate.obter_familia_visual_inimigo(inimigo_visual) != "inseto":
		_falhar("O renderizador de combate precisa reconhecer a mesma família visual da criatura do mapa.")
		return
	var visual_alerta := VisualCriaturaMapa.new()
	visual_alerta.comportamento = "perseguindo_jogador"
	if not bool(visual_alerta.call("deve_exibir_alerta_perseguicao")):
		_falhar("A perseguição aberta deve exibir a pequena exclamação vermelha.")
		return
	visual_alerta.comportamento = "preparando_emboscada"
	if bool(visual_alerta.call("deve_exibir_alerta_perseguicao")):
		_falhar("Uma criatura preparando emboscada nunca pode emitir o alerta de perseguição.")
		return
	visual_alerta.comportamento = "aproximando_furtivamente"
	if bool(visual_alerta.call("deve_exibir_alerta_perseguicao")):
		_falhar("A aproximação furtiva não pode revelar a criatura com uma exclamação.")
		return
	visual_alerta.comportamento = "perseguindo_jogador"
	visual_alerta.set("_modo_combate_visual", true)
	if bool(visual_alerta.call("deve_exibir_alerta_perseguicao")):
		_falhar("O alerta de mundo não deve aparecer dentro da arena de combate.")
		return
	visual_alerta.free()
	var visual_bote := VisualCriaturaMapa.new()
	visual_bote.configurar({"id":"predador_emboscada_teste","nome":"Predador","especieId":"lobo_sombrio","tipoCorpo":"quadrupede"})
	visual_bote.comportamento = "preparando_emboscada"
	if bool(visual_bote.call("deve_exibir_alerta_perseguicao")):
		_falhar("O predador precisa continuar sem alerta durante a preparação da emboscada.")
		return
	if not bool(visual_bote.call("executar_ataque_autonomo", "emboscada", "evento_bote_001", -1.0, 0.42)):
		_falhar("O evento autoritativo deve iniciar a animação curta de revelação da emboscada.")
		return
	var tempo_bote_inicial := float(visual_bote.get("_tempo_ataque_autonomo"))
	if str(visual_bote.get("_tipo_ataque_autonomo")) != "emboscada" or tempo_bote_inicial <= 0.0:
		_falhar("A revelação deve usar o movimento próprio de emboscada, sem mudar o estado furtivo antes do encontro.")
		return
	if bool(visual_bote.call("executar_ataque_autonomo", "perseguicao", "evento_bote_001", 1.0, 0.42)) or not is_equal_approx(float(visual_bote.get("_tempo_ataque_autonomo")), tempo_bote_inicial):
		_falhar("Um evento repetido não pode reiniciar nem substituir a animação já recebida.")
		return
	if not bool(visual_bote.call("executar_ataque_autonomo", "perseguicao", "evento_bote_002", 1.0, 0.30)) or str(visual_bote.get("_tipo_ataque_autonomo")) != "perseguicao":
		_falhar("A perseguição aberta deve ter um bote próprio e um novo ID de evento.")
		return
	visual_bote.free()
	var perfis_ataque := {
		"aranha_abissal": "salto_aracnideo",
		"dragao_ancestral": "investida_reptil",
		"fenix_carmesim": "mergulho_aereo",
		"serpente_marinha": "bote_aquatico",
		"golem_cristal": "impacto_pesado",
		"lobo_sombrio": "bote_quadrupede"
	}
	for especie_teste in perfis_ataque:
		var ator_perfil := VisualCriaturaMapa.new()
		ator_perfil.configurar({"especieId":especie_teste,"tipoCorpo":"quadrupede"})
		if str(ator_perfil.call("obter_perfil_ataque_autonomo")) != str(perfis_ataque[especie_teste]):
			_falhar("A espécie %s recebeu o perfil de bote incorreto." % especie_teste)
			return
		ator_perfil.free()
	var serpente_marinha := VisualCriaturaMapa.new()
	serpente_marinha.configurar({"especieId":"serpente_marinha","tipoCorpo":"serpente_aquatica","habitat":"oceano_abissal"})
	if str(serpente_marinha.call("obter_familia_visual")) != "aquatico" or str(serpente_marinha.call("obter_perfil_ataque_autonomo")) != "bote_aquatico":
		_falhar("A serpente marinha precisa manter anatomia e bote aquáticos, não terrestres.")
		return
	serpente_marinha.free()
	var cauda_dragao := VisualCriaturaMapa.new()
	cauda_dragao.configurar_visual_combate({"id":"dragao_cauda_teste","especieId":"dragao_ancestral","tipoCorpo":"reptil","estadoAnatomicoPartes":{"cauda":{"estado":"integro"}}}, 1.0)
	cauda_dragao.set("_perfil_ataque_autonomo", "investida_reptil")
	cauda_dragao.set("_duracao_ataque_autonomo", 0.42)
	cauda_dragao.set("_tempo_ataque_autonomo", 0.21)
	if float(cauda_dragao.call("obter_impulso_cauda_visual")) <= 0.0:
		_falhar("A cauda íntegra deve articular-se durante a investida reptiliana.")
		return
	if not bool(cauda_dragao.call("executar_ataque_especial", {"eventoId":"dragao_cauda_teste:impacto:1","ataqueId":"chicotada_cauda","parteAtaque":"cauda","animacaoId":"dragao_chicotada_cauda"})):
		_falhar("O evento confirmado deve iniciar a chicotada da cauda íntegra.")
		return
	var tempo_impacto_cauda := float(cauda_dragao.get("_tempo_impacto_especial"))
	if tempo_impacto_cauda <= 0.0 or float(cauda_dragao.call("obter_impulso_cauda_visual")) <= 0.0:
		_falhar("O impacto precisa articular a cauda, não apenas manter a pose de preparação.")
		return
	if bool(cauda_dragao.call("executar_ataque_especial", {"eventoId":"dragao_cauda_teste:impacto:1","ataqueId":"chicotada_cauda","parteAtaque":"cauda","animacaoId":"dragao_chicotada_cauda"})) or not is_equal_approx(float(cauda_dragao.get("_tempo_impacto_especial")), tempo_impacto_cauda):
		_falhar("Um mesmo impacto recebido novamente não pode reiniciar a animação.")
		return
	if not bool(cauda_dragao.call("definir_ataque_telegrafado", {"id":"chicotada_de_cauda","nome":"Chicotada de Cauda","parteAtaque":"cauda","origemId":"dragao_cauda_teste"})) or str(cauda_dragao.get("_parte_preparacao_ataque")) != "cauda":
		_falhar("O aviso de chicotada deve preparar visualmente a cauda íntegra do dragão.")
		return
	cauda_dragao.configurar_visual_combate({"id":"dragao_cauda_teste","especieId":"dragao_ancestral","tipoCorpo":"reptil","estadoAnatomicoPartes":{"cauda":{"estado":"amputado"}}}, 1.0)
	if not is_zero_approx(float(cauda_dragao.call("obter_impulso_cauda_visual"))):
		_falhar("Uma cauda amputada não pode receber movimento nem executar a chicotada.")
		return
	if bool(cauda_dragao.call("executar_ataque_especial", {"eventoId":"dragao_cauda_teste:impacto:2","ataqueId":"chicotada_cauda","parteAtaque":"cauda","animacaoId":"dragao_chicotada_cauda"})):
		_falhar("Uma criatura sem cauda não pode executar visualmente o impacto da chicotada.")
		return
	if bool(cauda_dragao.call("definir_ataque_telegrafado", {"id":"chicotada_de_cauda","nome":"Chicotada de Cauda","parteAtaque":"cauda","origemId":"dragao_cauda_teste"})) or not str(cauda_dragao.get("_parte_preparacao_ataque")).is_empty():
		_falhar("Um dragão sem cauda não pode preparar nem anunciar visualmente uma chicotada.")
		return
	cauda_dragao.free()
	var visual_mapa := VisualCriaturaMapa.new()
	visual_mapa.configurar({"id":"aranha_teste","nome":"Aranha Arcana","especieId":"especie_001","tipoCorpo":"inseto","habitat":"copa_arvores","bioma":"bosque_nevoento","identidadeVisual":{"corBase":"#9b65bd"},"mutacoes":[{"id":"olhos_arcanos"}]})
	var visual_anatomico := VisualCriaturaMapa.new()
	visual_anatomico.call("configurar_visual_combate", {"id":"dragao_visual","nome":"Dragão","especieId":"dragao","tipoCorpo":"reptil","partesCorporais":["cauda"],"estadoAnatomicoPartes":{"cauda":{"estado":"amputado","dano":20}}}, 1.5)
	if not bool(visual_anatomico.call("_parte_indisponivel", ["cauda"])):
		_falhar("O visual de combate precisa reconhecer a cauda amputada e removê-la da silhueta.")
		return
	var dados_anatomicos_atualizados := {"id":"dragao_visual","nome":"Dragão","especieId":"dragao","tipoCorpo":"reptil","partesCorporais":["cauda"],"estadoAnatomicoPartes":{"cauda":{"estado":"integro","dano":0}}}
	if not bool(visual_anatomico.call("atualizar_visual_combate", dados_anatomicos_atualizados)) or bool(visual_anatomico.call("_parte_indisponivel", ["cauda"])):
		_falhar("O mesmo ator precisa restaurar a silhueta quando recebe um estado anatômico atualizado.")
		return
	visual_anatomico.free()
	if visual_mapa.obter_familia_visual() != PalcoCombate.obter_familia_visual_inimigo(inimigo_visual):
		_falhar("Mapa e combate precisam resolver a mesma família visual para a mesma espécie.")
		return
	if PalcoCombate.obter_familia_visual_inimigo({"especieId":"golem_cristal","tipoCorpo":"constructo"}) != "mineral":
		_falhar("A família mineral não pode virar uma criatura aleatória no palco de combate.")
		return
	palco.call("configurar_grupo", perfil_visual, [inimigo_visual])
	await process_frame
	var visual_batalha := palco.get_node_or_null("CriaturaCompartilhada_" + str(inimigo_visual.get("id", "")).validate_node_name()) as Node2D
	if visual_batalha == null or visual_batalha.get_script() != VisualCriaturaMapa:
		_falhar("O palco de combate precisa instanciar o mesmo componente visual usado pela criatura no mapa.")
		return
	if visual_batalha.get_node_or_null("AreaInteracao") != null or visual_batalha.get_node_or_null("Nome") != null:
		_falhar("A versão de batalha do componente compartilhado não pode carregar hitbox de interação nem rótulo de mundo.")
		return
	if visual_batalha.scale.x <= 1.0:
		_falhar("A criatura compartilhada deve aumentar de escala na arena sem trocar de modelo.")
		return
	var identidade_atualizada := inimigo_visual.duplicate(true)
	identidade_atualizada["lider"] = true
	identidade_atualizada["morto"] = true
	identidade_atualizada["mutacoes"] = [{"id":"carapaca_reforcada"}]
	identidade_atualizada["identidadeVisual"] = {"corBase":"#b86a43","auraAtiva":true,"corLider":"#e7c46a"}
	palco.inimigos[0] = identidade_atualizada
	palco.call("_atualizar_visuais_compartilhados")
	if not bool(visual_batalha.get("eh_lider")) or not bool(visual_batalha.get("esta_morta")) or visual_batalha.get("mutacoes").size() != 1:
		_falhar("O mesmo visual de combate precisa atualizar liderança, morte e mutações sem recriar a criatura.")
		return
	if visual_batalha.get_script() != VisualCriaturaMapa or visual_batalha.get_node_or_null("AreaInteracao") != null:
		_falhar("A atualização do estado não pode trocar o componente compartilhado nem restaurar interação do mapa.")
		return
	var grupo_visual_teste: Array = []
	for indice in range(10):
		var individuo: Dictionary = inimigo_visual.duplicate(true)
		individuo["id"] = "criatura_grupo_visual_%d" % indice
		individuo["vida"] = 100
		grupo_visual_teste.append(individuo)
	palco.call("configurar_grupo", perfil_visual, grupo_visual_teste, "criatura_grupo_visual_0")
	await process_frame
	var posicoes_grupo: Array = palco.call("_obter_posicoes_inimigos")
	if palco.inimigos.size() != 10 or posicoes_grupo.size() != 10:
		_falhar("O palco deve posicionar e preservar visualmente até dez criaturas no mesmo encontro.")
		return
	for individuo in grupo_visual_teste:
		var no_visual := palco.get_node_or_null("CriaturaCompartilhada_" + str(individuo.get("id", "")).validate_node_name())
		if no_visual == null:
			_falhar("Todos os indivíduos do grupo precisam receber seu próprio visual compartilhado.")
			return

	var ator_dragao_teste := VisualCriaturaMapa.new()
	ator_dragao_teste.name = "CriaturaCompartilhada_dragao_teste"
	ator_dragao_teste.configurar_visual_combate({"id":"dragao_teste","nome":"Dragão de Teste","especieId":"dragao_ancestral","tipoCorpo":"reptil"}, 1.4)
	palco.add_child(ator_dragao_teste)
	palco._visuais_criaturas_compartilhados["dragao_teste"] = ator_dragao_teste
	var evento_impacto_teste := {"eventoId":"dragao_teste:impacto:turno_4:chicotada","origemId":"dragao_teste","ataqueId":"chicotada_cauda","parteAtaque":"cauda","animacaoId":"dragao_chicotada_cauda"}
	palco.call("registrar_ataques_especiais_executados", [evento_impacto_teste])
	var tempo_impacto_palco := float(ator_dragao_teste.get("_tempo_impacto_especial"))
	if tempo_impacto_palco <= 0.0 or str(ator_dragao_teste.get("_parte_impacto_especial")) != "cauda":
		_falhar("O palco deve encaminhar o impacto confirmado ao ator correspondente.")
		return
	palco.call("registrar_ataques_especiais_executados", [evento_impacto_teste])
	if not is_equal_approx(float(ator_dragao_teste.get("_tempo_impacto_especial")), tempo_impacto_palco):
		_falhar("O palco não pode reiniciar o mesmo impacto ao receber estado repetido.")
		return
	var evento_amputacao := {
		"eventoId":"dragao_teste:cauda:13",
		"individuoId":"dragao_teste",
		"parteId":"cauda",
		"estadoAnterior":"integro",
		"estadoNovo":"amputado",
		"visualFragmento":{"tipo":"cauda_dragao","forma":"alongada","cor":"#8f493c","pontoOrigem":[8,4]}
	}
	palco.call("registrar_eventos_anatomicos", "dragao_teste", [evento_amputacao], Vector2(300,100), 1.4)
	var reacao_inicial := float(ator_dragao_teste.get("_tempo_reacao_anatomica"))
	if reacao_inicial <= 0.0 or str(ator_dragao_teste.get("_tipo_reacao_anatomica")) != "recuo":
		_falhar("A amputação da cauda deve provocar uma reação visual de recuo na própria criatura.")
		return
	palco.call("registrar_eventos_anatomicos", "dragao_teste", [evento_amputacao], Vector2(300,100), 1.4)
	if not is_equal_approx(float(ator_dragao_teste.get("_tempo_reacao_anatomica")), reacao_inicial):
		_falhar("Um evento repetido não pode reiniciar nem duplicar a reação da criatura.")
		return
	var fragmentos_encontrados := 0
	var fragmento_teste: Node2D
	for filho in palco.get_children():
		if filho.name.begins_with("FragmentoAnatomico_"):
			fragmentos_encontrados += 1
			fragmento_teste = filho as Node2D
	if fragmentos_encontrados != 1 or fragmento_teste == null:
		_falhar("O mesmo evento de amputação recebido duas vezes deve criar exatamente um fragmento visual.")
		return
	var y_fragmento_inicial := fragmento_teste.position.y
	await create_timer(0.85).timeout
	if not is_instance_valid(fragmento_teste) or fragmento_teste.position.y <= y_fragmento_inicial:
		_falhar("A peça amputada precisa cair no palco após se desprender da criatura.")
		return
	var jogador_criatura: Dictionary = estado_criatura.get("jogador", {})
	if jogador_criatura.get("equipamentos", {}) != perfil_visual["equipamentos"] or str(jogador_criatura.get("racaId", "")) != "elfo" or str(jogador_criatura.get("sexo", "")) != "feminino":
		_falhar("A batalha contra criaturas precisa receber raça, sexo e equipamentos do perfil persistido.")
		return

	var duelo_visual: Dictionary = SistemaDueloPvP.criar_duelo("duelo_visual_teste", 1, 2, perfil_visual, perfil_visual)
	if duelo_visual.is_empty():
		_falhar("Não foi possível criar duelo para validar a aparência equipada.")
		return
	var estado_pvp: Dictionary = SistemaDueloPvP.estado_para_peer(duelo_visual, 1)
	var jogador_pvp: Dictionary = estado_pvp.get("jogador", {})
	var inimigo_pvp: Dictionary = estado_pvp.get("inimigo", {})
	if jogador_pvp.get("equipamentos", {}) != perfil_visual["equipamentos"] or inimigo_pvp.get("equipamentos", {}) != perfil_visual["equipamentos"]:
		_falhar("O duelo PvP precisa sincronizar os equipamentos visuais dos dois lutadores.")
		return

	var zoom_original := camera_teste.zoom
	interface.call("_iniciar_transicao_entrada")
	await create_timer(1.05).timeout
	if not is_equal_approx(camera_teste.zoom.x, zoom_original.x * 1.24):
		_falhar("A entrada do combate deve aproximar a câmera suavemente.")
		return
	if overlay.visible:
		_falhar("A camada escura deve desaparecer depois de revelar a arena.")
		return
	interface.call("_animar_transicao_saida")
	await create_timer(1.00).timeout
	if not camera_teste.zoom.is_equal_approx(zoom_original):
		_falhar("A saída do combate deve restaurar o zoom original da câmera.")
		return
	if interface.visible or overlay.visible:
		_falhar("A saída deve ocultar o combate e liberar novamente a visão do mundo.")
		return
	var principais := painel.find_child("AcoesPrincipais", true, false) as GridContainer
	var taticas := painel.find_child("AcoesTaticas", true, false) as HBoxContainer
	var especiais := painel.find_child("AcoesEspeciais", true, false) as GridContainer
	var companheiro := painel.find_child("PainelCompanheiro", true, false) as VBoxContainer
	if principais == null or taticas == null or especiais == null or companheiro == null:
		_falhar("Os grupos de ações principais, táticas, especiais e companheiro precisam existir.")
		return
	if companheiro.visible:
		_falhar("Os comandos do companheiro devem começar ocultos até existir uma invocação ativa.")
		return
	if companheiro.get_child_count() != 5:
		_falhar("O painel do companheiro deve agrupar título, combo, barra e dois grupos de ordens.")
		return
	var metodo_visibilidade: Variant = interface.call("_atualizar_visibilidade_painel_companheiro", {"invocacao": {"ativa": true}})
	if not bool(metodo_visibilidade) or not companheiro.visible:
		_falhar("O painel do companheiro deve aparecer quando a invocação está ativa.")
		return
	metodo_visibilidade = interface.call("_atualizar_visibilidade_painel_companheiro", {"invocacao": {"ativa": false}})
	if bool(metodo_visibilidade) or companheiro.visible:
		_falhar("O painel do companheiro deve voltar a ficar oculto quando a invocação termina.")
		return

	if not _conferir_botoes(principais, ["Atacar", "Usar magia (8 PM)", "Habilidade inicial", "Suprema — 0/100"]):
		return
	if not _conferir_botoes(taticas, ["Defender", "Esquivar", "Fugir"]):
		return
	if not _conferir_botoes(especiais, ["Suprema da classe", "Suprema avançada", "Suprema combinada", "Poções"]):
		return

	for botao in principais.get_children():
		if botao is Button and botao.custom_minimum_size.y < 44.0:
			_falhar("Os quatro comandos principais precisam manter altura de destaque.")
			return
	for botao in taticas.get_children():
		if botao is Button and botao.custom_minimum_size.y > 34.0:
			_falhar("As ações táticas devem usar o formato compacto.")
			return

	mundo_teste.queue_free()
	await process_frame
	print("TESTE DA INTERFACE DE COMBATE: quatro comandos principais, táticas compactas e recursos especiais organizados.")
	quit(0)

func _conferir_botoes(conteiner: Node, esperados: Array[String]) -> bool:
	if conteiner.get_child_count() != esperados.size():
		_falhar("Quantidade incorreta de botões em %s: %d." % [conteiner.name, conteiner.get_child_count()])
		return false
	var encontrados: Array[String] = []
	for filho in conteiner.get_children():
		if filho is Button:
			encontrados.append(filho.text)
	for rotulo in esperados:
		if rotulo not in encontrados:
			_falhar("O botão '%s' não está no grupo %s." % [rotulo, conteiner.name])
			return false
	return true

func _falhar(mensagem: String) -> void:
	push_error("TESTE DA INTERFACE DE COMBATE: " + mensagem)
	quit(1)
