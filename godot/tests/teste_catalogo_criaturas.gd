extends SceneTree

const RepositorioCriaturas = preload("res://scripts/repositorio_criaturas_servidor.gd")
const VariantesTeste = preload("res://scripts/sistema_variantes_criaturas.gd")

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
		"tabelaDrops":[{"itemId":"cinza_teste","nome":"Cinza","raridade":"comum","chance":0.5}]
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
	# O nascimento resolve variante uma única vez e persiste o indivíduo junto do catálogo.
	var nascimento := repositorio.registrar_nascimento_individuo("criatura_ci_unica", "individuo_ci_001", 918273, {"bioma":"floresta_arcana","noite":true,"faseLunar":"lua_cheia","chanceMutacao":0.8}, 5000)
	if not bool(nascimento.get("ok", false)):
		_falhar("Não registrou nascimento individual com variante.")
		return
	var individuo := repositorio.obter_individuo("individuo_ci_001")
	if individuo.is_empty() or str(individuo.get("especieId", "")) != "criatura_ci_unica" or not VariantesTeste.validar_variante(individuo.get("variante", {})):
		_falhar("O indivíduo persistido perdeu espécie ou variante válida.")
		return
	if repositorio.registrar_nascimento_individuo("criatura_ci_unica", "individuo_ci_001", 11, {}, 5001).get("ok", false):
		_falhar("Permitiu duplicar a identidade de um indivíduo.")
		return
	var lote_nascimentos := repositorio.registrar_nascimentos_simulados("criatura_ci_unica", "tick_populacao_001", 2, 700, {"bioma":"floresta_arcana"}, 5002)
	if not bool(lote_nascimentos.get("ok", false)) or int(lote_nascimentos.get("criados", -1)) != 2:
		_falhar("Não converteu os nascimentos simulados em indivíduos persistentes.")
		return
	var lote_repetido := repositorio.registrar_nascimentos_simulados("criatura_ci_unica", "tick_populacao_001", 2, 700, {"bioma":"floresta_arcana"}, 5002)
	if not bool(lote_repetido.get("ok", false)) or int(lote_repetido.get("criados", -1)) != 0 or int(lote_repetido.get("jaExistentes", -1)) != 2:
		_falhar("Reprocessar o mesmo evento duplicou os nascimentos.")
		return
	var nascidos_da_especie := repositorio.listar_individuos_da_especie("criatura_ci_unica")
	if nascidos_da_especie.size() != 3:
		_falhar("A consulta de indivíduos vivos da espécie retornou quantidade incorreta.")
		return
	var snapshot_global := repositorio.exportar_estado_persistente()
	if snapshot_global.is_empty():
		_falhar("Não exportou o catálogo completo para persistência global.")
		return
	var repositorio_novo = RepositorioCriaturas.new("user://teste_criaturas_restauradas_%s.json" % str(Time.get_ticks_usec()))
	if not repositorio_novo.importar_estado_persistente(snapshot_global):
		_falhar("Um servidor novo não conseguiu restaurar o catálogo global.")
		return
	var criatura_restaurada := repositorio_novo.obter_criatura("criatura_ci_unica")
	var individuo_restaurado := repositorio_novo.obter_individuo("individuo_ci_001")
	var estatisticas_restauradas := repositorio_novo.obter_estatisticas("criatura_ci_unica")
	if criatura_restaurada.is_empty() or int(criatura_restaurada.get("evolucao", {}).get("vitoriasSobreJogadores", 0)) != 1 or individuo_restaurado.is_empty() or str(individuo_restaurado.get("id", "")) != "individuo_ci_001" or repositorio_novo.listar_individuos_da_especie("criatura_ci_unica").size() != 3:
		_falhar("A restauração global perdeu a espécie ou sua evolução.")
		return
	if int(estatisticas_restauradas.get("totalDescobertas", 0)) != 2 or int(estatisticas_restauradas.get("totalDerrotas", 0)) != 4:
		_falhar("A restauração global perdeu estatísticas de descoberta ou derrota.")
		return
	var snapshot_legado := snapshot_global.duplicate(true)
	snapshot_legado.erase("individuos")
	var repositorio_legado = RepositorioCriaturas.new("user://teste_criaturas_legado_%s.json" % str(Time.get_ticks_usec()))
	if not repositorio_legado.importar_estado_persistente(snapshot_legado) or not repositorio_legado.listar_individuos_da_especie("criatura_ci_unica").is_empty():
		_falhar("Snapshot legado sem mapa de indivíduos não foi migrado de forma compatível.")
		return
	var snapshot_invalido := snapshot_global.duplicate(true)
	snapshot_invalido["criaturas"]["criatura_ci_unica"]["rank"] = "Z"
	var snapshot_individuo_invalido := snapshot_global.duplicate(true)
	snapshot_individuo_invalido["individuos"]["individuo_ci_001"]["variante"]["raridadeIndividuo"] = "impossivel"
	if repositorio_novo.importar_estado_persistente(snapshot_individuo_invalido):
		_falhar("Aceitou snapshot com variante individual inválida.")
		return
	if repositorio_novo.importar_estado_persistente(snapshot_invalido):
		_falhar("Aceitou substituir o catálogo por um snapshot remoto inválido.")
		return
	print("TESTE DE CATÁLOGO DE CRIATURAS: aprovado.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE CATÁLOGO DE CRIATURAS: " + mensagem)
	quit(1)
