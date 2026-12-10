extends SceneTree
const RepositorioCriaturas = preload("res://scripts/repositorio_criaturas_servidor.gd")
const RepositorioGrupos = preload("res://scripts/repositorio_grupos_criaturas_servidor.gd")
const SistemaLiderNato = preload("res://scripts/sistema_lider_nato.gd")
const Ambientes = preload("res://scripts/sistema_ambientes_mundo.gd")

func _initialize() -> void:
	var rendimento_normal := SistemaLiderNato.calcular_rendimento_carcaca(4.0, 1.0, false)
	var rendimento_nato := SistemaLiderNato.calcular_rendimento_carcaca(4.0, 1.0, true)
	if not is_equal_approx(float(rendimento_normal["quantidade"]), 4.0):
		_falhar("A carcaça normal foi alterada pelo bônus de líder nato."); return
	if not is_equal_approx(float(rendimento_nato["quantidade"]), 6.0) or not is_equal_approx(float(rendimento_nato["decomposicaoPorDia"]), 1.5) or str(rendimento_nato["qualidade"]) != "superior":
		_falhar("A carcaça do líder nato não forneceu 50% mais alimento às outras espécies."); return
	var sufixo := str(Time.get_ticks_usec())
	var criaturas = RepositorioCriaturas.new("user://teste_catalogo_carcacas_" + sufixo + ".json")
	var grupos = RepositorioGrupos.new("user://teste_grupos_carcacas_" + sufixo + ".json", criaturas)
	var presa := _criar_especie("presa_carcaca", "grupo_presa_carcaca", {})
	presa["ecologia"]["carcaca"] = {"unidades":4.0,"decomposicaoPorDia":1.0}
	var predador := _criar_especie("predador_carcaca", "grupo_predador_carcaca", {
		"especiesPresas":["presa_carcaca"],
		"perfilCaca":"bando_terrestre",
		"consumoCarcacaPorIndividuoDia":3.0
	})
	predador["ecologia"]["populacaoMinimaParaLider"] = 2
	var necrófago := _criar_especie("necro_carcaca", "grupo_necro_carcaca", {
		"especiesNecrófagas":["presa_carcaca"],
		"consumoCarcacaPorIndividuoDia":3.0
	})
	if not bool(criaturas.registrar_criatura_gerada(presa).get("ok", false)):
		_falhar("Não registrou a espécie que gera carcaças."); return
	if not bool(criaturas.registrar_criatura_gerada(predador).get("ok", false)):
		_falhar("Não registrou a espécie predadora do teste."); return
	if not bool(criaturas.registrar_criatura_gerada(necrófago).get("ok", false)):
		_falhar("Não registrou a dieta necrófaga."); return
	var grupo_presa := grupos.criar_grupo_para_criatura("presa_carcaca", 1000)
	var grupo_necro := grupos.criar_grupo_para_criatura("necro_carcaca", 1000)
	var grupo_predador := grupos.criar_grupo_para_criatura("predador_carcaca", 1000)
	if not bool(grupo_presa.get("ok", false)) or not bool(grupo_necro.get("ok", false)) or not bool(grupo_predador.get("ok", false)):
		_falhar("Não criou os grupos ecológicos de teste."); return
	var individuo_presa: Dictionary = grupo_presa["grupo"]["individuos"][0]
	var banco_cacada: Dictionary = grupos._ler_banco()
	var predadores_teste: Dictionary = banco_cacada["grupos"]["grupo_predador_carcaca"].duplicate(true)
	var presa_teste: Dictionary = banco_cacada["grupos"]["grupo_presa_carcaca"].duplicate(true)
	var membros_predadores: Array = predadores_teste.get("individuos", []).duplicate(true)
	var coragem_inicial_por_id := {}
	for indice_membro in range(membros_predadores.size()):
		var membro: Dictionary = membros_predadores[indice_membro].duplicate(true)
		var personalidade_inicial: Dictionary = membro.get("personalidadeCaca", membro.get("personalidadeIndividual", {}))
		coragem_inicial_por_id[str(membro.get("individuoId", indice_membro))] = float(personalidade_inicial.get("coragem", 1.0))
		membro["alvoCacaGrupoId"] = "grupo_presa_carcaca"
		membro["falhasCacaConsecutivas"] = 0
		membro["papelCacaAtual"] = "pressionador"
		membros_predadores[indice_membro] = membro
	predadores_teste["individuos"] = membros_predadores
	predadores_teste["liderAtual"] = {"individuoId":str(membros_predadores[0].get("individuoId", ""))}
	predadores_teste["perseguicaoAtual"] = {"grupoAlvoId":"grupo_presa_carcaca","estado":"confronto_iniciado","ultimoAlvoIndividuoId":str(individuo_presa["individuoId"]),"estrategia":"perseguir"}
	var predador_falha_teste: Dictionary = predadores_teste.duplicate(true)
	grupos._registrar_aprendizado_cacada(predador_falha_teste, presa_teste, "perdeu_rastro", 990)
	grupos._registrar_aprendizado_cacada(predador_falha_teste, presa_teste, "perdeu_rastro", 995)
	for membro_falha in predador_falha_teste.get("individuos", []):
		if str(membro_falha.get("alvoCacaGrupoId", "")) == "grupo_presa_carcaca" and int(membro_falha.get("falhasCacaConsecutivas", 0)) != 2:
			_falhar("Duas perdas consecutivas de rastro não foram persistidas por indivíduo."); return
	presa_teste["ultimoConfrontoEcologico"] = {"grupoPredadorId":"grupo_predador_carcaca","individuoAlvoId":str(individuo_presa["individuoId"]),"horarioUnix":1000}
	banco_cacada["grupos"]["grupo_predador_carcaca"] = predadores_teste
	banco_cacada["grupos"]["grupo_presa_carcaca"] = presa_teste
	if not grupos._gravar_banco(banco_cacada):
		_falhar("Não preparou o confronto ecológico persistente."); return
	var morte := grupos.aplicar_dano_ecologico("grupo_presa_carcaca", str(individuo_presa["individuoId"]), 100000, 1000)
	if not bool(morte.get("ok", false)) or not bool(morte.get("morreu", false)):
		_falhar("A morte não gerou uma carcaça persistente."); return
	var predador_apos_cacada: Dictionary = grupos.obter_grupo("grupo_predador_carcaca")
	var individuos_apos_cacada: Array = predador_apos_cacada.get("individuos", [])
	var total_alimentando := 0
	var lider_recebeu_primeira_refeicao := false
	for membro_refeicao in individuos_apos_cacada:
		if str(membro_refeicao.get("alvoCacaGrupoId", "")) != "grupo_presa_carcaca":
			continue
		if str(membro_refeicao.get("estadoAlimentacao", "")) != "alimentando":
			_falhar("Um participante saudável não entrou no estado de alimentação após o abate."); return
		total_alimentando += 1
		if str(membro_refeicao.get("individuoId", "")) == str(predador_apos_cacada.get("liderAtual", {}).get("individuoId", "")) and int(membro_refeicao.get("ordemAlimentacao", 0)) == 1:
			lider_recebeu_primeira_refeicao = true
	if total_alimentando < 1 or not lider_recebeu_primeira_refeicao:
		_falhar("A refeição não priorizou o líder entre os caçadores participantes."); return
	var presa_com_refeicao: Dictionary = grupos.obter_grupo("grupo_presa_carcaca")
	var carcaca_apos_refeicao: Dictionary = presa_com_refeicao["individuos"][0].get("carcaca", {})
	if absf(float(carcaca_apos_refeicao.get("quantidade", -1.0)) - 3.0) > 0.001:
		_falhar("A primeira refeição não descontou as porções individuais da carcaça."); return
	var individuos_com_aprendizado := 0
	for membro_apos_cacada in individuos_apos_cacada:
		if str(membro_apos_cacada.get("alvoCacaGrupoId", "")) != "grupo_presa_carcaca":
			continue
		var memoria_caca: Array = membro_apos_cacada.get("historicoExperienciasCaca", [])
		var personalidade_caca: Dictionary = membro_apos_cacada.get("personalidadeCaca", {})
		if memoria_caca.size() != 1 or str(memoria_caca.back().get("resultado", "")) != "cacada_limpa" or float(personalidade_caca.get("coragem", 1.0)) <= float(coragem_inicial_por_id.get(str(membro_apos_cacada.get("individuoId", "")), 1.0)) or int(membro_apos_cacada.get("falhasCacaConsecutivas", -1)) != 0:
			_falhar("O abate ecológico não ensinou uma caçada limpa aos participantes individuais."); return
		individuos_com_aprendizado += 1
	if individuos_com_aprendizado < 1 or str(predador_apos_cacada.get("perseguicaoAtual", {}).get("estado", "")) != "presa_derrotada":
		_falhar("O resultado da perseguição não foi encerrado como presa derrotada."); return
	var banco_refeicao_teste: Dictionary = grupos._ler_banco()
	var grupos_refeicao_teste: Dictionary = banco_refeicao_teste.get("grupos", {}).duplicate(true)
	var predador_refeicao_teste: Dictionary = grupos_refeicao_teste["grupo_predador_carcaca"].duplicate(true)
	var membros_refeicao_teste: Array = predador_refeicao_teste.get("individuos", []).duplicate(true)
	if membros_refeicao_teste.size() < 2:
		_falhar("O teste precisa de dois caçadores para validar a proteção de vulneráveis."); return
	var membro_vulneravel: Dictionary = membros_refeicao_teste[0].duplicate(true)
	membro_vulneravel["vidaAtual"] = 8
	membro_vulneravel.erase("estadoAlimentacao")
	membro_vulneravel.erase("ordemAlimentacao")
	membros_refeicao_teste[0] = membro_vulneravel
	var membro_apto: Dictionary = membros_refeicao_teste[1].duplicate(true)
	membro_apto["vidaAtual"] = 20
	membro_apto.erase("estadoAlimentacao")
	membro_apto.erase("ordemAlimentacao")
	membros_refeicao_teste[1] = membro_apto
	predador_refeicao_teste["individuos"] = membros_refeicao_teste
	grupos_refeicao_teste["grupo_predador_carcaca"] = predador_refeicao_teste
	var presa_refeicao_teste: Dictionary = grupos_refeicao_teste["grupo_presa_carcaca"].duplicate(true)
	var individuos_refeicao_teste: Array = presa_refeicao_teste.get("individuos", []).duplicate(true)
	var alvo_refeicao_teste: Dictionary = individuos_refeicao_teste[0].duplicate(true)
	var carcaca_refeicao_teste: Dictionary = alvo_refeicao_teste.get("carcaca", {}).duplicate(true)
	carcaca_refeicao_teste["quantidade"] = 4.0
	carcaca_refeicao_teste.erase("gruposQueSeAlimentaram")
	alvo_refeicao_teste["carcaca"] = carcaca_refeicao_teste
	individuos_refeicao_teste[0] = alvo_refeicao_teste
	presa_refeicao_teste["individuos"] = individuos_refeicao_teste
	grupos_refeicao_teste["grupo_presa_carcaca"] = presa_refeicao_teste
	if not grupos._registrar_alimentacao_pos_cacada(grupos_refeicao_teste, "grupo_presa_carcaca", str(individuo_presa["individuoId"]), 1000):
		_falhar("Não processou a refeição simulada com um caçador vulnerável."); return
	var resultado_vulneravel: Dictionary = grupos_refeicao_teste["grupo_predador_carcaca"]["individuos"][0]
	var resultado_apto: Dictionary = grupos_refeicao_teste["grupo_predador_carcaca"]["individuos"][1]
	if str(resultado_vulneravel.get("estadoAlimentacao", "")) != "evitando_disputa" or str(resultado_apto.get("estadoAlimentacao", "")) != "alimentando":
		_falhar("O indivíduo ferido não evitou a disputa enquanto o caçador saudável se alimentava."); return
	if grupos._registrar_alimentacao_pos_cacada(grupos_refeicao_teste, "grupo_presa_carcaca", str(individuo_presa["individuoId"]), 1001):
		_falhar("A mesma matilha consumiu duas vezes a mesma refeição."); return
	# Um grupo necrófago próximo tenta tomar a carcaça de uma matilha que já comeu.
	var banco_disputa: Dictionary = grupos._ler_banco()
	var grupos_disputa: Dictionary = banco_disputa.get("grupos", {}).duplicate(true)
	var rival_disputa: Dictionary = grupos_disputa["grupo_necro_carcaca"].duplicate(true)
	var membros_rival_disputa: Array = rival_disputa.get("individuos", []).duplicate(true)
	if membros_rival_disputa.is_empty():
		_falhar("O grupo rival não possui indivíduos para disputar alimento."); return
	var presa_disputa: Dictionary = grupos_disputa["grupo_presa_carcaca"]
	var carcaca_disputa: Dictionary = presa_disputa["individuos"][0].get("carcaca", {})
	var posicao_disputa: Dictionary = carcaca_disputa.get("posicaoMundo", {})
	for indice_rival in range(membros_rival_disputa.size()):
		var membro_rival: Dictionary = membros_rival_disputa[indice_rival].duplicate(true)
		membro_rival["vivo"] = true
		membro_rival["domesticado"] = false
		membro_rival["faseVida"] = "adulto"
		membro_rival["vidaAtual"] = 10
		membro_rival["atributos"] = {"vidaMaxima":20}
		membro_rival["posicaoMundo"] = posicao_disputa.duplicate(true)
		membro_rival["personalidadeIndividual"] = {"prudencia":1.50}
		membro_rival["personalidadeCaca"] = {"coragem":0.70,"agressividade":0.70}
		membros_rival_disputa[indice_rival] = membro_rival
	rival_disputa["individuos"] = membros_rival_disputa
	grupos_disputa["grupo_necro_carcaca"] = rival_disputa
	var dono_disputa: Dictionary = grupos_disputa["grupo_predador_carcaca"].duplicate(true)
	var membros_dono_disputa: Array = dono_disputa.get("individuos", []).duplicate(true)
	for indice_dono in range(membros_dono_disputa.size()):
		var membro_dono: Dictionary = membros_dono_disputa[indice_dono].duplicate(true)
		membro_dono["posicaoMundo"] = posicao_disputa.duplicate(true)
		membro_dono["estadoAlimentacao"] = "alimentando"
		membro_dono["vidaAtual"] = 10
		membro_dono["atributos"] = {"vidaMaxima":20}
		membros_dono_disputa[indice_dono] = membro_dono
	dono_disputa["individuos"] = membros_dono_disputa
	grupos_disputa["grupo_predador_carcaca"] = dono_disputa
	grupos_disputa["grupo_presa_carcaca"] = presa_disputa
	banco_disputa["grupos"] = grupos_disputa
	if not grupos._gravar_banco(banco_disputa):
		_falhar("Não preparou a disputa persistente por carcaça."); return
	var disputa_recuo := grupos.processar_carcacas_ecologicas(1001)
	if not bool(disputa_recuo.get("ok", false)):
		_falhar("O ciclo ecológico falhou ao avaliar a primeira aproximação rival."); return
	var presa_apos_recuo: Dictionary = grupos.obter_grupo("grupo_presa_carcaca")
	var carcaca_apos_recuo: Dictionary = presa_apos_recuo["individuos"][0].get("carcaca", {})
	var rival_apos_recuo: Dictionary = grupos.obter_grupo("grupo_necro_carcaca")
	if str(carcaca_apos_recuo.get("grupoDominanteId", "")) != "grupo_predador_carcaca" or str(carcaca_apos_recuo.get("ultimaDisputa", {}).get("resultado", "")) != "rival_recuou" or str(rival_apos_recuo["individuos"][0].get("estadoAlimentacao", "")) != "evitando_disputa":
		_falhar("O rival ferido e prudente não recuou diante da matilha que defendia a carcaça."); return
	var banco_revanche: Dictionary = grupos._ler_banco()
	var grupos_revanche: Dictionary = banco_revanche.get("grupos", {}).duplicate(true)
	var rival_revanche: Dictionary = grupos_revanche["grupo_necro_carcaca"].duplicate(true)
	var membros_revanche: Array = rival_revanche.get("individuos", []).duplicate(true)
	for indice_revanche in range(membros_revanche.size()):
		var membro_revanche: Dictionary = membros_revanche[indice_revanche].duplicate(true)
		membro_revanche["vidaAtual"] = 20
		membro_revanche["personalidadeIndividual"] = {"prudencia":0.70}
		membro_revanche["personalidadeCaca"] = {"coragem":1.50,"agressividade":1.50}
		membros_revanche[indice_revanche] = membro_revanche
	rival_revanche["individuos"] = membros_revanche
	grupos_revanche["grupo_necro_carcaca"] = rival_revanche
	banco_revanche["grupos"] = grupos_revanche
	if not grupos._gravar_banco(banco_revanche):
		_falhar("Não preparou a revanche do grupo rival."); return
	var disputa := grupos.processar_carcacas_ecologicas(1062)
	if not bool(disputa.get("ok", false)) or not bool(disputa.get("alterou", false)):
		_falhar("O ciclo ecológico não sinalizou a alteração da posse para sincronização do mundo."); return
	var presa_apos_disputa: Dictionary = grupos.obter_grupo("grupo_presa_carcaca")
	var carcaca_apos_disputa: Dictionary = presa_apos_disputa["individuos"][0].get("carcaca", {})
	if str(carcaca_apos_disputa.get("grupoDominanteId", "")) != "grupo_necro_carcaca" or str(carcaca_apos_disputa.get("ultimaDisputa", {}).get("resultado", "")) != "carcaca_roubada":
		_falhar("O grupo rival forte não conseguiu tomar a carcaça após reavaliar o risco."); return
	var dono_apos_disputa: Dictionary = grupos.obter_grupo("grupo_predador_carcaca")
	var rival_apos_disputa: Dictionary = grupos.obter_grupo("grupo_necro_carcaca")
	var dono_recuou := false
	var rival_alimentando := false
	for membro_dono_final in dono_apos_disputa.get("individuos", []):
		if str(membro_dono_final.get("estadoAlimentacao", "")) == "refeicao_interrompida_recuando":
			dono_recuou = true
	for membro_rival_final in rival_apos_disputa.get("individuos", []):
		if str(membro_rival_final.get("estadoAlimentacao", "")) == "alimentando":
			rival_alimentando = true
	if not dono_recuou or not rival_alimentando:
		_falhar("A disputa não transferiu a posse e os estados alimentares dos dois grupos."); return
	var disputa_repetida := grupos.processar_carcacas_ecologicas(1090)
	if not bool(disputa_repetida.get("ok", false)) or str(grupos.obter_grupo("grupo_presa_carcaca")["individuos"][0]["carcaca"].get("grupoDominanteId", "")) != "grupo_necro_carcaca":
		_falhar("A posse da carcaça oscilou indevidamente durante o intervalo de segurança."); return
	var ciclo := grupos.processar_carcacas_ecologicas(87400)
	if not bool(ciclo.get("ok", false)):
		_falhar("Falhou ao processar decomposição e consumo."); return
	var disponibilidade: Dictionary = ciclo.get("disponibilidadePorEspecie", {})
	if absf(float(disponibilidade.get("necro_carcaca", -1.0)) - (2.0 / 6.0)) > 0.001:
		_falhar("A competição não calculou a oferta limitada de carcaça."); return
	var grupo_salvo := grupos.obter_grupo("grupo_presa_carcaca")
	var individuo_salvo: Dictionary = grupo_salvo["individuos"][0]
	var carcaca: Dictionary = individuo_salvo.get("carcaca", {})
	if absf(float(carcaca.get("quantidade", -1.0))) > 0.001:
		_falhar("A carcaça não foi consumida pela demanda combinada."); return
	var reaberto = RepositorioGrupos.new("user://teste_grupos_carcacas_" + sufixo + ".json", criaturas)
	if absf(float(reaberto.obter_grupo("grupo_presa_carcaca")["individuos"][0]["carcaca"]["quantidade"])) > 0.001:
		_falhar("O consumo da carcaça não persistiu após reabrir o repositório."); return
	var sem_alimento := reaberto.processar_carcacas_ecologicas(87400)
	if absf(float(sem_alimento["disponibilidadePorEspecie"].get("necro_carcaca", -1.0))) > 0.001:
		_falhar("O necrófago recebeu alimento mesmo sem carcaças disponíveis."); return
	print("TESTE DE CARCAÇAS ECOLÓGICAS: aprovado.")
	quit(0)

func _criar_especie(id: String, grupo_id: String, dieta: Dictionary) -> Dictionary:
	# Os grupos de teste precisam nascer em um habitat real do mapa ativo;
	# coordenadas arbitrárias fora da terra agora são corretamente rejeitadas.
	var centro := Vector2(400.0, 900.0)
	var contexto: Dictionary = Ambientes.obter_contexto(centro)
	var ecologia := {
		"populacao":{"quantidadeInicial":2,"minima":0,"maxima":8,"nascimentosPorDia":0.0,"mortesPorDia":0.0},
		"territorio":{"grupoId":grupo_id,"centro":{"x":centro.x,"y":centro.y},"raio":50.0}
	}
	for chave in dieta:
		ecologia[chave] = dieta[chave]
	return {
		"id":id,"nome":id,"descricao":"Espécie de teste de carcaças.","rank":"E","raridade":"comum",
		"nivel":1,"vidaMaxima":20,"ataque":2,"defesa":2,"manaMaxima":0,"agilidade":3,
		"poderMagico":0,"experienciaBase":1,"perigo":1,"ecossistemaId":str(contexto.get("ecossistemaId", "")),
		"bioma":str(contexto.get("bioma", "")),"habitat":str(contexto.get("habitat", "")),"habilidades":[],"chefe":false,"tabelaDrops":[{"itemId":"material_tecido_teste","categoria":"material","familiaMaterialId":"tecido","raridade":"comum","chance":0.4,"quantidadeMinima":1,"quantidadeMaxima":2},{"itemId":"material_osso_teste","categoria":"material","familiaMaterialId":"osso","raridade":"comum","chance":0.25,"quantidadeMinima":1,"quantidadeMaxima":1},{"itemId":"material_essencia_teste","categoria":"material","familiaMaterialId":"essencia_arcana","raridade":"comum","chance":0.1,"quantidadeMinima":1,"quantidadeMaxima":1}],
		"ecologia":ecologia
	}

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE CARCAÇAS ECOLÓGICAS: " + mensagem)
	quit(1)
