extends SceneTree
const Comportamento = preload("res://scripts/sistema_comportamento_criaturas.gd")
func _initialize() -> void:
	var sinal := {"som":"canto_duplo","gesto":"asas_abertas","rastro":"marcacao_vegetal"}
	var compreensao := Comportamento.interpretar_sinal_cultural("especie_a", "especie_a", sinal, "predador")
	if compreensao.get("compreensao") != "completa" or compreensao.get("som") != "canto_duplo":
		_falhar("Espécie não interpretou seu próprio sinal cultural."); return
	compreensao = Comportamento.interpretar_sinal_cultural("especie_a", "especie_b", sinal, "predador")
	if compreensao.get("compreensao") != "basica" or compreensao.get("tipoPerigo") != "predador":
		_falhar("Espécie diferente não reconheceu o alerta básico."); return
	var grupo_sinal := [
		{"individuoId":"emissor","especieId":"especie_a","vivo":true,"posicaoMundo":{"x":100.0,"y":100.0}},
		{"individuoId":"receptor_irmao","especieId":"especie_a","vivo":true,"posicaoMundo":{"x":120.0,"y":100.0}},
		{"individuoId":"receptor_outra_especie","especieId":"especie_b","vivo":true,"posicaoMundo":{"x":130.0,"y":100.0}},
		{"individuoId":"fora_alcance","especieId":"especie_a","vivo":true,"posicaoMundo":{"x":500.0,"y":500.0}},
		{"individuoId":"morto","especieId":"especie_a","vivo":false,"posicaoMundo":{"x":105.0,"y":100.0}}
	]
	var propagacao := Comportamento.propagar_sinal_cultural(grupo_sinal, "emissor", "especie_a", sinal, "predador", Vector2(100.0,100.0), 50.0, 9000)
	if not bool(propagacao.get("ok", false)) or int(propagacao.get("quantidadeReceptores", 0)) != 2 or bool(propagacao.get("podeIniciarCombate", true)):
		_falhar("O alerta cultural não foi limitado aos dois membros vivos dentro do alcance ou iniciou combate indevidamente."); return
	var receptores_sinal: Array = propagacao.get("receptores", [])
	if str(receptores_sinal[0].get("compreensao", "")) != "completa" or str(receptores_sinal[1].get("compreensao", "")) != "basica":
		_falhar("O sinal não distinguiu compreensão da mesma espécie e de espécies diferentes."); return
	var membros_sinal: Array = propagacao.get("individuos", [])
	var memoria_irmao: Array = membros_sinal[1].get("memoriaSinaisCulturais", [])
	var memoria_outra: Array = membros_sinal[2].get("memoriaSinaisCulturais", [])
	if memoria_irmao.size() != 1 or int(memoria_irmao[0].get("expiraUnix", 0)) != 9180 or str(memoria_irmao[0].get("som", "")) != "canto_duplo":
		_falhar("O semelhante não guardou os detalhes e a validade do sinal recebido."); return
	if memoria_outra.size() != 1 or str(memoria_outra[0].get("compreensao", "")) != "basica" or not str(memoria_outra[0].get("som", "")).is_empty():
		_falhar("Outra espécie recebeu detalhes culturais que não deveria compreender."); return
	var propagacao_repetida := Comportamento.propagar_sinal_cultural(membros_sinal, "emissor", "especie_a", sinal, "predador", Vector2(100.0,100.0), 50.0, 9010)
	if propagacao_repetida.get("individuos", [])[1].get("memoriaSinaisCulturais", []).size() != 1:
		_falhar("Repetir o mesmo alerta criou memórias duplicadas."); return
	var emissor_morto := Comportamento.propagar_sinal_cultural(membros_sinal, "morto", "especie_a", sinal, "predador", Vector2(100.0,100.0), 50.0, 9020)
	if bool(emissor_morto.get("ok", true)):
		_falhar("Um indivíduo morto conseguiu emitir sinal cultural."); return
	var criatura := {"evolucao":{"mutacoes":[]}}
	var criatura_alertada := {"evolucao":{"mutacoes":[]},"alertaCulturalAtual":memoria_irmao[0]}
	var decisao_alerta := Comportamento.decidir(criatura_alertada, {"agoraUnix":9020})
	if str(decisao_alerta.get("estado", "")) != Comportamento.OBSERVANDO_ALERTA:
		_falhar("Criatura não entrou em vigilância após receber um alerta cultural válido."); return
	decisao_alerta = Comportamento.decidir(criatura_alertada, {"agoraUnix":9181})
	if str(decisao_alerta.get("estado", "")) != Comportamento.VAGANDO:
		_falhar("Alerta cultural expirado continuou alterando o comportamento."); return
	var alerta_incendio := {"evolucao":{"mutacoes":[]},"alertaCulturalAtual":{"perigo":"incendio","expiraUnix":9300}}
	decisao_alerta = Comportamento.decidir(alerta_incendio, {"agoraUnix":9200,"temRotaSegura":true})
	if str(decisao_alerta.get("estado", "")) != Comportamento.FUGINDO:
		_falhar("Alerta de incêndio não levou a criatura a procurar uma rota segura."); return
	var trauma_direto := {"origemAprendizado":"experiencia_direta","horarioUnix":1000,"expiraUnix":2000,"jogadoresUids":["jogador_que_quase_derrotou"],"severidade":3}
	var criatura_traumatizada := {"memoriasTraumaExploracao":[trauma_direto],"memoriaAmeacasJogadores":[{"uid":"jogador_que_quase_derrotou","origemAprendizado":"experiencia_direta"}]}
	var recuo_trauma := Comportamento.avaliar_percepcao_jogador(criatura_traumatizada, {"uid":"jogador_que_quase_derrotou"}, {"distancia":40.0,"linhaVisao":true,"agoraUnix":1500})
	if str(recuo_trauma.get("estado", "")) != "evitando_ameaca" or bool(recuo_trauma.get("podeIniciarCombate", true)):
		_falhar("A criatura traumatizada não recuou do jogador associado à sobrevivência difícil."); return
	var jogador_diferente := Comportamento.avaliar_percepcao_jogador(criatura_traumatizada, {"uid":"outro_jogador"}, {"distancia":40.0,"linhaVisao":true,"agoraUnix":1500})
	if str(jogador_diferente.get("estado", "")) == "evitando_ameaca":
		_falhar("O trauma individual foi aplicado incorretamente a um jogador diferente."); return
	var trauma_expirado := Comportamento.avaliar_memoria_traumatica_individual(criatura_traumatizada, "jogador_que_quase_derrotou", 2001)
	if bool(trauma_expirado.get("ativa", true)):
		_falhar("A memória traumática continuou ativa após sete dias."); return
	var resultado := Comportamento.decidir(criatura, {"ameacaPresente":true,"distanciaAmeaca":50.0,"forcaCriatura":10.0,"forcaAmeaca":20.0})
	if resultado.get("estado") != Comportamento.FUGINDO:
		_falhar("Não fugiu de ameaça mais forte."); return
	resultado = Comportamento.decidir(criatura, {"habitatAdequado":false})
	if resultado.get("estado") != Comportamento.BUSCANDO_HABITAT:
		_falhar("Não buscou habitat inadequado."); return
	resultado = Comportamento.decidir(criatura, {"invasorTerritorio":true,"forcaCriatura":10.0,"forcaAmeaca":5.0})
	if resultado.get("estado") != Comportamento.DEFENDENDO_TERRITORIO:
		_falhar("Não defendeu território."); return
	resultado = Comportamento.decidir(criatura, {"presaPresente":true,"forcaCriatura":10.0,"forcaAmeaca":5.0})
	if resultado.get("estado") != Comportamento.CACANDO:
		_falhar("Não selecionou caça."); return
	resultado = Comportamento.decidir(criatura, {"ameacaPresente":true,"distanciaAmeaca":40.0,"forcaCriatura":20.0,"forcaAmeaca":10.0})
	if resultado.get("estado") != Comportamento.CACANDO:
		_falhar("Criatura mais forte não perseguiu a presa."); return
	resultado = Comportamento.decidir(criatura, {})
	if resultado.get("estado") != Comportamento.VAGANDO:
		_falhar("Comportamento padrão incorreto."); return
	var mutante := {"evolucao":{"mutacoes":[{"id":"membros_predatorios","atributo":"agilidade"},{"id":"chifres_de_guerra","atributo":"ataque"}]}}
	var normal := Comportamento.decidir(criatura, {"presaPresente":true,"forcaCriatura":10.0,"forcaAmeaca":10.0})
	var evoluido := Comportamento.decidir(mutante, {"presaPresente":true,"forcaCriatura":10.0,"forcaAmeaca":10.0})
	if float(evoluido.get("multiplicadorVelocidade", 1.0)) <= float(normal.get("multiplicadorVelocidade", 1.0)):
		_falhar("Mutação de agilidade não influenciou perseguição."); return
	resultado = Comportamento.decidir(criatura, {"invasorTerritorio":true,"forcaCriatura":10.0,"forcaAmeaca":9.0,"moralMultiplicador":1.5})
	if resultado.get("estado") != Comportamento.DEFENDENDO_TERRITORIO:
		_falhar("Moral elevada não sustentou a defesa territorial."); return
	if not Comportamento.grupo_deve_continuar_confronto_razao(0.60, 1.8, 0.0):
		_falhar("Grupo com moral alta não demonstrou coragem suficiente."); return
	if Comportamento.grupo_deve_continuar_confronto_razao(0.60, 0.5, 0.0):
		_falhar("Grupo com moral baixa não recuou diante de força superior."); return
	var memoria_defensiva_teste := [
		{"tipo":"alerta_perigo","perigo":"incendio","ecossistemaId":"floresta_arcana","grupoOrigemId":"grupo_vizinho","horarioUnix":2000},
		{"especiePredadoraId":"lobo_sombras","ecossistemaId":"floresta_arcana","bioma":"bosque_nevoento","horarioUnix":1900}
	]
	var heranca_defensiva := Comportamento.selecionar_aprendizado_defensivo_herdado(memoria_defensiva_teste, 2001)
	if heranca_defensiva.size() != 2:
		_falhar("Filhote não herdou os conhecimentos defensivos válidos."); return
	var herdou_incendio := false
	var alerta_indireto_correto := false
	var herdou_predador := false
	for lembranca in heranca_defensiva:
		if str(lembranca.get("perigo", "")) == "incendio":
			herdou_incendio = true
			alerta_indireto_correto = str(lembranca.get("nivelConhecimento", "")) == "indireto"
		if str(lembranca.get("especiePredadoraId", "")) == "lobo_sombras":
			herdou_predador = str(lembranca.get("nivelConhecimento", "")) == "vivenciado"
	if not herdou_incendio or not alerta_indireto_correto or not herdou_predador:
		_falhar("Herança não distinguiu alerta indireto de encontro vivenciado."); return
	var aprendizado_individual_direto := Comportamento.avaliar_estrategia_tatica_individual([
		{"especiePresaId":"gazela_arcana","ecossistemaId":"floresta_arcana","bioma":"bosque_nevoento","contraTatica":"mudar_trajeto","origemAprendizado":"experiencia_direta","confianca":1.0,"horarioUnix":5000,"expiraUnix":610000}
	], "gazela_arcana", "floresta_arcana", "bosque_nevoento", 5100)
	if not bool(aprendizado_individual_direto.get("aprendeu", false)) or str(aprendizado_individual_direto.get("origemAprendizado", "")) != "experiencia_direta" or str(aprendizado_individual_direto.get("estrategia", "")) != "rastrear":
		_falhar("Experiência tática direta individual não foi priorizada corretamente."); return
	var aprendizado_individual_indireto := Comportamento.avaliar_estrategia_tatica_individual([
		{"especiePresaId":"gazela_arcana","ecossistemaId":"floresta_arcana","bioma":"bosque_nevoento","contraTatica":"proteger_individuos_isolados","origemAprendizado":"relato_do_bando","confianca":0.4,"horarioUnix":5000,"expiraUnix":610000}
	], "gazela_arcana", "floresta_arcana", "bosque_nevoento", 5100)
	if not bool(aprendizado_individual_indireto.get("aprendeu", false)) or str(aprendizado_individual_indireto.get("origemAprendizado", "")) != "relato_do_bando" or float(aprendizado_individual_indireto.get("confianca", 1.0)) >= float(aprendizado_individual_direto.get("confianca", 0.0)):
		_falhar("Relato do bando recebeu confiança igual ou superior à experiência direta."); return
	var aprendizado_preserva_direto := Comportamento.avaliar_estrategia_tatica_individual([
		{"especiePresaId":"gazela_arcana","ecossistemaId":"floresta_arcana","bioma":"bosque_nevoento","contraTatica":"mudar_trajeto","origemAprendizado":"experiencia_direta","confianca":1.0,"horarioUnix":5000,"expiraUnix":610000},
		{"especiePresaId":"gazela_arcana","ecossistemaId":"floresta_arcana","bioma":"bosque_nevoento","contraTatica":"proteger_individuos_isolados","origemAprendizado":"relato_do_bando","confianca":0.4,"horarioUnix":5050,"expiraUnix":610050}
	], "gazela_arcana", "floresta_arcana", "bosque_nevoento", 5100)
	if str(aprendizado_preserva_direto.get("origemAprendizado", "")) != "experiencia_direta" or str(aprendizado_preserva_direto.get("estrategia", "")) != "rastrear":
		_falhar("Um relato posterior substituiu o conhecimento direto do indivíduo."); return
	var aprendizado_outro_bioma := Comportamento.avaliar_estrategia_tatica_individual([
		{"especiePresaId":"gazela_arcana","ecossistemaId":"floresta_arcana","bioma":"bosque_nevoento","contraTatica":"mudar_trajeto","origemAprendizado":"experiencia_direta","horarioUnix":5000,"expiraUnix":610000}
	], "gazela_arcana", "floresta_arcana", "deserto", 5100)
	if bool(aprendizado_outro_bioma.get("aprendeu", false)):
		_falhar("Conhecimento individual atravessou indevidamente a fronteira do bioma."); return
	var aprendizado_expirado_individual := Comportamento.avaliar_estrategia_tatica_individual([
		{"especiePresaId":"gazela_arcana","ecossistemaId":"floresta_arcana","bioma":"bosque_nevoento","contraTatica":"mudar_trajeto","origemAprendizado":"experiencia_direta","horarioUnix":5000,"expiraUnix":610000}
	], "gazela_arcana", "floresta_arcana", "bosque_nevoento", 610001)
	if bool(aprendizado_expirado_individual.get("aprendeu", false)):
		_falhar("Conhecimento tático individual expirado continuou ativo."); return
	if Comportamento.selecionar_papel_caca_individual("rastrear", "bando_terrestre", 3) != "rastreador":
		_falhar("O conhecimento individual de rastreamento não alterou o papel do caçador."); return
	if Comportamento.selecionar_papel_caca_individual("flanquear", "bando_terrestre", 3) != "flanqueador":
		_falhar("O aprendizado individual de flanqueamento não foi aplicado."); return
	if Comportamento.selecionar_papel_caca_individual("interceptar", "bando_terrestre", 1) != "rastreador":
		_falhar("Um predador isolado recebeu um papel de interceptação coordenada."); return
	if Comportamento.selecionar_papel_caca_individual("cercar", "bando_terrestre", 2) != "flanqueador":
		_falhar("Um bando pequeno recebeu bloqueio de cerco sem integrantes suficientes."); return
	if Comportamento.selecionar_papel_caca_individual("cercar", "bando_terrestre", 3) != "bloqueador_de_rota":
		_falhar("Um bando apto não converteu o aprendizado de cerco em bloqueio de rota."); return
	if Comportamento.selecionar_papel_caca_individual("interceptar", "individual", 4) != "rastreador":
		_falhar("Uma espécie de caça individual recebeu coordenação incompatível com seu perfil."); return
	var memoria_expirada := Comportamento.selecionar_aprendizado_defensivo_herdado(memoria_defensiva_teste, 2000 + 604801)
	if not memoria_expirada.is_empty():
		_falhar("Filhote herdou conhecimento defensivo expirado."); return
	var memoria_anatomica_defensiva := [
		{"tipo":"alerta_perigo","perigo":"invasor","ecossistemaId":"floresta_arcana","bioma":"bosque_nevoento","encontroId":"ferimento_cauda","partesDanificadasObservadas":["cauda"],"horarioUnix":4000},
		{"tipo":"alerta_perigo","perigo":"invasor","ecossistemaId":"floresta_arcana","bioma":"bosque_nevoento","encontroId":"ferimento_asa","partesDanificadasObservadas":["asa"],"horarioUnix":4010},
		{"tipo":"alerta_perigo","perigo":"invasor","ecossistemaId":"outro_ecossistema","encontroId":"fora_area","partesDanificadasObservadas":["olho"],"horarioUnix":4010}
	]
	var defesa_anatomica := Comportamento.avaliar_memoria_anatomica_defensiva(memoria_anatomica_defensiva, "floresta_arcana", "bosque_nevoento", 4020)
	if not bool(defesa_anatomica.get("temAprendizado", false)) or str(defesa_anatomica.get("postura", "")) != "proteger_retaguarda" or not defesa_anatomica.get("partesConhecidas", []).has("asa") or not defesa_anatomica.get("partesConhecidas", []).has("cauda"):
		_falhar("Memória de ferimentos não gerou prioridade defensiva anatômica contextualizada."); return
	if float(defesa_anatomica.get("bonusPrudencia", 0.0)) <= 0.0 or float(defesa_anatomica.get("bonusProtecaoSocial", 0.0)) <= 0.0:
		_falhar("Conhecimento anatômico não influenciou prudência e proteção coletiva."); return
	var defesa_anatomica_expirada := Comportamento.avaliar_memoria_anatomica_defensiva(memoria_anatomica_defensiva, "floresta_arcana", "bosque_nevoento", 4010 + 604801)
	if bool(defesa_anatomica_expirada.get("temAprendizado", true)):
		_falhar("Memória anatômica expirada continuou influenciando a defesa."); return
	var personalidade_base := {"prudencia":1.0,"protecaoSocial":1.0,"agressividade":1.0,"coragem":1.0,"curiosidade":1.0}
	var personalidade_inicial := {"prudencia":1.0,"agressividade":1.0,"coragem":1.0,"protecaoSocial":1.0}
	var quase_derrotada := Comportamento.evoluir_personalidade_apos_sobrevivencia(personalidade_inicial, 0.15, 2, 0)
	if float(quase_derrotada.get("prudencia", 1.0)) <= 1.0 or float(quase_derrotada.get("agressividade", 1.0)) >= 1.0 or float(quase_derrotada.get("coragem", 1.0)) >= 1.0:
		_falhar("Uma criatura que quase morreu não ficou mais cautelosa e menos propensa ao confronto."); return
	var vitoria_limpa := Comportamento.evoluir_personalidade_apos_sobrevivencia(personalidade_inicial, 0.95, 0, 0)
	if float(vitoria_limpa.get("agressividade", 1.0)) <= 1.0 or float(vitoria_limpa.get("coragem", 1.0)) <= 1.0:
		_falhar("Uma vitória limpa não fortaleceu moderadamente a confiança e a agressividade."); return
	var vitoria_repetida := Comportamento.evoluir_personalidade_apos_sobrevivencia(personalidade_inicial, 0.70, 0, 3)
	if float(vitoria_repetida.get("agressividade", 1.0)) <= 1.0 or float(vitoria_repetida.get("coragem", 1.0)) <= 1.0:
		_falhar("Vitórias repetidas não produziram adaptação gradual de confiança."); return
	var personalidade_limite := Comportamento.evoluir_personalidade_apos_sobrevivencia({"prudencia":1.49,"agressividade":1.49,"coragem":0.71,"protecaoSocial":1.49}, 0.10, 8, 5)
	if float(personalidade_limite.get("prudencia", 0.0)) > 1.50 or float(personalidade_limite.get("agressividade", 0.0)) < 0.70 or float(personalidade_limite.get("coragem", 0.0)) < 0.70 or float(personalidade_limite.get("protecaoSocial", 0.0)) > 1.50:
		_falhar("A evolução do temperamento ultrapassou os limites seguros dos atributos."); return
	var adultos_aprendidos := [
		{"vivo":true,"faseVida":"adulto","personalidadeIndividual":{"prudencia":1.30,"protecaoSocial":1.20,"agressividade":0.80,"coragem":1.10,"curiosidade":1.20}},
		{"vivo":true,"faseVida":"adulto","personalidadeIndividual":{"prudencia":1.30,"protecaoSocial":1.20,"agressividade":0.80,"coragem":1.10,"curiosidade":1.20}},
		{"vivo":true,"faseVida":"filhote","personalidadeIndividual":{"prudencia":0.70,"protecaoSocial":0.70,"agressividade":1.30,"coragem":0.70,"curiosidade":0.70}}
	]
	var tendencias_herdadas := Comportamento.herdar_tendencias_temperamentais(personalidade_base, adultos_aprendidos, [{"tipo":"ameaca","horarioUnix":3000}], 3001)
	if float(tendencias_herdadas.get("prudencia", 1.0)) <= 1.0 or float(tendencias_herdadas.get("agressividade", 1.0)) >= 1.0:
		_falhar("Filhote não herdou parcialmente tendências dos adultos experientes."); return
	var sem_experiencia := Comportamento.herdar_tendencias_temperamentais(personalidade_base, adultos_aprendidos, [], 3001)
	if not sem_experiencia == personalidade_base:
		_falhar("Tendências foram herdadas sem experiência registrada."); return
	var experiencia_expirada := Comportamento.herdar_tendencias_temperamentais(personalidade_base, adultos_aprendidos, [{"tipo":"ameaca","horarioUnix":3000}], 3000 + 2592001)
	if not experiencia_expirada == personalidade_base:
		_falhar("Tendências antigas demais foram transmitidas."); return
	var estrategia_cultural := Comportamento.aplicar_tradicao_caca_cooperativa(
		{"estrategia":"perseguir","motivo":"perseguição direta"},
		[{"id":"caca_cooperativa","forca":3}],
		4
	)
	if str(estrategia_cultural.get("estrategia", "")) != "cercar" or float(estrategia_cultural.get("bonusCoordenacao", 0.0)) <= 0.0:
		_falhar("Tradição de caça cooperativa não coordenou um bando numeroso."); return
	var bando_pequeno := Comportamento.aplicar_tradicao_caca_cooperativa(
		{"estrategia":"perseguir"},
		[{"id":"caca_cooperativa","forca":3}],
		2
	)
	if str(bando_pequeno.get("estrategia", "")) != "perseguir":
		_falhar("Tradição coordenou cerco sem número suficiente de predadores."); return
	var taticos := [
		{"individuoId":"filhote","faseVida":"filhote","vivo":true,"posicaoMundo":{"x":100.0,"y":100.0}},
		{"individuoId":"adulto_1","faseVida":"adulto","vivo":true,"posicaoMundo":{"x":110.0,"y":100.0}},
		{"individuoId":"adulto_2","faseVida":"adulto","vivo":true,"posicaoMundo":{"x":120.0,"y":100.0}},
		{"individuoId":"adulto_3","faseVida":"adulto","vivo":true,"posicaoMundo":{"x":150.0,"y":100.0}},
		{"individuoId":"morto","faseVida":"adulto","vivo":false,"posicaoMundo":{"x":105.0,"y":100.0}}
	]
	var formacao := Comportamento.distribuir_papeis_defensivos(taticos, "filhote", Vector2(200.0,100.0))
	var papeis := {}
	for membro in formacao:
		papeis[str(membro.get("individuoId",""))] = str(membro.get("papelDefensivoAtual",""))
	if papeis.get("filhote","") != "recuo_protegido" or papeis.get("adulto_1","") != "guardiao_dos_vulneraveis" or papeis.get("adulto_2","") != "guardiao_dos_vulneraveis" or papeis.get("adulto_3","") != "linha_defensiva":
		_falhar("Papéis defensivos não foram distribuídos por proximidade."); return
	if papeis.get("morto","") != "":
		_falhar("Indivíduo morto recebeu papel tático."); return

	var taticos_alertados: Array = taticos.duplicate(true)
	taticos_alertados[1]["memoriaAmeacasJogadores"] = [{"uid":"uid_invasor","origemAprendizado":"relato_grupo","expiraUnix":5000,"confianca":0.55}]
	var resposta_alerta := Comportamento.avaliar_resposta_alerta_grupo(taticos_alertados, "filhote", Vector2(200.0,100.0), "uid_invasor", 4000)
	if not bool(resposta_alerta.get("alerta", false)) or str(resposta_alerta.get("estado", "")) != "vigilancia_coordenada" or bool(resposta_alerta.get("podeIniciarCombate", true)):
		_falhar("Relato de ameaça não coordenou vigilância sem iniciar combate."); return
	if str(resposta_alerta.get("vigiaIndividuoId", "")) != "adulto_3":
		_falhar("O membro adulto mais próximo da ameaça não foi escolhido como vigia."); return
	var alerta_expirado_grupo := Comportamento.avaliar_resposta_alerta_grupo(taticos_alertados, "filhote", Vector2(200.0,100.0), "uid_invasor", 5001)
	if bool(alerta_expirado_grupo.get("alerta", true)) or str(alerta_expirado_grupo.get("estado", "")) != "normal":
		_falhar("Grupo manteve vigilância após expiração do alerta."); return

	var predador_jogador := {"ecologia":{"reacaoJogador":"predador","percepcaoJogador":{"visao":120.0,"audicao":40.0,"olfato":0.0}}}
	var alvo_jogador := {"uid":"uid_aventureiro"}
	var percepcao := Comportamento.avaliar_percepcao_jogador(predador_jogador, alvo_jogador, {"distancia":80.0,"linhaVisao":true,"habitat":"bosque"})
	if not bool(percepcao.get("detectou", false)) or str(percepcao.get("estado", "")) != "perseguindo" or bool(percepcao.get("podeIniciarCombate", false)):
		_falhar("Predador não iniciou perseguição sem pular diretamente para o combate."); return
	percepcao = Comportamento.avaliar_percepcao_jogador(predador_jogador, alvo_jogador, {"distancia":20.0,"linhaVisao":true,"avisoAtaqueConcluido":true})
	if not bool(percepcao.get("podeIniciarCombate", false)) or str(percepcao.get("estado", "")) != "atacando":
		_falhar("Predador não iniciou combate após aproximação e aviso."); return
	percepcao = Comportamento.avaliar_percepcao_jogador(predador_jogador, alvo_jogador, {"distancia":10.0,"linhaVisao":true,"zonaSegura":true,"avisoAtaqueConcluido":true})
	if bool(percepcao.get("detectou", true)) or bool(percepcao.get("podeIniciarCombate", true)):
		_falhar("Criatura iniciou hostilidade dentro de zona segura."); return
	percepcao = Comportamento.avaliar_percepcao_jogador({"ecologia":{"percepcaoJogador":{"visao":0.0,"audicao":30.0}}}, alvo_jogador, {"distancia":50.0,"linhaVisao":true})
	if bool(percepcao.get("detectou", true)):
		_falhar("Criatura detectou jogador fora dos sentidos e alcances declarados."); return
	var sobrevivente_hostil := {"sobreviveuACombateJogadores":true,"raivaContraJogadores":0.8,"memoriaAmeacasJogadores":[{"uid":"uid_aventureiro"}],"personalidadeIndividual":{"agressividade":1.0},"ecologia":{"percepcaoJogador":{"visao":100.0}}}
	percepcao = Comportamento.avaliar_percepcao_jogador(sobrevivente_hostil, alvo_jogador, {"distancia":70.0,"linhaVisao":true})
	if not bool(percepcao.get("ameacaConhecida", false)) or str(percepcao.get("estado", "")) != "perseguindo":
		_falhar("Criatura sobrevivente não reconheceu o jogador que a derrotou."); return
	var sobrevivente_perdoou := Comportamento.avaliar_percepcao_jogador(
		{"sobreviveuACombateJogadores":true,"raivaContraJogadores":0.8,"raivaExpiraUnix":100,"memoriaAmeacasJogadores":[{"uid":"uid_aventureiro"}],"personalidadeIndividual":{"agressividade":1.0},"ecologia":{"percepcaoJogador":{"visao":100.0}}},
		alvo_jogador,
		{"distancia":70.0,"linhaVisao":true,"agoraUnix":101}
	)
	if str(sobrevivente_perdoou.get("estado", "")) != "observando" or bool(sobrevivente_perdoou.get("podeIniciarCombate", false)):
		_falhar("A raiva expirada manteve a criatura hostil indefinidamente."); return
	var criatura_alertada_pelo_grupo := {
		"memoriaAmeacasJogadores":[{"uid":"uid_aventureiro","origemAprendizado":"relato_grupo","expiraUnix":200,"confianca":0.55}],
		"personalidadeIndividual":{"agressividade":1.0},
		"ecologia":{"percepcaoJogador":{"visao":100.0}}
	}
	var alerta_percepcao := Comportamento.avaliar_percepcao_jogador(criatura_alertada_pelo_grupo, alvo_jogador, {"distancia":60.0,"linhaVisao":true,"agoraUnix":150})
	if not bool(alerta_percepcao.get("alertaGrupo", false)) or bool(alerta_percepcao.get("ameacaConhecidaDiretamente", true)) or bool(alerta_percepcao.get("podeIniciarCombate", true)):
		_falhar("Relato do grupo deve alertar sem transformar rumor em agressão direta."); return
	var alerta_expirado := Comportamento.avaliar_percepcao_jogador(criatura_alertada_pelo_grupo, alvo_jogador, {"distancia":60.0,"linhaVisao":true,"agoraUnix":201})
	if bool(alerta_expirado.get("ameacaConhecida", false)) or bool(alerta_expirado.get("alertaGrupo", false)):
		_falhar("Alerta indireto expirado continuou sendo reconhecido."); return
	var emboscador := {"ecologia":{"reacaoJogador":"predador","percepcaoJogador":{"visao":200.0},"cacaJogadores":{"emboscada":true,"habitatsEmboscada":["bosque"],"distanciaEngajamento":30.0}}}
	percepcao = Comportamento.avaliar_percepcao_jogador(emboscador, alvo_jogador, {"distancia":90.0,"linhaVisao":true,"habitat":"bosque"})
	if str(percepcao.get("estado", "")) != "emboscando" or bool(percepcao.get("podeIniciarCombate", false)):
		_falhar("Emboscada começou combate sem aproximação e aviso."); return
	if Comportamento.pode_disparar_ataque_autonomo("perseguindo", 34.0, 34.0, true, false, false) != true:
		_falhar("Perseguidor dentro do alcance não liberou o bote."); return
	if Comportamento.pode_disparar_ataque_autonomo("emboscando", 35.0, 30.0, true, false, false):
		_falhar("Emboscador atacou antes de o jogador entrar no alcance."); return
	if Comportamento.pode_disparar_ataque_autonomo("emboscando", 20.0, 30.0, true, false, false) != true:
		_falhar("Emboscador não liberou o bote após o alvo entrar no alcance."); return
	for bloqueio in [
		Comportamento.pode_disparar_ataque_autonomo("perseguindo", 10.0, 30.0, false, false, false),
		Comportamento.pode_disparar_ataque_autonomo("perseguindo", 10.0, 30.0, true, true, false),
		Comportamento.pode_disparar_ataque_autonomo("perseguindo", 10.0, 30.0, true, false, true),
		Comportamento.pode_disparar_ataque_autonomo("vagando", 10.0, 30.0, true, false, false)
	]:
		if bloqueio:
			_falhar("Ataque autônomo ignorou uma condição de bloqueio."); return
	if not is_equal_approx(Comportamento.obter_tempo_preparacao_ataque("perseguindo"), 0.75) or not is_equal_approx(Comportamento.obter_tempo_preparacao_ataque("emboscando"), 0.40):
		_falhar("As janelas de reação padrão não distinguem perseguição e emboscada."); return
	if Comportamento.obter_tempo_preparacao_ataque("perseguindo", {"tempoPreparacaoPerseguicao": 9.0}) > 2.5 or Comportamento.obter_tempo_preparacao_ataque("emboscando", {"tempoRevelacaoEmboscada": 0.01}) < 0.15:
		_falhar("O tempo de reação por espécie não respeitou os limites seguros."); return
	var dragao_ferido := Comportamento.avaliar_adaptacao_anatomica({"especieId":"dragao_escarlate","tipoCorpo":"dragao_alado","estadoAnatomicoPartes":{"asa_esquerda":{"estado":"amputado"}}})
	if str(dragao_ferido.get("perfil", "")) != "dragao" or bool(dragao_ferido.get("vooDisponivel", true)) or not bool(dragao_ferido.get("protegerLadoFerido", false)) or not bool(dragao_ferido.get("manterNoSolo", false)):
		_falhar("Dragão com asa amputada não abandonou o voo nem protegeu o lado ferido."); return
	if str(dragao_ferido.get("ladoFerido", "")) != "esquerdo":
		_falhar("O lado da asa ferida não foi identificado."); return
	var ave_ferida := Comportamento.avaliar_adaptacao_anatomica({"especieId":"ave_cacadora","tipoCorpo":"ave","estadoAnatomicoPartes":{"asa_direita":{"estado":"destruido"}}})
	if not bool(ave_ferida.get("saltosCurtos", false)) or bool(ave_ferida.get("vooDisponivel", true)):
		_falhar("Ave com asa inutilizada não adotou fuga por saltos curtos."); return
	var planador_ferido := Comportamento.avaliar_adaptacao_anatomica({"especieId":"planador_nevoa","tipoCorpo":"planador","estadoAnatomicoPartes":{"asa_esquerda":{"estado":"amputado"}}})
	if not bool(planador_ferido.get("buscarPontoAlto", false)) or bool(planador_ferido.get("vooDisponivel", true)):
		_falhar("Planador ferido não passou a procurar um ponto elevado sem fingir voo."); return
	var asa_comprometida := Comportamento.avaliar_adaptacao_anatomica({"especieId":"dragao","estadoAnatomicoPartes":{"asa_direita":{"estado":"ferido"}}})
	if not bool(asa_comprometida.get("vooDisponivel", false)) or bool(asa_comprometida.get("vooEstavel", true)):
		_falhar("Uma asa ferida deveria permitir voo arriscado, mas não estável."); return
	var perna_ferida := Comportamento.avaliar_adaptacao_anatomica({"especieId":"lobo","estadoAnatomicoPartes":{"perna_traseira":{"estado":"amputado"}}})
	if float(perna_ferida.get("multiplicadorMovimento", 1.0)) >= 1.0:
		_falhar("Perda de membro locomotor não reduziu a velocidade no mundo."); return
	# Aprendizado de caça: o contexto ecológico precisa coincidir exatamente.
	var memoria_caca_teste := [
		{"especiePresaId":"cervo_arcano","ecossistemaId":"floresta_arcana","bioma":"bosque_nevoento","estrategiaAnterior":"perseguir","resultado":"perdeu_rastro","horarioUnix":5000},
		{"especiePresaId":"cervo_arcano","ecossistemaId":"floresta_arcana","bioma":"bosque_nevoento","estrategiaAnterior":"perseguir","resultado":"presa_escapou_de_ecossistema","horarioUnix":5010},
		{"especiePresaId":"presa_desconhecida","ecossistemaId":"floresta_arcana","bioma":"bosque_nevoento","resultado":"perdeu_rastro","horarioUnix":5010},
		{"especiePresaId":"cervo_arcano","ecossistemaId":"outro_ecossistema","bioma":"bosque_nevoento","resultado":"perdeu_rastro","horarioUnix":5010},
		{"especiePresaId":"cervo_arcano","ecossistemaId":"floresta_arcana","bioma":"outro_bioma","resultado":"perdeu_rastro","horarioUnix":5010},
		{"especiePresaId":"cervo_arcano","ecossistemaId":"floresta_arcana","bioma":"bosque_nevoento","estrategiaAnterior":"emboscar","resultado":"perdeu_rastro","horarioUnix":5011,"origemAprendizado":"herdado"}
	]
	var aprendizado_caca := Comportamento.avaliar_aprendizado_cacada(memoria_caca_teste, "cervo_arcano", "floresta_arcana", "bosque_nevoento", 5020)
	if not bool(aprendizado_caca.get("temAprendizado", false)) or str(aprendizado_caca.get("estrategiaPreferida", "")) != "rastrear" or int(aprendizado_caca.get("experienciasDiretas", 0)) != 2 or int(aprendizado_caca.get("experienciasIndiretas", 0)) != 1:
		_falhar("O predador não aprendeu a rastrear após perder a presa de vista, distinguindo experiência direta e herdada."); return
	var decisao_caca_aprendida := Comportamento.decidir_estrategia_caca(1.0, 1.0, 1.0, false, 0.0, false, false, 0, 10.0, 1, memoria_caca_teste, "cervo_arcano", "floresta_arcana", "bosque_nevoento", 5020)
	if str(decisao_caca_aprendida.get("estrategia", "")) != "rastrear" or str(decisao_caca_aprendida.get("origemAprendizado", "")) != "experiencia_direta":
		_falhar("A estratégia de caça não mudou após experiências de perda de rastro."); return
	var memoria_interceptacao := [{
		"especiePresaId":"cervo_arcano","ecossistemaId":"floresta_arcana","bioma":"bosque_nevoento",
		"estrategiaAnterior":"perseguir","resultado":"presa_escapou_de_ecossistema","horarioUnix":5010
	}]
	var decisao_interceptacao := Comportamento.decidir_estrategia_caca(1.0, 1.0, 1.0, false, 0.0, false, false, 0, 10.0, 3, memoria_interceptacao, "cervo_arcano", "floresta_arcana", "bosque_nevoento", 5020)
	if str(decisao_interceptacao.get("estrategia", "")) != "interceptar":
		_falhar("Um bando com força suficiente não aprendeu a antecipar a rota após fugas migratórias."); return
	var bando_insuficiente := Comportamento.decidir_estrategia_caca(0.50, 1.0, 1.0, false, 0.0, false, false, 0, 10.0, 1, memoria_caca_teste, "cervo_arcano", "floresta_arcana", "bosque_nevoento", 5020)
	if str(bando_insuficiente.get("estrategia", "")) != "rastrear":
		_falhar("Predador solitário tentou interceptação que exigia coordenação e força de bando."); return
	var memoria_caca_expirada := Comportamento.avaliar_aprendizado_cacada(memoria_caca_teste, "cervo_arcano", "floresta_arcana", "bosque_nevoento", 5011 + 604801)
	if bool(memoria_caca_expirada.get("temAprendizado", true)):
		_falhar("O predador continuou usando experiências de caça expiradas."); return
	var memoria_caca_outro_bioma := Comportamento.avaliar_aprendizado_cacada(memoria_caca_teste, "cervo_arcano", "floresta_arcana", "campo_aberto", 5020)
	if bool(memoria_caca_outro_bioma.get("temAprendizado", true)):
		_falhar("O predador generalizou uma experiência de caça para um bioma que não conhece."); return
	var papeis_lobos := Comportamento.selecionar_papeis_caca("bando_terrestre", "interceptar", 4)
	if papeis_lobos != ["rastreador", "interceptador", "pressionador", "pressionador"]:
		_falhar("Bando terrestre não distribuiu rastreamento, interceptação e pressão."); return
	var papeis_aracnideos := Comportamento.selecionar_papeis_caca("aracnideo", "perseguir", 3)
	if papeis_aracnideos != ["tecedor_de_rota", "emboscador", "bloqueador_de_rota"]:
		_falhar("Aracnídeo recebeu uma formação genérica em vez de tecer rotas e preparar emboscada."); return
	var papeis_aereos := Comportamento.selecionar_papeis_caca("predador_aereo", "interceptar", 3)
	if papeis_aereos != ["observador_aereo", "mergulhador", "perseguidor_aereo"]:
		_falhar("Predador aéreo não recebeu funções de observação, mergulho e perseguição aérea."); return
	var papeis_solitarios := Comportamento.selecionar_papeis_caca("solitario", "interceptar", 3)
	if papeis_solitarios != ["cacador_solitario"]:
		_falhar("Predador solitário recebeu uma formação coletiva incompatível com seu perfil."); return
	var papeis_sem_perfil := Comportamento.selecionar_papeis_caca("", "interceptar", 3)
	if papeis_sem_perfil != ["rastreador", "acompanhar_sem_cercar", "acompanhar_sem_cercar"]:
		_falhar("Espécie sem perfil declarado recebeu táticas especializadas inventadas."); return
	var previsao_interceptacao := Comportamento.calcular_ponto_interceptacao(Vector2(120.0, 100.0), Vector2(100.0, 100.0), 2.0, 4.0, 36.0)
	if not bool(previsao_interceptacao.get("valido", false)) or not (previsao_interceptacao.get("ponto", Vector2.ZERO) as Vector2).is_equal_approx(Vector2(160.0, 100.0)):
		_falhar("A previsão de interceptação não projetou a trajetória observada da presa."); return
	var previsao_limitada := Comportamento.calcular_ponto_interceptacao(Vector2(2390.0, 1200.0), Vector2(2300.0, 1200.0), 1.0, 5.0, 36.0)
	if (previsao_limitada.get("ponto", Vector2.ZERO) as Vector2).x > 2400.0:
		_falhar("A previsão de interceptação ultrapassou os limites do mundo."); return
	var presa_estatica := Comportamento.calcular_ponto_interceptacao(Vector2(300.0, 300.0), Vector2(300.0, 300.0), 2.0, 4.0, 36.0)
	if bool(presa_estatica.get("valido", true)):
		_falhar("O predador previu uma trajetória quando não havia deslocamento observado."); return
	var memoria_tatica_predador := [
		{"especiePredadoraId":"lobo_sombrio","ecossistemaId":"floresta_arcana","bioma":"mata","estrategiaObservada":"cercar","horarioUnix":9000},
		{"especiePredadoraId":"lobo_sombrio","ecossistemaId":"floresta_arcana","bioma":"mata","estrategiaObservada":"cercar","horarioUnix":9010},
		{"especiePredadoraId":"aranha_gigante","ecossistemaId":"floresta_arcana","bioma":"mata","estrategiaObservada":"emboscar","horarioUnix":9020},
		{"especiePredadoraId":"lobo_sombrio","ecossistemaId":"floresta_arcana","bioma":"deserto","estrategiaObservada":"interceptar","horarioUnix":9030}
	]
	var contratativa_cerco: Dictionary = Comportamento.avaliar_contratativa_predador(memoria_tatica_predador, "lobo_sombrio", "floresta_arcana", "mata", 9040)
	if not bool(contratativa_cerco.get("aprendeu", false)) or str(contratativa_cerco.get("contratativa", "")) != "romper_cerco" or int(contratativa_cerco.get("experiencias", 0)) != 2:
		_falhar("A presa não reconheceu o cerco repetido da mesma espécie no mesmo bioma."); return
	var contratativa_aranha: Dictionary = Comportamento.avaliar_contratativa_predador(memoria_tatica_predador, "aranha_gigante", "floresta_arcana", "mata", 9040)
	if str(contratativa_aranha.get("contratativa", "")) != "vigilia_antecipada":
		_falhar("A presa não diferenciou a emboscada da aranha em relação ao cerco do lobo."); return
	var contratativa_outro_bioma: Dictionary = Comportamento.avaliar_contratativa_predador(memoria_tatica_predador, "lobo_sombrio", "floresta_arcana", "deserto", 9040)
	if str(contratativa_outro_bioma.get("contratativa", "")) != "mudar_trajeto":
		_falhar("A memória tática não respeitou a especificidade do bioma."); return
	var contratativa_expirada: Dictionary = Comportamento.avaliar_contratativa_predador(memoria_tatica_predador, "lobo_sombrio", "floresta_arcana", "mata", 700000)
	if bool(contratativa_expirada.get("aprendeu", false)):
		_falhar("A presa manteve uma tática predatória memorizada além do prazo de validade."); return
	var memoria_resposta_presa := [
		{"especiePresaId":"cervo_arcano","ecossistemaId":"floresta_arcana","bioma":"mata","contraTatica":"romper_cerco","horarioUnix":10000},
		{"especiePresaId":"cervo_arcano","ecossistemaId":"floresta_arcana","bioma":"mata","contraTatica":"romper_cerco","horarioUnix":10010},
		{"especiePresaId":"ave_lunar","ecossistemaId":"floresta_arcana","bioma":"mata","contraTatica":"mudar_trajeto","horarioUnix":10020},
		{"especiePresaId":"cervo_arcano","ecossistemaId":"floresta_arcana","bioma":"deserto","contraTatica":"manter_coesao","horarioUnix":10030}
	]
	var adaptacao_cervo: Dictionary = Comportamento.avaliar_adaptacao_predador_contra_presa(memoria_resposta_presa, "cervo_arcano", "floresta_arcana", "mata", 10040)
	if not bool(adaptacao_cervo.get("aprendeu", false)) or str(adaptacao_cervo.get("estrategia", "")) != "rastrear" or int(adaptacao_cervo.get("experiencias", 0)) != 2:
		_falhar("O predador não adaptou sua estratégia após a presa romper repetidamente o cerco."); return
	var adaptacao_ave: Dictionary = Comportamento.avaliar_adaptacao_predador_contra_presa(memoria_resposta_presa, "ave_lunar", "floresta_arcana", "mata", 10040)
	if str(adaptacao_ave.get("estrategia", "")) != "rastrear":
		_falhar("O predador não reconheceu a mudança de trajeto da ave."); return
	var adaptacao_bioma: Dictionary = Comportamento.avaliar_adaptacao_predador_contra_presa(memoria_resposta_presa, "cervo_arcano", "floresta_arcana", "deserto", 10040)
	if str(adaptacao_bioma.get("estrategia", "")) != "interceptar":
		_falhar("O aprendizado do predador foi aplicado fora do bioma correto."); return
	var adaptacao_expirada: Dictionary = Comportamento.avaliar_adaptacao_predador_contra_presa(memoria_resposta_presa, "cervo_arcano", "floresta_arcana", "mata", 700100)
	if bool(adaptacao_expirada.get("aprendeu", false)):
		_falhar("O predador manteve uma adaptação vencida."); return
	var temperamento_inicial := {"prudencia":1.0,"agressividade":1.0,"coragem":1.0}
	var quase_morte := Comportamento.evoluir_personalidade_caca_individual(temperamento_inicial, "sobreviveu_quase_morte", 0.18, 2, "encontro|9001")
	var personalidade_quase_morte: Dictionary = quase_morte.get("personalidade", {})
	if float(personalidade_quase_morte.get("prudencia", 1.0)) <= 1.0 or float(personalidade_quase_morte.get("coragem", 1.0)) >= 1.0 or float(personalidade_quase_morte.get("agressividade", 1.0)) >= 1.0:
		_falhar("Sobreviver por pouco não tornou o temperamento de caça mais prudente."); return
	var repeticao_quase_morte := Comportamento.evoluir_personalidade_caca_individual(personalidade_quase_morte, "sobreviveu_quase_morte", 0.18, 2, "encontro|9001", quase_morte.get("historico", []))
	if not bool(repeticao_quase_morte.get("duplicado", false)) or repeticao_quase_morte.get("personalidade") != personalidade_quase_morte:
		_falhar("O mesmo encontro alterou duas vezes a personalidade individual."); return
	var caca_limpa := Comportamento.evoluir_personalidade_caca_individual(temperamento_inicial, "cacada_limpa", 0.95, 0, "cacada|9002")
	var personalidade_vitoriosa: Dictionary = caca_limpa.get("personalidade", {})
	if float(personalidade_vitoriosa.get("coragem", 1.0)) <= 1.0 or float(personalidade_vitoriosa.get("agressividade", 1.0)) <= 1.0:
		_falhar("Uma caçada limpa não fortaleceu gradualmente a iniciativa individual."); return
	var cacada_ferida := Comportamento.evoluir_personalidade_caca_individual(temperamento_inicial, "cacada_com_ferimentos", 0.62, 1, "cacada|9003")
	var personalidade_ferida: Dictionary = cacada_ferida.get("personalidade", {})
	if float(personalidade_ferida.get("prudencia", 1.0)) <= 1.0 or float(personalidade_ferida.get("coragem", 1.0)) >= 1.0:
		_falhar("Uma caçada bem-sucedida com ferimentos não ensinou cautela ao predador."); return
	var quase_falha_caca := Comportamento.evoluir_personalidade_caca_individual(temperamento_inicial, "cacada_quase_falha", 0.20, 2, "cacada|9004")
	if float(quase_falha_caca.get("personalidade", {}).get("prudencia", 1.0)) <= 1.0:
		_falhar("Uma caçada quase fatal não elevou a prudência individual."); return
	var memoria_alvo := [{"especiePresaId":"cervo_arcano","ecossistemaId":"floresta_arcana","bioma":"bosque_nevoento","resultado":"perdeu_rastro","horarioUnix":8000}]
	var memoria_outro_bioma := Comportamento.avaliar_aprendizado_cacada(memoria_alvo, "cervo_arcano", "floresta_arcana", "campo_aberto", 9000)
	if bool(memoria_outro_bioma.get("temAprendizado", false)):
		_falhar("A memória ecológica da caça foi aplicada fora do bioma registrado."); return
	var cauteloso := Comportamento.ajustar_estrategia_por_personalidade_caca("cercar", {"prudencia":1.30,"coragem":0.78,"agressividade":0.90}, "bando_terrestre", 4)
	var ousado := Comportamento.ajustar_estrategia_por_personalidade_caca("perseguir", {"prudencia":0.90,"coragem":1.25,"agressividade":1.30}, "bando_terrestre", 4)
	if cauteloso != "rastrear" or ousado != "perseguir":
		_falhar("Temperamentos diferentes não produziram preferências táticas distintas."); return
	if Comportamento.ajustar_estrategia_por_personalidade_caca("interceptar", {"prudencia":1.30,"coragem":0.70}, "solitario", 1) != "rastrear":
		_falhar("Predador solitário prudente recebeu uma tática coordenada."); return
	var postura_cautelosa := Comportamento.avaliar_postura_caca_individual({"prudencia":1.40,"coragem":0.78,"agressividade":0.82}, "rastreador", 1, 4)
	var postura_ousada := Comportamento.avaliar_postura_caca_individual({"prudencia":0.78,"coragem":1.35,"agressividade":1.35}, "pressionador", 1, 4)
	if float(postura_cautelosa.get("distanciaAproximacao", 0.0)) <= float(postura_ousada.get("distanciaAproximacao", 0.0)):
		_falhar("O predador cauteloso não manteve maior distância de aproximação que o ousado."); return
	if float(postura_cautelosa.get("tempoObservacao", 0.0)) <= float(postura_ousada.get("tempoObservacao", 0.0)):
		_falhar("A prudência individual não aumentou o tempo de observação antes de avançar."); return
	if not bool(postura_cautelosa.get("deveAbandonar", false)) or bool(postura_ousada.get("deveAbandonar", true)):
		_falhar("A persistência individual não diferenciou a desistência após duas falhas."); return
	var postura_solitario := Comportamento.avaliar_postura_caca_individual({"prudencia":1.0,"coragem":1.0,"agressividade":1.0}, "flanqueador", 0, 1)
	if float(postura_solitario.get("deslocamentoLateral", -1.0)) != 0.0 or float(postura_solitario.get("distanciaAproximacao", 0.0)) < 72.0:
		_falhar("Um predador solitário recebeu posicionamento lateral de uma função coordenada."); return
	var postura_bando := Comportamento.avaliar_postura_caca_individual({"prudencia":1.0,"coragem":1.0,"agressividade":1.0}, "flanqueador", 0, 3)
	if float(postura_bando.get("deslocamentoLateral", 0.0)) <= 0.0:
		_falhar("O flanqueador não recebeu um deslocamento lateral físico."); return
	print("TESTE DE COMPORTAMENTO DE CRIATURAS: aprovado.")
	quit(0)
func _falhar(mensagem: String) -> void:
	push_error("TESTE DE COMPORTAMENTO DE CRIATURAS: " + mensagem)
	quit(1)
