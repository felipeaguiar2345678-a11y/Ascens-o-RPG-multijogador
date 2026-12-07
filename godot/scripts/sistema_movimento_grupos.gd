extends RefCounted
## Movimento determinístico e limitado dos indivíduos de um grupo selvagem.
## A função não causa dano nem inventa relações de caça: apenas desloca membros.
static func avancar(grupo: Dictionary, delta_segundos: float, semente: int, permitir_intervalo_longo: bool = false) -> Dictionary:
	var limite_delta := 259200.0 if permitir_intervalo_longo else 5.0
	if delta_segundos <= 0.0 or delta_segundos > limite_delta:
		return {"ok":false,"erro":"Intervalo de movimento inválido."}
	var territorio: Dictionary = grupo.get("territorio", {})
	var centro_dados: Dictionary = territorio.get("centro", {})
	var centro := Vector2(float(centro_dados.get("x", -1.0)), float(centro_dados.get("y", -1.0)))
	var raio := float(territorio.get("raio", 0.0))
	if centro.x < 0.0 or centro.y < 0.0 or raio <= 0.0 or raio > 1000.0:
		return {"ok":false,"erro":"Território do grupo inválido."}
	var individuos: Array = grupo.get("individuos", [])
	if individuos.size() > 500:
		return {"ok":false,"erro":"Grupo excede o limite seguro de indivíduos."}
	var copia := grupo.duplicate(true)
	var membros: Array = copia.get("individuos", [])
	var lider_id := str(copia.get("liderAtual", {}).get("individuoId", ""))
	var posicoes_vivas: Array[Vector2] = []
	for individuo in membros:
		if individuo is Dictionary and bool(individuo.get("vivo", true)):
			var p: Dictionary = individuo.get("posicaoMundo", {})
			posicoes_vivas.append(Vector2(float(p.get("x", centro.x)), float(p.get("y", centro.y))))
	var centro_grupo := centro
	if not posicoes_vivas.is_empty():
		centro_grupo = Vector2.ZERO
		for p in posicoes_vivas:
			centro_grupo += p
		centro_grupo /= float(posicoes_vivas.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var atualizacoes: Array = []
	var formacao: Dictionary = copia.get("formacaoTatica", {})
	var formacao_ativa := not formacao.is_empty() and int(formacao.get("expiraUnix", 0)) >= int(Time.get_unix_time_from_system())
	if not formacao_ativa:
		copia.erase("formacaoTatica")
	var tipo_formacao := str(formacao.get("tipo", ""))
	var centro_ameaca_dados: Dictionary = formacao.get("centroAmeaca", formacao.get("centroAlvo", {}))
	var centro_ameaca := Vector2(float(centro_ameaca_dados.get("x", centro_grupo.x)), float(centro_ameaca_dados.get("y", centro_grupo.y)))
	var quantidade_vivos := posicoes_vivas.size()
	var indice_vivo := 0
	var formacao_concluida := true
	var individuo_protegido_formacao_id := str(formacao.get("individuoProtegidoId", ""))
	var vigia_formacao_id := str(formacao.get("vigiaIndividuoId", ""))
	var ids_defensores_arco: Array[String] = []
	var centro_protegido_inicial: Dictionary = formacao.get("centroProtegido", {}) if formacao.get("centroProtegido", {}) is Dictionary else {}
	var centro_protegido_dinamico := Vector2(
		float(centro_protegido_inicial.get("x", centro_grupo.x)),
		float(centro_protegido_inicial.get("y", centro_grupo.y))
	)
	var protegido_encontrado := false
	# Se o vigia cair, morrer ou ficar incapacitado, outro adulto assume a observação.
	# A troca acontece antes de calcular os destinos para não deixar a defesa sem cobertura.
	if formacao_ativa and tipo_formacao == "defesa":
		var vigia_atual_valido := false
		for candidato_vigia in membros:
			if not (candidato_vigia is Dictionary) or str(candidato_vigia.get("individuoId", "")) != vigia_formacao_id:
				continue
			var estado_vigia := str(candidato_vigia.get("estadoFisico", candidato_vigia.get("estadoMundo", ""))).to_lower()
			vigia_atual_valido = bool(candidato_vigia.get("vivo", true)) and not bool(candidato_vigia.get("incapacitado", false)) and not bool(candidato_vigia.get("desmaiado", false)) and estado_vigia not in ["incapacitado", "desmaiado"] and str(candidato_vigia.get("faseVida", "adulto")) != "filhote"
			break
		if not vigia_atual_valido:
			var melhor_vigia_id := ""
			var menor_distancia_vigia := INF
			for indice_candidato in range(membros.size()):
				var candidato: Dictionary = membros[indice_candidato]
				var id_candidato := str(candidato.get("individuoId", ""))
				if id_candidato.is_empty() or id_candidato == individuo_protegido_formacao_id or not bool(candidato.get("vivo", true)) or bool(candidato.get("domesticado", false)) or bool(candidato.get("incapacitado", false)) or bool(candidato.get("desmaiado", false)) or str(candidato.get("faseVida", "adulto")) == "filhote":
					continue
				var estado_candidato := str(candidato.get("estadoFisico", candidato.get("estadoMundo", ""))).to_lower()
				if estado_candidato in ["incapacitado", "desmaiado"]:
					continue
				var dados_candidato: Dictionary = candidato.get("posicaoMundo", {}) if candidato.get("posicaoMundo", {}) is Dictionary else {}
				var ponto_candidato := Vector2(float(dados_candidato.get("x", -1.0)), float(dados_candidato.get("y", -1.0)))
				if not is_finite(ponto_candidato.x) or not is_finite(ponto_candidato.y) or ponto_candidato.x < 0.0 or ponto_candidato.y < 0.0 or ponto_candidato.x > 2400.0 or ponto_candidato.y > 1600.0:
					continue
				var distancia_vigia := ponto_candidato.distance_to(centro_ameaca)
				if distancia_vigia < menor_distancia_vigia:
					menor_distancia_vigia = distancia_vigia
					melhor_vigia_id = id_candidato
			if not melhor_vigia_id.is_empty():
				for indice_atualizar_vigia in range(membros.size()):
					var membro_vigia: Dictionary = membros[indice_atualizar_vigia]
					var id_membro_vigia := str(membro_vigia.get("individuoId", ""))
					if id_membro_vigia == vigia_formacao_id and str(membro_vigia.get("papelDefensivoAtual", "")) == "vigia_ameaca_memorizada":
						membro_vigia["papelDefensivoAtual"] = "linha_defensiva"
					if id_membro_vigia == melhor_vigia_id:
						membro_vigia["papelDefensivoAtual"] = "vigia_ameaca_memorizada"
					membros[indice_atualizar_vigia] = membro_vigia
				vigia_formacao_id = melhor_vigia_id
				formacao["vigiaIndividuoId"] = melhor_vigia_id
				copia["formacaoTatica"] = formacao
	if formacao_ativa and tipo_formacao == "defesa" and not individuo_protegido_formacao_id.is_empty():
		for membro_protegido in membros:
			if not (membro_protegido is Dictionary) or not bool(membro_protegido.get("vivo", true)):
				continue
			if str(membro_protegido.get("individuoId", "")) != individuo_protegido_formacao_id:
				continue
			var posicao_protegido_dados: Dictionary = membro_protegido.get("posicaoMundo", {}) if membro_protegido.get("posicaoMundo", {}) is Dictionary else {}
			var x_protegido := float(posicao_protegido_dados.get("x", -1.0))
			var y_protegido := float(posicao_protegido_dados.get("y", -1.0))
			if is_finite(x_protegido) and is_finite(y_protegido) and x_protegido >= 0.0 and y_protegido >= 0.0 and x_protegido <= 2400.0 and y_protegido <= 1600.0:
				centro_protegido_dinamico = Vector2(x_protegido, y_protegido)
				protegido_encontrado = true
			break
	if formacao_ativa and tipo_formacao == "defesa":
		for membro_formacao in membros:
			if not (membro_formacao is Dictionary) or not bool(membro_formacao.get("vivo", true)):
				continue
			var id_formacao := str(membro_formacao.get("individuoId", ""))
			var papel_formacao := str(membro_formacao.get("papelDefensivoAtual", ""))
			if id_formacao.is_empty() or id_formacao == individuo_protegido_formacao_id or id_formacao == vigia_formacao_id:
				continue
			if papel_formacao in ["vigia_ameaca_memorizada", "retaguarda"]:
				continue
			ids_defensores_arco.append(id_formacao)
	for i in range(membros.size()):
		var individuo: Dictionary = membros[i]
		if not bool(individuo.get("vivo", true)):
			continue
		var estado_fisico_individuo := str(individuo.get("estadoFisico", individuo.get("estadoMundo", ""))).to_lower()
		if bool(individuo.get("incapacitado", false)) or bool(individuo.get("desmaiado", false)) or estado_fisico_individuo in ["incapacitado", "desmaiado"]:
			# Incapacitados não são arrastados pela IA de formação.
			var posicao_incapacitado_dados: Dictionary = individuo.get("posicaoMundo", {}) if individuo.get("posicaoMundo", {}) is Dictionary else {}
			var posicao_incapacitado := Vector2(float(posicao_incapacitado_dados.get("x", centro.x)), float(posicao_incapacitado_dados.get("y", centro.y)))
			atualizacoes.append({"individuoId":str(individuo.get("individuoId", "")),"posicao":posicao_incapacitado,"comportamento":"incapacitado","lider":false})
			continue
		var p_dados: Dictionary = individuo.get("posicaoMundo", {})
		var posicao := Vector2(float(p_dados.get("x", centro.x)), float(p_dados.get("y", centro.y)))
		var e_lider := str(individuo.get("individuoId", "")) == lider_id
		var alvo := posicao
		var comportamento := "acompanhando_grupo"
		var caca_jogador: Dictionary = individuo.get("cacaJogador", {}) if individuo.get("cacaJogador", {}) is Dictionary else {}
		if not caca_jogador.is_empty():
			var expira_caca := int(caca_jogador.get("expiraUnix", 0))
			if expira_caca > 0 and expira_caca < int(Time.get_unix_time_from_system()):
				individuo.erase("cacaJogador")
				caca_jogador.clear()
		var estado_caca := str(caca_jogador.get("estado", ""))
		var caca_ativa := not caca_jogador.is_empty()
		var alvo_caca_valido := false
		var alvo_caca := Vector2.ZERO
		if caca_ativa and estado_caca in ["perseguindo", "recuando"]:
			var alvo_dados: Dictionary = caca_jogador.get("posicaoAlvo", {}) if caca_jogador.get("posicaoAlvo", {}) is Dictionary else {}
			var alvo_x := float(alvo_dados.get("x", -10000.0))
			var alvo_y := float(alvo_dados.get("y", -10000.0))
			alvo_caca_valido = is_finite(alvo_x) and is_finite(alvo_y) and alvo_x >= 0.0 and alvo_y >= 0.0
			if alvo_caca_valido:
				alvo_caca = Vector2(alvo_x, alvo_y)
		if formacao_ativa and tipo_formacao == "evasao_tatica_presa":
			var dados_predador: Dictionary = formacao.get("centroPredador", formacao.get("centroAmeaca", {}))
			var ponto_predador := Vector2(float(dados_predador.get("x", centro_grupo.x + 1.0)), float(dados_predador.get("y", centro_grupo.y)))
			var direcao_ameaca_presa := (ponto_predador - centro_grupo).normalized()
			if direcao_ameaca_presa.length_squared() < 0.001:
				direcao_ameaca_presa = Vector2.RIGHT
			var lateral_presa := Vector2(-direcao_ameaca_presa.y, direcao_ameaca_presa.x)
			var contratativa := str(formacao.get("contratativa", ""))
			var indice_apto := maxi(0, indice_vivo)
			match contratativa:
				"romper_cerco":
					var lado_saida := -1.0 if indice_apto % 2 == 0 else 1.0
					alvo = centro_grupo - direcao_ameaca_presa * 52.0 + lateral_presa * lado_saida * (12.0 + float(indice_apto / 2) * 8.0)
					comportamento = "rompendo_cerco_em_grupo"
				"mudar_trajeto":
					var desvio := -1.0 if indice_apto % 2 == 0 else 1.0
					alvo = centro_grupo - direcao_ameaca_presa * 68.0 + lateral_presa * desvio * 42.0
					comportamento = "quebrando_interceptacao"
				"vigilia_antecipada":
					if indice_apto == 0:
						alvo = centro_grupo + direcao_ameaca_presa * 18.0
						comportamento = "vigia_antecipada"
					else:
						alvo = centro_grupo - direcao_ameaca_presa * 18.0 + lateral_presa * (float(indice_apto) - float(quantidade_vivos - 1) * 0.5) * 18.0
						comportamento = "reagrupando_apos_alerta"
				"manter_coesao":
					var angulo_coesao := TAU * float(indice_apto) / float(maxi(1, quantidade_vivos))
					alvo = centro_grupo + Vector2.RIGHT.rotated(angulo_coesao) * clampf(posicao.distance_to(centro_grupo) * 0.45, 8.0, 24.0)
					comportamento = "mantendo_coesao"
				"proteger_individuos_isolados":
					var membro_isolado := posicao.distance_to(centro_grupo) > 28.0
					if membro_isolado:
						alvo = centro_grupo.lerp(posicao, 0.35)
						comportamento = "retornando_ao_grupo"
					else:
						alvo = centro_grupo - direcao_ameaca_presa * 24.0
						comportamento = "protegendo_membros_isolados"
				_:
					alvo = centro_grupo - direcao_ameaca_presa * 24.0
					comportamento = "recuando_em_formacao"
		elif formacao_ativa and tipo_formacao == "caca_coordenada":
			var alvo_caca_dados: Dictionary = formacao.get("centroAlvo", {})
			var alvo_grupo_caca := Vector2(float(alvo_caca_dados.get("x", centro_grupo.x)), float(alvo_caca_dados.get("y", centro_grupo.y)))
			var direcao_caca := (alvo_grupo_caca - centro_grupo).normalized()
			if direcao_caca.length_squared() < 0.001:
				direcao_caca = Vector2.RIGHT
			var lateral_caca := Vector2(-direcao_caca.y, direcao_caca.x)
			var papel_caca := str(individuo.get("papelCacaAtual", "pressionador"))
			match papel_caca:
				"rastreador":
					alvo = alvo_grupo_caca - direcao_caca * 18.0
					comportamento = "rastreando_presa"
				"interceptador":
					alvo = alvo_grupo_caca + direcao_caca * 24.0
					comportamento = "interceptando_presa"
				"flanqueador":
					alvo = alvo_grupo_caca + lateral_caca * 34.0
					comportamento = "flanqueando_presa"
				"emboscador":
					alvo = alvo_grupo_caca + lateral_caca * 42.0 - direcao_caca * 22.0
					comportamento = "aproximando_ponto_cego"
				"bloqueador_de_rota":
					alvo = alvo_grupo_caca + direcao_caca * 38.0
					comportamento = "bloqueando_rota_de_fuga"
				"tecedor_de_rota":
					alvo = alvo_grupo_caca + lateral_caca * (48.0 if indice_vivo % 2 == 0 else -48.0)
					comportamento = "tecendo_cerco_aracnideo"
				"apoio_de_emboscada":
					alvo = alvo_grupo_caca + lateral_caca * (28.0 if indice_vivo % 2 == 0 else -28.0)
					comportamento = "cobrindo_emboscada"
				"observador_aereo":
					alvo = alvo_grupo_caca - direcao_caca * 52.0
					comportamento = "observando_trajetoria_aerea"
				"mergulhador":
					alvo = alvo_grupo_caca + direcao_caca * 20.0
					comportamento = "posicionando_para_mergulho"
				"perseguidor_aereo":
					alvo = alvo_grupo_caca + lateral_caca * 30.0
					comportamento = "acompanhando_presa_pelo_ar"
				"cacador_solitario":
					alvo = alvo_grupo_caca - direcao_caca * 14.0
					comportamento = "perseguicao_solitario"
				"acompanhar_sem_cercar":
					alvo = alvo_grupo_caca - direcao_caca * 42.0
					comportamento = "acompanhando_sem_cercar"
				_:
					alvo = alvo_grupo_caca - direcao_caca * 36.0
					comportamento = "pressionando_presa"
		elif caca_ativa and not formacao_ativa and estado_caca == "recuando" and alvo_caca_valido:
			var direcao_recuo := (posicao - alvo_caca).normalized()
			if direcao_recuo.length_squared() < 0.001:
				direcao_recuo = Vector2.RIGHT
			var distancia_recuo := 85.0 + float(caca_jogador.get("severidadeTrauma", 1)) * 20.0
			alvo = posicao + direcao_recuo * distancia_recuo
			comportamento = "evitando_ameaca_memorizada"
		elif caca_ativa and not formacao_ativa and estado_caca == "perseguindo" and alvo_caca_valido:
			alvo = alvo_caca
			comportamento = "perseguindo_jogador"
		elif caca_ativa and not formacao_ativa and estado_caca == "emboscando":
			alvo = posicao
			comportamento = "preparando_emboscada"
		elif formacao_ativa and tipo_formacao in ["cerco", "aproximacao_furtiva"]:
			var angulo := TAU * float(indice_vivo) / float(maxi(1, quantidade_vivos))
			var raio_formacao := clampf(float(formacao.get("raio", 34.0)), 18.0, 90.0)
			alvo = centro_ameaca + Vector2.RIGHT.rotated(angulo) * raio_formacao
			comportamento = "formando_cerco" if tipo_formacao == "cerco" else "aproximando_furtivamente"
		elif formacao_ativa and tipo_formacao == "proteger_vulneraveis":
			var centro_protegido_dados: Dictionary = formacao.get("centroProtegido", {})
			var centro_protegido := Vector2(float(centro_protegido_dados.get("x", centro_grupo.x)), float(centro_protegido_dados.get("y", centro_grupo.y)))
			var individuo_protegido_id := str(formacao.get("individuoProtegidoId", ""))
			var e_protegido := str(individuo.get("individuoId", "")) == individuo_protegido_id
			if e_protegido:
				alvo = centro_protegido
				comportamento = "protegido_no_centro"
			else:
				var indice_defensor := maxi(0, indice_vivo - (1 if not individuo_protegido_id.is_empty() else 0))
				var total_defensores := maxi(1, quantidade_vivos - (1 if not individuo_protegido_id.is_empty() else 0))
				var angulo_guardia := TAU * float(indice_defensor) / float(total_defensores)
				alvo = centro_protegido + Vector2.RIGHT.rotated(angulo_guardia) * clampf(float(formacao.get("raio", 24.0)), 14.0, 40.0)
				comportamento = "guardando_individuo_vulneravel"
		elif formacao_ativa and tipo_formacao == "defesa":
			var papel_defensivo := str(individuo.get("papelDefensivoAtual", ""))
			var centro_defesa := centro_protegido_dinamico
			var direcao_ameaca := (centro_ameaca - centro_defesa).normalized()
			if direcao_ameaca.length_squared() < 0.001:
				direcao_ameaca = Vector2.RIGHT
			var raio_defesa := clampf(float(formacao.get("raio", 24.0)), 12.0, 55.0)
			var id_individuo_defesa := str(individuo.get("individuoId", ""))
			if id_individuo_defesa == individuo_protegido_formacao_id and not individuo_protegido_formacao_id.is_empty():
				alvo = posicao
				comportamento = "protegido_no_centro"
			elif id_individuo_defesa == vigia_formacao_id or papel_defensivo == "vigia_ameaca_memorizada":
				alvo = centro_defesa + direcao_ameaca * raio_defesa
				comportamento = "observando_ameaca"
			elif papel_defensivo == "retaguarda":
				alvo = centro_defesa - direcao_ameaca * raio_defesa
				comportamento = "protegendo_retaguarda"
			elif e_lider and individuo_protegido_formacao_id.is_empty() and vigia_formacao_id.is_empty():
				alvo = centro_defesa
				comportamento = "protegendo_formacao"
			else:
				var indice_defensor_defesa := ids_defensores_arco.find(id_individuo_defesa)
				if indice_defensor_defesa < 0:
					indice_defensor_defesa = maxi(0, indice_vivo - 1)
				var total_defensores_arco := maxi(1, ids_defensores_arco.size())
				var fracao_arco := 0.5 if total_defensores_arco == 1 else float(indice_defensor_defesa) / float(total_defensores_arco - 1)
				var angulo_centro_arco := direcao_ameaca.angle()
				match str(formacao.get("prioridadeProtecaoAnatomica", "normal")):
					"proteger_retaguarda":
						angulo_centro_arco += PI
					"proteger_flancos", "proteger_membros_superiores":
						angulo_centro_arco += PI * 0.5
				var angulo_defesa := angulo_centro_arco + (fracao_arco - 0.5) * PI
				alvo = centro_defesa + Vector2.RIGHT.rotated(angulo_defesa) * raio_defesa
				comportamento = "protegendo_formacao"
		elif formacao_ativa and tipo_formacao in ["alerta_fuga", "alerta_defesa"]:
			var destino_dados: Dictionary = formacao.get("centroDestino", {})
			var destino_alerta := Vector2(float(destino_dados.get("x", centro_grupo.x)), float(destino_dados.get("y", centro_grupo.y)))
			var angulo_alerta := TAU * float(indice_vivo) / float(maxi(1, quantidade_vivos))
			var raio_alerta := clampf(float(formacao.get("raio", 20.0)), 10.0, 55.0)
			alvo = destino_alerta + Vector2.RIGHT.rotated(angulo_alerta) * raio_alerta
			comportamento = "recuando_de_perigo" if tipo_formacao == "alerta_fuga" else "reforcando_defesa"
		elif e_lider:
			comportamento = "protegendo_grupo"
			if posicao.distance_to(centro) > raio * 0.55 or posicao.distance_to(centro_grupo) > 65.0:
				alvo = centro_grupo
			elif rng.randf() < 0.18:
				alvo = centro + Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU)) * rng.randf_range(12.0, minf(55.0, raio * 0.45))
		elif posicao.distance_to(centro_grupo) > 70.0:
			alvo = centro_grupo + Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU)) * rng.randf_range(0.0, 24.0)
		elif rng.randf() < 0.12:
			alvo = posicao + Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU)) * rng.randf_range(8.0, 28.0)
		# Fora de perseguições e formações, a criatura evita temporariamente o local
		# onde sobreviveu a um encontro grave. Memórias antigas são ignoradas.
		if not caca_ativa and not formacao_ativa:
			var memorias_trauma: Variant = individuo.get("memoriasTraumaExploracao", [])
			if memorias_trauma is Array:
				var vetor_afastamento := Vector2.ZERO
				var agora_movimento := int(Time.get_unix_time_from_system())
				for memoria_trauma in memorias_trauma:
					if not (memoria_trauma is Dictionary) or int(memoria_trauma.get("expiraUnix", 0)) <= agora_movimento:
						continue
					var centro_trauma_dados: Variant = memoria_trauma.get("centroEvitacao", {})
					if not (centro_trauma_dados is Dictionary):
						continue
					var centro_trauma := Vector2(float(centro_trauma_dados.get("x", -1.0)), float(centro_trauma_dados.get("y", -1.0)))
					if centro_trauma.x < 0.0 or centro_trauma.y < 0.0 or centro_trauma.x > 2400.0 or centro_trauma.y > 1600.0:
						continue
					var distancia_trauma := posicao.distance_to(centro_trauma)
					var raio_trauma := clampf(float(memoria_trauma.get("raioEvitacao", 120.0)), 40.0, 240.0)
					if distancia_trauma < raio_trauma:
						var direcao_fuga := (posicao - centro_trauma).normalized()
						if direcao_fuga.length_squared() < 0.001:
							direcao_fuga = Vector2.RIGHT.rotated(float(hash(str(individuo.get("individuoId", ""))) % 628) / 100.0)
						vetor_afastamento += direcao_fuga * (raio_trauma - distancia_trauma)
				if vetor_afastamento.length_squared() > 1.0:
					var alvo_fuga := posicao + vetor_afastamento.normalized() * 65.0
					# Um indivíduo assustado procura um adulto protetor próximo em vez de se isolar.
					var melhor_protetor := Vector2.ZERO
					var menor_distancia_protetor := 75.0
					for companheiro in membros:
						if not (companheiro is Dictionary) or str(companheiro.get("individuoId", "")) == str(individuo.get("individuoId", "")) or not bool(companheiro.get("vivo", true)) or bool(companheiro.get("domesticado", false)):
							continue
						if str(companheiro.get("faseVida", "adulto")) == "filhote" or bool(companheiro.get("incapacitado", false)) or bool(companheiro.get("desmaiado", false)):
							continue
						var temperamento_companheiro: Dictionary = companheiro.get("personalidadeIndividual", {}) if companheiro.get("personalidadeIndividual", {}) is Dictionary else {}
						var papel_companheiro := str(companheiro.get("papelDefensivoAtual", ""))
						if float(temperamento_companheiro.get("protecaoSocial", 1.0)) < 1.05 and papel_companheiro not in ["guardiao_dos_vulneraveis", "retaguarda", "linha_defensiva"]:
							continue
						var dados_protetor: Dictionary = companheiro.get("posicaoMundo", {}) if companheiro.get("posicaoMundo", {}) is Dictionary else {}
						var posicao_protetor := Vector2(float(dados_protetor.get("x", -1.0)), float(dados_protetor.get("y", -1.0)))
						if posicao_protetor.x < 0.0 or posicao_protetor.y < 0.0 or posicao_protetor.x > 2400.0 or posicao_protetor.y > 1600.0:
							continue
						var distancia_protetor := posicao.distance_to(posicao_protetor)
						if distancia_protetor < menor_distancia_protetor:
							menor_distancia_protetor = distancia_protetor
							melhor_protetor = posicao_protetor
					if menor_distancia_protetor < 75.0:
						alvo = alvo_fuga.lerp(melhor_protetor, 0.25)
						comportamento = "evitando_local_traumatico_com_protetor"
					else:
						alvo = alvo_fuga
						comportamento = "evitando_local_traumatico"
		var limite := maxf(8.0, raio - 5.0)
		var do_centro := alvo - centro
		if do_centro.length() > limite:
			alvo = centro + do_centro.normalized() * limite
		var deslocamento := alvo - posicao
		if formacao_ativa and deslocamento.length() > 6.0:
			formacao_concluida = false
		var velocidade_formacao := 18.0
		if caca_ativa and not formacao_ativa and estado_caca == "perseguindo":
			velocidade_formacao = clampf(float(caca_jogador.get("velocidade", 30.0)), 12.0, 55.0)
		elif caca_ativa and not formacao_ativa and estado_caca == "recuando":
			velocidade_formacao = clampf(22.0 + float(caca_jogador.get("severidadeTrauma", 1)) * 5.0, 22.0, 38.0)
		elif formacao_ativa:
			velocidade_formacao = 8.0 if tipo_formacao == "aproximacao_furtiva" else 24.0
		var passo := velocidade_formacao * delta_segundos
		if deslocamento.length() > passo and passo > 0.0:
			posicao += deslocamento.normalized() * passo
		else:
			posicao = alvo
		var do_centro_pos := posicao - centro
		if do_centro_pos.length() > limite:
			posicao = centro + do_centro_pos.normalized() * limite
		individuo["posicaoMundo"] = {"x":posicao.x,"y":posicao.y}
		individuo["estadoMundo"] = comportamento
		membros[i] = individuo
		atualizacoes.append({"individuoId":str(individuo.get("individuoId", "")),"posicao":posicao,"comportamento":comportamento,"lider":e_lider})
		indice_vivo += 1
	copia["individuos"] = membros
	if formacao_ativa:
		var formacao_atualizada := formacao.duplicate(true)
		formacao_atualizada["concluida"] = formacao_concluida
		if tipo_formacao == "defesa" and protegido_encontrado:
			formacao_atualizada["centroProtegido"] = {"x":centro_protegido_dinamico.x,"y":centro_protegido_dinamico.y}
		copia["formacaoTatica"] = formacao_atualizada
	copia["atualizadoUnix"] = int(Time.get_unix_time_from_system())
	return {"ok":true,"grupo":copia,"atualizacoes":atualizacoes}

## Recupera a posição aproximada após períodos offline com custo limitado.
## Usa no máximo 24 marcos determinísticos; não simula cada segundo nem inicia combate.
static func avancar_offline(grupo: Dictionary, intervalo_segundos: float, semente: int) -> Dictionary:
	if intervalo_segundos <= 0.0:
		return {"ok":true,"alterou":false,"grupo":grupo.duplicate(true),"atualizacoes":[]}
	if intervalo_segundos > 30.0 * 86400.0:
		return {"ok":false,"erro":"Intervalo offline de movimento excede 30 dias."}
	var passos := clampi(int(ceil(intervalo_segundos / 3600.0)), 1, 24)
	var delta_passo := intervalo_segundos / float(passos)
	var resultado_grupo: Dictionary = grupo.duplicate(true)
	var atualizacoes: Array = []
	for indice_passo in range(passos):
		var passo := avancar(resultado_grupo, delta_passo, semente ^ (indice_passo * 7919), true)
		if not bool(passo.get("ok", false)):
			return passo
		resultado_grupo = passo["grupo"]
		atualizacoes = passo.get("atualizacoes", atualizacoes)
	return {"ok":true,"alterou":true,"grupo":resultado_grupo,"atualizacoes":atualizacoes,"passos":passos}

static func posicao_dentro_do_territorio(grupo: Dictionary, posicao: Vector2) -> bool:
	var territorio: Dictionary = grupo.get("territorio", {})
	var centro_dados: Dictionary = territorio.get("centro", {})
	var centro := Vector2(float(centro_dados.get("x", -1.0)), float(centro_dados.get("y", -1.0)))
	var raio := float(territorio.get("raio", 0.0))
	return centro.x >= 0.0 and centro.y >= 0.0 and raio > 0.0 and posicao.distance_to(centro) <= raio + 0.01
