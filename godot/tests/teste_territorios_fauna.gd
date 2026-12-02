extends SceneTree

const Ambientes = preload("res://scripts/sistema_ambientes_mundo.gd")
const TerritoriosFauna = preload("res://scripts/sistema_territorios_fauna.gd")
const Ecologia = preload("res://scripts/sistema_ecologia_criaturas.gd")
const Geometria = preload("res://scripts/sistema_geometria_mundo.gd")
const RepositorioCriaturas = preload("res://scripts/repositorio_criaturas_servidor.gd")
const RepositorioGrupos = preload("res://scripts/repositorio_grupos_criaturas_servidor.gd")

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
		var raio_amostra := 6.0 if str(zona.get("habitat", "")) == "rio" else maxf(12.0, float(territorio.get("raio", 0.0)) - 2.0)
		for indice_amostra in range(8):
			var ponto_amostra := centro + Vector2.RIGHT.rotated(TAU * float(indice_amostra) / 8.0) * raio_amostra
			var contexto_amostra := Ambientes.obter_contexto(ponto_amostra)
			if str(contexto_amostra.get("ecossistemaId", "")) != str(zona.get("ecossistemaId", "")) or str(contexto_amostra.get("bioma", "")) != str(zona.get("bioma", "")) or str(contexto_amostra.get("habitat", "")) != str(zona.get("habitat", "")):
				_falhar("A área de dispersão atravessa outro habitat: " + str(zona.get("habitat", "")))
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

	var sufixo := str(Time.get_ticks_usec())
	var repositorio_criaturas = RepositorioCriaturas.new("user://teste_fauna_cache_" + sufixo + ".json")
	var ficha_completa := {
		"id":"criatura_fauna_grupo_teste",
		"nome":"Sentinela da Clareira",
		"descricao":"Espécie de teste para criação populacional persistente.",
		"rank":"C","raridade":"incomum","nivel":12,
		"vidaMaxima":240,"ataque":32,"defesa":18,"manaMaxima":20,
		"agilidade":28,"poderMagico":5,"experienciaBase":30,"perigo":20,
		"ecossistemaId":"floresta_arcana","bioma":"bosque","habitat":"floresta",
		"habilidades":[{"id":"mordida_teste","nome":"Mordida de Teste"}],
		"tabelaDrops":[{"itemId":"pelo_teste","raridade":"comum","chance":0.4}],
		"chefe":false
	}
	var ecologia_completa := TerritoriosFauna.preparar_especie_para_fauna(ficha_completa)
	if not bool(repositorio_criaturas.registrar_criatura_gerada(ecologia_completa).get("ok", false)):
		_falhar("Não conseguiu registrar espécie com ecologia gerada.")
		return
	var repositorio_grupos = RepositorioGrupos.new("user://teste_fauna_grupos_" + sufixo + ".json", repositorio_criaturas)
	var grupo_criado := repositorio_grupos.criar_grupo_para_criatura("criatura_fauna_grupo_teste", 5000)
	if not bool(grupo_criado.get("ok", false)):
		_falhar("Não criou população persistente: " + str(grupo_criado.get("erro", "")))
		return
	var grupo: Dictionary = grupo_criado.get("grupo", {})
	if grupo.get("individuos", []).size() != 5:
		_falhar("A população inicial não correspondeu à configuração terrestre.")
		return
	for individuo in grupo.get("individuos", []):
		var posicao_dados: Dictionary = individuo.get("posicaoMundo", {})
		var posicao := Vector2(float(posicao_dados.get("x", -1.0)), float(posicao_dados.get("y", -1.0)))
		var contexto_individuo := Ambientes.obter_contexto(posicao)
		if str(contexto_individuo.get("ecossistemaId", "")) != "floresta_arcana" or str(contexto_individuo.get("habitat", "")) != "floresta":
			_falhar("Um indivíduo inicial foi criado fora do habitat da sua espécie.")
			return
	if repositorio_grupos.obter_grupo(str(grupo.get("grupoId", ""))).is_empty():
		_falhar("O grupo criado não ficou persistido no repositório.")
		return

	var territorio_declarado_valido := criatura.duplicate(true)
	territorio_declarado_valido["id"] = "especie_territorio_declarado_valido"
	territorio_declarado_valido["ecologia"] = {
		"populacao":{"quantidadeInicial":4,"minima":2,"maxima":8,"nascimentosPorDia":0.08,"mortesPorDia":0.02},
		"territorio":{"centro":{"x":500.0,"y":1300.0},"raio":80.0}
	}
	var territorio_valido_preparado := TerritoriosFauna.preparar_especie_para_fauna(territorio_declarado_valido)
	if territorio_valido_preparado.is_empty() or not Ecologia.validar_ecologia(territorio_valido_preparado.get("ecologia", {}), "especie_territorio_declarado_valido"):
		_falhar("Um território manual inteiramente dentro do habitat foi rejeitado.")
		return

	var territorio_declarado_invalido := criatura.duplicate(true)
	territorio_declarado_invalido["id"] = "especie_territorio_declarado_invalido"
	territorio_declarado_invalido["ecologia"] = {
		"populacao":{"quantidadeInicial":4,"minima":2,"maxima":8,"nascimentosPorDia":0.08,"mortesPorDia":0.02},
		"territorio":{"centro":{"x":260.0,"y":1300.0},"raio":80.0}
	}
	if not TerritoriosFauna.preparar_especie_para_fauna(territorio_declarado_invalido).is_empty():
		_falhar("Um território manual que atravessa a fronteira do habitat foi aceito.")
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
