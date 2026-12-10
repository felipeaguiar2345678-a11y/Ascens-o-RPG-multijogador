extends SceneTree

const SistemaCombate = preload("res://scripts/sistema_combate.gd")
const SistemaCombateCooperativo = preload("res://scripts/sistema_combate_cooperativo.gd")
const SistemaDrops = preload("res://scripts/sistema_drops.gd")
const IntegridadeAnatomica = preload("res://scripts/sistema_integridade_anatomica.gd")

func _initialize() -> void:
	var inimigo := {
		"id":"fera_anatomica_teste", "nome":"Fera de Teste", "vida":100, "vidaMaxima":100,
		"partesCorporais":["escamas"], "danoPorParte":{}, "partesDanificadas":[], "partesIntactas":[]
	}
	var rng := RandomNumberGenerator.new()
	rng.seed = 741
	var historico: Array = []
	var apos_golpe_leve := SistemaCombate.registrar_impacto_anatomico(inimigo.duplicate(true), 1, rng, historico)
	if not apos_golpe_leve.get("partesDanificadas", []).is_empty() or apos_golpe_leve.get("partesIntactas", []) != ["escamas"]:
		_falhar("Um impacto leve não deveria destruir a parte anatômica.")
		return
	var apos_golpe_forte := SistemaCombate.registrar_impacto_anatomico(inimigo.duplicate(true), 70, rng, historico)
	if apos_golpe_forte.get("partesDanificadas", []) != ["escamas"] or not apos_golpe_forte.get("partesIntactas", []).is_empty():
		_falhar("Um impacto forte deveria danificar a parte e removê-la da lista de partes intactas.")
		return
	var drop_escama := {
		"itemId":"escama_fera_teste", "nome":"Escama da Fera", "categoria":"material",
		"familiaMaterialId":"escama", "parteCorporal":"escamas", "raridade":"comum",
		"chance":1.0, "quantidadeMinima":1, "quantidadeMaxima":1
	}
	var resultado_drop := SistemaDrops.resolver_tabela([drop_escama], "fera_anatomica_teste", {
		"semente":741, "partesDanificadas":apos_golpe_forte.get("partesDanificadas", []),
		"partesIntactas":apos_golpe_forte.get("partesIntactas", [])
	})
	if resultado_drop.size() != 1 or bool(resultado_drop[0].get("obtido", true)):
		_falhar("A parte destruída no combate não pode conceder seu material anatômico.")
		return
	var alvos_suprema := [
		{"id":"alvo_a","nome":"Alvo A","vida":100,"vidaMaxima":100,"partesCorporais":["escamas"],"danoPorParte":{}},
		{"id":"alvo_b","nome":"Alvo B","vida":100,"vidaMaxima":100,"partesCorporais":["garras"],"danoPorParte":{}}
	]
	var rng_suprema := RandomNumberGenerator.new()
	rng_suprema.seed = 9981
	var apos_suprema := SistemaCombate.registrar_danos_anatomicos(alvos_suprema, [{"id":"alvo_b","dano":80},{"id":"inexistente","dano":999}], rng_suprema, [])
	if apos_suprema[0].get("danoPorParte", {}).size() != 0 or apos_suprema[1].get("partesDanificadas", []) != ["garras"]:
		_falhar("Danos de Suprema devem atingir anatomicamente o alvo correto pelo ID, sem contaminar outros inimigos.")
		return
	var perfil := {
		"personagemCriado":true, "nome":"Aventureiro", "vida":100, "vidaMaxima":100,
		"mana":20, "manaMaxima":20, "forca":8, "inteligencia":8, "agilidade":8,
		"vitalidade":8, "espirito":8, "habilidades":[], "equipamentos":{}
	}
	var criatura := {
		"id":"fera_integracao_teste", "nome":"Fera Integrada", "vida":10000, "vidaMaxima":10000,
		"ataque":1, "defesa":0, "agilidade":0, "manaMaxima":0, "poderMagico":0,
		"anatomia":{"partesCorporais":["escamas", "garras"]}
	}
	var estado := SistemaCombate.criar_estado(perfil, criatura)
	if estado.is_empty() or estado.get("inimigo", {}).get("partesCorporais", []).size() != 2:
		_falhar("A criação da sessão de combate deve carregar a anatomia da espécie.")
		return
	var ataque_individual_registrado := false
	for semente in range(1, 200):
		var rodada := SistemaCombate.executar_rodada(estado.duplicate(true), SistemaCombate.ACAO_ATAQUE, semente)
		var inimigo_apos_rodada: Dictionary = rodada.get("estado", {}).get("inimigo", {})
		if bool(rodada.get("ok", false)) and not inimigo_apos_rodada.get("danoPorParte", {}).is_empty():
			ataque_individual_registrado = true
			break
	if not ataque_individual_registrado:
		_falhar("O ataque real do motor de combate não registrou dano em uma parte anatômica.")
		return
	var grupo := SistemaCombate.criar_estado_grupo(perfil, [criatura.duplicate(true)])
	var ataque_grupo_registrado := false
	for semente_grupo in range(1, 200):
		var rodada_grupo := SistemaCombate.executar_rodada(grupo.duplicate(true), SistemaCombate.ACAO_ATAQUE, semente_grupo)
		var inimigos_grupo: Array = rodada_grupo.get("estado", {}).get("inimigos", [])
		if bool(rodada_grupo.get("ok", false)) and not inimigos_grupo.is_empty() and not inimigos_grupo[0].get("danoPorParte", {}).is_empty():
			ataque_grupo_registrado = true
			break
	if not ataque_grupo_registrado:
		_falhar("O ataque real contra grupo também deve registrar dano anatômico.")
		return
	var participantes_coop := [
		{"uid":"coop_a","nome":"Aliado A","vida":100,"vidaMaxima":100,"ataque":100,"defesa":1000,"agilidade":10,"classeId":"espadachim"},
		{"uid":"coop_b","nome":"Aliado B","vida":100,"vidaMaxima":100,"ataque":100,"defesa":1000,"agilidade":10,"classeId":"espadachim"}
	]
	var criatura_coop := criatura.duplicate(true)
	criatura_coop["id"] = "fera_coop_anatomica"
	criatura_coop["vida"] = 100000
	criatura_coop["vidaMaxima"] = 100000
	var estado_coop := SistemaCombateCooperativo.criar_estado(criatura_coop, participantes_coop)
	if estado_coop.is_empty():
		_falhar("Não foi possível criar o combate cooperativo individual de teste.")
		return
	var coop_anatomia_registrada := false
	for semente_coop in range(1, 30):
		var uid_turno := str(estado_coop.get("participantes", [])[int(estado_coop.get("indiceTurno", 0))].get("uid", ""))
		var rodada_coop := SistemaCombateCooperativo.executar_acao(estado_coop, uid_turno, SistemaCombateCooperativo.ACAO_ATAQUE, semente_coop)
		if not bool(rodada_coop.get("ok", false)):
			_falhar("O combate cooperativo individual recusou um ataque válido.")
			return
		estado_coop = rodada_coop.get("estado", {})
		if not estado_coop.get("criatura", {}).get("danoPorParte", {}).is_empty():
			coop_anatomia_registrada = true
			break
	if not coop_anatomia_registrada:
		_falhar("Ataques no combate cooperativo individual precisam registrar a parte anatômica atingida.")
		return
	var criatura_coop_grupo := criatura_coop.duplicate(true)
	criatura_coop_grupo["individuoId"] = "individuo_coop_anatomico"
	criatura_coop_grupo["grupoId"] = "grupo_coop_anatomico"
	var estado_coop_grupo := SistemaCombateCooperativo.criar_estado_grupo([criatura_coop_grupo], participantes_coop)
	if estado_coop_grupo.is_empty():
		_falhar("Não foi possível criar o combate cooperativo de grupo de teste.")
		return
	var coop_grupo_anatomia_registrada := false
	for semente_coop_grupo in range(1, 30):
		var indice_coop := int(estado_coop_grupo.get("indiceTurno", 0))
		var uid_coop := str(estado_coop_grupo.get("participantes", [])[indice_coop].get("uid", ""))
		var rodada_coop_grupo := SistemaCombateCooperativo.executar_acao(estado_coop_grupo, uid_coop, SistemaCombateCooperativo.ACAO_ATAQUE, semente_coop_grupo, "individuo_coop_anatomico")
		if not bool(rodada_coop_grupo.get("ok", false)):
			_falhar("O combate cooperativo em grupo recusou um ataque válido.")
			return
		estado_coop_grupo = rodada_coop_grupo.get("estado", {})
		var inimigos_coop: Array = estado_coop_grupo.get("inimigos", [])
		if not inimigos_coop.is_empty() and not inimigos_coop[0].get("danoPorParte", {}).is_empty():
			coop_grupo_anatomia_registrada = true
			break
	if not coop_grupo_anatomia_registrada:
		_falhar("Ataques no encontro cooperativo contra grupo precisam registrar anatomia por indivíduo.")
		return
	var criaturas_recompensa_teste := [
		{"id":"especie_a","individuoId":"individuo_a","partesDanificadas":[]},
		{"id":"especie_b","individuoId":"individuo_b","partesDanificadas":[]}
	]
	var combate_recompensa_teste := {"inimigos":[
		{"id":"individuo_a","partesDanificadas":["escamas"],"partesIntactas":["garras"],"danoPorParte":{"escamas":50}},
		{"id":"individuo_b","partesDanificadas":["garras"],"partesIntactas":["escamas"],"danoPorParte":{"garras":60}}
	]}
	var criaturas_com_estado_anatomico := SistemaCombateCooperativo.anexar_estado_anatomico_recompensas(criaturas_recompensa_teste, combate_recompensa_teste)
	if criaturas_com_estado_anatomico[0].get("partesDanificadas", []) != ["escamas"] or criaturas_com_estado_anatomico[1].get("partesDanificadas", []) != ["garras"]:
		_falhar("A condição anatômica deve ser associada à recompensa pelo ID persistente de cada indivíduo.")
		return
	if not criaturas_recompensa_teste[0].get("partesDanificadas", []).is_empty():
		_falhar("A associação anatômica não pode alterar o catálogo original da espécie.")
		return
	var recompensa_individual := [{"id":"especie_c","individuoId":"individuo_c"}]
	var combate_individual := {"criatura":{"id":"especie_c","individuoId":"individuo_c","partesDanificadas":["penas"],"partesIntactas":["asas"],"danoPorParte":{"penas":90}}}
	var recompensa_individual_com_anatomia := SistemaCombateCooperativo.anexar_estado_anatomico_recompensas(recompensa_individual, combate_individual)
	if recompensa_individual_com_anatomia[0].get("partesDanificadas", []) != ["penas"]:
		_falhar("O encontro cooperativo de um único indivíduo deve correlacionar o ID da espécie e do indivíduo.")
		return

	var dragao := {
		"id":"dragao_teste", "nome":"Dragão de Teste", "vida":100, "vidaMaxima":100,
		"partesCorporais":["cauda"],
		"anatomia":{"configuracaoPartes":{"cauda":{"resistencia":10,"podeSerAmputada":true,"visualFragmento":{"tipo":"cauda_dragao","pontoOrigem":Vector2(8,4),"forma":"alongada"},"reacaoVisual":{"tipo":"recuo","duracao":0.9,"intensidade":1.2,"direcao":-1.0}}}}
	}
	var rng_dragao := RandomNumberGenerator.new()
	rng_dragao.seed = 12
	var log_anatomico: Array = []
	var cauda_danificada := IntegridadeAnatomica.aplicar_impacto(dragao, 13, rng_dragao, log_anatomico)
	if not IntegridadeAnatomica.parte_inutilizada(cauda_danificada, "cauda"):
		_falhar("Uma cauda amputada precisa ficar inutilizada no estado autoritativo.")
		return
	var eventos_cauda: Array = cauda_danificada.get("eventosAnatomicos", [])
	if eventos_cauda.is_empty() or eventos_cauda[-1].get("visualFragmento", {}).get("tipo", "") != "cauda_dragao":
		_falhar("A amputação deve carregar a configuração visual específica da parte e da espécie no evento.")
		return
	var reacao_cauda: Dictionary = eventos_cauda[-1].get("reacaoVisual", {})
	if reacao_cauda.get("tipo", "") != "recuo" or not is_equal_approx(float(reacao_cauda.get("intensidade", 0.0)), 1.2):
		_falhar("A amputação precisa propagar a reação corporal configurada para aquela parte.")
		return
	if IntegridadeAnatomica.ataque_disponivel(cauda_danificada, {"id":"chicotada","parteNecessaria":"cauda"}) or IntegridadeAnatomica.ataque_disponivel(cauda_danificada, {"id":"chicotada_de_cauda"}):
		_falhar("O dragão não pode continuar usando ataques que dependem da cauda amputada.")
		return
	if not log_anatomico.is_empty():
		_falhar("O estado da parte deve ser percebido visualmente, sem mensagem textual de diagnóstico.")
		return
	var perna := {"id":"fera_pernas","vida":100,"vidaMaxima":100,"partesCorporais":["perna_dianteira"],"anatomia":{"configuracaoPartes":{"perna_dianteira":{"resistencia":10}}}}
	var perna_danificada := IntegridadeAnatomica.aplicar_impacto(perna, 10, rng_dragao, [])
	if IntegridadeAnatomica.multiplicador_ataque(perna_danificada) >= 1.0 or IntegridadeAnatomica.multiplicador_agilidade(perna_danificada) >= 1.0:
		_falhar("Uma perna destruída precisa reduzir capacidade de ataque e agilidade.")
		return
	if perna_danificada.has("barraIntegridade") or perna_danificada.has("percentualParte"):
		_falhar("A condição anatômica não deve criar indicadores numéricos para o jogador.")
		return
	print("OK: dano anatômico, incapacidade de ataques dependentes, penalidades e drops aprovados.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
