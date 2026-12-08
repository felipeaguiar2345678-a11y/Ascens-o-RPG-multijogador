extends SceneTree

const Combate = preload("res://scripts/sistema_combate_cooperativo.gd")

func _initialize() -> void:
	# O limite visual é individual por criatura e considera exatamente 10% do HP máximo.
	var contribuinte := {"nome":"Aventureiro","contribuicaoPorCriatura":{}}
	var criatura_a := {"id":"lobo-1","vidaMaxima":100}
	var criatura_b := {"id":"lobo-2","vidaMaxima":200}
	Combate._registrar_contribuicao(contribuinte, criatura_a, 9)
	if bool(contribuinte["contribuicaoPorCriatura"]["lobo-1"].get("nomeVerde", false)):
		_falhar("9% de dano não pode deixar o nome verde.")
		return
	Combate._registrar_contribuicao(contribuinte, criatura_a, 1)
	if not bool(contribuinte["contribuicaoPorCriatura"]["lobo-1"].get("nomeVerde", false)):
		_falhar("Exatamente 10% do HP máximo deve deixar o nome verde.")
		return
	Combate._registrar_contribuicao(contribuinte, criatura_b, 19)
	if bool(contribuinte["contribuicaoPorCriatura"]["lobo-2"].get("nomeVerde", false)) or not bool(contribuinte["contribuicaoPorCriatura"]["lobo-1"].get("nomeVerde", false)):
		_falhar("A contribuição de uma criatura não pode contaminar o registro de outra.")
		return
	Combate._registrar_contribuicao(contribuinte, criatura_b, 1)
	if not bool(contribuinte["contribuicaoPorCriatura"]["lobo-2"].get("nomeVerde", false)):
		_falhar("O participante deve ficar verde ao atingir 10% de cada criatura individualmente.")
		return
	var criatura := {"id":"sentinela","nome":"Sentinela","rank":"C","nivel":12,"vidaMaxima":180,"ataque":8,"defesa":2}
	var equipe := [
		{"uid":"uid-a","nome":"Aventureiro","vida":100,"vidaMaxima":100,"ataque":20,"defesa":5,"agilidade":10,"sorte":27.5},
		{"uid":"uid-b","nome":"Aliada","vida":90,"vidaMaxima":90,"ataque":18,"defesa":4,"agilidade":15}
	]
	equipe[0]["armaOnePieceId"] = "gryphon"
	var estado: Dictionary = Combate.criar_estado(criatura, equipe)
	if estado.is_empty() or str(estado.get("status", "")) != Combate.EM_ANDAMENTO:
		_falhar("O motor não criou um combate válido para uma equipe.")
		return
	if not is_equal_approx(float(estado.get("participantes", [])[0].get("sorte", -1.0)), 27.5):
		_falhar("O combate não preservou a sorte original para a rolagem de recompensas.")
		return
	var equipe_com_classe: Array = [
		{"uid":"uid-classe","nome":"Invocador","vida":100,"vidaMaxima":100,"ataque":20,"defesa":5,"agilidade":10,"classeId":"invocador"},
		{"uid":"uid-classe-b","nome":"Aliada","vida":90,"vidaMaxima":90,"ataque":18,"defesa":4,"agilidade":15,"classeId":"guerreiro"}
	]
	var estado_classes: Dictionary = Combate.criar_estado(criatura, equipe_com_classe)
	if str(estado_classes.get("participantes", [])[0].get("classeId", "")) != "invocador" or str(estado_classes.get("participantes", [])[1].get("classeId", "")) != "guerreiro":
		_falhar("O combate não preservou a classe original dos participantes para resolver recompensas após reconexão.")
		return
	var turno_errado: Dictionary = Combate.executar_acao(estado, "uid-b", Combate.ACAO_ATAQUE, 77)
	if bool(turno_errado.get("ok", false)):
		_falhar("O motor aceitou uma ação fora da ordem de turnos.")
		return
	var primeiro: Dictionary = Combate.executar_acao(estado, "uid-a", Combate.ACAO_ATAQUE, 1234)
	if not bool(primeiro.get("ok", false)):
		_falhar("O primeiro participante não conseguiu atacar.")
		return
	var atualizado: Dictionary = primeiro.get("estado", {})
	if str(atualizado.get("efeitoAtaqueArma", {}).get("efeito", "")) != "haki_do_rei":
		_falhar("O ataque cooperativo não publicou o efeito Haki da Gryphon.")
		return
	var membros: Array = atualizado.get("participantes", [])
	if str(membros[atualizado.get("indiceTurno", 0)].get("uid", "")) != "uid-b":
		_falhar("A ordem de turnos não avançou para a segunda pessoa.")
		return
	var defesa: Dictionary = Combate.executar_acao(atualizado, "uid-b", Combate.ACAO_DEFENDER, 9876)
	if not bool(defesa.get("ok", false)):
		_falhar("A ação de defesa não foi processada.")
		return
	var membro_defendido: Dictionary = defesa.get("estado", {}).get("participantes", [])[1]
	if int(membro_defendido.get("vida", 0)) >= 90:
		_falhar("A criatura não respondeu ao turno de defesa.")
		return
	# Ataque carregado forte: a barra é aberta no turno inimigo e pode ser rompida pelo próximo aliado.
	var criatura_carregada := criatura.duplicate(true)
	criatura_carregada["vidaMaxima"] = 10000
	criatura_carregada["vida"] = 10000
	criatura_carregada["turnoAtaqueEspecial"] = 1
	criatura_carregada["padroesAtaque"] = [{
		"id":"impacto_colossal",
		"nome":"Impacto Colossal",
		"danoMultiplicador":2.6,
		"preparando":true,
		"turnosCarga":1,
		"permiteQuebra":true,
		"resistenciaQuebra":25
	}]
	var equipe_quebra := [
		{"uid":"uid-a","nome":"Aventureiro","vida":100,"vidaMaxima":100,"ataque":10,"defesa":0,"agilidade":0},
		{"uid":"uid-b","nome":"Aliada","vida":100,"vidaMaxima":100,"ataque":600,"defesa":0,"agilidade":0}
	]
	var estado_carregado: Dictionary = Combate.criar_estado(criatura_carregada, equipe_quebra)
	var inicio_carga: Dictionary = Combate.executar_acao(estado_carregado, "uid-a", Combate.ACAO_DEFENDER, 2001)
	if not bool(inicio_carga.get("ok", false)):
		_falhar("A equipe não conseguiu iniciar a sequência de ataque carregado.")
		return
	var criatura_em_carga: Dictionary = inicio_carga.get("estado", {}).get("criatura", {})
	var ataque_pendente: Dictionary = criatura_em_carga.get("ataqueEspecialPreparando", {})
	if str(ataque_pendente.get("id", "")) != "impacto_colossal" or int(ataque_pendente.get("barraQuebraMaxima", 0)) <= 0:
		_falhar("O combate cooperativo não abriu a barra de ruptura do ataque forte.")
		return
	var ruptura_coop: Dictionary = Combate.executar_acao(inicio_carga.get("estado", {}), "uid-b", Combate.ACAO_ATAQUE, 2002)
	if not bool(ruptura_coop.get("ok", false)):
		_falhar("O segundo aliado não conseguiu atacar durante o carregamento.")
		return
	var estado_rompido: Dictionary = ruptura_coop.get("estado", {})
	var criatura_rompida: Dictionary = estado_rompido.get("criatura", {})
	if not criatura_rompida.has("eventoQuebraVisual") or not criatura_rompida.get("ataqueEspecialPreparando", {}).is_empty():
		_falhar("A equipe não interrompeu o ataque carregado nem registrou a queda visual.")
		return
	var evento_quebra_coop: Dictionary = criatura_rompida.get("eventoQuebraVisual", {})
	var id_evento_quebra := str(evento_quebra_coop.get("eventoId", ""))
	if id_evento_quebra.is_empty() or str(evento_quebra_coop.get("estilo", "")) != "debatendo_chao" or float(evento_quebra_coop.get("duracao", 0.0)) <= 0.0:
		_falhar("A ruptura cooperativa precisa preservar ID, estilo e duração do evento visual autoritativo.")
		return
	# O estado que segue para a sala/D1 e para os snapshots deve preservar o evento integral.
	var estado_serializado_coop: Variant = JSON.parse_string(JSON.stringify(estado_rompido))
	if not estado_serializado_coop is Dictionary:
		_falhar("O estado cooperativo da ruptura não sobreviveu à serialização do snapshot.")
		return
	var evento_snapshot_coop: Dictionary = estado_serializado_coop.get("criatura", {}).get("eventoQuebraVisual", {})
	var evento_preservado := (
		str(evento_snapshot_coop.get("eventoId", "")) == id_evento_quebra
		and str(evento_snapshot_coop.get("estilo", "")) == str(evento_quebra_coop.get("estilo", ""))
		and is_equal_approx(float(evento_snapshot_coop.get("duracao", -1.0)), float(evento_quebra_coop.get("duracao", -2.0)))
		and is_equal_approx(float(evento_snapshot_coop.get("direcao", 0.0)), float(evento_quebra_coop.get("direcao", 1.0)))
		and int(evento_snapshot_coop.get("criadoEmUnixMs", 0)) == int(evento_quebra_coop.get("criadoEmUnixMs", -1))
	)
	if not evento_preservado:
		_falhar("O snapshot serializado perdeu ou alterou campos do evento visual da ruptura cooperativa: %s" % JSON.stringify(evento_snapshot_coop))
		return
	var segundo_snapshot_coop: Variant = JSON.parse_string(JSON.stringify(estado_serializado_coop))
	var evento_repetido_coop: Dictionary = segundo_snapshot_coop.get("criatura", {}).get("eventoQuebraVisual", {})
	if str(evento_repetido_coop.get("eventoId", "")) != id_evento_quebra:
		_falhar("Snapshots repetidos do mesmo combate devem manter o mesmo ID, sem criar uma nova ruptura.")
		return
	var texto_quebra := " ".join(estado_rompido.get("historico", []).map(func(item): return str(item)))
	if not texto_quebra.contains("se debate no chão"):
		_falhar("A interrupção cooperativa não registrou a reação de queda e debate da criatura.")
		return
	# Em encontros com vários indivíduos, cada criatura carrega e pode ser interrompida de forma independente.
	var criaturas_carregadas: Array = []
	for indice_carregado in range(2):
		var criatura_grupo := criatura_carregada.duplicate(true)
		criatura_grupo["id"] = "guardiao_%d" % indice_carregado
		criatura_grupo["individuoId"] = "guardiao_%d" % indice_carregado
		criaturas_carregadas.append(criatura_grupo)
	var estado_grupo_carregado: Dictionary = Combate.criar_estado_grupo(criaturas_carregadas, equipe_quebra)
	var inicio_cargas_grupo: Dictionary = Combate.executar_acao(estado_grupo_carregado, "uid-a", Combate.ACAO_DEFENDER, 2011)
	if not bool(inicio_cargas_grupo.get("ok", false)):
		_falhar("O grupo não conseguiu iniciar as preparações independentes.")
		return
	var inimigos_carregando: Array = inicio_cargas_grupo.get("estado", {}).get("inimigos", [])
	if inimigos_carregando.size() != 2 or inimigos_carregando.any(func(inimigo): return int(inimigo.get("ataqueEspecialPreparando", {}).get("barraQuebraMaxima", 0)) <= 0):
		_falhar("Cada indivíduo do grupo deveria possuir sua própria barra de ruptura.")
		return
	var ruptura_alvo_grupo: Dictionary = Combate.executar_acao(inicio_cargas_grupo.get("estado", {}), "uid-b", Combate.ACAO_ATAQUE, 2012, "guardiao_0")
	if not bool(ruptura_alvo_grupo.get("ok", false)):
		_falhar("A equipe não conseguiu atacar um indivíduo durante a preparação do grupo.")
		return
	var inimigos_apos_ruptura: Array = ruptura_alvo_grupo.get("estado", {}).get("inimigos", [])
	var primeiro_rompido: Dictionary = inimigos_apos_ruptura[0] if inimigos_apos_ruptura.size() > 0 else {}
	var segundo_independente: Dictionary = inimigos_apos_ruptura[1] if inimigos_apos_ruptura.size() > 1 else {}
	if not primeiro_rompido.has("eventoQuebraVisual") or not segundo_independente.get("ataqueEspecialPreparando", {}).is_empty():
		_falhar("A ruptura de um indivíduo não foi isolada do ataque carregado do outro.")
		return
	var evento_individual_grupo: Dictionary = primeiro_rompido.get("eventoQuebraVisual", {})
	if str(evento_individual_grupo.get("eventoId", "")).is_empty() or str(evento_individual_grupo.get("estilo", "")) != "debatendo_chao":
		_falhar("A ruptura em grupo não gerou um evento visual identificado para o indivíduo correto.")
		return
	if segundo_independente.has("eventoQuebraVisual") and str(segundo_independente.get("eventoQuebraVisual", {}).get("eventoId", "")) == str(evento_individual_grupo.get("eventoId", "")):
		_falhar("Duas criaturas não podem compartilhar a identidade de um evento de ruptura individual.")
		return
	var criatura_fraca := criatura.duplicate(true)
	criatura_fraca["vidaMaxima"] = 1
	var estado_vitoria: Dictionary = Combate.criar_estado(criatura_fraca, equipe)
	var vitoria: Dictionary = Combate.executar_acao(estado_vitoria, "uid-a", Combate.ACAO_ATAQUE, 5)
	if not bool(vitoria.get("ok", false)) or str(vitoria.get("estado", {}).get("status", "")) != Combate.VITORIA:
		_falhar("O motor não encerrou a batalha quando a criatura foi derrotada.")
		return
	if str(vitoria.get("estado", {}).get("retornoGrupo", "")) != "aventura_compartilhada":
		_falhar("A vitória cooperativa não retornou ao palco compartilhado.")
		return
	# Um integrante pode cair e continuar elegível; o sobrevivente ainda conclui o combate.
	var criatura_quase_derrotada := criatura.duplicate(true)
	criatura_quase_derrotada["vidaMaxima"] = 2
	criatura_quase_derrotada["defesa"] = 5
	var equipe_com_um_derrotado := [
		{"uid":"uid-a","nome":"Aventureiro","vida":1,"vidaMaxima":100,"ataque":1,"defesa":0,"agilidade":0},
		{"uid":"uid-b","nome":"Aliada","vida":90,"vidaMaxima":90,"ataque":20,"defesa":0,"agilidade":0}
	]
	var combate_com_queda: Dictionary = Combate.criar_estado(criatura_quase_derrotada, equipe_com_um_derrotado)
	var queda_individual: Dictionary = Combate.executar_acao(combate_com_queda, "uid-a", Combate.ACAO_ATAQUE, 41)
	if not bool(queda_individual.get("ok", false)):
		_falhar("O primeiro integrante não conseguiu agir antes de ser derrotado.")
		return
	var estado_apos_queda: Dictionary = queda_individual.get("estado", {})
	if str(estado_apos_queda.get("status", "")) != Combate.EM_ANDAMENTO or int(estado_apos_queda.get("participantes", [])[0].get("vida", 1)) != 0:
		_falhar("A queda de apenas um integrante encerrou indevidamente o combate.")
		return
	var queda_desconectada: Dictionary = Combate.marcar_desconectado(estado_apos_queda, "uid-a")
	var queda_reconectada: Dictionary = Combate.marcar_reconectado(queda_desconectada, "uid-a")
	if not bool(queda_reconectada.get("participantes", [])[0].get("conectado", false)) or int(queda_reconectada.get("indiceTurno", -1)) != 1:
		_falhar("Um integrante derrotado não conseguiu reconectar sem roubar o turno do sobrevivente.")
		return
	var ataque_sobrevivente: Dictionary = Combate.executar_acao(estado_apos_queda, "uid-b", Combate.ACAO_ATAQUE, 42)
	if not bool(ataque_sobrevivente.get("ok", false)) or str(ataque_sobrevivente.get("estado", {}).get("status", "")) != Combate.VITORIA:
		_falhar("O sobrevivente não conseguiu concluir o combate após a queda do parceiro.")
		return
	var participantes_vitoria: Array = ataque_sobrevivente.get("estado", {}).get("participantes", [])
	if int(participantes_vitoria[0].get("vida", 0)) != 1 or not bool(participantes_vitoria[0].get("elegivelRecompensas", false)) or str(participantes_vitoria[0].get("estadoCombate", "")) != "retornando_com_1_hp":
		_falhar("O integrante derrotado não recebeu retorno com 1 HP e elegibilidade às recompensas.")
		return
	if not bool(participantes_vitoria[1].get("elegivelRecompensas", false)):
		_falhar("O sobrevivente não foi marcado como elegível às recompensas.")
		return
	if str(ataque_sobrevivente.get("estado", {}).get("uidMaiorDano", "")) != "uid-b" or int(participantes_vitoria[1].get("danoCausado", 0)) <= int(participantes_vitoria[0].get("danoCausado", 0)):
		_falhar("O motor não preservou a contribuição individual de dano para a distribuição futura de recompensas.")
		return
	var criatura_forte := criatura.duplicate(true)
	criatura_forte["ataque"] = 1000
	criatura_forte["vidaMaxima"] = 1000
	var equipe_fraca := [
		{"uid":"uid-a","nome":"Aventureiro","vida":1,"vidaMaxima":1,"ataque":1,"defesa":0,"agilidade":0},
		{"uid":"uid-b","nome":"Aliada","vida":1,"vidaMaxima":1,"ataque":1,"defesa":0,"agilidade":0}
	]
	var estado_derrota: Dictionary = Combate.criar_estado(criatura_forte, equipe_fraca)
	var derrota_primeira: Dictionary = Combate.executar_acao(estado_derrota, "uid-a", Combate.ACAO_DEFENDER, 11)
	if not bool(derrota_primeira.get("ok", false)):
		_falhar("O primeiro integrante não recebeu o ataque de resposta.")
		return
	var derrota: Dictionary = Combate.executar_acao(derrota_primeira.get("estado", {}), "uid-b", Combate.ACAO_DEFENDER, 12)
	if not bool(derrota.get("ok", false)) or str(derrota.get("estado", {}).get("status", "")) != Combate.DERROTA or str(derrota.get("estado", {}).get("retornoGrupo", "")) != "ponto_renascimento":
		_falhar("O motor não reconheceu a derrota total e o retorno ao ponto de renascimento.")
		return
	for participante_derrotado in derrota.get("estado", {}).get("participantes", []):
		if bool(participante_derrotado.get("elegivelRecompensas", true)):
			_falhar("A equipe derrotada recebeu elegibilidade indevida às recompensas.")
			return
	var equipe_invalida: Array = [equipe[0], equipe[0]]
	if not Combate.criar_estado(criatura, equipe_invalida).is_empty():
		_falhar("O motor aceitou UIDs duplicados na equipe.")
		return
	var estado_desconexao: Dictionary = Combate.criar_estado(criatura, equipe)
	var desconectado: Dictionary = Combate.marcar_desconectado(estado_desconexao, "uid-a")
	if int(desconectado.get("indiceTurno", -1)) != 1 or bool(desconectado.get("participantes", [])[0].get("conectado", true)):
		_falhar("A desconexão do jogador da vez não avançou o turno para o integrante conectado.")
		return
	var reconectado: Dictionary = Combate.marcar_reconectado(desconectado, "uid-a")
	if not bool(reconectado.get("participantes", [])[0].get("conectado", false)):
		_falhar("O integrante não foi reativado ao retornar.")
		return
	var equipe_aguardando := [
		{"uid":"uid-a","nome":"Desconectado","vida":100,"vidaMaxima":100,"ataque":10,"defesa":0,"agilidade":0},
		{"uid":"uid-b","nome":"Último ativo","vida":1,"vidaMaxima":1,"ataque":10,"defesa":0,"agilidade":0}
	]
	var criatura_aguardando := {"id":"guardiao","nome":"Guardião","rank":"E","nivel":1,"vidaMaxima":1000,"ataque":100,"defesa":0}
	var estado_aguardando: Dictionary = Combate.criar_estado(criatura_aguardando, equipe_aguardando)
	estado_aguardando = Combate.marcar_desconectado(estado_aguardando, "uid-a")
	var turno_final: Dictionary = Combate.executar_acao(estado_aguardando, "uid-b", "ataque", 76543)
	if not bool(turno_final.get("ok", false)) or str(turno_final.get("estado", {}).get("status", "")) != Combate.EM_ANDAMENTO or int(turno_final.get("estado", {}).get("indiceTurno", 0)) != -1:
		_falhar("O combate declarou derrota ou travou incorretamente quando só restavam aliados vivos desconectados.")
		return
	var retomada_final: Dictionary = Combate.marcar_reconectado(turno_final.get("estado", {}), "uid-a")
	if int(retomada_final.get("indiceTurno", -1)) != 0 or bool(retomada_final.get("aguardandoReconexao", true)):
		_falhar("O combate não retomou o turno quando um aliado vivo reconectou.")
		return
	var criaturas_grupo: Array = []
	for indice_grupo in range(10):
		criaturas_grupo.append({
			"id":"especie_lobo",
			"especieId":"especie_lobo",
			"grupoId":"matilha_teste",
			"individuoId":"lobo_%02d" % indice_grupo,
			"nome":"Lobo %d" % indice_grupo,
			"rank":"C",
			"nivel":12,
			"vida":80 + indice_grupo,
			"vidaMaxima":100 + indice_grupo,
			"ataque":8,
			"defesa":2,
			"mutacoes":[{"id":"pelagem_%02d" % indice_grupo}],
			"identidadeVisual":{"padrao":"lobo_%02d" % indice_grupo},
			"anatomia":{"partesCorporais":[{"id":"cabeca","vida":100}]},
			"formaAtualId":"forma_base"
		})
	var estado_dez: Dictionary = Combate.criar_estado_grupo(criaturas_grupo, equipe)
	if estado_dez.is_empty() or estado_dez.get("inimigos", []).size() != 10:
		_falhar("O combate cooperativo não aceitou dez indivíduos reais.")
		return
	var decimo: Dictionary = estado_dez["inimigos"][9]
	if str(decimo.get("individuoId", "")) != "lobo_09" or int(decimo.get("vida", 0)) != 89 or str(decimo.get("mutacoes", [])[0].get("id", "")) != "pelagem_09" or str(decimo.get("formaAtualId", "")) != "forma_base":
		_falhar("O décimo indivíduo perdeu HP, mutação ou forma atual ao entrar no combate cooperativo.")
		return
	if not Combate.criar_estado_grupo(criaturas_grupo + [criaturas_grupo[0]], equipe).is_empty():
		_falhar("O combate cooperativo aceitou mais de dez indivíduos.")
		return
	print("OK: combate cooperativo, turnos, defesa, vitória, derrota, desconexão, espera e reconexão.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
