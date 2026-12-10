extends SceneTree
const Movimento = preload("res://scripts/sistema_movimento_grupos.gd")

func _initialize() -> void:
	var grupo := {
		"territorio":{"centro":{"x":300.0,"y":240.0},"raio":90.0},
		"liderAtual":{"individuoId":"grupo_ind_1"},
		"individuos":[
			{"individuoId":"grupo_ind_1","vivo":true,"posicaoMundo":{"x":300.0,"y":240.0}},
			{"individuoId":"grupo_ind_2","vivo":true,"posicaoMundo":{"x":375.0,"y":240.0}},
			{"individuoId":"grupo_ind_3","vivo":false,"posicaoMundo":{"x":300.0,"y":240.0}}
		]
	}
	var resultado := Movimento.avancar(grupo, 1.0, 12345)
	if not bool(resultado.get("ok", false)):
		_falhar("Não avançou o movimento do grupo."); return
	var atualizado: Dictionary = resultado["grupo"]
	var vivos := 0
	var lider_marcado := false
	for individuo in atualizado["individuos"]:
		if not bool(individuo.get("vivo", true)):
			continue
		vivos += 1
		var p: Dictionary = individuo["posicaoMundo"]
		if not Movimento.posicao_dentro_do_territorio(atualizado, Vector2(float(p.x), float(p.y))):
			_falhar("Um indivíduo saiu do território."); return
		if str(individuo["individuoId"]) == "grupo_ind_1":
			lider_marcado = str(individuo.get("estadoMundo", "")) == "protegendo_grupo"
	if vivos != 2 or not lider_marcado:
		_falhar("Liderança ou estado de vida foi alterado incorretamente."); return
	if bool(Movimento.avancar(grupo, 6.0, 12345).get("ok", false)):
		_falhar("Aceitou intervalo excessivo."); return
	var offline_a := Movimento.avancar_offline(grupo, 3.0 * 86400.0, 98765)
	var offline_b := Movimento.avancar_offline(grupo, 3.0 * 86400.0, 98765)
	if not bool(offline_a.get("ok", false)) or int(offline_a.get("passos", 0)) != 24:
		_falhar("Não recuperou três dias offline com quantidade limitada de passos."); return
	if offline_a.get("grupo", {}).get("individuos", []) != offline_b.get("grupo", {}).get("individuos", []):
		_falhar("Recuperação offline não foi determinística."); return
	for membro_offline in offline_a.get("grupo", {}).get("individuos", []):
		if not bool(membro_offline.get("vivo", true)):
			continue
		var p_offline: Dictionary = membro_offline.get("posicaoMundo", {})
		if not Movimento.posicao_dentro_do_territorio(offline_a["grupo"], Vector2(float(p_offline.get("x", -1.0)), float(p_offline.get("y", -1.0)))):
			_falhar("Recuperação offline colocou indivíduo fora do território."); return
	if bool(Movimento.avancar_offline(grupo, 31.0 * 86400.0, 98765).get("ok", false)):
		_falhar("Aceitou recuperação offline acima do limite de 30 dias."); return
	var grupo_cacador := {
		"territorio":{"centro":{"x":300.0,"y":240.0},"raio":90.0},
		"liderAtual":{"individuoId":"cacador_1"},
		"individuos":[
			{"individuoId":"cacador_1","vivo":true,"posicaoMundo":{"x":300.0,"y":240.0},"cacaJogador":{"estado":"perseguindo","posicaoAlvo":{"x":360.0,"y":240.0},"expiraUnix":int(Time.get_unix_time_from_system()) + 30,"velocidade":30.0}},
			{"individuoId":"cacador_2","vivo":true,"posicaoMundo":{"x":305.0,"y":245.0}}
		]
	}
	var cacada := Movimento.avancar(grupo_cacador, 1.0, 4321)
	var cacador: Dictionary = cacada.get("grupo", {}).get("individuos", [])[0]
	var posicao_cacador: Dictionary = cacador.get("posicaoMundo", {})
	if str(cacador.get("estadoMundo", "")) != "perseguindo_jogador" or float(posicao_cacador.get("x", 0.0)) < 329.0 or float(posicao_cacador.get("x", 0.0)) >= 360.0:
		_falhar("O movimento do indivíduo não seguiu o alvo do jogador."); return
	if not Movimento.posicao_dentro_do_territorio(cacada.get("grupo", {}), Vector2(float(posicao_cacador.get("x", -1.0)), float(posicao_cacador.get("y", -1.0)))):
		_falhar("A perseguição permitiu que a criatura saísse do território."); return
	var grupo_recuo := {
		"territorio":{"centro":{"x":300.0,"y":240.0},"raio":90.0},
		"liderAtual":{"individuoId":"traumatizado"},
		"individuos":[{"individuoId":"traumatizado","vivo":true,"posicaoMundo":{"x":300.0,"y":240.0},"cacaJogador":{"estado":"recuando","posicaoAlvo":{"x":360.0,"y":240.0},"severidadeTrauma":3,"expiraUnix":int(Time.get_unix_time_from_system()) + 30}}]
	}
	var movimento_recuo := Movimento.avancar(grupo_recuo, 1.0, 4321)
	var individuo_recuando: Dictionary = movimento_recuo.get("grupo", {}).get("individuos", [])[0]
	var posicao_recuando: Dictionary = individuo_recuando.get("posicaoMundo", {})
	if str(individuo_recuando.get("estadoMundo", "")) != "evitando_ameaca_memorizada" or float(posicao_recuando.get("x", 300.0)) >= 300.0:
		_falhar("A criatura não recuou fisicamente do jogador que reconheceu como ameaça traumática."); return
	var grupo_local_trauma := {
		"territorio":{"centro":{"x":300.0,"y":240.0},"raio":90.0},
		"liderAtual":{"individuoId":"protetor"},
		"individuos":[
			{"individuoId":"evitador","vivo":true,"posicaoMundo":{"x":320.0,"y":240.0},"memoriasTraumaExploracao":[{"expiraUnix":int(Time.get_unix_time_from_system()) + 3600,"centroEvitacao":{"x":300.0,"y":240.0},"raioEvitacao":180.0}]},
			{"individuoId":"protetor","vivo":true,"faseVida":"adulto","posicaoMundo":{"x":330.0,"y":240.0},"personalidadeIndividual":{"protecaoSocial":1.2}}
		]
	}
	var evitacao_local := Movimento.avancar(grupo_local_trauma, 1.0, 4321)
	var individuo_evitando: Dictionary = evitacao_local.get("grupo", {}).get("individuos", [])[0]
	var posicao_evitando: Dictionary = individuo_evitando.get("posicaoMundo", {})
	var individuo_protetor: Dictionary = evitacao_local.get("grupo", {}).get("individuos", [])[1]
	var posicao_protetor: Dictionary = individuo_protetor.get("posicaoMundo", {})
	if str(individuo_evitando.get("estadoMundo", "")) != "evitando_local_traumatico_com_protetor" or float(posicao_evitando.get("x", 320.0)) <= 320.0:
		_falhar("A criatura não evitou o local traumático enquanto buscava proteção do grupo."); return
	if Vector2(float(posicao_evitando.get("x", 0.0)), float(posicao_evitando.get("y", 0.0))).distance_to(Vector2(float(posicao_protetor.get("x", 0.0)), float(posicao_protetor.get("y", 0.0)))) > 40.0:
		_falhar("A criatura traumatizada se afastou do local, mas também se isolou do adulto protetor."); return
	var grupo_caca_expirada := grupo_cacador.duplicate(true)
	grupo_caca_expirada["individuos"][0]["cacaJogador"]["expiraUnix"] = 1
	var caca_expirada := Movimento.avancar(grupo_caca_expirada, 1.0, 4321)
	var individuo_expirado: Dictionary = caca_expirada.get("grupo", {}).get("individuos", [])[0]
	if individuo_expirado.has("cacaJogador") or str(individuo_expirado.get("estadoMundo", "")) == "perseguindo_jogador":
		_falhar("A perseguição continuou após a expiração do alvo."); return
	var grupo_emboscada := grupo_cacador.duplicate(true)
	grupo_emboscada["individuos"][0]["cacaJogador"]["estado"] = "emboscando"
	var emboscada := Movimento.avancar(grupo_emboscada, 1.0, 4321)
	var individuo_emboscada: Dictionary = emboscada.get("grupo", {}).get("individuos", [])[0]
	var posicao_emboscada: Dictionary = individuo_emboscada.get("posicaoMundo", {})
	if str(individuo_emboscada.get("estadoMundo", "")) != "preparando_emboscada" or not is_equal_approx(float(posicao_emboscada.get("x", -1.0)), 300.0):
		_falhar("A criatura deixou o esconderijo antes da aproximação do alvo."); return
	var grupo_formacao := grupo_cacador.duplicate(true)
	grupo_formacao["formacaoTatica"] = {"tipo":"defesa","expiraUnix":int(Time.get_unix_time_from_system()) + 30,"centroAmeaca":{"x":350.0,"y":240.0},"raio":24.0}
	var defesa := Movimento.avancar(grupo_formacao, 1.0, 4321)
	var individuo_defesa: Dictionary = defesa.get("grupo", {}).get("individuos", [])[0]
	if str(individuo_defesa.get("estadoMundo", "")) != "protegendo_formacao":
		_falhar("A perseguição sobrescreveu uma formação defensiva ecológica ativa."); return

	var grupo_vigilancia := {
		"territorio":{"centro":{"x":300.0,"y":240.0},"raio":90.0},
		"liderAtual":{"individuoId":"vigia"},
		"formacaoTatica":{"tipo":"defesa","expiraUnix":int(Time.get_unix_time_from_system()) + 30,"centroAmeaca":{"x":350.0,"y":240.0},"centroProtegido":{"x":340.0,"y":250.0},"individuoProtegidoId":"filhote","vigiaIndividuoId":"vigia","raio":24.0},
		"individuos":[
			{"individuoId":"vigia","vivo":true,"posicaoMundo":{"x":324.0,"y":240.0},"papelDefensivoAtual":"vigia_ameaca_memorizada"},
			{"individuoId":"filhote","vivo":true,"faseVida":"filhote","posicaoMundo":{"x":340.0,"y":250.0},"papelDefensivoAtual":"recuo_protegido"},
			{"individuoId":"guardiao","vivo":true,"posicaoMundo":{"x":300.0,"y":264.0},"papelDefensivoAtual":"guardiao_dos_vulneraveis"},
			{"individuoId":"retaguarda","vivo":true,"posicaoMundo":{"x":260.0,"y":250.0},"papelDefensivoAtual":"retaguarda"}
		]
	}
	var vigilancia := Movimento.avancar(grupo_vigilancia, 1.0, 4321)
	var membros_vigilancia: Array = vigilancia.get("grupo", {}).get("individuos", [])
	var vigia_atual: Dictionary = membros_vigilancia[0]
	var filhote_atual: Dictionary = membros_vigilancia[1]
	var guardiao_atual: Dictionary = membros_vigilancia[2]
	var posicao_vigia: Dictionary = vigia_atual.get("posicaoMundo", {})
	var posicao_filhote: Dictionary = filhote_atual.get("posicaoMundo", {})
	if not bool(vigilancia.get("ok", false)) or str(vigia_atual.get("estadoMundo", "")) != "observando_ameaca" or float(posicao_vigia.get("x", 0.0)) <= 300.0:
		_falhar("O vigia não ocupou uma posição frontal voltada à ameaça."); return
	if str(filhote_atual.get("estadoMundo", "")) != "protegido_no_centro" or not is_equal_approx(float(posicao_filhote.get("x", -1.0)), 340.0) or not is_equal_approx(float(posicao_filhote.get("y", -1.0)), 250.0):
		_falhar("O filhote não permaneceu protegido na sua posição real."); return
	if str(guardiao_atual.get("estadoMundo", "")) != "protegendo_formacao":
		_falhar("O guardião não ocupou o arco defensivo do grupo."); return
	var posicao_guardiao := Vector2(float(guardiao_atual.get("posicaoMundo", {}).get("x", -1.0)), float(guardiao_atual.get("posicaoMundo", {}).get("y", -1.0)))
	if posicao_guardiao.distance_to(Vector2(340.0, 250.0)) > 25.0:
		_falhar("O arco defensivo foi montado em torno do centro médio do grupo, não do indivíduo vulnerável."); return
	var retaguarda_atual: Dictionary = membros_vigilancia[3]
	if str(retaguarda_atual.get("estadoMundo", "")) != "protegendo_retaguarda":
		_falhar("A retaguarda não ocupou o lado oposto à ameaça."); return

	# A memória de ferimentos pode deslocar o arco de guardiões para a região vulnerável.
	var grupo_protecao_retaguarda: Dictionary = grupo_vigilancia.duplicate(true)
	grupo_protecao_retaguarda["formacaoTatica"]["prioridadeProtecaoAnatomica"] = "proteger_retaguarda"
	var defesa_retaguarda := Movimento.avancar(grupo_protecao_retaguarda, 1.0, 4321)
	var guardiao_retaguarda: Dictionary = defesa_retaguarda.get("grupo", {}).get("individuos", [])[2]
	var posicao_guardiao_retaguarda: Dictionary = guardiao_retaguarda.get("posicaoMundo", {})
	if float(posicao_guardiao_retaguarda.get("x", 0.0)) >= 340.0:
		_falhar("O arco não priorizou a retaguarda apesar da memória anatômica."); return

	# Se o vigia for incapacitado, o adulto apto mais próximo assume a função.
	var grupo_vigia_ferido: Dictionary = grupo_vigilancia.duplicate(true)
	grupo_vigia_ferido["individuos"][0]["incapacitado"] = true
	var troca_vigia := Movimento.avancar(grupo_vigia_ferido, 1.0, 2468)
	var grupo_troca_vigia: Dictionary = troca_vigia.get("grupo", {})
	var membros_troca_vigia: Array = grupo_troca_vigia.get("individuos", [])
	if not bool(troca_vigia.get("ok", false)) or str(grupo_troca_vigia.get("formacaoTatica", {}).get("vigiaIndividuoId", "")) != "guardiao":
		_falhar("A formação não substituiu o vigia incapacitado pelo adulto apto mais próximo."); return
	if str(membros_troca_vigia[2].get("estadoMundo", "")) != "observando_ameaca":
		_falhar("O substituto não assumiu a posição de observação."); return
	var posicao_vigia_incapacitado: Dictionary = membros_troca_vigia[0].get("posicaoMundo", {})
	if not is_equal_approx(float(posicao_vigia_incapacitado.get("x", -1.0)), 324.0) or not is_equal_approx(float(posicao_vigia_incapacitado.get("y", -1.0)), 240.0):
		_falhar("A IA deslocou uma criatura incapacitada durante a troca de vigia."); return

	# O protegido pode ser deslocado durante a perseguição; a defesa deve acompanhá-lo.
	var grupo_protegido_deslocado: Dictionary = vigilancia.get("grupo", {}).duplicate(true)
	grupo_protegido_deslocado["individuos"][1]["posicaoMundo"] = {"x":355.0,"y":265.0}
	var defesa_reposicionada := Movimento.avancar(grupo_protegido_deslocado, 5.0, 7654)
	if not bool(defesa_reposicionada.get("ok", false)):
		_falhar("A formação não aceitou atualizar a posição do indivíduo protegido."); return
	var grupo_reposicionado: Dictionary = defesa_reposicionada.get("grupo", {})
	var centro_reposicionado: Dictionary = grupo_reposicionado.get("formacaoTatica", {}).get("centroProtegido", {})
	if not is_equal_approx(float(centro_reposicionado.get("x", -1.0)), 355.0) or not is_equal_approx(float(centro_reposicionado.get("y", -1.0)), 265.0):
		_falhar("O centro defensivo permaneceu preso à posição antiga do indivíduo protegido."); return
	var guardiao_reposicionado: Dictionary = grupo_reposicionado.get("individuos", [])[2]
	var posicao_guardiao_reposicionado: Dictionary = guardiao_reposicionado.get("posicaoMundo", {})
	var distancia_guardiao_novo_centro := Vector2(float(posicao_guardiao_reposicionado.get("x", -1.0)), float(posicao_guardiao_reposicionado.get("y", -1.0))).distance_to(Vector2(355.0, 265.0))
	if distancia_guardiao_novo_centro > 30.0:
		_falhar("O guardião não acompanhou o indivíduo vulnerável após seu deslocamento."); return
	var filhote_reposicionado: Dictionary = grupo_reposicionado.get("individuos", [])[1]
	var posicao_filhote_reposicionado: Dictionary = filhote_reposicionado.get("posicaoMundo", {})
	if not is_equal_approx(float(posicao_filhote_reposicionado.get("x", -1.0)), 355.0) or not is_equal_approx(float(posicao_filhote_reposicionado.get("y", -1.0)), 265.0):
		_falhar("O movimento defensivo tentou puxar o protegido de volta para uma posição desatualizada."); return
	# Cada perfil ecológico deve produzir movimentos de caça diferentes.
	var grupo_aracnideo := {
		"territorio":{"centro":{"x":300.0,"y":240.0},"raio":90.0},
		"formacaoTatica":{"tipo":"caca_coordenada","perfilCaca":"aracnideo","centroAlvo":{"x":360.0,"y":240.0},"expiraUnix":int(Time.get_unix_time_from_system()) + 60},
		"individuos":[
			{"individuoId":"aranha_1","vivo":true,"papelCacaAtual":"tecedor_de_rota","posicaoMundo":{"x":300.0,"y":240.0}},
			{"individuoId":"aranha_2","vivo":true,"papelCacaAtual":"emboscador","posicaoMundo":{"x":305.0,"y":245.0}}
		]
	}
	var movimento_aracnideo := Movimento.avancar(grupo_aracnideo, 1.0, 555)
	var estados_aracnideos: Array = []
	for atualizacao_aracnideo in movimento_aracnideo.get("atualizacoes", []):
		estados_aracnideos.append(str(atualizacao_aracnideo.get("comportamento", "")))
	if not estados_aracnideos.has("tecendo_cerco_aracnideo") or not estados_aracnideos.has("aproximando_ponto_cego"):
		_falhar("Aracnídeos não executaram tecelagem de cerco e aproximação furtiva distintas."); return
	var grupo_aereo := {
		"territorio":{"centro":{"x":300.0,"y":240.0},"raio":90.0},
		"formacaoTatica":{"tipo":"caca_coordenada","perfilCaca":"predador_aereo","centroAlvo":{"x":360.0,"y":240.0},"expiraUnix":int(Time.get_unix_time_from_system()) + 60},
		"individuos":[
			{"individuoId":"ave_1","vivo":true,"papelCacaAtual":"observador_aereo","posicaoMundo":{"x":300.0,"y":240.0}},
			{"individuoId":"ave_2","vivo":true,"papelCacaAtual":"mergulhador","posicaoMundo":{"x":305.0,"y":245.0}}
		]
	}
	var movimento_aereo := Movimento.avancar(grupo_aereo, 1.0, 556)
	var estados_aereos: Array = []
	for atualizacao_aerea in movimento_aereo.get("atualizacoes", []):
		estados_aereos.append(str(atualizacao_aerea.get("comportamento", "")))
	if not estados_aereos.has("observando_trajetoria_aerea") or not estados_aereos.has("posicionando_para_mergulho"):
		_falhar("Predadores aéreos não distinguiram observação e posicionamento para mergulho."); return
	var grupo_solitario := {
		"territorio":{"centro":{"x":300.0,"y":240.0},"raio":90.0},
		"formacaoTatica":{"tipo":"caca_coordenada","perfilCaca":"solitario","centroAlvo":{"x":360.0,"y":240.0},"expiraUnix":int(Time.get_unix_time_from_system()) + 60},
		"individuos":[{"individuoId":"solitario_1","vivo":true,"papelCacaAtual":"cacador_solitario","posicaoMundo":{"x":300.0,"y":240.0}}]
	}
	var movimento_solitario := Movimento.avancar(grupo_solitario, 1.0, 557)
	if str(movimento_solitario.get("atualizacoes", [])[0].get("comportamento", "")) != "perseguicao_solitario":
		_falhar("Predador solitário recebeu um comportamento de bando."); return
	# Contra-táticas aprendidas precisam produzir deslocamentos físicos distintos.
	var contratativas := [
		{"contratativa":"romper_cerco","esperado":"rompendo_cerco_em_grupo"},
		{"contratativa":"mudar_trajeto","esperado":"quebrando_interceptacao"},
		{"contratativa":"vigilia_antecipada","esperado":"vigia_antecipada"},
		{"contratativa":"manter_coesao","esperado":"mantendo_coesao"},
		{"contratativa":"proteger_individuos_isolados","esperado":"protegendo_membros_isolados"}
	]
	for caso_contratativa in contratativas:
		var grupo_contratativa := {
			"territorio":{"centro":{"x":300.0,"y":240.0},"raio":90.0},
			"formacaoTatica":{"tipo":"evasao_tatica_presa","contratativa":str(caso_contratativa["contratativa"]),"centroPredador":{"x":360.0,"y":240.0},"expiraUnix":int(Time.get_unix_time_from_system()) + 60},
			"individuos":[
				{"individuoId":"presa_1","vivo":true,"posicaoMundo":{"x":300.0,"y":240.0}},
				{"individuoId":"presa_2","vivo":true,"posicaoMundo":{"x":340.0,"y":240.0}}
			]
		}
		var resultado_contratativa := Movimento.avancar(grupo_contratativa, 1.0, 998)
		var atualizacoes_contratativa: Array = resultado_contratativa.get("atualizacoes", [])
		var encontrou_comportamento := false
		for atualizacao_contratativa in atualizacoes_contratativa:
			if str(atualizacao_contratativa.get("comportamento", "")) == str(caso_contratativa["esperado"]):
				encontrou_comportamento = true
		if not bool(resultado_contratativa.get("ok", false)) or not encontrou_comportamento:
			_falhar("A contra-tática " + str(caso_contratativa["contratativa"]) + " não gerou movimento próprio."); return
	print("TESTE DE MOVIMENTO DE GRUPOS: aprovado.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE MOVIMENTO DE GRUPOS: " + mensagem)
	quit(1)
