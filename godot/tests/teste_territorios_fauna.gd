extends SceneTree

const Ambientes = preload("res://scripts/sistema_ambientes_mundo.gd")
const TerritoriosFauna = preload("res://scripts/sistema_territorios_fauna.gd")
const Ecologia = preload("res://scripts/sistema_ecologia_criaturas.gd")
const Geometria = preload("res://scripts/sistema_geometria_mundo.gd")

func _initialize() -> void:
	var habitats: Array[Dictionary] = [
		{"ecossistemaId":"floresta_arcana","bioma":"bosque","habitat":"floresta"},
		{"ecossistemaId":"montanhas_gelidas","bioma":"cordilheira","habitat":"altitude"},
		{"ecossistemaId":"central","bioma":"planicie","habitat":"planicie"},
		{"ecossistemaId":"central","bioma":"lago_agua_doce","habitat":"agua_doce"},
		{"ecossistemaId":"central","bioma":"rio","habitat":"rio"},
		{"ecossistemaId":"sombras","bioma":"pantano","habitat":"agua_pantanosa"},
		{"ecossistemaId":"sombras","bioma":"pantano","habitat":"lama"},
		{"ecossistemaId":"deserto_ancestral","bioma":"dunas","habitat":"areia"},
		{"ecossistemaId":"mar_eternal","bioma":"oceano","habitat":"mar_aberto"}
	]
	var territorios: Array[Dictionary] = []
	for indice in range(habitats.size()):
		var zona: Dictionary = habitats[indice]
		var territorio := Ambientes.encontrar_territorio_fauna(
			str(zona.get("ecossistemaId", "")),
			str(zona.get("bioma", "")),
			str(zona.get("habitat", "")),
			"teste_fauna_%d" % indice
		)
		if territorio.is_empty():
			_falhar("Não encontrou território seguro para o habitat " + str(zona.get("habitat", "")))
			return
		var centro_dados: Dictionary = territorio.get("centro", {})
		var centro := Vector2(float(centro_dados.get("x", -1.0)), float(centro_dados.get("y", -1.0)))
		var contexto := Ambientes.obter_contexto(centro)
		if str(contexto.get("ecossistemaId", "")) != str(zona.get("ecossistemaId", "")) or str(contexto.get("bioma", "")) != str(zona.get("bioma", "")) or str(contexto.get("habitat", "")) != str(zona.get("habitat", "")):
			_falhar("O centro retornado não corresponde ao habitat " + str(zona.get("habitat", "")))
			return
		if not Geometria.dentro_do_limite_circular(centro, float(territorio.get("raio", 0.0))):
			_falhar("O território ficou fora do limite circular seguro.")
			return
		territorios.append(territorio)

	var primeiro := Ambientes.encontrar_territorio_fauna("floresta_arcana", "bosque", "floresta", "especie_floresta_a")
	var ocupados: Array = [{"territorio":primeiro}]
	var segundo := Ambientes.encontrar_territorio_fauna("floresta_arcana", "bosque", "floresta", "especie_floresta_b", ocupados)
	if primeiro.is_empty() or segundo.is_empty():
		_falhar("Não encontrou dois territórios distintos no mesmo habitat amplo.")
		return
	var centro_a_dados: Dictionary = primeiro.get("centro", {})
	var centro_b_dados: Dictionary = segundo.get("centro", {})
	var centro_a := Vector2(float(centro_a_dados.get("x", 0.0)), float(centro_a_dados.get("y", 0.0)))
	var centro_b := Vector2(float(centro_b_dados.get("x", 0.0)), float(centro_b_dados.get("y", 0.0)))
	var distancia_minima := float(primeiro.get("raio", 0.0)) + float(segundo.get("raio", 0.0)) + 18.0
	if centro_a.distance_to(centro_b) < distancia_minima:
		_falhar("Duas espécies receberam territórios sobrepostos.")
		return

	var criatura := {
		"id":"criatura_fauna_teste",
		"nome":"Sentinela da Clareira",
		"ecossistemaId":"floresta_arcana",
		"bioma":"bosque",
		"habitat":"floresta",
		"perigo":20,
		"chefe":false
	}
	var preparada := TerritoriosFauna.preparar_especie_para_fauna(criatura)
	var ecologia: Dictionary = preparada.get("ecologia", {})
	if not Ecologia.validar_ecologia(ecologia, "criatura_fauna_teste"):
		_falhar("A configuração ecológica automática não passou na validação.")
		return
	var populacao: Dictionary = ecologia.get("populacao", {})
	if int(populacao.get("quantidadeInicial", 0)) != 5 or int(populacao.get("maxima", 0)) != 12:
		_falhar("A população terrestre padrão não respeitou seus limites.")
		return
	var territorio: Dictionary = ecologia.get("territorio", {})
	if str(territorio.get("grupoId", "")) != "fauna_criatura_fauna_teste":
		_falhar("O ID do grupo não foi estável.")
		return

	var rio := criatura.duplicate(true)
	rio["id"] = "criatura_rio_teste"
	rio["ecossistemaId"] = "central"
	rio["bioma"] = "rio"
	rio["habitat"] = "rio"
	var preparado_rio := TerritoriosFauna.preparar_especie_para_fauna(rio)
	var ecologia_rio: Dictionary = preparado_rio.get("ecologia", {})
	var territorio_rio: Dictionary = ecologia_rio.get("territorio", {})
	if float(territorio_rio.get("raioDispersaoIndividuos", 0.0)) != 4.0 or float(territorio_rio.get("raioMovimento", 0.0)) != 8.0:
		_falhar("A população do rio não recebeu dispersão estreita adequada ao leito.")
		return
	if not Ecologia.validar_ecologia(ecologia_rio, "criatura_rio_teste"):
		_falhar("A ecologia aquática não passou na validação.")
		return

	var urbana := criatura.duplicate(true)
	urbana["id"] = "criatura_urbana_teste"
	urbana["ecossistemaId"] = "imperio"
	urbana["bioma"] = "aurelia"
	urbana["habitat"] = "urbano"
	var preparada_urbana := TerritoriosFauna.preparar_especie_para_fauna(urbana)
	if (preparada_urbana.get("ecologia", {}) as Dictionary).has("populacao"):
		_falhar("A população selvagem foi criada automaticamente no centro urbano.")
		return

	var chefe := criatura.duplicate(true)
	chefe["id"] = "chefe_fauna_teste"
	chefe["chefe"] = true
	var chefe_preparado := TerritoriosFauna.preparar_especie_para_fauna(chefe)
	if (chefe_preparado.get("ecologia", {}) as Dictionary).has("populacao"):
		_falhar("Um chefe recebeu população selvagem comum.")
		return

	print("TESTE DE TERRITÓRIOS DA FAUNA: habitats, limites circulares, separação e populações aprovados.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE TERRITÓRIOS DA FAUNA: " + mensagem)
	quit(1)
