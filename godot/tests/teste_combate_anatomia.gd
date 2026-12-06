extends SceneTree

const SistemaCombate = preload("res://scripts/sistema_combate.gd")
const SistemaDrops = preload("res://scripts/sistema_drops.gd")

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
	print("OK: dano anatômico do combate alimenta a regra de drops.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
