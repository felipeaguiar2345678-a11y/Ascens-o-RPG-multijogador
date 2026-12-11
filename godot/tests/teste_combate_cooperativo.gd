extends SceneTree

const Combate = preload("res://scripts/sistema_combate_cooperativo.gd")

func _initialize() -> void:
	if not _testar_eligibilidade_contexto_membros():
		return
	if not _testar_intencoes_explicitas_encontro():
		return
	if not _testar_bloqueio_membros_durante_encontro():
		return
	if not _testar_acao_de_participante_desconectado():
		return
	if not _testar_limite_contribuicao_por_criatura():
		return
	if not _testar_vitoria_com_companheiro_derrotado():
		return
	if not _testar_derrota_somente_quando_todos_caem():
		return
	if not _testar_grupo_de_tres_criaturas():
		return
	if not _testar_morte_individual_em_grupo_de_criaturas():
		return
	if not _testar_derrota_coletiva_em_grupo_de_criaturas():
		return
	if not _testar_reconexao_quando_toda_equipe_desconecta():
		return
	if not _testar_desconexao_individual_em_grupo():
		return
	print("OK: morte individual, derrota coletiva, reconexão lógica e grupos de até três criaturas.")
	quit(0)

func _testar_eligibilidade_contexto_membros() -> bool:
	var floresta := {"ecossistemaId":"floresta_arcana","bioma":"bosque","habitat":"clareira"}
	var mesmo_habitat := {"ecossistemaId":"floresta_arcana","bioma":"bosque","habitat":"clareira"}
	var outro_bioma := {"ecossistemaId":"floresta_arcana","bioma":"montanha","habitat":"encosta"}
	var outro_ecossistema := {"ecossistemaId":"lago_cristalino","bioma":"bosque","habitat":"clareira"}
	if not Combate.pode_participar_encontro_por_contexto(mesmo_habitat, floresta, 100):
		return _falhar("Um aliado vivo no mesmo ecossistema, bioma e habitat deveria poder participar.")
	if Combate.pode_participar_encontro_por_contexto(outro_bioma, floresta, 100):
		return _falhar("Um aliado em outro bioma não deveria ser incluído no encontro.")
	if Combate.pode_participar_encontro_por_contexto(outro_ecossistema, floresta, 100):
		return _falhar("Um aliado em outro ecossistema não deveria ser incluído no encontro.")
	if Combate.pode_participar_encontro_por_contexto({"ecossistemaId":"floresta_arcana","bioma":"bosque"}, floresta, 100):
		return _falhar("Um contexto sem habitat não deveria autorizar a participação.")
	if Combate.pode_participar_encontro_por_contexto(mesmo_habitat, floresta, 0):
		return _falhar("Um aliado com 0 HP não deveria entrar em um novo encontro.")
	return true

func _testar_intencoes_explicitas_encontro() -> bool:
	var peers := [1, 2, 3, 4, 5, 1]
	var intencoes := {
		1: {"criaturaId":"lobo-01", "enviadaEmMs":10000},
		2: {"criaturaId":"lobo-01", "enviadaEmMs":9200},
		3: {"criaturaId":"urso-01", "enviadaEmMs":9900},
		4: {"criaturaId":"lobo-01", "enviadaEmMs":7000},
		5: {"criaturaId":"lobo-01", "enviadaEmMs":10001}
	}
	var confirmados := Combate.filtrar_peers_com_intencao_encontro(peers, intencoes, "lobo-01", 10000, 2000)
	if confirmados != [1, 2]:
		return _falhar("Somente quem confirmou a mesma criatura dentro da janela deveria entrar no encontro.")
	if Combate.filtrar_peers_com_intencao_encontro(peers, intencoes, "urso-01", 10000, 2000) != [3]:
		return _falhar("A confirmação de outro alvo não deveria ser misturada ao encontro atual.")
	if not Combate.filtrar_peers_com_intencao_encontro(peers, intencoes, "lobo-01", 10000, 0).is_empty():
		return _falhar("Uma janela de confirmação inválida não deveria aceitar participantes.")
	return true


func _testar_bloqueio_membros_durante_encontro() -> bool:
	var encontro := {
		"ativo": true,
		"combate": {
			"status": Combate.EM_ANDAMENTO,
			"participantes": [
				{"uid":"uid-vivo","vida":75},
				{"uid":"uid-derrotado","vida":0}
			]
		}
	}
	if not Combate.uid_participa_encontro_ativo(encontro, "uid-vivo"):
		return _falhar("O membro vivo deveria permanecer vinculado ao combate ativo.")
	if not Combate.uid_participa_encontro_ativo(encontro, "uid-derrotado"):
		return _falhar("O membro derrotado deve continuar bloqueado no mapa enquanto a equipe luta.")
	if Combate.uid_participa_encontro_ativo(encontro, "uid-espectador"):
		return _falhar("Um espectador da sala não deve ser tratado como participante do combate.")
	var vitoria_pendente := {
		"ativo": false,
		"ecologiaConcluida": true,
		"recompensasConcluidas": false,
		"combate": {
			"status": Combate.VITORIA,
			"participantes": [{"uid":"uid-vivo","vida":75}]
		}
	}
	if not Combate.uid_participa_encontro_ativo(vitoria_pendente, "uid-vivo"):
		return _falhar("O participante deve continuar bloqueado enquanto as recompensas não forem confirmadas.")
	var vitoria_concluida := vitoria_pendente.duplicate(true)
	vitoria_concluida["recompensasConcluidas"] = true
	if Combate.uid_participa_encontro_ativo(vitoria_concluida, "uid-vivo"):
		return _falhar("O participante deve ser liberado após confirmar as recompensas.")
	var derrota_pendente := {
		"ativo": false,
		"recursosDerrotaConcluidos": false,
		"combate": {
			"status": Combate.DERROTA,
			"participantes": [{"uid":"uid-vivo","vida":0}]
		}
	}
	if not Combate.uid_participa_encontro_ativo(derrota_pendente, "uid-vivo"):
		return _falhar("A equipe deve continuar bloqueada enquanto a restauração da derrota está pendente.")
	derrota_pendente["recursosDerrotaConcluidos"] = true
	if Combate.uid_participa_encontro_ativo(derrota_pendente, "uid-vivo"):
		return _falhar("A equipe deve ser liberada depois da restauração da derrota.")
	return true


func _testar_acao_de_participante_desconectado() -> bool:
	var participantes := [
		{"uid":"uid-desconectado","nome":"Desconectado","vida":100,"vidaMaxima":100,"ataque":10,"defesa":0},
		{"uid":"uid-conectado","nome":"Conectado","vida":100,"vidaMaxima":100,"ataque":10,"defesa":0}
	]
	var inimigo := {"id":"criatura-conexao","nome":"Criatura de teste","vidaMaxima":100,"ataque":1,"defesa":0}
	var estado_individual := Combate.criar_estado(inimigo, participantes)
	if estado_individual.is_empty():
		return _falhar("Não foi possível criar o encontro individual para testar desconexão.")
	var individual_desconectado: Dictionary = estado_individual.duplicate(true)
	var membros_individuais: Array = individual_desconectado.get("participantes", []).duplicate(true)
	membros_individuais[0]["conectado"] = false
	individual_desconectado["participantes"] = membros_individuais
	var acao_individual := Combate.executar_acao(individual_desconectado, "uid-desconectado", Combate.ACAO_ATAQUE, 7123)
	if bool(acao_individual.get("ok", false)):
		return _falhar("O motor aceitou uma ação individual de um participante desconectado, apesar do turno antigo.")
	if int(individual_desconectado.get("criatura", {}).get("vida", 0)) != 100:
		return _falhar("A tentativa bloqueada alterou a vida da criatura no estado original.")

	var criatura_grupo := {
		"id":"criatura-grupo-conexao","individuoId":"individuo-grupo-conexao",
		"nome":"Criatura do grupo","rank":"E","nivel":1,
		"vidaMaxima":100,"ataque":1,"defesa":0
	}
	var estado_grupo := Combate.criar_estado_grupo([criatura_grupo], participantes)
	if estado_grupo.is_empty():
		return _falhar("Não foi possível criar o encontro em grupo para testar desconexão.")
	var grupo_desconectado: Dictionary = estado_grupo.duplicate(true)
	var membros_grupo: Array = grupo_desconectado.get("participantes", []).duplicate(true)
	membros_grupo[0]["conectado"] = false
	grupo_desconectado["participantes"] = membros_grupo
	var acao_grupo := Combate.executar_acao(grupo_desconectado, "uid-desconectado", Combate.ACAO_ATAQUE, 8456, "individuo-grupo-conexao")
	if bool(acao_grupo.get("ok", false)):
		return _falhar("O motor aceitou uma ação contra um grupo de criaturas de um participante desconectado.")
	if int(grupo_desconectado.get("inimigos", [])[0].get("vida", 0)) != 100:
		return _falhar("A tentativa bloqueada alterou a vida de uma criatura do grupo.")
	return true


func _testar_vitoria_com_companheiro_derrotado() -> bool:
	var estado := Combate.criar_estado(
		{"id":"criatura_teste","nome":"Guardião de Teste","vidaMaxima":10,"ataque":1000,"defesa":0},
		[
			{"uid":"uid-a","nome":"Aventureiro A","vida":1,"vidaMaxima":100,"ataque":1,"defesa":0},
			{"uid":"uid-b","nome":"Aventureiro B","vida":100,"vidaMaxima":100,"ataque":1000,"defesa":0}
		]
	)
	if estado.is_empty():
		return _falhar("Não foi possível criar o combate cooperativo de teste.")
	var primeira_acao := Combate.executar_acao(estado, "uid-a", Combate.ACAO_DEFENDER, 123)
	if not bool(primeira_acao.get("ok", false)):
		return _falhar("O primeiro participante não conseguiu executar sua ação.")
	estado = primeira_acao.get("estado", {})
	if str(estado.get("status", "")) != Combate.EM_ANDAMENTO:
		return _falhar("A batalha terminou quando apenas o primeiro participante foi derrotado.")
	if int(estado.get("participantes", [])[0].get("vida", -1)) != 0:
		return _falhar("O primeiro participante deveria permanecer derrotado durante a batalha.")
	if int(estado.get("indiceTurno", -1)) != 1:
		return _falhar("O turno não passou para o companheiro que continua vivo.")
	var participantes_contribuicao: Array = estado.get("participantes", [])
	var contribuicao_b: Dictionary = participantes_contribuicao[1].get("contribuicaoPorCriatura", {}).get("criatura_teste", {})
	if bool(contribuicao_b.get("nomeVerde", false)):
		return _falhar("O nome não deve ficar verde antes de atingir 10 por cento do HP máximo.")

	var ataque_final := Combate.executar_acao(estado, "uid-b", Combate.ACAO_ATAQUE, 456)
	if not bool(ataque_final.get("ok", false)):
		return _falhar("O companheiro vivo não conseguiu finalizar a criatura.")
	estado = ataque_final.get("estado", {})
	if str(estado.get("status", "")) != Combate.VITORIA:
		return _falhar("A equipe não venceu após o último ataque do companheiro vivo.")
	var derrotado: Dictionary = estado.get("participantes", [])[0]
	if int(derrotado.get("vida", 0)) != 1 or bool(derrotado.get("elegivelRecompensas", false)):
		return _falhar("O companheiro derrotado deve retornar com 1 HP, mas sem saque se não causou 10% do dano.")
	var distribuicao := Combate.calcular_distribuicao_recompensas(estado, 101)
	if distribuicao.size() != 2:
		return _falhar("A experiência não foi distribuída para todos os participantes originais.")
	if int(distribuicao[0].get("experiencia", 0)) != 51 or int(distribuicao[1].get("experiencia", 0)) != 50:
		return _falhar("A divisão de experiência não preservou o total e o resto.")
	if bool(distribuicao[0].get("receberDrops", true)) or not bool(distribuicao[1].get("receberDrops", false)):
		return _falhar("Somente o integrante que causou pelo menos 10% da vida máxima deve receber drops.")
	return true

func _testar_limite_contribuicao_por_criatura() -> bool:
	var membro := {"uid":"uid-limite","contribuicaoPorCriatura":{}}
	var criatura := {"id":"monstro-limite","vidaMaxima":100}
	Combate._registrar_contribuicao(membro, criatura, 9)
	var registro: Dictionary = membro.contribuicaoPorCriatura.get("monstro-limite", {})
	if bool(registro.get("nomeVerde", false)):
		return _falhar("Nove por cento não deve deixar o nome verde.")
	Combate._registrar_contribuicao(membro, criatura, 1)
	registro = membro.contribuicaoPorCriatura.get("monstro-limite", {})
	if not bool(registro.get("nomeVerde", false)) or int(registro.get("dano", 0)) != 10:
		return _falhar("Dez por cento exatos devem deixar o nome verde.")
	Combate._registrar_contribuicao(membro, {"id":"outro-monstro","vidaMaxima":1000}, 100)
	if not bool(membro.contribuicaoPorCriatura.get("outro-monstro", {}).get("nomeVerde", false)):
		return _falhar("A contribuição deve ser calculada separadamente para cada monstro.")
	var jogador_98 := {"uid":"uid-98","contribuicaoPorCriatura":{}}
	var jogador_2 := {"uid":"uid-2","contribuicaoPorCriatura":{}}
	Combate._registrar_contribuicao(jogador_98, criatura, 98)
	Combate._registrar_contribuicao(jogador_2, criatura, 2)
	if not Combate.atingiu_minimo_dano_para_criatura(jogador_98, "monstro-limite") or Combate.atingiu_minimo_dano_para_criatura(jogador_2, "monstro-limite"):
		return _falhar("Com 98% e 2% de contribuição, somente o jogador com 98% deve ser elegível ao saque.")
	if not Combate.atingiu_minimo_dano_para_criatura(membro, "monstro-limite"):
		return _falhar("O jogador que atingiu exatamente 10% deve ser elegível ao saque.")
	var overkill := {"uid":"uid-overkill","contribuicaoPorCriatura":{}}
	Combate._registrar_contribuicao(overkill, criatura, 150)
	var registro_overkill: Dictionary = overkill.get("contribuicaoPorCriatura", {}).get("monstro-limite", {})
	if int(registro_overkill.get("dano", 0)) != 100 or float(registro_overkill.get("percentual", 0.0)) != 100.0:
		return _falhar("O dano contabilizado não pode exceder 100% da vida máxima da criatura.")
	return true


func _testar_derrota_somente_quando_todos_caem() -> bool:
	var estado := Combate.criar_estado(
		{"id":"criatura_teste_2","nome":"Colosso de Teste","vidaMaxima":10000,"ataque":1000,"defesa":0},
		[
			{"uid":"uid-c","nome":"Aventureiro C","vida":1,"vidaMaxima":100,"ataque":1,"defesa":0},
			{"uid":"uid-d","nome":"Aventureiro D","vida":1,"vidaMaxima":100,"ataque":1,"defesa":0}
		]
	)
	if estado.is_empty():
		return _falhar("Não foi possível criar o combate para testar a derrota coletiva.")
	var primeira_acao := Combate.executar_acao(estado, "uid-c", Combate.ACAO_DEFENDER, 789)
	if not bool(primeira_acao.get("ok", false)):
		return _falhar("O primeiro participante não conseguiu executar a ação de teste.")
	estado = primeira_acao.get("estado", {})
	if str(estado.get("status", "")) != Combate.EM_ANDAMENTO:
		return _falhar("A derrota coletiva ocorreu antes de todos os participantes caírem.")
	var segunda_acao := Combate.executar_acao(estado, "uid-d", Combate.ACAO_DEFENDER, 987)
	if not bool(segunda_acao.get("ok", false)):
		return _falhar("O segundo participante não conseguiu executar a ação de teste.")
	estado = segunda_acao.get("estado", {})
	if str(estado.get("status", "")) != Combate.DERROTA:
		return _falhar("A batalha não encerrou após todos os participantes serem derrotados.")
	if str(estado.get("retornoGrupo", "")) != "ponto_renascimento":
		return _falhar("A derrota coletiva não encaminhou o grupo ao ponto de renascimento.")
	for participante in estado.get("participantes", []):
		if bool(participante.get("elegivelRecompensas", false)):
			return _falhar("Um participante derrotado recebeu elegibilidade indevida para recompensas.")
	return true


func _testar_grupo_de_tres_criaturas() -> bool:
	var criaturas := [
		{"id":"especie_lobo","especieId":"especie_lobo","individuoId":"lobo-01","grupoId":"grupo-lobos","nome":"Lobo jovem","rank":"E","nivel":1,"vidaMaxima":1,"ataque":1,"defesa":0},
		{"id":"especie_lobo","especieId":"especie_lobo","individuoId":"lobo-02","grupoId":"grupo-lobos","nome":"Lobo caçador","rank":"D","nivel":2,"vidaMaxima":1,"ataque":1,"defesa":0},
		{"id":"especie_lobo","especieId":"especie_lobo","individuoId":"lobo-03","grupoId":"grupo-lobos","nome":"Lobo líder","rank":"C","nivel":3,"vidaMaxima":1,"ataque":1,"defesa":0}
	]
	criaturas[0]["vidaMaxima"] = 30
	criaturas[0]["vida"] = 17
	var estado := Combate.criar_estado_grupo(criaturas, [
		{"uid":"uid-grupo-a","nome":"Aventureiro A","vida":100,"vidaMaxima":100,"ataque":100,"defesa":100,"agilidade":100},
		{"uid":"uid-grupo-b","nome":"Aventureiro B","vida":100,"vidaMaxima":100,"ataque":100,"defesa":100,"agilidade":100}
	])
	estado["supremaClasseExecutada"] = {"nome":"efeito anterior"}
	if estado.is_empty() or estado.get("inimigos", []).size() != 3:
		return _falhar("O motor cooperativo não criou os três inimigos.")
	var ids := {}
	for inimigo in estado.get("inimigos", []):
		ids[str(inimigo.get("id", ""))] = true
	if not ids.has("lobo-01") or not ids.has("lobo-02") or not ids.has("lobo-03"):
		return _falhar("O encontro não preservou os IDs individuais dos três membros do grupo.")
	if int(estado.get("inimigos", [])[0].get("vida", 0)) != 17 or int(estado.get("inimigos", [])[0].get("vidaMaxima", 0)) != 30:
		return _falhar("O encontro não preservou a vida atual do indivíduo ferido no mundo.")
	var primeira := Combate.executar_acao(estado, "uid-grupo-a", Combate.ACAO_ATAQUE, 1001, "lobo-01")
	if not bool(primeira.get("ok", false)):
		return _falhar("O primeiro alvo não pôde ser atacado.")
	estado = primeira.get("estado", {})
	if estado.has("supremaClasseExecutada"):
		return _falhar("O encontro em grupo preservou um efeito visual de Suprema de classe de uma ação anterior.")
	if str(estado.get("status", "")) != Combate.EM_ANDAMENTO:
		return _falhar("A batalha terminou após derrotar somente uma criatura.")
	if int(estado.get("inimigos", [])[0].get("vida", 1)) != 0:
		return _falhar("A vida da primeira criatura não foi atualizada.")
	var participantes_apos_primeiro_ataque: Array = estado.get("participantes", [])
	var registro_primeiro_alvo: Dictionary = participantes_apos_primeiro_ataque[0].get("contribuicaoPorCriatura", {}).get("lobo-01", {})
	if not bool(registro_primeiro_alvo.get("nomeVerde", false)):
		return _falhar("O nome do atacante não ficou verde ao causar pelo menos 10% do HP máximo de uma criatura comum.")
	if participantes_apos_primeiro_ataque[0].get("contribuicaoPorCriatura", {}).has("lobo-02"):
		return _falhar("O dano em um indivíduo foi atribuído incorretamente a outro monstro do grupo.")
	if str(estado.get("alvoSelecionadoId", "")) == "lobo-01":
		return _falhar("O alvo selecionado não avançou para uma criatura viva.")
	var segunda := Combate.executar_acao(estado, "uid-grupo-b", Combate.ACAO_ATAQUE, 1002, "lobo-02")
	if not bool(segunda.get("ok", false)):
		return _falhar("O segundo alvo não pôde ser atacado.")
	estado = segunda.get("estado", {})
	if str(estado.get("status", "")) != Combate.EM_ANDAMENTO:
		return _falhar("A batalha terminou antes de derrotar a terceira criatura.")
	var participantes_apos_segundo_ataque: Array = estado.get("participantes", [])
	var registro_segundo_alvo: Dictionary = participantes_apos_segundo_ataque[1].get("contribuicaoPorCriatura", {}).get("lobo-02", {})
	if not bool(registro_segundo_alvo.get("nomeVerde", false)):
		return _falhar("O segundo atacante não recebeu o destaque verde na segunda criatura comum.")
	if participantes_apos_segundo_ataque[1].get("contribuicaoPorCriatura", {}).has("lobo-01"):
		return _falhar("O registro de contribuição misturou os danos dos dois indivíduos.")
	var terceira := Combate.executar_acao(estado, "uid-grupo-a", Combate.ACAO_ATAQUE, 1003, "lobo-03")
	if not bool(terceira.get("ok", false)):
		return _falhar("O terceiro alvo não pôde ser atacado.")
	estado = terceira.get("estado", {})
	if str(estado.get("status", "")) != Combate.VITORIA:
		return _falhar("A equipe não venceu após derrotar todos os três indivíduos.")
	for inimigo_final in estado.get("inimigos", []):
		if int(inimigo_final.get("vida", 1)) != 0:
			return _falhar("Uma criatura permaneceu viva após a vitória.")
	for participante_final in estado.get("participantes", []):
		if not bool(participante_final.get("elegivelRecompensas", false)):
			return _falhar("Um participante não recebeu elegibilidade após vitória do grupo.")
	var elegibilidade_a: Dictionary = estado.get("participantes", [])[0].get("elegibilidadePorCriatura", {})
	var elegibilidade_b: Dictionary = estado.get("participantes", [])[1].get("elegibilidadePorCriatura", {})
	if not bool(elegibilidade_a.get("lobo-01", false)) or bool(elegibilidade_a.get("lobo-02", true)) or not bool(elegibilidade_a.get("lobo-03", false)):
		return _falhar("O jogador A deve receber saque somente das criaturas nas quais atingiu 10%.")
	if bool(elegibilidade_b.get("lobo-01", true)) or not bool(elegibilidade_b.get("lobo-02", false)) or bool(elegibilidade_b.get("lobo-03", true)):
		return _falhar("O jogador B deve receber saque somente da criatura na qual atingiu 10%.")
	return true


func _testar_morte_individual_em_grupo_de_criaturas() -> bool:
	var criaturas := [
		{"id":"especie_teste","individuoId":"individuo-a","grupoId":"grupo-teste","nome":"Predador A","vidaMaxima":1,"ataque":1,"defesa":0},
		{"id":"especie_teste","individuoId":"individuo-b","grupoId":"grupo-teste","nome":"Predador B","vidaMaxima":1,"ataque":1,"defesa":0},
		{"id":"especie_teste","individuoId":"individuo-c","grupoId":"grupo-teste","nome":"Predador C","vidaMaxima":1,"ataque":1,"defesa":0}
	]
	var estado := Combate.criar_estado_grupo(criaturas, [
		{"uid":"uid-grupo-morto","nome":"Aventureiro Derrotado","vida":1,"vidaMaxima":100,"ataque":100,"defesa":0},
		{"uid":"uid-grupo-vivo","nome":"Aventureiro Vivo","vida":100,"vidaMaxima":100,"ataque":100,"defesa":0}
	])
	if estado.is_empty():
		return _falhar("Não foi possível criar o grupo para testar morte individual.")
	var primeira := Combate.executar_acao(estado, "uid-grupo-morto", Combate.ACAO_DEFENDER, 2001)
	if not bool(primeira.get("ok", false)):
		return _falhar("O primeiro integrante não conseguiu agir no encontro com várias criaturas.")
	estado = primeira.get("estado", {})
	if str(estado.get("status", "")) != Combate.EM_ANDAMENTO:
		return _falhar("O grupo de criaturas encerrou o combate após derrotar apenas um integrante.")
	if int(estado.get("participantes", [])[0].get("vida", -1)) != 0:
		return _falhar("O integrante derrotado não permaneceu com zero HP durante o combate.")
	if int(estado.get("indiceTurno", -1)) != 1:
		return _falhar("O turno do grupo não passou para o único integrante ainda vivo.")
	for alvo in ["individuo-a", "individuo-b", "individuo-c"]:
		var ataque := Combate.executar_acao(estado, "uid-grupo-vivo", Combate.ACAO_ATAQUE, 2002, alvo)
		if not bool(ataque.get("ok", false)):
			return _falhar("O integrante vivo não conseguiu continuar a luta após a morte do aliado.")
		estado = ataque.get("estado", {})
		if alvo != "individuo-c" and str(estado.get("status", "")) != Combate.EM_ANDAMENTO:
			return _falhar("A luta terminou antes de todas as criaturas do grupo serem derrotadas.")
	if str(estado.get("status", "")) != Combate.VITORIA:
		return _falhar("O integrante vivo não conseguiu vencer o grupo após a morte do aliado.")
	var aliado_derrotado: Dictionary = estado.get("participantes", [])[0]
	if int(aliado_derrotado.get("vida", 0)) != 1 or bool(aliado_derrotado.get("elegivelRecompensas", false)):
		return _falhar("O aliado derrotado sem contribuição mínima voltou com 1 HP, mas não deve receber saque.")
	return true

func _testar_derrota_coletiva_em_grupo_de_criaturas() -> bool:
	var criaturas := [
		{"id":"especie_teste","individuoId":"individuo-x","grupoId":"grupo-derrota","nome":"Predador X","vidaMaxima":1000,"ataque":1,"defesa":0},
		{"id":"especie_teste","individuoId":"individuo-y","grupoId":"grupo-derrota","nome":"Predador Y","vidaMaxima":1000,"ataque":1,"defesa":0},
		{"id":"especie_teste","individuoId":"individuo-z","grupoId":"grupo-derrota","nome":"Predador Z","vidaMaxima":1000,"ataque":1,"defesa":0}
	]
	var estado := Combate.criar_estado_grupo(criaturas, [
		{"uid":"uid-derrota-a","nome":"Aventureiro A","vida":1,"vidaMaxima":100,"ataque":1,"defesa":0},
		{"uid":"uid-derrota-b","nome":"Aventureiro B","vida":1,"vidaMaxima":100,"ataque":1,"defesa":0}
	])
	if estado.is_empty():
		return _falhar("Não foi possível criar o grupo para testar derrota coletiva.")
	var primeira := Combate.executar_acao(estado, "uid-derrota-a", Combate.ACAO_DEFENDER, 3001)
	if not bool(primeira.get("ok", false)):
		return _falhar("O primeiro integrante não conseguiu agir no teste de derrota coletiva.")
	estado = primeira.get("estado", {})
	if str(estado.get("status", "")) != Combate.EM_ANDAMENTO:
		return _falhar("O grupo foi derrotado antes de o segundo integrante receber seu turno.")
	var segunda := Combate.executar_acao(estado, "uid-derrota-b", Combate.ACAO_DEFENDER, 3002)
	if not bool(segunda.get("ok", false)):
		return _falhar("O segundo integrante não conseguiu agir no teste de derrota coletiva.")
	estado = segunda.get("estado", {})
	if str(estado.get("status", "")) != Combate.DERROTA:
		return _falhar("O encontro com várias criaturas não encerrou após todos os integrantes caírem.")
	if str(estado.get("retornoGrupo", "")) != "ponto_renascimento":
		return _falhar("A derrota coletiva do grupo não definiu o retorno ao ponto de renascimento.")
	for participante in estado.get("participantes", []):
		if bool(participante.get("elegivelRecompensas", false)):
			return _falhar("Um integrante derrotado na derrota coletiva recebeu recompensas indevidas.")
	return true


func _testar_desconexao_individual_em_grupo() -> bool:
	var criaturas := [
		{"id":"criatura-rede-a","individuoId":"individuo-rede-a","nome":"Sentinela A","vidaMaxima":1000,"ataque":1,"defesa":0},
		{"id":"criatura-rede-b","individuoId":"individuo-rede-b","nome":"Sentinela B","vidaMaxima":1000,"ataque":1,"defesa":0}
	]
	var estado := Combate.criar_estado_grupo(criaturas, [
		{"uid":"uid-rede-a","nome":"Aventureiro A","vida":100,"vidaMaxima":100,"ataque":10,"defesa":100},
		{"uid":"uid-rede-b","nome":"Aventureiro B","vida":100,"vidaMaxima":100,"ataque":10,"defesa":100}
	])
	if estado.is_empty():
		return _falhar("Não foi possível criar o grupo para testar desconexão individual.")
	estado = Combate.marcar_desconectado(estado, "uid-rede-a")
	if int(estado.get("indiceTurno", -1)) != 1:
		return _falhar("A desconexão do jogador ativo não passou o turno ao companheiro conectado.")
	var acao_desconectado := Combate.executar_acao(estado, "uid-rede-a", Combate.ACAO_ATAQUE, 5001, "individuo-rede-a")
	if bool(acao_desconectado.get("ok", false)):
		return _falhar("O jogador desconectado conseguiu agir no encontro com várias criaturas.")
	var acao_companheiro := Combate.executar_acao(estado, "uid-rede-b", Combate.ACAO_ATAQUE, 5002, "individuo-rede-a")
	if not bool(acao_companheiro.get("ok", false)):
		return _falhar("O companheiro conectado não conseguiu manter o combate.")
	estado = acao_companheiro.get("estado", {})
	if int(estado.get("indiceTurno", -1)) != 1:
		return _falhar("O turno não permaneceu com o único jogador conectado.")
	estado = Combate.marcar_reconectado(estado, "uid-rede-a")
	if not bool(estado.get("participantes", [])[0].get("conectado", false)):
		return _falhar("A reconexão individual não restaurou o participante.")
	var acao_reconectado := Combate.executar_acao(estado, "uid-rede-b", Combate.ACAO_ATAQUE, 5003, "individuo-rede-b")
	if not bool(acao_reconectado.get("ok", false)):
		return _falhar("O companheiro não conseguiu concluir seu turno após a reconexão.")
	estado = acao_reconectado.get("estado", {})
	if int(estado.get("indiceTurno", -1)) != 0:
		return _falhar("O jogador reconectado não recebeu o próximo turno na ordem da equipe.")
	var acao_a := Combate.executar_acao(estado, "uid-rede-a", Combate.ACAO_ATAQUE, 5004, "individuo-rede-a")
	if not bool(acao_a.get("ok", false)):
		return _falhar("O jogador reconectado não conseguiu retomar sua participação.")
	return true

func _falhar(mensagem: String) -> bool:
	push_error(mensagem)
	printerr("FALHA: " + mensagem)
	quit(1)
	return false


func _testar_reconexao_quando_toda_equipe_desconecta() -> bool:
	var estado := Combate.criar_estado(
		{"id":"criatura_reconexao","nome":"Sentinela da Reconexão","vidaMaxima":500,"ataque":1,"defesa":0},
		[
			{"uid":"uid-reconexao-a","nome":"Aventureiro A","vida":100,"vidaMaxima":100,"ataque":10,"defesa":10},
			{"uid":"uid-reconexao-b","nome":"Aventureiro B","vida":100,"vidaMaxima":100,"ataque":10,"defesa":10}
		]
	)
	if estado.is_empty():
		return _falhar("Não foi possível criar o encontro para testar a desconexão total.")
	estado = Combate.marcar_desconectado(estado, "uid-reconexao-a")
	estado = Combate.marcar_desconectado(estado, "uid-reconexao-b")
	if int(estado.get("indiceTurno", 0)) != -1 or not bool(estado.get("aguardandoReconexao", false)):
		return _falhar("O combate não aguardou quando todos os integrantes vivos desconectaram.")
	var acao_sem_conexao := Combate.executar_acao(estado, "uid-reconexao-a", Combate.ACAO_ATAQUE, 4001)
	if bool(acao_sem_conexao.get("ok", false)):
		return _falhar("Um integrante desconectado conseguiu agir no combate.")
	estado = Combate.marcar_reconectado(estado, "uid-reconexao-a")
	if int(estado.get("indiceTurno", -1)) < 0 or bool(estado.get("aguardandoReconexao", true)):
		return _falhar("A reconexão não devolveu o turno à equipe.")
	var acao_apos_retorno := Combate.executar_acao(estado, "uid-reconexao-a", Combate.ACAO_ATAQUE, 4002)
	if not bool(acao_apos_retorno.get("ok", false)):
		return _falhar("O jogador que retornou não conseguiu agir: " + str(acao_apos_retorno.get("erro", "")))
	var estado_apos_retorno: Dictionary = acao_apos_retorno.get("estado", {})
	var participante_a_preservado := false
	for participante in estado_apos_retorno.get("participantes", []):
		if str(participante.get("uid", "")) == "uid-reconexao-a":
			participante_a_preservado = bool(participante.get("conectado", false)) and int(participante.get("vida", 0)) > 0
			break
	if not participante_a_preservado:
		return _falhar("A ação após reconexão não preservou a sessão e a vida do integrante.")
	return true

