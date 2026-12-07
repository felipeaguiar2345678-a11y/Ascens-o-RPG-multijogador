extends SceneTree

const RepositorioCriaturas = preload("res://scripts/repositorio_criaturas_servidor.gd")

func _initialize() -> void:
	var caminho := "user://teste_criaturas_%s.json" % str(Time.get_ticks_usec())
	var repositorio = RepositorioCriaturas.new(caminho)
	var criatura := {
		"id":"criatura_ci_unica",
		"nome":"Guardião de Cinzas",
		"descricao":"Uma criatura gerada para validar o catálogo global.",
		"rank":"A",
		"raridade":"lendario",
		"nivel":42,
		"vidaMaxima":1800,
		"ataque":95,
		"defesa":60,
		"manaMaxima":120,
		"agilidade":75,
		"poderMagico":110,
		"experienciaBase":450,
		"perigo":78,
		"ecossistemaId":"floresta_arcana",
		"bioma":"bosque_queimado",
		"habitat":"ruinas_soterradas",
		"imagemId":"visual_guardiao_cinzas",
		"iconePath":"user://criaturas/icone.png",
		"detalhePath":"user://criaturas/detalhe.png",
		"habilidades":[{"id":"brasa_viva","nome":"Brasa Viva"}],
		"chefe":true,
		"tabelaDrops":[{"itemId":"cinza_teste","nome":"Cinza","categoria":"material","familiaMaterialId":"essencia_arcana","raridade":"comum","chance":0.5,"quantidadeMinima":1,"quantidadeMaxima":1},{"itemId":"osso_teste","nome":"Osso","categoria":"material","familiaMaterialId":"osso","raridade":"comum","chance":0.3,"quantidadeMinima":1,"quantidadeMaxima":1},{"itemId":"tecido_teste","nome":"Tecido","categoria":"material","familiaMaterialId":"tecido","raridade":"comum","chance":0.2,"quantidadeMinima":1,"quantidadeMaxima":1}]
	}
	if not repositorio.validar_criatura(criatura):
		_falhar("Rejeitou uma criatura gerada com dados válidos.")
		return
	var registro := repositorio.registrar_criatura_gerada(criatura)
	if not bool(registro.get("ok", false)):
		_falhar("Não registrou a criatura gerada.")
		return
	if repositorio.registrar_criatura_gerada(criatura).get("ok", false):
		_falhar("Permitiu registrar duas criaturas com o mesmo ID.")
		return
	var criatura_com_habitat_alternativo := criatura.duplicate(true)
	criatura_com_habitat_alternativo["id"] = "criatura_ci_habitat_alternativo"
	criatura_com_habitat_alternativo["nome"] = "Guardião das Ruínas"
	criatura_com_habitat_alternativo["habitat"] = "claustro_antigo"
	criatura_com_habitat_alternativo["ecologia"] = {"habitatsAlternativos":["ruinas_soterradas"]}
	if not bool(repositorio.registrar_criatura_gerada(criatura_com_habitat_alternativo).get("ok", false)):
		_falhar("Não registrou a espécie com habitat alternativo.")
		return
	var especies_habitat_exato := repositorio.listar_criaturas_do_habitat("floresta_arcana", "bosque_queimado", "ruinas_soterradas")
	if especies_habitat_exato.size() != 2:
		_falhar("O catálogo não reutilizou todas as espécies registradas para o habitat.")
		return
	var especies_habitat_base := repositorio.listar_criaturas_do_habitat("floresta_arcana", "bosque_queimado", "claustro_antigo")
	if especies_habitat_base.size() != 1 or str(especies_habitat_base[0].get("id", "")) != "criatura_ci_habitat_alternativo":
		_falhar("O catálogo não recuperou a espécie por seu habitat de origem.")
		return
	if not repositorio.listar_criaturas_do_habitat("floresta_arcana", "bosque_queimado", "rio").is_empty():
		_falhar("O catálogo permitiu reutilizar espécie num habitat não declarado.")
		return
	var carregada := repositorio.obter_criatura("criatura_ci_unica")
	if str(carregada.get("nome", "")) != "Guardião de Cinzas" or int(carregada.get("totalDerrotas", -1)) != 0:
		_falhar("Não recuperou os dados globais da criatura.")
		return
	var descoberta_a := repositorio.registrar_descoberta("jogador_ci_a", "criatura_ci_unica")
	var descoberta_repetida := repositorio.registrar_descoberta("jogador_ci_a", "criatura_ci_unica")
	var descoberta_b := repositorio.registrar_descoberta("jogador_ci_b", "criatura_ci_unica")
	if not bool(descoberta_a.get("novaDescoberta", false)) or bool(descoberta_repetida.get("novaDescoberta", true)) or not bool(descoberta_b.get("novaDescoberta", false)):
		_falhar("Não controlou a descoberta individual e global.")
		return
	var estatisticas := repositorio.obter_estatisticas("criatura_ci_unica")
	if int(estatisticas.get("totalDescobertas", 0)) != 2 or str(estatisticas.get("primeiroDescobridorUid", "")) != "jogador_ci_a":
		_falhar("Não registrou primeiro descobridor e total global.")
		return
	if not repositorio.registrar_derrota("jogador_ci_b", "criatura_ci_unica").get("ok", false):
		_falhar("Não registrou a primeira derrota.")
		return
	repositorio.registrar_derrota("jogador_ci_b", "criatura_ci_unica")
	estatisticas = repositorio.obter_estatisticas("criatura_ci_unica")
	if int(estatisticas.get("totalDerrotas", 0)) != 2 or int(estatisticas.get("derrotasPorJogador", {}).get("jogador_ci_b", 0)) != 2:
		_falhar("Não acumulou as derrotas globais e individuais.")
	if str(estatisticas.get("primeiroDerrotadorUid", "")) != "jogador_ci_b":
		_falhar("Não guardou o primeiro derrotador.")
		return
	var derrota_individual := repositorio.registrar_derrota_individuo("jogador_ci_b", "criatura_ci_unica", "grupo-lobo:individuo-001")
	var derrota_individual_repetida := repositorio.registrar_derrota_individuo("jogador_ci_b", "criatura_ci_unica", "grupo-lobo:individuo-001")
	var segunda_derrota_individual := repositorio.registrar_derrota_individuo("jogador_ci_a", "criatura_ci_unica", "grupo-lobo:individuo-002")
	if not bool(derrota_individual.get("ok", false)) or bool(derrota_individual.get("duplicado", true)):
		_falhar("Não registrou a primeira derrota com identidade individual.")
		return
	if not bool(derrota_individual_repetida.get("ok", false)) or not bool(derrota_individual_repetida.get("duplicado", false)):
		_falhar("Uma tentativa retomada duplicou a derrota do mesmo indivíduo.")
		return
	if not bool(segunda_derrota_individual.get("ok", false)):
		_falhar("Não registrou a derrota de um segundo indivíduo da mesma espécie.")
		return
	estatisticas = repositorio.obter_estatisticas("criatura_ci_unica")
	if int(estatisticas.get("totalDerrotas", 0)) != 4 or int(estatisticas.get("derrotasPorJogador", {}).get("jogador_ci_b", 0)) != 3 or int(estatisticas.get("derrotasPorJogador", {}).get("jogador_ci_a", 0)) != 1:
		_falhar("O registro idempotente não preservou a contagem global e por jogador.")
		return
	var invalida := criatura.duplicate(true)
	invalida["rank"] = "Z"
	if repositorio.validar_criatura(invalida):
		_falhar("Aceitou rank inexistente.")
		return
	invalida = criatura.duplicate(true)
	invalida["ecossistemaId"] = "bioma_inventado"
	if repositorio.validar_criatura(invalida):
		_falhar("Aceitou ecossistema fora da lista oficial.")
		return
	var derrota_do_jogador := repositorio.registrar_vitoria_sobre_jogador("jogador_ci_a", "criatura_ci_unica")
	if not bool(derrota_do_jogador.get("ok", false)):
		_falhar("Não persistiu a vitória da criatura sobre o jogador.")
		return
	carregada = repositorio.obter_criatura("criatura_ci_unica")
	if int(carregada.get("evolucao", {}).get("vitoriasSobreJogadores", 0)) != 1:
		_falhar("Não persistiu o estado evolutivo da criatura sobrevivente.")
		return
	# Um servidor novo restaura espécies, evolução e estatísticas sem o arquivo local antigo.
	var snapshot_global := repositorio.exportar_estado_persistente()
	if snapshot_global.is_empty():
		_falhar("Não exportou o catálogo completo para persistência global.")
		return
	var repositorio_novo = RepositorioCriaturas.new("user://teste_criaturas_restauradas_%s.json" % str(Time.get_ticks_usec()))
	if not repositorio_novo.importar_estado_persistente(snapshot_global):
		_falhar("Um servidor novo não conseguiu restaurar o catálogo global.")
		return
	var criatura_restaurada := repositorio_novo.obter_criatura("criatura_ci_unica")
	var estatisticas_restauradas := repositorio_novo.obter_estatisticas("criatura_ci_unica")
	if criatura_restaurada.is_empty() or int(criatura_restaurada.get("evolucao", {}).get("vitoriasSobreJogadores", 0)) != 1:
		_falhar("A restauração global perdeu a espécie ou sua evolução.")
		return
	if int(estatisticas_restauradas.get("totalDescobertas", 0)) != 2 or int(estatisticas_restauradas.get("totalDerrotas", 0)) != 4:
		_falhar("A restauração global perdeu estatísticas de descoberta ou derrota.")
		return
	var snapshot_invalido := snapshot_global.duplicate(true)
	snapshot_invalido["criaturas"]["criatura_ci_unica"]["rank"] = "Z"
	if repositorio_novo.importar_estado_persistente(snapshot_invalido):
		_falhar("Aceitou substituir o catálogo por um snapshot remoto inválido.")
		return
	# A anatomia declarada é parte do contrato persistido da espécie, não só da UI da Ferraria.
	var criatura_anatomica := criatura.duplicate(true)
	criatura_anatomica["id"] = "criatura_ci_anatomica"
	criatura_anatomica["anatomia"] = {"partesCorporais":["pele", "ossos", "nucleo"]}
	criatura_anatomica["tabelaDrops"] = [
		{"itemId":"couro_anatomico","categoria":"material","familiaMaterialId":"couro","raridade":"comum","parteCorporal":"pele","chance":0.5},
		{"itemId":"osso_anatomico","categoria":"material","familiaMaterialId":"osso","raridade":"comum","parteCorporal":"ossos","chance":0.3},
		{"itemId":"essencia_anatomica","categoria":"material","familiaMaterialId":"essencia_arcana","raridade":"comum","parteCorporal":"nucleo","chance":0.2}
	]
	if not repositorio.validar_criatura(criatura_anatomica):
		_falhar("Rejeitou uma espécie com anatomia e materiais coerentes.")
		return
	# Habilidades estruturadas ligam a animação e o ataque a partes reais da anatomia.
	var criatura_com_habilidade := criatura_anatomica.duplicate(true)
	criatura_com_habilidade["habilidades"] = [{
		"id":"sopro_de_cinzas",
		"nome":"Sopro de Cinzas",
		"parteAtaque":"nucleo",
		"partesNecessarias":["nucleo"],
		"animacaoId":"sopro_conico",
		"perfilImpacto":"sopro_elemental",
		"tipoAlcance":"area",
		"tempoPreparacao":0.8,
		"custoVigor":18,
		"recuperacao":1.4,
		"estadosPermitidos":["agressivo", "enfurecido"]
	}]
	if not repositorio.validar_criatura(criatura_com_habilidade):
		_falhar("Rejeitou metadados válidos de uma habilidade anatômica.")
		return
	var habilidade_invalida := criatura_com_habilidade.duplicate(true)
	habilidade_invalida["habilidades"][0]["parteAtaque"] = "asa"
	if repositorio.validar_criatura(habilidade_invalida):
		_falhar("Aceitou habilidade que depende de uma parte ausente da criatura.")
		return
	habilidade_invalida = criatura_com_habilidade.duplicate(true)
	habilidade_invalida["habilidades"][0]["tipoAlcance"] = "alcance_inventado"
	if repositorio.validar_criatura(habilidade_invalida):
		_falhar("Aceitou tipo de alcance não reconhecido.")
		return
	habilidade_invalida = criatura_com_habilidade.duplicate(true)
	habilidade_invalida["habilidades"][0]["tempoPreparacao"] = -0.5
	if repositorio.validar_criatura(habilidade_invalida):
		_falhar("Aceitou tempo de preparação negativo.")
		return
	habilidade_invalida = criatura_com_habilidade.duplicate(true)
	habilidade_invalida["habilidades"].append(criatura_com_habilidade["habilidades"][0].duplicate(true))
	if repositorio.validar_criatura(habilidade_invalida):
		_falhar("Aceitou IDs duplicados de habilidades na mesma espécie.")
		return
	var anatomia_invalida := criatura_anatomica.duplicate(true)
	anatomia_invalida["tabelaDrops"][0]["parteCorporal"] = "presas"
	if repositorio.validar_criatura(anatomia_invalida):
		_falhar("Aceitou drop vindo de uma parte ausente da anatomia.")
		return
	anatomia_invalida = criatura_anatomica.duplicate(true)
	anatomia_invalida["tabelaDrops"][0]["familiaMaterialId"] = "osso"
	if repositorio.validar_criatura(anatomia_invalida):
		_falhar("Aceitou material de família incompatível com a parte corporal.")
		return
	anatomia_invalida = criatura_anatomica.duplicate(true)
	anatomia_invalida["tabelaDrops"][0]["parteCorporal"] = ""
	if repositorio.validar_criatura(anatomia_invalida):
		_falhar("Aceitou material sem parte corporal em espécie com anatomia declarada.")
		return
	# Rank E só pode fornecer material comum; equipamento segue sua raridade própria.
	var criatura_rank_e := criatura.duplicate(true)
	criatura_rank_e["rank"] = "E"
	criatura_rank_e["tabelaDrops"].append({"itemId":"reliquia_unica_teste","categoria":"equipamento","raridade":"unico","chance":0.01})
	if not repositorio.validar_criatura(criatura_rank_e):
		_falhar("Rejeitou equipamento raro sem material acima do teto do rank E.")
		return
	criatura_rank_e["tabelaDrops"][0]["raridade"] = "incomum"
	if repositorio.validar_criatura(criatura_rank_e):
		_falhar("Aceitou material incomum acima do teto de rank E.")
		return
	var criatura_rank_d := criatura.duplicate(true)
	criatura_rank_d["rank"] = "D"
	criatura_rank_d["tabelaDrops"][0]["raridade"] = "incomum"
	if not repositorio.validar_criatura(criatura_rank_d):
		_falhar("Rejeitou material incomum permitido para rank D.")
		return
	# A raridade máxima de materiais acompanha o rank também no catálogo Godot.
	var criatura_rank := criatura.duplicate(true)
	criatura_rank["rank"] = "C"
	criatura_rank["tabelaDrops"][0]["raridade"] = "raro"
	if not repositorio.validar_criatura(criatura_rank):
		_falhar("Rejeitou material raro permitido para rank C.")
		return
	criatura_rank["tabelaDrops"][0]["raridade"] = "epico"
	if repositorio.validar_criatura(criatura_rank):
		_falhar("Aceitou material épico acima do teto de rank C.")
		return
	criatura_rank["rank"] = "SS"
	criatura_rank["tabelaDrops"][0]["raridade"] = "divino"
	if not repositorio.validar_criatura(criatura_rank):
		_falhar("Rejeitou material divino no teto de rank SS.")
		return
	print("TESTE DE CATÁLOGO DE CRIATURAS: aprovado.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE CATÁLOGO DE CRIATURAS: " + mensagem)
	quit(1)
