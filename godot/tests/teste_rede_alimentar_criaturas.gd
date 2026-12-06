extends SceneTree

const Ecologia = preload("res://scripts/sistema_ecologia_criaturas.gd")

func _initialize() -> void:
	var catalogo := [
		_especie("predador_b", "predador", "carne", "floresta_arcana", "clareira", "B"),
		_especie("presa_a", "herbivoro", "vegetais", "floresta_arcana", "clareira", "E"),
		_especie("presa_b", "onivoro", "onivora", "floresta_arcana", "clareira", "D"),
		_especie("presa_fora", "herbivoro", "vegetais", "central", "clareira", "E"),
		_especie("presa_rank_alto", "herbivoro", "vegetais", "floresta_arcana", "clareira", "SS"),
		_especie("outro_predador", "predador", "carne", "floresta_arcana", "clareira", "A")
	]
	var resultado := Ecologia.construir_rede_alimentar(catalogo)
	if not bool(resultado.get("ok", false)):
		_falhar("A rede alimentar não foi construída: " + str(resultado.get("erro", "")))
		return
	var especies: Array = resultado.get("criaturas", [])
	var por_id := {}
	for especie in especies:
		por_id[str(especie.get("id", ""))] = especie
	var predador: Dictionary = por_id.get("predador_b", {})
	var presas: Array = predador.get("ecologia", {}).get("especiesPresas", [])
	if presas != ["presa_b", "presa_a"]:
		_falhar("O predador não recebeu somente presas do mesmo ecossistema/habitat e rank compatível: " + str(presas))
		return
	for id_presa in presas:
		var presa: Dictionary = por_id.get(str(id_presa), {})
		var predadores: Array = presa.get("ecologia", {}).get("especiesPredadoras", [])
		if not predadores.has("predador_b"):
			_falhar("A presa não recebeu a relação inversa do predador.")
			return
	var recursos_presa: Array = por_id["presa_a"].get("ecologia", {}).get("recursosAmbientais", [])
	if recursos_presa.size() != 1:
		_falhar("A presa herbívora não recebeu fonte alimentar do habitat.")
		return
	var fonte: Dictionary = recursos_presa[0]
	if not str(fonte.get("id", "")).contains("flora_nativa") or not fonte.get("especiesConsumidoras", []).has("presa_a"):
		_falhar("A fonte alimentar não está vinculada ao ID real da espécie.")
		return
	var recursos_rank_alto: Array = por_id["presa_rank_alto"].get("ecologia", {}).get("recursosAmbientais", [])
	var recursos_fora: Array = por_id["presa_fora"].get("ecologia", {}).get("recursosAmbientais", [])
	if recursos_rank_alto.size() != 1 or recursos_rank_alto[0].get("id") != fonte.get("id"):
		_falhar("Espécies do mesmo habitat não compartilharam o mesmo pool de flora.")
		return
	if recursos_fora.size() != 1 or recursos_fora[0].get("id") == fonte.get("id"):
		_falhar("Habitats/ecossistemas distintos compartilharam indevidamente o estoque.")
		return
	if int(resultado.get("fontesCriadas", 0)) != 2:
		_falhar("A contagem deveria considerar dois pools: floresta e região central.")
		return
	var recursos_predador: Array = predador.get("ecologia", {}).get("recursosAmbientais", [])
	if not recursos_predador.is_empty():
		_falhar("Predador carnívoro recebeu fonte vegetal sem declarar essa dieta.")
		return
	var relacao := Ecologia.avaliar_relacao(predador, por_id["presa_a"])
	if relacao.get("tipo") != "predador" or relacao.get("predador") != "predador_b":
		_falhar("O combate ecológico não reconheceu a relação gerada pelo servidor.")
		return
	var repetido := Ecologia.construir_rede_alimentar(catalogo)
	if JSON.stringify(resultado.get("criaturas", [])) != JSON.stringify(repetido.get("criaturas", [])):
		_falhar("A construção da rede alimentar não é determinística.")
		return
	var invalido := Ecologia.construir_rede_alimentar([catalogo[0], catalogo[0]])
	if bool(invalido.get("ok", false)):
		_falhar("O catálogo aceitou IDs de espécie duplicados.")
		return
	print("TESTE DE REDE ALIMENTAR: aprovado.")
	quit(0)

func _especie(id: String, papel: String, dieta: String, ecossistema: String, habitat: String, rank: String) -> Dictionary:
	return {
		"id":id,
		"rank":rank,
		"ecossistemaId":ecossistema,
		"habitat":habitat,
		"ecologia":{
			"papelEcologico":papel,
			"dieta":dieta,
			"especiesPresas":[],
			"especiesPredadoras":[],
			"habitatsPredacao":[]
		}
	}

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE REDE ALIMENTAR: " + mensagem)
	quit(1)
