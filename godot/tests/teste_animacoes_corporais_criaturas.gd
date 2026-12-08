extends SceneTree

const VisualCriatura = preload("res://scripts/criatura_errante_visual.gd")
const SistemaCombate = preload("res://scripts/sistema_combate.gd")
const SistemaVoo = preload("res://scripts/sistema_voo_combate.gd")
const SistemaComportamento = preload("res://scripts/sistema_comportamento_criaturas.gd")
const PalcoCombate = preload("res://scripts/palco_combate.gd")

func _initialize() -> void:
	var recolhimento := float(VisualCriatura.new().call("_obter_curva_corporal_ataque", 0.12))
	var golpe := float(VisualCriatura.new().call("_obter_curva_corporal_ataque", 0.48))
	var recuperacao := float(VisualCriatura.new().call("_obter_curva_corporal_ataque", 0.82))
	if recolhimento >= 0.0 or golpe <= 0.0 or recuperacao <= 0.0 or recuperacao >= golpe:
		_falhar("A curva corporal deve separar recolhimento, golpe e recuperação.")
		return
	var base := {
		"id":"dragao_articulado_teste",
		"especieId":"dragao_teste",
		"tipoCorpo":"reptil",
		"estadoAnatomicoPartes":{
			"cabeca":{"estado":"ferido"},
			"cauda":{"estado":"ferido"},
			"pata_dianteira_esquerda":{"estado":"comprometido"}
		}
	}
	var visual := VisualCriatura.new()
	visual.configurar_visual_combate(base, 1.0)
	if not visual.executar_ataque_especial({
		"eventoId":"mordida-articulada-01",
		"parteAtaque":"cabeca",
		"animacaoId":"mordida_avanco",
		"duracaoAnimacao":0.8
	}):
		_falhar("A mordida deveria iniciar quando a cabeça está ferida, mas funcional.")
		return
	visual._process(0.22)
	if float(visual.call("_obter_progresso_impacto_especial")) <= 0.0:
		_falhar("A animação de mordida precisa avançar por uma fase corporal mensurável.")
		return
	if float(visual.call("_multiplicador_parte_visual", ["cabeca", "mandibula"])) >= 1.0:
		_falhar("Uma cabeça ferida deve executar a mordida com amplitude reduzida.")
		return
	visual.queue_free()

	# O evento autoritativo de quebra deve iniciar a queda uma única vez por criatura.
	var visual_quebra := VisualCriatura.new()
	visual_quebra.configurar_visual_combate(base, 1.0)
	var evento_quebra := {"eventoId":"coop-quebra-visual-01","duracao":2.6,"direcao":-1.0,"criadoEmUnixMs":int(Time.get_unix_time_from_system() * 1000.0)}
	if not visual_quebra.reagir_a_quebra(evento_quebra):
		_falhar("A criatura em combate deve aceitar o evento autoritativo de quebra.")
		return
	var tempo_queda_inicial := float(visual_quebra.get("_tempo_quebra_visual"))
	if str(visual_quebra.get("_estilo_queda_visual")) != "debatendo_chao" or tempo_queda_inicial <= 0.0:
		_falhar("A quebra precisa iniciar a reação corporal no chão.")
		return
	if visual_quebra.reagir_a_quebra(evento_quebra):
		_falhar("O mesmo evento de quebra não pode reiniciar a animação a cada atualização de estado.")
		return
	if not is_equal_approx(float(visual_quebra.get("_tempo_quebra_visual")), tempo_queda_inicial):
		_falhar("A repetição do estado cooperativo não pode reiniciar o cronômetro da queda.")
		return
	visual_quebra._process(0.2)
	var base_atualizada := base.duplicate(true)
	base_atualizada["vida"] = 90
	if not visual_quebra.atualizar_visual_combate(base_atualizada):
		_falhar("A atualização de vida deveria atualizar a identidade visual.")
		return
	if str(visual_quebra.get("_estilo_queda_visual")) != "debatendo_chao" or float(visual_quebra.get("_tempo_quebra_visual")) <= 0.0:
		_falhar("A atualização do snapshot apagou uma queda que ainda estava em execução.")
		return
	visual_quebra.queue_free()

	var cauda := VisualCriatura.new()
	cauda.configurar_visual_combate(base, 1.0)
	if not cauda.executar_ataque_especial({
		"eventoId":"cauda-articulada-01",
		"parteAtaque":"cauda",
		"animacaoId":"chicotada_cauda",
		"duracaoAnimacao":0.9
	}):
		_falhar("A cauda ferida deve continuar utilizável.")
		return
	cauda._process(0.25)
	if absf(float(cauda.call("obter_impulso_cauda_visual"))) <= 0.1:
		_falhar("A cauda funcional precisa produzir uma trajetória animada.")
		return
	if float(cauda.call("_multiplicador_parte_visual", ["cauda", "tail"])) >= 1.0:
		_falhar("A cauda ferida deve ter amplitude de chicotada reduzida.")
		return
	cauda.queue_free()

	var amputada := base.duplicate(true)
	amputada["estadoAnatomicoPartes"]["cauda"]["estado"] = "amputado"
	var visual_sem_cauda := VisualCriatura.new()
	visual_sem_cauda.configurar_visual_combate(amputada, 1.0)
	if visual_sem_cauda.executar_ataque_especial({
		"eventoId":"cauda-amputada-01",
		"parteAtaque":"cauda",
		"animacaoId":"chicotada_cauda"
	}):
		_falhar("Uma criatura sem cauda não pode iniciar uma chicotada.")
		return
	if absf(float(visual_sem_cauda.call("obter_impulso_cauda_visual"))) > 0.001:
		_falhar("A cauda amputada não pode receber impulso visual.")
		return
	visual_sem_cauda.queue_free()

	# A IA prefere movimentos que usam partes intactas, sem inventar ataques.
	var ataque_mordida := {"id":"mordida","nome":"Mordida","parteNecessaria":"cabeca"}
	var ataque_cauda := {"id":"chicotada","nome":"Chicotada","parteNecessaria":"cauda"}
	var ataque_garra := {"id":"garra","nome":"Golpe de garra","parteNecessaria":"garra_dianteira"}
	var estado_adaptacao := {
		"estadoAnatomicoPartes":{
			"cabeca":{"estado":"ferido"},
			"cauda":{"estado":"amputado"},
			"garra_dianteira":{"estado":"integro"}
		}
	}
	var score_mordida := float(SistemaCombate._pontuar_ataque_adaptado(estado_adaptacao, ataque_mordida))
	var score_cauda := float(SistemaCombate._pontuar_ataque_adaptado(estado_adaptacao, ataque_cauda))
	var score_garra := float(SistemaCombate._pontuar_ataque_adaptado(estado_adaptacao, ataque_garra))
	var criatura_com_memoria := {
		"estadoAnatomicoPartes":{"cauda":{"estado":"integro"},"garra_dianteira":{"estado":"integro"}},
		"aprendizadoAnatomicoIndividual":[{"parteId":"cauda","encontros":2,"origemAprendizado":"experiencia_direta","confianca":1.0}]
	}
	var ataque_distancia := {"id":"recuo_tatico","nome":"Recuo tático","perfilTatico":"distancia"}
	var score_cauda_memorizada := SistemaCombate._pontuar_ataque_adaptado(criatura_com_memoria, ataque_cauda)
	var score_distancia_memorizada := SistemaCombate._pontuar_ataque_adaptado(criatura_com_memoria, ataque_distancia)
	if score_distancia_memorizada <= score_cauda_memorizada:
		_falhar("A experiência direta de ferimento não alterou a preferência por um estilo mais cauteloso.")
		return
	var criatura_com_heranca := {
		"estadoAnatomicoPartes":{"cauda":{"estado":"integro"}},
		"aprendizadoAnatomicoHerdado":[{"parteId":"cauda","origemAprendizado":"heranca_familiar","confianca":0.35}]
	}
	if SistemaCombate._pontuar_ataque_adaptado(criatura_com_heranca, ataque_cauda) >= 1.0:
		_falhar("A memória anatômica herdada não influenciou o estilo de combate.")
		return

	if not (score_garra > score_mordida and score_mordida > score_cauda):
		_falhar("A IA deve preferir a garra intacta, reduzir a mordida ferida e descartar a cauda amputada.")
		return

	# A abertura de emboscada precisa transportar a mesma parte e animação do mapa.
	var abertura := VisualCriatura.new()
	abertura.configurar_visual_combate(base, 1.0)
	if not abertura.executar_ataque_autonomo("emboscada", "emboscada-mordida-01", -1.0, 0.62, "cabeca", "mordida", "mordida_avanco"):
		_falhar("A abertura da emboscada deveria aceitar metadados corporais.")
		return
	if str(abertura.get("_parte_impacto_especial")) != "cabeca" or str(abertura.get("_animacao_impacto_especial")) != "mordida_avanco":
		_falhar("A transição para a arena perdeu a parte corporal ou a animação da emboscada.")
		return
	abertura.queue_free()

	var emboscada_sem_cauda := VisualCriatura.new()
	emboscada_sem_cauda.configurar_visual_combate(amputada, 1.0)
	if emboscada_sem_cauda.executar_ataque_autonomo("emboscada", "emboscada-cauda-amputada", -1.0, 0.62, "tail", "golpe_cauda", "chicotada_cauda"):
		_falhar("A transição não pode animar uma chicotada se a cauda já foi amputada.")
		return
	emboscada_sem_cauda.queue_free()
	# A perda de uma pata aracnídea não pode ocultar nem paralisar as demais.
	var aranha_dados := {
		"id":"aranha_patas_teste",
		"especieId":"aranha_teste",
		"tipoCorpo":"inseto",
		"estadoAnatomicoPartes":{
			"pata_1_esquerda":{"estado":"amputado"},
			"pata_2_esquerda":{"estado":"ferido"}
		}
	}
	var aranha := VisualCriatura.new()
	aranha.configurar_visual_combate(aranha_dados, 1.0)
	if not aranha.call("_parte_indisponivel", ["pata_1_esquerda", "perna_1_esquerda"]):
		_falhar("A pata aracnídea amputada precisa ser reconhecida como indisponível.")
		return
	if aranha.call("_parte_indisponivel", ["pata_2_esquerda", "perna_2_esquerda"]):
		_falhar("A amputação de uma pata não pode bloquear a pata vizinha.")
		return
	if aranha.call("_parte_indisponivel", ["pata_3_direita", "perna_3_direita"]):
		_falhar("As demais patas da aranha devem continuar funcionais.")
		return
	if int(aranha.call("_contar_patas_inseto_ativas", "esquerda")) != 2 or int(aranha.call("_contar_patas_inseto_ativas", "direita")) != 3:
		_falhar("A aranha precisa contabilizar os apoios restantes de cada lado.")
		return
	aranha.queue_free()
	# Quadrúpedes compensam uma pata perdida sem ocultar os outros apoios.
	var quadrupede_dados := {
		"id":"lobo_patas_teste",
		"especieId":"lobo_teste",
		"tipoCorpo":"quadrupede",
		"estadoAnatomicoPartes":{
			"perna_dianteira_esquerda":{"estado":"amputado"},
			"perna_traseira_direita":{"estado":"ferido"}
		}
	}
	var quadrupede := VisualCriatura.new()
	quadrupede.configurar_visual_combate(quadrupede_dados, 1.0)
	if not quadrupede.call("_membro_quadrupede_indisponivel", "dianteira", "esquerda"):
		_falhar("A pata dianteira esquerda amputada precisa desaparecer.")
		return
	if quadrupede.call("_membro_quadrupede_indisponivel", "dianteira", "direita"):
		_falhar("A amputação dianteira esquerda não pode remover a pata dianteira direita.")
		return
	if quadrupede.call("_membro_quadrupede_indisponivel", "traseira", "esquerda"):
		_falhar("A amputação dianteira não pode remover a pata traseira esquerda.")
		return
	if float(quadrupede.call("_obter_desvio_apoio_quadrupede")) <= 0.0:
		_falhar("O tronco deve deslocar o apoio para o lado direito preservado.")
		return
	quadrupede.queue_free()
	# Máquina aérea: saída da arena, retorno elemental e limite real de alcance.
	var voo = SistemaVoo
	var dragao_voador := {"tipoCorpo":"alado","podeVoar":true,"vida":120,"vidaMaxima":120,"estadoAnatomicoPartes":{}}
	var estado_voo: Dictionary = voo.criar_estado(dragao_voador)
	estado_voo = voo.transicionar(estado_voo, "decolar")
	estado_voo = voo.transicionar(estado_voo, "sumir")
	if str(estado_voo.get("estadoVoo", "")) != voo.FORA_DA_ARENA:
		_falhar("A criatura deve poder sair da arena durante o voo.")
		return
	if voo.pode_ser_atingida_por_acao(estado_voo, "ataque"):
		_falhar("Ataque físico corpo a corpo não pode atingir criatura fora da arena.")
		return
	if not voo.pode_ser_atingida_por_acao(estado_voo, "magia"):
		_falhar("Magia à distância deve continuar podendo alcançar criatura aérea.")
		return
	if not voo.pode_ser_atingida_por_acao(estado_voo, "defender"):
		_falhar("O voo inimigo não pode bloquear ações defensivas do jogador.")
		return
	if not voo.pode_ser_atingida_por_acao(estado_voo, "habilidade", {"categoria":"fisica","alcance":"distancia"}):
		_falhar("Habilidade física explicitamente de longo alcance deve alcançar alvo aéreo.")
		return
	estado_voo = voo.transicionar(estado_voo, "retornar", "fogo")
	if str(estado_voo.get("ataqueAereoPendente", "")) != "rajada_fogo":
		_falhar("Dragão de fogo deve retornar com ataque de chamas.")
		return
	# A IA não repete voo em sequência: respeita cadência, espécie e integridade das asas.
	var dragao_tatico := {"tipoCorpo":"alado","podeVoar":true,"especieId":"dragao_cinzento","temperamento":"territorial","vida":100,"vidaMaxima":100,"estadoVoo":voo.SOLO,"turnoAereo":4,"estadoAnatomicoPartes":{"asa_esquerda":{"estado":"integro"},"asa_direita":{"estado":"integro"}}}
	var perfil_dragao := voo.obter_perfil_voo({"especieId":"dragao_cinzento","tipoCorpo":"alado","elemento":"fogo"})
	var perfil_ave := voo.obter_perfil_voo({"especieId":"ave_predadora","tipoCorpo":"ave"})
	var perfil_planador := voo.obter_perfil_voo({"especieId":"planador_arcano","tipoCorpo":"planador"})
	var perfil_voo_colossal := voo.obter_perfil_voo({"especieId":"roc_antigo","tipoCorpo":"alado","porte":"colossal"})
	if str(perfil_dragao.get("ataque", "")) != "rajada_fogo" or str(perfil_ave.get("ataque", "")) != "rasante_ave" or str(perfil_planador.get("ataque", "")) != "mergulho_planador" or str(perfil_voo_colossal.get("ataque", "")) != "impacto_descendente":
		_falhar("Dragões, aves, planadores e alados colossais precisam de assinaturas de ataque diferentes.")
		return
	var perfil_dragao_sem_fogo := voo.obter_perfil_voo({"especieId":"dragao_cinzento","tipoCorpo":"alado","elemento":"gelo"})
	if str(perfil_dragao_sem_fogo.get("ataque", "")) != "mergulho_dragao":
		_falhar("Dragão sem elemento ígneo não pode receber rajada de fogo automaticamente.")
		return
	if VisualCriatura.obter_familia_visual_dados({"especieId":"wyvern_ancestral","tipoCorpo":"alado"}) != "reptil" or VisualCriatura.obter_familia_visual_dados({"especieId":"planador_arcano","tipoCorpo":"planador"}) != "ave":
		_falhar("Wyverns precisam de anatomia reptiliana com asas e planadores de silhueta alada.")
		return
	if voo.decidir_comportamento(dragao_tatico) != "decolar":
		_falhar("Dragão territorial com asas intactas deve escolher decolar na janela tática.")
		return
	dragao_tatico["estadoAnatomicoPartes"]["asa_esquerda"]["estado"] = "amputado"
	dragao_tatico["turnoAereo"] = 4
	if voo.decidir_comportamento(dragao_tatico) == "decolar":
		_falhar("Criatura com asa amputada não pode iniciar voo controlado.")
		return
	# Exercita a mesma decisão chamada pelo processamento real da resposta inimiga.
	var inimigo_ia := {
		"id":"dragao_ia_teste","nome":"Dragão de teste","tipoCorpo":"alado","podeVoar":true,
		"especieId":"dragao_ia_teste","temperamento":"territorial","elemento":"fogo",
		"vida":100,"vidaMaxima":100,"ataque":10,"poderMagico":0,"mana":0,"agilidade":5,
		"estadoVoo":voo.SOLO,"altitudeCombate":0.0,"turnoAereo":3,"turnoAtaqueEspecial":0,
		"estadoAnatomicoPartes":{"asa_esquerda":{"estado":"integro"},"asa_direita":{"estado":"integro"}},
		"padroesAtaque":[]
	}
	var historico_ia: Array = []
	inimigo_ia["turnoAereo"] = 3
	var manobra_decolagem: Dictionary = SistemaCombate._obter_ataque_especial_para_impacto(inimigo_ia, historico_ia)
	if str(manobra_decolagem.get("acaoAerea", "")) != "decolar" or str(inimigo_ia.get("estadoVoo", "")) != voo.DECOLANDO:
		_falhar("O processamento de combate precisa executar a decolagem escolhida pela IA.")
		return
	var manobra_saida: Dictionary = SistemaCombate._obter_ataque_especial_para_impacto(inimigo_ia, historico_ia)
	if str(manobra_saida.get("acaoAerea", "")) != "sumir" or str(inimigo_ia.get("estadoVoo", "")) != voo.FORA_DA_ARENA:
		_falhar("A criatura deve sair do campo de visão após ganhar altitude.")
		return
	var manobra_retorno: Dictionary = SistemaCombate._obter_ataque_especial_para_impacto(inimigo_ia, historico_ia)
	if not bool(manobra_retorno.get("preparando", false)) or not bool(manobra_retorno.get("ataqueAereo", false)) or str(manobra_retorno.get("id", "")) != "rajada_fogo":
		_falhar("O dragão deve anunciar uma rajada de fogo ao retornar.")
		return
	inimigo_ia["ataqueEspecialPreparando"] = manobra_retorno.duplicate(true)
	var impacto_retorno: Dictionary = SistemaCombate._obter_ataque_especial_para_impacto(inimigo_ia, historico_ia)
	if not bool(impacto_retorno.get("ataqueAereo", false)) or str(inimigo_ia.get("estadoVoo", "")) != voo.SOLO:
		_falhar("O ataque anunciado deve executar o rasante e devolver a criatura à arena.")
		return
	var em_voo := {"tipoCorpo":"alado","podeVoar":true,"estadoVoo":voo.FORA_DA_ARENA,"elemento":"fogo"}
	if voo.decidir_comportamento(em_voo) != "retornar":
		_falhar("Criatura fora da arena deve priorizar o retorno.")
		return
	var asa_ferida := {
		"vida":120,"vidaMaxima":120,"estadoVoo":voo.RETORNANDO,
		"estadoAnatomicoPartes":{"asa_esquerda":{"estado":"ferido"}}
	}
	asa_ferida["turnoAereo"] = 4
	if not voo.deve_falhar_voo(asa_ferida):
		_falhar("Asa ferida deve poder ceder durante uma manobra aérea.")
		return
	var asas_intactas := {"estadoVoo":voo.RETORNANDO,"turnoAereo":4,"estadoAnatomicoPartes":{"asa_esquerda":{"estado":"integro"},"asa_direita":{"estado":"integro"}}}
	if voo.deve_falhar_voo(asas_intactas):
		_falhar("Asas intactas não podem provocar queda espontânea.")
		return
	var queda: Dictionary = voo.aplicar_falha_aerea(asa_ferida, 0.85)
	if str(queda.get("estadoVoo", "")) != voo.ATORDOADO or int(queda.get("vida", 120)) >= 120 or int(queda.get("turnosAtordoado", 0)) != 1:
		_falhar("Asa ferida durante voo deve provocar queda, dano e atordoamento.")
		return
	var queda_dragao := voo.aplicar_falha_aerea({"perfilVoo":"dragao","tipoCorpo":"alado","vida":120,"vidaMaxima":120,"estadoVoo":voo.RETORNANDO,"estadoAnatomicoPartes":{"asa_esquerda":{"estado":"ferido"}}}, 0.9)
	var queda_ave := voo.aplicar_falha_aerea({"perfilVoo":"ave","tipoCorpo":"ave","vida":120,"vidaMaxima":120,"estadoVoo":voo.RETORNANDO,"estadoAnatomicoPartes":{"asa_esquerda":{"estado":"ferido"}}}, 0.7)
	var queda_planador := voo.aplicar_falha_aerea({"perfilVoo":"planador","tipoCorpo":"planador","vida":120,"vidaMaxima":120,"estadoVoo":voo.RETORNANDO,"estadoAnatomicoPartes":{"asa_esquerda":{"estado":"ferido"}}}, 0.5)
	var queda_colossal := voo.aplicar_falha_aerea({"perfilVoo":"colossal","tipoCorpo":"alado","porte":"colossal","vida":120,"vidaMaxima":120,"estadoVoo":voo.RETORNANDO,"estadoAnatomicoPartes":{"asa_esquerda":{"estado":"ferido"}}}, 0.9)
	var visual_queda_dragao: Dictionary = queda_dragao.get("quedaVisual", {})
	var visual_queda_ave: Dictionary = queda_ave.get("quedaVisual", {})
	var visual_queda_planador: Dictionary = queda_planador.get("quedaVisual", {})
	var visual_queda_colossal: Dictionary = queda_colossal.get("quedaVisual", {})
	var estilos_queda := [str(visual_queda_dragao.get("estilo", "")), str(visual_queda_ave.get("estilo", "")), str(visual_queda_planador.get("estilo", "")), str(visual_queda_colossal.get("estilo", ""))]
	if estilos_queda != ["queda_lateral", "pouso_forcado", "planeio_emergencial", "impacto_terreno"]:
		_falhar("Cada perfil aéreo precisa de uma reação de queda própria, sem animação genérica.")
		return
	if not bool(visual_queda_colossal.get("ondaImpacto", false)) or not bool(visual_queda_dragao.get("impactoCenario", false)):
		_falhar("Quedas de criaturas pesadas precisam registrar impacto ambiental quando a altura justifica.") 
		return
	# Verifica o mesmo estado aéreo no ator compartilhado e na composição da arena.
	var palco_voo := PalcoCombate.new()
	palco_voo.size = Vector2(480, 240)
	root.add_child(palco_voo)
	await process_frame
	var dragao_fora := {
		"id":"dragao_visual_voo","especieId":"dragao","nome":"Dragão visual","vida":100,"vidaMaxima":100,
		"tipoCorpo":"alado","podeVoar":true,"estadoVoo":voo.FORA_DA_ARENA,
		"altitudeCombate":1.0,"estadoAnatomicoPartes":{}
	}
	palco_voo.configurar_grupo({"nome":"Herói"}, [dragao_fora])
	var ator_voo: Node2D = palco_voo._visuais_criaturas_compartilhados.get("dragao_visual_voo")
	if not is_instance_valid(ator_voo) or ator_voo.visible:
		_falhar("Criatura fora da arena não pode continuar desenhada como alvo visível.")
		return
	if str(ator_voo.get("_perfil_voo_visual")) != "dragao":
		_falhar("O ator compartilhado deve reconhecer o perfil de dragão para articular suas asas.")
		return
	dragao_fora["estadoVoo"] = voo.ATORDOADO
	dragao_fora["quedaVisual"] = queda_dragao.get("quedaVisual", {}).duplicate(true)
	palco_voo.configurar_grupo({"nome":"Herói"}, [dragao_fora])
	if str(ator_voo.get("_estilo_queda_visual")) != "queda_lateral" or not bool(ator_voo.get("_queda_impacto_cenario")):
		_falhar("A queda confirmada pelo servidor deve chegar ao ator visual com a reação lateral e o impacto.")
		return
	dragao_fora["estadoVoo"] = voo.FORA_DA_ARENA
	dragao_fora["quedaVisual"] = {}
	dragao_fora["estadoVoo"] = voo.RETORNANDO
	palco_voo.configurar_grupo({"nome":"Herói"}, [dragao_fora])
	if not ator_voo.visible or not is_equal_approx(float(ator_voo.get("_altitude_voo_visual")), 1.0):
		_falhar("O retorno deve reaparecer em altitude e manter a sombra no chão.")
		return
	palco_voo.registrar_ataques_especiais_executados([{
		"origemId":"dragao_visual_voo","eventoId":"dragao-fogo-visual-01",
		"ataqueId":"rajada_fogo","ataqueAereo":true,"parteAtaque":"asas",
		"estadoVooVisual":voo.MERGULHANDO,"altitudeVisual":0.25,
		"animacaoId":"retorno_fogo_aereo"
	}])
	if palco_voo._efeitos_aereos_visuais.size() != 1 or str(palco_voo._efeitos_aereos_visuais[0].get("tipo", "")) != "fogo":
		_falhar("O evento aéreo confirmado precisa gerar o efeito visual de fogo na arena.")
		return
	if str(ator_voo.get("_estado_voo_visual")) != voo.MERGULHANDO or not is_equal_approx(float(ator_voo.get("_altitude_voo_visual")), 0.25):
		_falhar("O impacto aéreo deve animar o corpo ainda em mergulho, mesmo após a resolução mecânica.")
		return
	palco_voo.queue_free()
	# A locomoção também muda: ferimento unilateral favorece flanqueio; duas pernas perdidas forçam recuo.
	var jogador_pos := Vector2(200.0, 100.0)
	var monstro_pos := Vector2(100.0, 100.0)
	var uma_perna := {
		"estadoAnatomicoPartes":{"perna_esquerda":{"estado":"amputado"}}
	}
	var decisao_flanco: Dictionary = SistemaComportamento.ajustar_alvo_por_lesao(uma_perna, monstro_pos, jogador_pos, true)
	if str(decisao_flanco.get("estado", "")) != "flanqueando_ferido" or Vector2(decisao_flanco.get("alvo", Vector2.ZERO)).distance_to(jogador_pos) < 25.0:
		_falhar("Uma criatura com uma perna perdida deve buscar um flanco, sem avançar frontalmente.")
		return
	var duas_pernas := {
		"estadoAnatomicoPartes":{
			"perna_esquerda":{"estado":"amputado"},
			"perna_direita":{"estado":"destruido"}
		}
	}
	var decisao_recuo: Dictionary = SistemaComportamento.ajustar_alvo_por_lesao(duas_pernas, monstro_pos, jogador_pos, true)
	if str(decisao_recuo.get("estado", "")) != "recuando_ferido" or Vector2(decisao_recuo.get("alvo", Vector2.ZERO)).distance_to(monstro_pos) <= 1.0:
		_falhar("Uma criatura sem dois apoios deve recuar para preservar a própria sobrevivência.")
		return
	var dragao_asa := {
		"especieId":"dragao","tipoCorpo":"dragao_alado",
		"estadoAnatomicoPartes":{"asa_esquerda":{"estado":"ferido"}}
	}
	var decisao_lado: Dictionary = SistemaComportamento.ajustar_alvo_por_lesao(dragao_asa, monstro_pos, jogador_pos, true)
	if str(decisao_lado.get("estado", "")) != "protegendo_ferimento":
		_falhar("Um dragão com asa ferida deve reposicionar-se para proteger o lado comprometido.")
		return
	# A marcha visual denuncia o lado lesionado e perde ritmo conforme os apoios desaparecem.
	var ator_marcha := VisualCriatura.new()
	ator_marcha.configurar({
		"id":"fera_marcha_teste","especieId":"fera","tipoCorpo":"quadrupede",
		"estadoAnatomicoPartes":{"perna_traseira_esquerda":{"estado":"ferido"}}
	})
	var marcha_ferida: Dictionary = ator_marcha.call("_obter_perfil_locomocao_visual")
	if float(marcha_ferida.get("frequencia", 9.0)) >= 9.0 or float(marcha_ferida.get("mancar", 0.0)) <= 0.0 or str(marcha_ferida.get("ladoFerido", "")) != "esquerdo":
		_falhar("A marcha deve desacelerar e mancar do lado da perna ferida.")
		return
	ator_marcha.configurar({
		"id":"fera_marcha_teste","especieId":"fera","tipoCorpo":"quadrupede",
		"comportamento":"recuando_ferido",
		"estadoAnatomicoPartes":{
			"perna_traseira_esquerda":{"estado":"amputado"},
			"perna_dianteira_direita":{"estado":"destruido"}
		}
	})
	var marcha_grave: Dictionary = ator_marcha.call("_obter_perfil_locomocao_visual")
	if float(marcha_grave.get("frequencia", 9.0)) >= float(marcha_ferida.get("frequencia", 9.0)) or int(marcha_grave.get("pernasInutilizadas", 0)) != 2:
		_falhar("Perder dois apoios deve produzir uma marcha ainda mais lenta e instável.")
		return
	ator_marcha.free()
	# Colossais têm mais massa: aceleram, freiam e giram com resposta mais lenta.
	var ator_leve := VisualCriatura.new()
	ator_leve.configurar({"id":"fera_leve","especieId":"fera","porte":"pequeno"})
	var perfil_leve: Dictionary = ator_leve.call("_obter_perfil_inercia_visual")
	var ator_colossal := VisualCriatura.new()
	ator_colossal.configurar({"id":"colosso_teste","especieId":"golem","porte":"colossal"})
	var perfil_massa_colossal: Dictionary = ator_colossal.call("_obter_perfil_inercia_visual")
	if float(perfil_massa_colossal.get("massa", 0.0)) <= float(perfil_leve.get("massa", 0.0)) or float(perfil_massa_colossal.get("aceleracao", 999.0)) >= float(perfil_leve.get("aceleracao", 0.0)) or float(perfil_massa_colossal.get("frenagem", 999.0)) >= float(perfil_leve.get("frenagem", 0.0)) or float(perfil_massa_colossal.get("tempoResposta", 0.0)) <= float(perfil_leve.get("tempoResposta", 0.0)):
		_falhar("Criaturas colossais precisam de mais inércia e menor resposta de aceleração/frenagem.")
		return
	ator_colossal.set("_impulso_arranque_visual", 0.82)
	ator_colossal.set("_forca_frenagem_visual", 0.64)
	ator_colossal.set("_inclinacao_curva_visual", -0.55)
	var postura_colossal: Dictionary = ator_colossal.call("_obter_perfil_postura_inercial_visual")
	if not is_equal_approx(float(postura_colossal.get("arranque", 0.0)), 0.82) or not is_equal_approx(float(postura_colossal.get("frenagem", 0.0)), 0.64) or not is_equal_approx(float(postura_colossal.get("curva", 0.0)), -0.55):
		_falhar("A postura visual deve expor os impulsos de arrancada, frenagem e curva para a animação corporal.")
		return
	var ator_gelo := VisualCriatura.new()
	ator_gelo.configurar({"id":"fera_gelo","especieId":"fera","bioma":"glacial"})
	var perfil_gelo: Dictionary = ator_gelo.call("_obter_perfil_terreno_visual")
	var ator_lama := VisualCriatura.new()
	ator_lama.configurar({"id":"fera_lama","especieId":"fera","habitat":"pantano_lamacento"})
	var perfil_lama: Dictionary = ator_lama.call("_obter_perfil_terreno_visual")
	var ator_rocha := VisualCriatura.new()
	ator_rocha.configurar({"id":"fera_rocha","especieId":"fera","bioma":"montanha_pedregosa"})
	var perfil_rocha: Dictionary = ator_rocha.call("_obter_perfil_terreno_visual")
	var marcha_gelo: Dictionary = ator_gelo.call("_obter_perfil_locomocao_visual")
	var marcha_rocha: Dictionary = ator_rocha.call("_obter_perfil_locomocao_visual")
	if float(perfil_gelo.get("atrito", 1.0)) >= float(perfil_rocha.get("atrito", 1.0)) or float(perfil_lama.get("maciez", 0.0)) <= 0.0 or float(perfil_rocha.get("irregularidade", 0.0)) <= float(perfil_lama.get("irregularidade", 0.0)) or float(marcha_gelo.get("frequencia", 9.0)) >= float(marcha_rocha.get("frequencia", 0.0)):
		_falhar("Gelo deve reduzir aderência, lama deve absorver impacto e terreno rochoso deve alterar a passada.")
		return
	ator_gelo.free()
	ator_lama.free()
	ator_rocha.free()
	ator_leve.free()
	ator_colossal.free()
	# Rastros preservam a identidade anatômica: serpentes não recebem patas, aves deixam dedos e aracnídeos vários apoios.
	var rastro_dragao := VisualCriatura.obter_forma_rastro_visual_dados({"especieId":"dragao_ancestral","tipoCorpo":"reptil"})
	var rastro_ave := VisualCriatura.obter_forma_rastro_visual_dados({"especieId":"harpia","tipoCorpo":"ave"})
	var rastro_aracnideo := VisualCriatura.obter_forma_rastro_visual_dados({"especieId":"aranha_gigante","tipoCorpo":"aracnideo"})
	var rastro_serpente := VisualCriatura.obter_forma_rastro_visual_dados({"especieId":"serpente_fantasma","tipoCorpo":"serpente"})
	if [rastro_dragao, rastro_ave, rastro_aracnideo, rastro_serpente] != ["garra", "ave", "aracnideo", "serpente"]:
		_falhar("Dragões, aves, aracnídeos e serpentes precisam gerar rastros anatômicos distintos.")
		return
	# As pegadas consultam a anatomia persistida: amputação, ferida e espécie alteram a marca.
	var rastro_pata_perdida := VisualCriatura.obter_detalhes_rastro_visual_dados({
		"especieId":"lobo_teste","tipoCorpo":"quadrupede",
		"estadoAnatomicoPartes":{"perna_dianteira_esquerda":{"estado":"amputado"}}
	}, "esquerda")
	var rastro_pata_ferida := VisualCriatura.obter_detalhes_rastro_visual_dados({
		"especieId":"lobo_teste","tipoCorpo":"quadrupede",
		"estadoAnatomicoPartes":{"perna_traseira_direita":{"estado":"ferido"}}
	}, "direita")
	if str(rastro_pata_perdida.get("forma", "")) != "pata" or int(rastro_pata_perdida.get("apoios_ausentes", 0)) != 1:
		_falhar("Uma única pata amputada não pode apagar os demais apoios do mesmo lado.")
		return
	var rastro_lado_sem_apoio := VisualCriatura.obter_detalhes_rastro_visual_dados({
		"especieId":"lobo_teste","tipoCorpo":"quadrupede",
		"estadoAnatomicoPartes":{
			"perna_dianteira_esquerda":{"estado":"amputado"},
			"perna_traseira_esquerda":{"estado":"amputado"}
		}
	}, "esquerda")
	if str(rastro_lado_sem_apoio.get("forma", "")) != "arrasto":
		_falhar("Quando todos os apoios identificados de um lado são perdidos, deve surgir o sulco de arrasto.")
		return
	if str(rastro_pata_ferida.get("forma", "")) != "pata" or float(rastro_pata_ferida.get("irregularidade", 0.0)) <= 0.0:
		_falhar("A pata ferida deve manter uma marca irregular sem desaparecer.")
		return
	var rastro_dragao_ferido := VisualCriatura.obter_detalhes_rastro_visual_dados({
		"especieId":"dragao_ancestral","tipoCorpo":"reptil",
		"estadoAnatomicoPartes":{"garra_dianteira_esquerda":{"estado":"quebrado"}}
	}, "esquerda")
	if str(rastro_dragao_ferido.get("forma", "")) != "garra_danificada":
		_falhar("Garras quebradas do dragão devem alterar os sulcos deixados no chão.")
		return
	var rastro_serpente_ferida := VisualCriatura.obter_detalhes_rastro_visual_dados({
		"especieId":"serpente_fantasma","tipoCorpo":"serpente",
		"estadoAnatomicoPartes":{"escamas_dorso":{"estado":"ferido"}}
	}, "esquerda")
	if str(rastro_serpente_ferida.get("forma", "")) != "serpente" or float(rastro_serpente_ferida.get("irregularidade", 0.0)) < 0.7:
		_falhar("Serpente ferida deve manter a trilha contínua, mas irregular.")
		return
	var rastro_aracnideo_amputado := VisualCriatura.obter_detalhes_rastro_visual_dados({
		"especieId":"aranha_gigante","tipoCorpo":"aracnideo",
		"estadoAnatomicoPartes":{"pata_1_esquerda":{"estado":"amputado"}}
	}, "esquerda")
	if str(rastro_aracnideo_amputado.get("forma", "")) != "aracnideo" or int(rastro_aracnideo_amputado.get("apoios_ausentes", 0)) != 1:
		_falhar("Uma aranha deve reduzir os pontos de contato sem apagar as outras patas.") 
		return
	# A criatura aprende padrões defensivos recentes e escolhe apenas contra-ataques declarados.
	var memoria_tatica := {"id":"predador_tatico","memoriaTaticaJogador":{"acoesRecentes":["esquivar","esquivar","ataque"]}}
	var golpe_area := {"id":"varredura_lateral","perfilTatico":"area"}
	var golpe_preciso := {"id":"mordida_precisa","perfilTatico":"precisao"}
	if float(SistemaCombate._obter_bonus_tatico_ataque(memoria_tatica, golpe_area)) <= 0.0 or float(SistemaCombate._obter_bonus_tatico_ataque(memoria_tatica, golpe_preciso)) != 0.0:
		_falhar("Uma criatura deve favorecer ataques de área quando o jogador repete esquivas, sem alterar golpes sem contra-perfil.")
		return
	memoria_tatica = {"memoriaTaticaJogador":{"acoesRecentes":["defender","defender","ataque"]}}
	var golpe_quebra_guarda := {"id":"impacto_pesado","perfilTatico":"quebra_guarda"}
	if float(SistemaCombate._obter_bonus_tatico_ataque(memoria_tatica, golpe_quebra_guarda)) <= 0.0:
		_falhar("A defesa repetida deve incentivar golpes declarados para quebrar guarda.")
		return
	var personalidade_agressiva := {"personalidadeIndividual":{"agressividade":1.25},"vida":90,"vidaMaxima":100}
	var perfil_investida := {"id":"investida","perfilTatico":"investida"}
	var perfil_recuo := {"id":"recuo","perfilTatico":"distancia"}
	if float(SistemaCombate._obter_bonus_temperamento_ataque(personalidade_agressiva, perfil_investida)) <= float(SistemaCombate._obter_bonus_temperamento_ataque(personalidade_agressiva, perfil_recuo)):
		_falhar("Temperamento agressivo não favoreceu uma investida declarada.")
		return
	var criatura_prudente_ferida := {"personalidadeIndividual":{"prudencia":1.25},"vida":35,"vidaMaxima":100}
	if float(SistemaCombate._obter_bonus_temperamento_ataque(criatura_prudente_ferida, perfil_recuo)) <= 0.0:
		_falhar("Criatura prudente e ferida não favoreceu manter distância.")
		return
	var criatura_corajosa := {"personalidadeIndividual":{"coragem":1.25},"vida":80,"vidaMaxima":100}
	if float(SistemaCombate._obter_bonus_temperamento_ataque(criatura_corajosa, perfil_investida)) <= 0.0:
		_falhar("Criatura corajosa e saudável não favoreceu confronto direto.")
		return
	var criatura_territorial := {"personalidadeGrupo":{"territorialidade":1.25}}
	if float(SistemaCombate._obter_bonus_temperamento_ataque(criatura_territorial, {"perfilTatico":"defesa_territorial"})) <= 0.0:
		_falhar("Personalidade territorial do grupo não influenciou a defesa do território.")
		return
	var registro_tendencia := {"id":"predador_memoria"}
	for acao_teste in ["esquivar","ataque","defender","magia","habilidade","esquivar","defender","ataque"]:
		SistemaCombate.registrar_tendencia_jogador(registro_tendencia, acao_teste)
	var acoes_memorizadas: Array = registro_tendencia.get("memoriaTaticaJogador", {}).get("acoesRecentes", [])
	if acoes_memorizadas.size() != 6 or str(acoes_memorizadas[-1]) != "ataque":
		_falhar("A memória tática precisa manter somente as seis ações mais recentes do encontro.")
		return

	print("ANIMACOES_CORPORAIS_OK: anatomia, apoio, voo, quedas, tática, marcha, inércia, postura, terreno e rastros anatômicos.")

	quit(0)

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
