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
	print("OK: dano anatômico do combate alimenta a regra de drops.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
