extends SceneTree
const RepositorioCriaturas = preload("res://scripts/repositorio_criaturas_servidor.gd")
const RepositorioGrupos = preload("res://scripts/repositorio_grupos_criaturas_servidor.gd")
const MovimentoGrupos = preload("res://scripts/sistema_movimento_grupos.gd")

func _initialize() -> void:
	var sufixo := str(Time.get_ticks_usec())
	var repositorio_criaturas = RepositorioCriaturas.new("user://teste_especies_" + sufixo + ".json")
	var criatura := {
		"id":"especie_grupo_teste",
		"nome":"Lobo das Brumas",
		"descricao":"Espécie usada para testar grupos selvagens.",
		"rank":"C","raridade":"incomum","nivel":12,
		"vidaMaxima":240,"ataque":32,"defesa":18,"manaMaxima":20,
		"agilidade":28,"poderMagico":5,"experienciaBase":30,"perigo":20,
		"ecossistemaId":"floresta_arcana","bioma":"bosque","habitat":"floresta",
		"habilidades":[{"id":"uivo_sonico","nome":"Uivo Sônico","tipo":"som"},{"id":"passo_fantasma","nome":"Passo Fantasma","tipo":"movimento"}],"chefe":false,
		"tabelaDrops":[{"itemId":"pelo_lobo","categoria":"material","familiaMaterialId":"tecido","raridade":"comum","chance":0.4,"quantidadeMinima":1,"quantidadeMaxima":2},{"itemId":"osso_lobo","categoria":"material","familiaMaterialId":"osso","raridade":"comum","chance":0.25,"quantidadeMinima":1,"quantidadeMaxima":1},{"itemId":"presa_lobo","categoria":"material","familiaMaterialId":"presa","raridade":"incomum","chance":0.15,"quantidadeMinima":1,"quantidadeMaxima":1}],
		"ecologia":{
			"grupoReprodutivoId":"canideos_arcana",
			"populacao":{"quantidadeInicial":4,"minima":2,"maxima":8,"nascimentosPorDia":2.0,"mortesPorDia":1.0},
			"populacaoMinimaParaLider":3,
			"equipamentosLider":["espada_ferro","peitoral_malha","anel_poder"],
			"territorio":{"grupoId":"alcateia_teste","centro":{"x":400.0,"y":900.0},"raio":80.0},
			"rotasMigracao":[{"id":"rota_refugio_teste","ecossistemaId":"central","bioma":"planicie","habitat":"planicie","territorio":{"grupoId":"alcateia_refugio","centro":{"x":1100.0,"y":1200.0},"raio":60.0}}]
		}
	}
	if not bool(repositorio_criaturas.registrar_criatura_gerada(criatura).get("ok", false)):
		_falhar("Não registrou a espécie de teste."); return
	var individuo_referencia := {"especieId":"especie_grupo_teste","atributos":{"vidaMaxima":300,"ataque":40,"defesa":22,"manaMaxima":24,"agilidade":35,"poderMagico":9},"habilidadesHibridasPotenciais":[{"id":"origem::uivo_sonico","habilidade":{"id":"uivo_sonico","nome":"Uivo Sônico"}}],"assinaturaFenotipica":"fenotipo_teste","perfilGenetico":{"geracao":3}}
	var evidencias_estabilidade := {"especieEmergente":true,"geracoesObservadas":[1,2,3],"geracoesReprodutoras":[1,2],"paresReprodutivos":["par_1","par_2"],"ancestralidade":["especie_grupo_teste","especie_aliada_teste"],"nascimentosObservados":5}
	var especie_nascida := repositorio_criaturas.registrar_especie_emergente("especie_grupo_teste","linhagem_teste_123",individuo_referencia,evidencias_estabilidade)
	if not bool(especie_nascida.get("ok", false)):
		_falhar("Não registrou espécie emergente após estabilidade comprovada: " + str(especie_nascida.get("erro", ""))); return
	var especie_independente: Dictionary = repositorio_criaturas.obter_criatura(str(especie_nascida.get("criatura", {}).get("id", "")))
	if especie_independente.is_empty() or str(especie_independente.get("identidadeBiologica", "")) != "especie_independente" or str(especie_independente.get("ecologia", {}).get("grupoReprodutivoId", "")) != str(especie_independente.get("id", "")):
		_falhar("A espécie emergente não recebeu identidade ou grupo reprodutivo independente."); return
	var caminho := "user://teste_grupos_" + sufixo + ".json"
	var grupos = RepositorioGrupos.new(caminho, repositorio_criaturas)
	var bloqueado_sem_vagas := grupos.criar_grupo_para_criatura("especie_grupo_teste", 998, 0)
	if bool(bloqueado_sem_vagas.get("ok", false)) or not grupos.obter_grupo("alcateia_teste").is_empty():
		_falhar("Persistiu um grupo mesmo sem nenhuma vaga para a fauna."); return
	var bloqueado_por_limite := grupos.criar_grupo_para_criatura("especie_grupo_teste", 999, 3)
	if bool(bloqueado_por_limite.get("ok", false)) or not grupos.obter_grupo("alcateia_teste").is_empty():
		_falhar("Persistiu um grupo cuja população inicial excede a capacidade disponível."); return
	var criado := grupos.criar_grupo_para_criatura("especie_grupo_teste", 1000, 4)
	if not bool(criado.get("ok", false)):
		_falhar("Não criou grupo a partir da espécie registrada: " + str(criado.get("erro", ""))); return
	var grupo: Dictionary = criado["grupo"]
	if grupo["individuos"].size() != 4 or str(grupo["grupoId"]) != "alcateia_teste":
		_falhar("Quantidade inicial ou identidade do grupo incorreta."); return
	var ids := {}
	for individuo in grupo["individuos"]:
		var id := str(individuo.get("individuoId", ""))
		if id.is_empty() or ids.has(id) or not bool(individuo.get("vivo", false)):
			_falhar("Indivíduo inicial inválido ou duplicado."); return
		ids[id] = true
		var posicao: Dictionary = individuo["posicaoMundo"]
		if Vector2(posicao.x, posicao.y).distance_to(Vector2(400, 900)) > 80.01:
			_falhar("Indivíduo surgiu fora do território."); return
	if grupo["liderAtual"].is_empty():
		_falhar("Grupo elegível não recebeu líder natural."); return
	var individuo_ferido_id := str(grupo["individuos"][0].get("individuoId", ""))
	var estado_ferido := {
		"vida":120,
		"vidaMaxima":300,
		"estadoAnatomicoPartes":{"cauda":{"estado":"amputado","dano":90,"resistencia":60}},
		"eventosAnatomicos":[{"eventoId":individuo_ferido_id + ":cauda:90","parteId":"cauda","estadoNovo":"amputado"}],
		"partesDanificadas":["cauda"],
		"partesIntactas":["cabeca","pernas"]
	}
	var sobrevivencia := grupos.registrar_sobrevivencia_combate("alcateia_teste", individuo_ferido_id, "encontro_ferimento_teste", ["uid_jogador_a","uid_jogador_b"], estado_ferido, 1000)
	if not bool(sobrevivencia.get("ok", false)):
		_falhar("Não persistiu a sobrevivência ferida: " + str(sobrevivencia.get("erro", ""))); return
	var individuo_salvo: Dictionary = grupos.obter_grupo("alcateia_teste").get("individuos", [])[0]
	var memoria_anatomica_individual: Array = individuo_salvo.get("aprendizadoAnatomicoIndividual", [])
	var aprendeu_cauda_diretamente := false
	for memoria_individual in memoria_anatomica_individual:
		if str(memoria_individual.get("parteId", "")) == "cauda":
			aprendeu_cauda_diretamente = str(memoria_individual.get("origemAprendizado", "")) == "experiencia_direta" and is_equal_approx(float(memoria_individual.get("confianca", 0.0)), 1.0)
	if not aprendeu_cauda_diretamente:
		_falhar("O sobrevivente não conservou a própria experiência anatômica direta."); return
	var memorias_trauma_individuais: Array = individuo_salvo.get("memoriasTraumaExploracao", [])
	if memorias_trauma_individuais.size() != 1:
		_falhar("A sobrevivência com 40% de vida não registrou uma memória traumática espacial."); return
	var trauma_persistido: Dictionary = memorias_trauma_individuais[0]
	if not trauma_persistido.get("jogadoresUids", []).has("uid_jogador_a") or int(trauma_persistido.get("expiraUnix", 0)) != 605800 or int(trauma_persistido.get("severidade", 0)) != 2:
		_falhar("A memória traumática não preservou ameaça, duração e severidade esperadas."); return

	if not bool(individuo_salvo.get("vivo", false)) or not bool(individuo_salvo.get("feridoAposCombate", false)) or str(individuo_salvo.get("estadoAnatomicoPartes", {}).get("cauda", {}).get("estado", "")) != "amputado":
		_falhar("Ferimento anatômico não permaneceu no mesmo indivíduo sobrevivente."); return
	if str(individuo_salvo.get("estadoEmocional", "")) != "furioso" or individuo_salvo.get("memoriaAmeacasJogadores", []).size() != 2:
		_falhar("Memória hostil contra os jogadores não foi registrada."); return
	var grupo_com_aprendizado: Dictionary = grupos.obter_grupo("alcateia_teste")
	var memoria_observada: Array = grupo_com_aprendizado.get("memoriaEcologica", [])
	var observacao_cauda_encontrada := false
	for registro_observado in memoria_observada:
		if str(registro_observado.get("encontroId", "")) == "encontro_ferimento_teste":
			observacao_cauda_encontrada = str(registro_observado.get("perigo", "")) == "invasor" and registro_observado.get("partesDanificadasObservadas", []).has("cauda")
			break
	if not observacao_cauda_encontrada:
		_falhar("O grupo não aprendeu coletivamente qual parte foi ferida pelo invasor."); return
	var grupo_teste_filhote: Dictionary = grupo_com_aprendizado.duplicate(true)
	var filhote_aprendizado := grupos._criar_individuo(grupo_teste_filhote, criatura, RandomNumberGenerator.new(), true)
	var heranca_individual_encontrada := false
	for memoria_herdada_individual in filhote_aprendizado.get("aprendizadoAnatomicoHerdado", []):
		if str(memoria_herdada_individual.get("parteId", "")) == "cauda":
			heranca_individual_encontrada = str(memoria_herdada_individual.get("origemAprendizado", "")) == "heranca_familiar" and float(memoria_herdada_individual.get("confianca", 1.0)) < 1.0
	if not heranca_individual_encontrada:
		_falhar("O filhote não recebeu uma versão indireta e menos confiável da experiência individual."); return
	var heranca_ferimento_encontrada := false
	for lembranca_herdada in filhote_aprendizado.get("aprendizadoDefensivoHerdado", []):
		if str(lembranca_herdada.get("perigo", "")) == "invasor":
			heranca_ferimento_encontrada = str(lembranca_herdada.get("nivelConhecimento", "")) == "indireto" and lembranca_herdada.get("partesDanificadasObservadas", []).has("cauda")
			break
	if not heranca_ferimento_encontrada:
		_falhar("O filhote não herdou o aviso ecológico sobre o ferimento observado."); return
	var aliado_com_alerta: Dictionary = grupos.obter_grupo("alcateia_teste").get("individuos", [])[1]
	var alerta_indireto_encontrado := false
	for alerta in aliado_com_alerta.get("memoriaAmeacasJogadores", []):
		if str(alerta.get("uid", "")) == "uid_jogador_a" and str(alerta.get("origemAprendizado", "")) == "relato_grupo":
			alerta_indireto_encontrado = int(alerta.get("expiraUnix", 0)) == 87400
			break
	if not alerta_indireto_encontrado or float(aliado_com_alerta.get("raivaContraJogadores", 0.0)) > 0.05:
		_falhar("O grupo não compartilhou um alerta indireto limitado sem transferir a raiva do sobrevivente."); return
	var aliado_sobreviveu := grupos.registrar_sobrevivencia_combate(
		"alcateia_teste", str(aliado_com_alerta.get("individuoId", "")),
		"encontro_direto_aliado_teste", ["uid_jogador_a"],
		{"vida":180,"vidaMaxima":300}, 1002
	)
	if not bool(aliado_sobreviveu.get("ok", false)):
		_falhar("Não registrou experiência direta posterior de um membro alertado."); return
	var memoria_promovida: Array = aliado_sobreviveu.get("individuo", {}).get("memoriaAmeacasJogadores", [])
	var promoveu_para_direta := false
	for registro_promovido in memoria_promovida:
		if str(registro_promovido.get("uid", "")) == "uid_jogador_a":
			promoveu_para_direta = str(registro_promovido.get("origemAprendizado", "")) == "experiencia_direta" and not registro_promovido.has("expiraUnix")
			break
	if not promoveu_para_direta:
		_falhar("Experiência direta posterior não substituiu corretamente o alerta indireto temporário."); return
	var repeticao_sobrevivencia := grupos.registrar_sobrevivencia_combate("alcateia_teste", individuo_ferido_id, "encontro_ferimento_teste", ["uid_jogador_a","uid_jogador_b"], estado_ferido, 1001)
	if not bool(repeticao_sobrevivencia.get("ok", false)) or not bool(repeticao_sobrevivencia.get("duplicado", false)):
		_falhar("Sobrevivência repetida não foi tratada de forma idempotente."); return
	var grupos_reabertos_ferimento = RepositorioGrupos.new(caminho, repositorio_criaturas)
	var individuo_reaberto: Dictionary = grupos_reabertos_ferimento.obter_grupo("alcateia_teste").get("individuos", [])[0]
	if str(individuo_reaberto.get("estadoAnatomicoPartes", {}).get("cauda", {}).get("estado", "")) != "amputado":
		_falhar("Ferimento anatômico foi perdido ao reabrir o repositório."); return
	var movimento := MovimentoGrupos.avancar(grupo, 1.0, 54321)
	if not bool(movimento.get("ok", false)):
		_falhar("Não movimentou os indivíduos do grupo."); return
	grupo = movimento["grupo"]
	if not grupos.salvar_movimento_grupo("alcateia_teste", grupo["individuos"], 1001):
		_falhar("Não persistiu as posições atualizadas."); return
	if int(grupos.obter_grupo("alcateia_teste").get("ultimaMovimentacaoUnix", 0)) != 1001:
		_falhar("Relógio de movimento não foi persistido separadamente."); return
	var posicoes_invalidas: Array = grupo["individuos"].duplicate(true)
	var primeira_posicao: Dictionary = posicoes_invalidas[0]["posicaoMundo"]
	primeira_posicao["x"] = 1200.0
	posicoes_invalidas[0]["posicaoMundo"] = primeira_posicao
	if grupos.salvar_movimento_grupo("alcateia_teste", posicoes_invalidas, 1002):
		_falhar("Aceitou movimento fora do território."); return
	var fuga := grupos.fugir_da_devastacao("alcateia_teste", Vector2(400.0,900.0), 30.0, 87401)
	if not bool(fuga.get("ok", false)) or not bool(fuga.get("fugiu", false)):
		_falhar("O grupo não migrou coletivamente para um habitat seguro: " + str(fuga)); return
	grupo = grupos.obter_grupo("alcateia_teste")
	if str(grupo.get("bioma", "")) != "planicie" or grupo.get("retornoDevastacao", {}).is_empty():
		_falhar("A migração não preservou o habitat de origem para retorno."); return
	var memoria_rota_coletiva: Array = grupo.get("memoriaRotasSeguras", [])
	if memoria_rota_coletiva.size() != 1 or str(memoria_rota_coletiva[0].get("origemAprendizado", "")) != "experiencia_coletiva" or int(memoria_rota_coletiva[0].get("sucessos", 0)) != 1:
		_falhar("O grupo não registrou a rota que comprovadamente o retirou da devastação."); return
	var grupo_na_origem := grupo.duplicate(true)
	grupo_na_origem["ecossistemaId"] = str(memoria_rota_coletiva[0].get("ecossistemaOrigemId", ""))
	grupo_na_origem["bioma"] = str(memoria_rota_coletiva[0].get("biomaOrigem", ""))
	var rota_aprendida_teste: Dictionary = {}
	for rota_teste in grupo_na_origem.get("rotasMigracao", []):
		if str(rota_teste.get("id", "")) == str(fuga.get("rotaId", "")):
			rota_aprendida_teste = rota_teste
			break
	if rota_aprendida_teste.is_empty():
		_falhar("A rota utilizada não permaneceu identificável no catálogo migratório."); return
	var pontuacao_rota_aprendida := grupos.pontuar_rota_migracao_aprendida(grupo_na_origem, rota_aprendida_teste, 87402)
	var rota_desconhecida := {"id":"rota_ainda_nao_testada"}
	if pontuacao_rota_aprendida <= grupos.pontuar_rota_migracao_aprendida(grupo_na_origem, rota_desconhecida, 87402):
		_falhar("A rota que já salvou o grupo não recebeu prioridade sobre uma rota sem histórico."); return
	if grupos.pontuar_rota_migracao_aprendida(grupo_na_origem, rota_aprendida_teste, 87401 + 2592001) > 0.0:
		_falhar("O aprendizado da rota continuou influenciando a escolha depois de 30 dias."); return
	var marca_ainda_ativa := [{"x":400.0,"y":900.0,"raio":30.0,"expiraUnix":90000}]
	var retorno_bloqueado := grupos.retornar_da_devastacao("alcateia_teste", marca_ainda_ativa, 87402)
	if not bool(retorno_bloqueado.get("ok", false)) or bool(retorno_bloqueado.get("retornou", false)):
		_falhar("O grupo retornou enquanto o território ainda estava devastado."); return
	var retorno_sem_alimento := grupos.retornar_da_devastacao("alcateia_teste", [], 90000, 0.2)
	if not bool(retorno_sem_alimento.get("ok", false)) or bool(retorno_sem_alimento.get("retornou", false)) or str(retorno_sem_alimento.get("motivo", "")) != "alimento_insuficiente":
		_falhar("Grupo retornou a um habitat ainda sem oferta alimentar suficiente."); return
	var retorno := grupos.retornar_da_devastacao("alcateia_teste", [], 90001, 0.9)
	if not bool(retorno.get("ok", false)) or not bool(retorno.get("retornou", false)):
		_falhar("O grupo não retomou o território após a recuperação."); return
	grupo = grupos.obter_grupo("alcateia_teste")
	if str(grupo.get("bioma", "")) != "bosque" or not grupo.get("retornoDevastacao", {}).is_empty():
		_falhar("O grupo não restaurou o habitat original corretamente."); return
	var duplicado := grupos.criar_grupo_para_criatura("especie_grupo_teste", 1000)
	if bool(duplicado.get("ok", false)):
		_falhar("Permitiu criar grupo duplicado."); return
	var avancado := grupos.avancar_grupo("alcateia_teste", 87400, 1.0)
	if not bool(avancado.get("ok", false)):
		_falhar("Falhou ao avançar a população."); return
	if int(avancado.get("quantidade", -1)) != 4 or int(avancado.get("nascimentos", 0)) != 1 or int(avancado.get("mortesNaturais", 0)) != 1:
		_falhar("Nascimentos e mortes não foram refletidos nos indivíduos."); return
	grupo = grupos.obter_grupo("alcateia_teste")
	var vivos := 0
	var nascimento_offline_validado := false
	for individuo in grupo["individuos"]:
		if bool(individuo.get("vivo", true)):
			vivos += 1
		if int(individuo.get("nascimentoUnix", 0)) > 1000 and int(individuo.get("nascimentoUnix", 0)) < 87400:
			nascimento_offline_validado = true
	if vivos != 4:
		_falhar("Quantidade de indivíduos vivos não corresponde ao estado populacional."); return
	if not nascimento_offline_validado:
		_falhar("Filhote do período offline recebeu horário de nascimento incorreto."); return
	var lider_id := str(grupo["liderAtual"].get("individuoId", ""))
	if lider_id.is_empty():
		_falhar("Grupo deveria manter líder antes do teste de combate."); return
	var morte := grupos.aplicar_dano_ecologico("alcateia_teste", lider_id, 100000, 87401)
	if not bool(morte.get("ok", false)) or not bool(morte.get("morreu", false)):
		_falhar("Dano ecológico letal não foi aplicado."); return
	var grupo_apos_combate: Dictionary = grupos.obter_grupo("alcateia_teste")
	if int(grupo_apos_combate["populacaoEstado"]["quantidade"]) != 3:
		_falhar("Morte ecológica não reduziu a população."); return
	if str(grupo_apos_combate["liderAtual"].get("individuoId", "")) == lider_id:
		_falhar("Líder morto não foi substituído."); return
	var reaberto = RepositorioGrupos.new(caminho, repositorio_criaturas)
	var grupo_atual: Dictionary = reaberto.obter_grupo("alcateia_teste")
	var individuo_para_domesticar := ""
	for membro in grupo_atual.get("individuos", []):
		if bool(membro.get("vivo", true)):
			individuo_para_domesticar = str(membro.get("individuoId", ""))
			break
	var derrota_jogador := reaberto.registrar_derrota_em_combate("alcateia_teste", individuo_para_domesticar, "uid_teste", 87402)
	if not bool(derrota_jogador.get("ok", false)):
		_falhar("Não registrou criatura derrotada por jogador: " + str(derrota_jogador.get("erro", ""))); return
	var domesticar := reaberto.registrar_domesticacao_individuo("alcateia_teste", individuo_para_domesticar, 87403)
	if not bool(domesticar.get("ok", false)):
		_falhar("Não permitiu domesticar corpo derrotado: " + str(domesticar.get("erro", ""))); return
	if reaberto.obter_grupo("alcateia_teste").is_empty():
		_falhar("Grupo não persistiu após reabrir o repositório."); return
	var especie_aliada: Dictionary = criatura.duplicate(true)
	especie_aliada["id"] = "especie_aliada_teste"
	especie_aliada["nome"] = "Lobo Aliado"
	especie_aliada["ecologia"]["territorio"] = {"grupoId":"alcateia_aliada_teste","centro":{"x":430.0,"y":900.0},"raio":70.0}
	especie_aliada["ecologia"]["velocidadePerseguicao"] = 48.0
	if not bool(repositorio_criaturas.registrar_criatura_gerada(especie_aliada).get("ok", false)):
		_falhar("Não registrou espécie aliada."); return
	var aliado_criado := reaberto.criar_grupo_para_criatura("especie_aliada_teste", 1000)
	if not bool(aliado_criado.get("ok", false)):
		_falhar("Não criou grupo aliado."); return
	var social := reaberto.registrar_interacao_social("alcateia_teste", "alcateia_aliada_teste", "cooperacao", 91000)
	if not bool(social.get("ok", false)):
		_falhar("Não registrou relação social para teste de alerta."); return
	var social_cultura_1 := reaberto.registrar_interacao_social("alcateia_teste", "alcateia_aliada_teste", "cooperacao", 92000)
	var social_cultura_2 := reaberto.registrar_interacao_social("alcateia_teste", "alcateia_aliada_teste", "cooperacao", 92001)
	var social_cultura_3 := reaberto.registrar_interacao_social("alcateia_teste", "alcateia_aliada_teste", "cooperacao", 92002)
	if not bool(social_cultura_1.get("ok", false)) or not bool(social_cultura_2.get("ok", false)) or not bool(social_cultura_3.get("ok", false)):
		_falhar("Não registrou experiências para formar tradição cultural."); return
	var grupo_alianca: Dictionary = reaberto.obter_grupo("alcateia_teste")
	if grupo_alianca.get("culturaGrupo", {}).get("aliancas", []).is_empty():
		_falhar("Cooperações repetidas não formaram uma aliança cultural."); return
	var especie_comunidade: Dictionary = criatura.duplicate(true)
	especie_comunidade["id"] = "especie_comunidade_teste"
	especie_comunidade["nome"] = "Lobo da Comunidade"
	especie_comunidade["ecologia"]["territorio"] = {"grupoId":"alcateia_terceira_teste","centro":{"x":600.0,"y":900.0},"raio":65.0}
	if not bool(repositorio_criaturas.registrar_criatura_gerada(especie_comunidade).get("ok", false)):
		_falhar("Não registrou terceira espécie para teste de comunidade."); return
	var terceira_criada := reaberto.criar_grupo_para_criatura("especie_comunidade_teste", 1000)
	if not bool(terceira_criada.get("ok", false)):
		_falhar("Não criou terceiro grupo para comunidade cultural."); return
	# Simula uma perseguição iniciada antes de três dias offline. O predador
	# pode alcançar a presa, mas a recuperação nunca inicia combate nem aplica dano.
	var banco_perseguicao: Dictionary = reaberto._ler_banco()
	var grupos_perseguicao: Dictionary = banco_perseguicao.get("grupos", {})
	var predador_offline: Dictionary = grupos_perseguicao["alcateia_aliada_teste"].duplicate(true)
	var territorio_predador: Dictionary = predador_offline.get("territorio", {}).duplicate(true)
	territorio_predador["centro"] = {"x":700.0,"y":900.0}
	predador_offline["territorio"] = territorio_predador
	for indice_predador in range(predador_offline.get("individuos", []).size()):
		var membro_predador: Dictionary = predador_offline["individuos"][indice_predador].duplicate(true)
		var posicao_predador: Dictionary = membro_predador.get("posicaoMundo", {})
		membro_predador["posicaoMundo"] = {"x":float(posicao_predador.get("x",430.0)) + 270.0,"y":float(posicao_predador.get("y",300.0))}
		predador_offline["individuos"][indice_predador] = membro_predador
	predador_offline["perseguicaoAtual"] = {"grupoAlvoId":"alcateia_teste","iniciadaUnix":100000,"ultimaAtualizacaoUnix":100000,"estado":"seguindo"}
	grupos_perseguicao["alcateia_aliada_teste"] = predador_offline
	banco_perseguicao["grupos"] = grupos_perseguicao
	if not reaberto._gravar_banco(banco_perseguicao):
		_falhar("Não preparou persistência de perseguição offline."); return
	var perseguiu_offline := reaberto.avancar_perseguicoes(1.0, 100000 + 3 * 86400, true)
	if not bool(perseguiu_offline.get("ok", false)):
		_falhar("Não recuperou perseguição após três dias offline: " + str(perseguiu_offline.get("erro", ""))); return
	var predador_recuperado: Dictionary = reaberto.obter_grupo("alcateia_aliada_teste")
	var estado_perseguicao := str(predador_recuperado.get("perseguicaoAtual", {}).get("estado", ""))
	if estado_perseguicao != "alcancou_alvo" or predador_recuperado.get("perseguicaoAtual", {}).has("confrontoUnix"):
		_falhar("Perseguição offline não alcançou a presa com segurança ou iniciou combate automaticamente. estado=" + estado_perseguicao + "; alvo=" + str(reaberto.obter_grupo("alcateia_teste").get("territorio", {})) + "; predador=" + str(predador_recuperado.get("territorio", {}))); return
	for ciclo in range(2):
		var alianca_terceira := reaberto.registrar_interacao_social("alcateia_aliada_teste", "alcateia_terceira_teste", "cooperacao", 92500 + ciclo)
		if not bool(alianca_terceira.get("ok", false)):
			_falhar("Não estabeleceu aliança com o terceiro grupo."); return
	var comunidade_grupo: Dictionary = reaberto.obter_grupo("alcateia_terceira_teste")
	if comunidade_grupo.get("culturaGrupo", {}).get("comunidadeCultural", {}).is_empty():
		_falhar("Rede de três grupos aliados não fundou uma comunidade cultural."); return
	var grupo_a_uniao: Dictionary = reaberto.obter_grupo("alcateia_teste")
	var grupo_b_uniao: Dictionary = reaberto.obter_grupo("alcateia_aliada_teste")
	var adulto_a_id := ""
	var adulto_b_id := ""
	for adulto in grupo_a_uniao.get("individuos", []):
		if bool(adulto.get("vivo", false)) and str(adulto.get("faseVida", "")) == "adulto":
			adulto_a_id = str(adulto.get("individuoId", "")); break
	for adulto in grupo_b_uniao.get("individuos", []):
		if bool(adulto.get("vivo", false)) and str(adulto.get("faseVida", "")) == "adulto":
			adulto_b_id = str(adulto.get("individuoId", "")); break
	var uniao := reaberto.registrar_uniao_intergrupos("alcateia_teste", adulto_a_id, "alcateia_aliada_teste", adulto_b_id, 92600)
	if not bool(uniao.get("ok", false)):
		_falhar("Espécies com grupo reprodutivo explicitamente compartilhado não formaram união: " + str(uniao.get("erro", ""))); return
	var hibrido := reaberto.gerar_filhote_hibrido(str(uniao.get("uniao", {}).get("id", "")), "alcateia_teste", adulto_a_id, "alcateia_aliada_teste", adulto_b_id, 92601)
	if not bool(hibrido.get("ok", false)):
		_falhar("Não gerou descendente híbrido a partir da união registrada: " + str(hibrido.get("erro", ""))); return
	var dados_hibrido: Dictionary = hibrido.get("filhote", {})
	if str(dados_hibrido.get("identidadeBiologica", "")) != "hibrido" or dados_hibrido.get("linhagemHibrida", []).size() != 2 or dados_hibrido.get("progenitores", {}).is_empty():
		_falhar("Descendente híbrido não preservou identidade e linhagem dos dois progenitores."); return
	if str(dados_hibrido.get("linhagemHibridaId", "")).is_empty() or int(dados_hibrido.get("geracaoHibrida", 0)) != 1:
		_falhar("Híbrido não recebeu identidade persistente de linhagem e geração inicial."); return
	var banco_linhagens: Dictionary = reaberto._ler_banco().get("linhagensHibridas", {})
	var registro_linhagem: Dictionary = banco_linhagens.get(str(dados_hibrido.get("linhagemHibridaId", "")), {})
	if str(registro_linhagem.get("estado", "")) != "em_observacao" or bool(registro_linhagem.get("especieEmergente", true)) or registro_linhagem.get("geracoesObservadas", []).size() != 1:
		_falhar("Linhagem recém-formada foi promovida a espécie sem evidência de gerações sucessivas."); return
	var estabilidade_incompleta := {"geracoesObservadas":[1,2,3],"geracoesReprodutoras":[1,2],"paresReprodutivos":["par_a","par_b"],"individuosRegistrados":["a","b","c","d","e"]}
	if not reaberto._avaliar_estabilidade_linhagem(estabilidade_incompleta):
		_falhar("Não reconheceu estabilidade quando todas as evidências reprodutivas estão presentes."); return
	estabilidade_incompleta["geracoesReprodutoras"] = [1]
	if reaberto._avaliar_estabilidade_linhagem(estabilidade_incompleta):
		_falhar("Promoveu linhagem sem comprovar reprodução da geração F2."); return
	if str(dados_hibrido.get("assinaturaFenotipica", "")).is_empty() or dados_hibrido.get("perfilGenetico", {}).is_empty():
		_falhar("Híbrido inicial não registrou perfil genético e assinatura fenotípica."); return
	var reproducao_invalida := reaberto.gerar_filhote_linhagem_hibrida("alcateia_teste", str(dados_hibrido.get("individuoId", "")), str(dados_hibrido.get("individuoId", "")), 92602)
	if bool(reproducao_invalida.get("ok", false)):
		_falhar("Permitiu que um híbrido se reproduzisse consigo mesmo."); return
	var grupo_hibrido: Dictionary = reaberto.obter_grupo("alcateia_teste")
	var quantidade_apos_hibrido := int(grupo_hibrido.get("populacaoEstado", {}).get("quantidade", 0))
	var registros_hibridos: Array = grupo_hibrido.get("culturaGrupo", {}).get("nascimentosHibridos", [])
	if quantidade_apos_hibrido != 3 or registros_hibridos.is_empty():
		_falhar("Nascimento híbrido não atualizou a população e o registro cultural. População=" + str(quantidade_apos_hibrido) + "; registros=" + str(registros_hibridos.size())); return
	if dados_hibrido.get("habilidadesHibridasPotenciais", []).size() < 2 or not dados_hibrido.get("habilidadesHibridasDesbloqueadas", []).is_empty():
		_falhar("Híbrido não guardou habilidades das duas linhagens sem desbloqueá-las antes do crescimento."); return
	var crescimento_hibrido := reaberto.avancar_grupo("alcateia_teste", 92601 + 2 * 86400, 1.0, 0.0)
	if not bool(crescimento_hibrido.get("ok", false)):
		_falhar("Não avançou o desenvolvimento do híbrido: " + str(crescimento_hibrido.get("erro", ""))); return
	var grupo_crescido: Dictionary = reaberto.obter_grupo("alcateia_teste")
	var hibrido_crescido: Dictionary = {}
	for membro_crescido in grupo_crescido.get("individuos", []):
		if str(membro_crescido.get("individuoId", "")) == str(dados_hibrido.get("individuoId", "")):
			hibrido_crescido = membro_crescido
			break
	if str(hibrido_crescido.get("estagioHibrido", "")) != "juvenil" or hibrido_crescido.get("habilidadesHibridasDesbloqueadas", []).size() != 1:
		_falhar("Híbrido não evoluiu para juvenil e desbloqueou sua primeira habilidade herdada."); return
	var grupo_cultural_reacao: Dictionary = reaberto.obter_grupo("alcateia_teste")
	grupo_cultural_reacao["culturaGrupo"] = {"tradicoes":[
		{"id":"vigilia_coletiva","forca":4,"criadaUnix":93000,"ultimaPraticaUnix":93000},
		{"id":"defesa_territorial","forca":3,"criadaUnix":93000,"ultimaPraticaUnix":93000}
	],"geracao":2}
	if reaberto._forca_tradicao_cultural(grupo_cultural_reacao, "vigilia_coletiva", 93001) != 4:
		_falhar("Tradição recente não foi reconhecida pelo sistema de comportamento."); return
	if reaberto._forca_tradicao_cultural(grupo_cultural_reacao, "vigilia_coletiva", 93000 + 1209601) != 0:
		_falhar("Tradição abandonada continuou ativa após o prazo de adaptação."); return
	var cultura_teste: Dictionary = reaberto.obter_grupo("alcateia_teste").get("culturaGrupo", {})
	var encontrou_tradicao := false
	for tradicao in cultura_teste.get("tradicoes", []):
		if str(tradicao.get("id", "")) == "caca_cooperativa":
			encontrou_tradicao = true
	if not encontrou_tradicao:
		_falhar("Grupo não desenvolveu tradição após cooperações repetidas."); return
	reaberto._inicializar_cultura_especie(grupo_cultural_reacao, criatura, 93000)
	var perfil_cultural: Dictionary = grupo_cultural_reacao.get("culturaGrupo", {}).get("perfilEspecie", {})
	if perfil_cultural.is_empty():
		_falhar("Grupo não recebeu identidade cultural específica da espécie."); return
	if perfil_cultural.get("linguagemSinais", {}).is_empty() or str(perfil_cultural.get("hierarquia", "")).is_empty() or perfil_cultural.get("costumesEcossistema", []).is_empty():
		_falhar("Perfil cultural não definiu sinais, hierarquia e costumes ecológicos."); return
	var par_a := {"individuoId":"par_a","grupoId":"grupo_teste","vivo":true,"faseVida":"adulto","ritualPreferido":"canto_de_pareamento","tradicoesCulturaisHerdadas":[{"id":"vigilia_coletiva"}]}
	var par_b := {"individuoId":"par_b","grupoId":"grupo_teste","vivo":true,"faseVida":"adulto","ritualPreferido":"canto_de_pareamento","tradicoesCulturaisHerdadas":[{"id":"vigilia_coletiva"}]}
	var par_c := {"individuoId":"par_c","grupoId":"grupo_teste","vivo":true,"faseVida":"adulto","ritualPreferido":"oferta_de_alimento","tradicoesCulturaisHerdadas":[]}
	var afinidade_cultural := reaberto.avaliar_compatibilidade_cultural(par_a, par_b, perfil_cultural)
	var afinidade_diferente := reaberto.avaliar_compatibilidade_cultural(par_a, par_c, perfil_cultural)
	if not bool(afinidade_cultural.get("compativel", false)) or float(afinidade_cultural.get("pontuacao", 0.0)) <= float(afinidade_diferente.get("pontuacao", 0.0)):
		_falhar("Preferências rituais e tradições não influenciaram a compatibilidade de parceiros."); return
	var par_filhote := reaberto._selecionar_par_acasalamento_cultural({"individuos":[par_a,par_b,par_c],"culturaGrupo":grupo_cultural_reacao.get("culturaGrupo", {})}, 95000, {})
	if par_filhote.is_empty() or str(par_filhote.get("progenitorAId", "")) != "par_a" or str(par_filhote.get("progenitorBId", "")) != "par_b":
		_falhar("Seleção cultural não escolheu o par adulto mais compatível."); return
	var individuo_infantil := reaberto._criar_individuo(grupo_cultural_reacao, criatura, RandomNumberGenerator.new(), true)
	if str(individuo_infantil.get("ritualPreferido", "")).is_empty():
		_falhar("Indivíduo não recebeu preferência cultural de pareamento."); return
	var filhote_cultural := reaberto._criar_individuo(grupo_cultural_reacao, criatura, RandomNumberGenerator.new(), true)
	if str(filhote_cultural.get("ritualNascimento", "")).is_empty() or filhote_cultural.get("perfilCulturalHerdado", {}).is_empty():
		_falhar("Filhote não recebeu ritual e herança cultural da espécie."); return
	var reconhecedor := {"individuoId":"reconhecedor","vivo":true,"membrosReconhecidos":[]}
	var reconhecido := {"individuoId":"reconhecido","vivo":true}
	reaberto._registrar_reconhecimento_cultural(reconhecedor, reconhecido, "grupo_visitante", 94000)
	reaberto._registrar_reconhecimento_cultural(reconhecedor, reconhecido, "grupo_visitante", 94001)
	if reconhecedor.get("membrosReconhecidos", []).size() != 1 or int(reconhecedor["membrosReconhecidos"][0].get("encontros", 0)) != 2:
		_falhar("Reconhecimento de membro não acumulou encontros sem duplicar identidade."); return
	var grupo_lider_a: Dictionary = reaberto.obter_grupo("alcateia_teste")
	var grupo_lider_b: Dictionary = reaberto.obter_grupo("alcateia_aliada_teste")
	reaberto._registrar_confronto_liderancas_culturais(grupo_lider_a, grupo_lider_b, 94999)
	if grupo_lider_a.get("culturaGrupo", {}).get("disputasLideranca", []).is_empty() or str(grupo_lider_a["culturaGrupo"]["disputasLideranca"][-1].get("resultado", "")) != "conflito_registrado_sem_vencedor":
		_falhar("Conflito entre líderes não foi registrado sem presumir vencedor."); return
	var conflito_herdado_1 := reaberto.registrar_interacao_social("alcateia_teste", "alcateia_aliada_teste", "conflito", 94990)
	var conflito_herdado_2 := reaberto.registrar_interacao_social("alcateia_teste", "alcateia_aliada_teste", "conflito", 94991)
	if not bool(conflito_herdado_1.get("ok", false)) or not bool(conflito_herdado_2.get("ok", false)):
		_falhar("Não registrou rivalidade entre grupos para herança cultural."); return
	var grupo_rival: Dictionary = reaberto.obter_grupo("alcateia_teste")
	var filhote_rival := reaberto._criar_individuo(grupo_rival, criatura, RandomNumberGenerator.new(), true)
	if filhote_rival.get("rivalidadesHerdadas", []).is_empty():
		_falhar("Filhote não herdou memória cultural de rivalidades."); return
	# Isola a prova de alcance: os testes anteriores podem migrar os grupos e alterar suas posições.
	# Reposiciona os dois grupos conhecidos em pontos explícitos do mesmo ecossistema.
	var banco_alerta: Dictionary = reaberto._ler_banco()
	var grupos_alerta: Dictionary = banco_alerta.get("grupos", {}).duplicate(true)
	for configuracao_alerta in [{"id":"alcateia_teste","centro":Vector2(400.0, 900.0)},{"id":"alcateia_aliada_teste","centro":Vector2(600.0, 900.0)}]:
		var grupo_alerta: Dictionary = grupos_alerta.get(str(configuracao_alerta["id"]), {}).duplicate(true)
		if grupo_alerta.is_empty():
			_falhar("Grupo necessário para o teste de alcance não existe."); return
		var membros_alerta: Array = grupo_alerta.get("individuos", []).duplicate(true)
		if str(configuracao_alerta["id"]) == "alcateia_aliada_teste":
			var vivos_no_cenario := 0
			for membro_cenario in membros_alerta:
				if bool(membro_cenario.get("vivo", false)):
					vivos_no_cenario += 1
			if vivos_no_cenario < 3 and not membros_alerta.is_empty():
				var membro_extra: Dictionary = membros_alerta[0].duplicate(true)
				membro_extra["individuoId"] = "individuo_cauteloso_teste"
				membro_extra["vivo"] = true
				membro_extra["domesticado"] = false
				membros_alerta.append(membro_extra)
		var centro_configurado: Vector2 = configuracao_alerta["centro"]
		var deslocamento_membro := 0
		for indice_alerta in range(membros_alerta.size()):
			var membro_alerta: Dictionary = membros_alerta[indice_alerta].duplicate(true)
			if not bool(membro_alerta.get("vivo", false)):
				continue
			membro_alerta["posicaoMundo"] = {"x":centro_configurado.x + float(deslocamento_membro),"y":centro_configurado.y + float(deslocamento_membro)}
			if str(configuracao_alerta["id"]) == "alcateia_aliada_teste" and deslocamento_membro == 0:
				membro_alerta["faseVida"] = "adulto"
				membro_alerta["vidaAtual"] = 20.0
				membro_alerta["atributos"] = {"vidaMaxima":20.0}
				membro_alerta["personalidadeCaca"] = {"coragem":1.35,"agressividade":1.25}
				membro_alerta["estadoAlimentacao"] = "alimentando"
			elif str(configuracao_alerta["id"]) == "alcateia_aliada_teste" and deslocamento_membro == 2:
				membro_alerta["faseVida"] = "filhote"
				membro_alerta["vidaAtual"] = 8.0
				membro_alerta["atributos"] = {"vidaMaxima":20.0}
				membro_alerta["estadoAlimentacao"] = "alimentando"
			elif str(configuracao_alerta["id"]) == "alcateia_aliada_teste" and deslocamento_membro == 4:
				membro_alerta["faseVida"] = "adulto"
				membro_alerta["vidaAtual"] = 20.0
				membro_alerta["atributos"] = {"vidaMaxima":20.0}
				membro_alerta["personalidadeIndividual"] = {"prudencia":1.45}
				membro_alerta["personalidadeCaca"] = {"coragem":1.40,"agressividade":1.30}
				membro_alerta["estadoAlimentacao"] = "alimentando"
			deslocamento_membro += 2
			membros_alerta[indice_alerta] = membro_alerta
		grupo_alerta["individuos"] = membros_alerta
		var territorio_alerta: Dictionary = grupo_alerta.get("territorio", {}).duplicate(true)
		territorio_alerta["centro"] = {"x":centro_configurado.x,"y":centro_configurado.y}
		grupo_alerta["territorio"] = territorio_alerta
		grupos_alerta[str(configuracao_alerta["id"])] = grupo_alerta
	banco_alerta["grupos"] = grupos_alerta
	if not reaberto._gravar_banco(banco_alerta):
		_falhar("Não conseguiu preparar posições determinísticas para o teste de alerta."); return
	var agora_alerta := int(Time.get_unix_time_from_system())
	var sinal_intergrupos := {"som":"chamado_curto_de_alarme","gesto":"postura_de_alerta"}
	var alerta := reaberto.transmitir_alerta_perigo("alcateia_teste", "alcateia_aliada_teste", "predador", agora_alerta, 350.0, sinal_intergrupos)
	if not bool(alerta.get("entregue", false)):
		_falhar("Não entregou alerta a grupo conhecido e próximo: " + str(alerta.get("motivo", ""))); return
	var grupo_alertado := reaberto.obter_grupo("alcateia_aliada_teste")
	if grupo_alertado.get("alertasRecebidos", []).is_empty() or grupo_alertado.get("memoriaEcologica", []).is_empty():
		_falhar("Alerta não foi persistido na memória do grupo."); return
	var reacao := reaberto.processar_alertas_recebidos("alcateia_aliada_teste", agora_alerta)
	if not bool(reacao.get("ok", false)) or not bool(reacao.get("reagiu", false)) or str(reacao.get("acao", "")) != "fugir":
		_falhar("Grupo não reagiu fugindo ao alerta de predador."); return
	var grupo_em_fuga: Dictionary = reacao["grupo"]
	var defensor_alimento_encontrado := false
	var filhote_recuou := false
	var prudente_recuou := false
	for membro_reacao in grupo_em_fuga.get("individuos", []):
		if str(membro_reacao.get("estadoAlimentacao", "")) == "defendendo_carcaca" and str(membro_reacao.get("posturaAmeacaCarcaca", "")) == "defender":
			defensor_alimento_encontrado = true
		if str(membro_reacao.get("faseVida", "")) == "filhote" and str(membro_reacao.get("estadoAlimentacao", "")) == "refeicao_interrompida_recuando" and str(membro_reacao.get("estadoMundo", "")) == "recuando_de_perigo":
			filhote_recuou = true
		var personalidade_teste: Dictionary = membro_reacao.get("personalidadeIndividual", {})
		if float(personalidade_teste.get("prudencia", 1.0)) >= 1.4 and str(membro_reacao.get("estadoAlimentacao", "")) == "refeicao_interrompida_recuando":
			prudente_recuou = true
	if not defensor_alimento_encontrado or not filhote_recuou or not prudente_recuou:
		_falhar("A ameaça não separou defesa corajosa, recuo do filhote e cautela individual durante a refeição."); return
	var interpretacao_intergrupos: Dictionary = grupo_em_fuga.get("ultimoSinalCulturalRecebido", {}).get("interpretacao", {})
	if str(interpretacao_intergrupos.get("compreensao", "")) != "basica" or str(interpretacao_intergrupos.get("mensagem", "")) != "alerta_de_perigo":
		_falhar("Grupo de outra espécie não interpretou o chamado como alerta básico."); return
	var movimento_fuga := MovimentoGrupos.avancar(grupo_em_fuga, 1.0, 123456)
	if not bool(movimento_fuga.get("ok", false)):
		_falhar("Movimento de fuga do alerta falhou."); return
	var estados_fuga := 0
	for membro_fuga in movimento_fuga["grupo"].get("individuos", []):
		if bool(membro_fuga.get("vivo", false)) and str(membro_fuga.get("estadoMundo", "")) == "recuando_de_perigo":
			estados_fuga += 1
	if estados_fuga == 0:
		_falhar("Alerta não alterou o comportamento de movimento dos indivíduos."); return
	var reacao_repetida := reaberto.processar_alertas_recebidos("alcateia_aliada_teste", agora_alerta + 1)
	if bool(reacao_repetida.get("reagiu", false)):
		_falhar("Reprocessou alerta que já tinha sido aplicado."); return
	var repetido := reaberto.transmitir_alerta_perigo("alcateia_teste", "alcateia_aliada_teste", "predador", agora_alerta + 1, 350.0)
	if bool(repetido.get("entregue", false)) or str(repetido.get("motivo", "")) != "alerta_repetido":
		_falhar("Não bloqueou repetição excessiva do mesmo alerta."); return
	var desconhecido := reaberto.transmitir_alerta_perigo("alcateia_teste", "grupo_desconhecido", "predador", agora_alerta + 2)
	if bool(desconhecido.get("ok", false)):
		_falhar("Aceitou destinatário inexistente."); return
	var banco_distancia: Dictionary = reaberto._ler_banco()
	var grupos_distancia: Dictionary = banco_distancia.get("grupos", {}).duplicate(true)
	var aliado_distancia: Dictionary = grupos_distancia["alcateia_aliada_teste"].duplicate(true)
	var membros_distancia: Array = aliado_distancia.get("individuos", []).duplicate(true)
	for indice_distancia in range(membros_distancia.size()):
		var membro_distancia: Dictionary = membros_distancia[indice_distancia].duplicate(true)
		var posicao_distancia: Dictionary = membro_distancia.get("posicaoMundo", {}).duplicate(true)
		posicao_distancia["x"] = 1400.0 + float(indice_distancia) * 5.0
		posicao_distancia["y"] = 1000.0 + float(indice_distancia) * 5.0
		membro_distancia["posicaoMundo"] = posicao_distancia
		membros_distancia[indice_distancia] = membro_distancia
	aliado_distancia["individuos"] = membros_distancia
	var territorio_distancia: Dictionary = aliado_distancia.get("territorio", {}).duplicate(true)
	territorio_distancia["centro"] = {"x":1407.5,"y":1007.5}
	aliado_distancia["territorio"] = territorio_distancia
	grupos_distancia["alcateia_aliada_teste"] = aliado_distancia
	banco_distancia["grupos"] = grupos_distancia
	if not reaberto._gravar_banco(banco_distancia):
		_falhar("Não preparou posições distintas para testar o limite de alcance."); return
	var fora_alcance := reaberto.transmitir_alerta_perigo("alcateia_teste", "alcateia_aliada_teste", "incendio", agora_alerta + 3, 10.0)
	if bool(fora_alcance.get("entregue", false)) or str(fora_alcance.get("motivo", "")) != "fora_do_alcance":
		_falhar("Enviou alerta além do alcance permitido."); return
	# A mortalidade por fome precisa refletir-se em indivíduos reais e em
	# carcaças com idade correspondente ao intervalo de três dias offline.
	var especie_fome: Dictionary = criatura.duplicate(true)
	especie_fome["id"] = "especie_fome_offline_teste"
	var ecologia_fome: Dictionary = especie_fome.get("ecologia", {}).duplicate(true)
	ecologia_fome["populacao"] = {"quantidadeInicial":4,"minima":2,"maxima":8,"nascimentosPorDia":0.0,"mortesPorDia":0.0}
	ecologia_fome["territorio"] = {"grupoId":"grupo_fome_offline_teste","centro":{"x":800.0,"y":1000.0},"raio":70.0}
	ecologia_fome.erase("rotasMigracao")
	especie_fome["ecologia"] = ecologia_fome
	if not bool(repositorio_criaturas.registrar_criatura_gerada(especie_fome).get("ok", false)):
		_falhar("Não registrou a espécie do teste de fome offline."); return
	var grupo_fome_criado := reaberto.criar_grupo_para_criatura("especie_fome_offline_teste", 200000)
	if not bool(grupo_fome_criado.get("ok", false)):
		_falhar("Não criou grupo para testar fome offline: " + str(grupo_fome_criado.get("erro", ""))); return
	var grupo_fome_avancado := reaberto.avancar_grupo("grupo_fome_offline_teste", 200000 + 3 * 86400, 0.0, 0.0)
	if not bool(grupo_fome_avancado.get("ok", false)) or int(grupo_fome_avancado.get("mortesPorFome", 0)) != 1 or int(grupo_fome_avancado.get("quantidade", -1)) != 3:
		_falhar("A fome offline não reduziu a população e não registrou a morte correspondente."); return
	var grupo_fome_salvo: Dictionary = reaberto.obter_grupo("grupo_fome_offline_teste")
	var mortos_fome := 0
	var carcaca_antiga: Dictionary = {}
	for membro_fome in grupo_fome_salvo.get("individuos", []):
		if not bool(membro_fome.get("vivo", true)):
			mortos_fome += 1
			if str(membro_fome.get("causaMorte", "")) == "morte_por_fome":
				carcaca_antiga = membro_fome.get("carcaca", {})
	if mortos_fome != 1 or carcaca_antiga.is_empty() or int(carcaca_antiga.get("criadaUnix", 0)) <= 200000 or int(carcaca_antiga.get("criadaUnix", 0)) >= 200000 + 3 * 86400:
		_falhar("O registro individual da morte por fome ou a data da carcaça não corresponde ao período offline."); return
	var quantidade_carne_antes := float(carcaca_antiga.get("quantidade", 0.0))
	var decomposicao_offline := reaberto.processar_carcacas_ecologicas(200000 + 3 * 86400)
	if not bool(decomposicao_offline.get("ok", false)):
		_falhar("Não processou a decomposição das carcaças do período offline."); return
	var grupo_decomposto: Dictionary = reaberto.obter_grupo("grupo_fome_offline_teste")
	var quantidade_carne_depois := -1.0
	for membro_decomposto in grupo_decomposto.get("individuos", []):
		if str(membro_decomposto.get("causaMorte", "")) == "morte_por_fome":
			quantidade_carne_depois = float(membro_decomposto.get("carcaca", {}).get("quantidade", -1.0))
	if quantidade_carne_depois < 0.0 or quantidade_carne_depois >= quantidade_carne_antes:
		_falhar("A carcaça não decompôs durante os três dias de ausência."); return

	# Fragmentos estáveis precisam sobreviver a reinício e rejeitar payload de outro shard.
	var indice_fauna := RepositorioGrupos.indice_fragmento_global("grupo_fome_offline_teste")
	var fragmento_fauna := reaberto.exportar_fragmento_global(indice_fauna)
	if fragmento_fauna.is_empty() or not fragmento_fauna.get("grupos", {}).has("grupo_fome_offline_teste"):
		_falhar("Não exportou o grupo para seu fragmento global determinístico."); return
	var caminho_fragmento := "user://teste_fragmento_fauna_" + sufixo + ".json"
	var repositorio_fragmento := RepositorioGrupos.new(caminho_fragmento, repositorio_criaturas)
	if not repositorio_fragmento.importar_fragmento_global(fragmento_fauna, indice_fauna):
		_falhar("Não importou um fragmento global válido."); return
	var grupo_fragmentado := repositorio_fragmento.obter_grupo("grupo_fome_offline_teste")
	if grupo_fragmentado.is_empty() or grupo_fragmentado.get("individuos", []).size() != grupo_fome_salvo.get("individuos", []).size():
		_falhar("A importação não preservou os indivíduos e o histórico do grupo."); return
	if int(fragmento_fauna.get("versaoCoordenadas", -1)) != 2:
		_falhar("O fragmento exportado não declarou a versão atual das coordenadas."); return
	if repositorio_fragmento.importar_fragmento_global(fragmento_fauna, (indice_fauna + 1) % RepositorioGrupos.QUANTIDADE_FRAGMENTOS_GLOBAIS):
		_falhar("Aceitou fragmento atribuído a outro índice."); return

	var fragmento_antigo := fragmento_fauna.duplicate(true)
	fragmento_antigo.erase("versaoCoordenadas")
	if repositorio_fragmento.importar_fragmento_global(fragmento_antigo, indice_fauna):
		_falhar("Aceitou fragmento antigo preenchido sem versão de coordenadas."); return

	var fragmento_futuro := fragmento_fauna.duplicate(true)
	fragmento_futuro["versaoCoordenadas"] = 3
	if repositorio_fragmento.importar_fragmento_global(fragmento_futuro, indice_fauna):
		_falhar("Aceitou fragmento com versão futura de coordenadas."); return

	var fragmento_fracionario := fragmento_fauna.duplicate(true)
	fragmento_fracionario["versaoCoordenadas"] = 2.5
	if repositorio_fragmento.importar_fragmento_global(fragmento_fracionario, indice_fauna):
		_falhar("Aceitou versão fracionária de coordenadas."); return

	var fragmento_preservado := repositorio_fragmento.exportar_fragmento_global(indice_fauna)
	if fragmento_preservado != fragmento_fauna:
		_falhar("Payload inválido alterou o fragmento já importado."); return

	var caminho_legado_vazio := "user://teste_fragmento_legado_vazio_" + sufixo + ".json"
	var repositorio_legado_vazio := RepositorioGrupos.new(caminho_legado_vazio, repositorio_criaturas)
	var legado_vazio := {
		"versao":1,
		"indice":indice_fauna,
		"quantidadeFragmentos":RepositorioGrupos.QUANTIDADE_FRAGMENTOS_GLOBAIS,
		"grupos":{}
	}
	if not repositorio_legado_vazio.importar_fragmento_global(legado_vazio, indice_fauna):
		_falhar("Rejeitou fragmento legado vazio, que é seguro importar."); return

	for caminho_base in [caminho_fragmento, caminho_legado_vazio]:
		for sufixo_fragmento in ["", ".bak", ".tmp"]:
			var arquivo_fragmento: String = str(caminho_base) + str(sufixo_fragmento)
			if FileAccess.file_exists(arquivo_fragmento):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(arquivo_fragmento))

	# Um território encosta na fronteira de dois biomas. Mesmo com o centro
	# e a borda válidos, cada nascimento precisa respeitar o habitat declarado.
	const Ambientes = preload("res://scripts/sistema_ambientes_mundo.gd")
	var contexto_spawn: Dictionary = Ambientes.obter_contexto(Vector2(840.0, 900.0))
	var especie_fronteira: Dictionary = criatura.duplicate(true)
	especie_fronteira["id"] = "especie_fronteira_teste"
	especie_fronteira["ecossistemaId"] = str(contexto_spawn.get("ecossistemaId", ""))
	especie_fronteira["bioma"] = str(contexto_spawn.get("bioma", ""))
	especie_fronteira["habitat"] = str(contexto_spawn.get("habitat", ""))
	especie_fronteira["ecologia"]["territorio"] = {"grupoId":"grupo_fronteira_teste","centro":{"x":840.0,"y":900.0},"raio":40.0}
	var registro_fronteira: Dictionary = reaberto.repositorio_criaturas.registrar_criatura_gerada(especie_fronteira)
	if not bool(registro_fronteira.get("ok", false)):
		_falhar("Não registrou espécie para testar surgimento na fronteira de biomas: " + str(registro_fronteira.get("erro", "erro desconhecido"))); return
	var grupo_fronteira := reaberto.criar_grupo_para_criatura("especie_fronteira_teste", 95000)
	if not bool(grupo_fronteira.get("ok", false)):
		_falhar("Não criou grupo para testar surgimento em bioma fronteiriço: " + str(grupo_fronteira.get("erro", "erro desconhecido"))); return
	for membro_fronteira in grupo_fronteira["grupo"].get("individuos", []):
		var dados_posicao: Dictionary = membro_fronteira.get("posicaoMundo", {})
		var posicao_fronteira := Vector2(float(dados_posicao.get("x", -1.0)), float(dados_posicao.get("y", -1.0)))
		var contexto_individuo := Ambientes.obter_contexto(posicao_fronteira)
		if not Ambientes.contexto_corresponde_a_especie(contexto_individuo, especie_fronteira):
			_falhar("Indivíduo surgiu fora do bioma/habitat declarado."); return

	# Uma rota pode declarar um bioma correto no JSON e ainda apontar para
	# terreno incompatível. O servidor deve rejeitar sem alterar o grupo.
	var especie_rota_invalida: Dictionary = especie_fronteira.duplicate(true)
	especie_rota_invalida["id"] = "especie_rota_invalida_teste"
	especie_rota_invalida["ecologia"]["territorio"] = {"grupoId":"grupo_rota_invalida_teste","centro":{"x":400.0,"y":900.0},"raio":65.0}
	especie_rota_invalida["ecologia"]["rotasMigracao"] = [{
		"id":"rota_terreno_incompativel_teste",
		"ecossistemaId":str(contexto_spawn.get("ecossistemaId", "")),
		"bioma":str(contexto_spawn.get("bioma", "")),
		"habitat":str(contexto_spawn.get("habitat", "")),
		"territorio":{"grupoId":"destino_invalido_teste","centro":{"x":1200.0,"y":1200.0},"raio":70.0}
	}]
	var registro_rota_invalida: Dictionary = reaberto.repositorio_criaturas.registrar_criatura_gerada(especie_rota_invalida)
	if not bool(registro_rota_invalida.get("ok", false)):
		_falhar("Não registrou espécie para testar rota ecológica incompatível."); return
	var grupo_rota_invalida := reaberto.criar_grupo_para_criatura("especie_rota_invalida_teste", 96000)
	if not bool(grupo_rota_invalida.get("ok", false)):
		_falhar("Não criou grupo para testar rota ecológica incompatível."); return
	var tentativa_rota_invalida := reaberto.fugir_da_devastacao("grupo_rota_invalida_teste", Vector2(400.0,900.0), 25.0, 96001)
	if not bool(tentativa_rota_invalida.get("ok", false)) or bool(tentativa_rota_invalida.get("fugiu", false)) or str(tentativa_rota_invalida.get("motivo", "")) != "sem_rota_segura":
		_falhar("Aceitou uma rota cujo centro pertence a outro bioma."); return
	var grupo_apos_rota_invalida := reaberto.obter_grupo("grupo_rota_invalida_teste")
	var centro_preservado: Dictionary = grupo_apos_rota_invalida.get("territorio", {}).get("centro", {})
	if not grupo_apos_rota_invalida.get("retornoDevastacao", {}).is_empty() or Vector2(float(centro_preservado.get("x", -1.0)), float(centro_preservado.get("y", -1.0))).distance_to(Vector2(400.0,900.0)) > 0.01:
		_falhar("A rejeição da rota inválida alterou o território persistido."); return

	print("TESTE DE GRUPOS SELVAGENS: aprovado.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE GRUPOS SELVAGENS: " + mensagem)
	quit(1)
