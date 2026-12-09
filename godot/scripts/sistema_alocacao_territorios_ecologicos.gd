extends RefCounted
## Distribui territórios somente no servidor, a partir do classificador real do mapa.
const AMBIENTES = preload("res://scripts/sistema_ambientes_mundo.gd")
const GEOMETRIA = preload("res://scripts/sistema_geometria_mundo.gd")
const SISTEMA_POPULACAO = preload("res://scripts/sistema_populacao_criaturas.gd")
const RAIO_TERRITORIO := 72.0
const MARGEM_TERRITORIOS := 48.0
const TENTATIVAS_POR_ESPECIE := 900

static func alocar_territorios(repositorio_criaturas: Object, repositorio_grupos: Object, limite_novos: int = 64) -> Dictionary:
	if repositorio_criaturas == null or repositorio_grupos == null or limite_novos < 1:
		return {"ok":false,"erro":"Dependências ou limite de alocação inválidos.","atribuídos":0}
	var especies: Array = repositorio_criaturas.listar_todas_as_criaturas_catalogadas()
	especies.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a.get("id", "")) < str(b.get("id", ""))
	)
	var especies_por_id: Dictionary = {}
	for especie_catalogada in especies:
		var id_catalogado := str(especie_catalogada.get("id", "")).strip_edges()
		if not id_catalogado.is_empty():
			especies_por_id[id_catalogado] = especie_catalogada
	var ocupados: Array = []
	var territorios_grupos_invalidos: Array = []
	# Um grupo só reserva espaço se sua espécie existir e o território inteiro
	# continuar válido no habitat original ou em uma rota migratória declarada.
	for grupo in repositorio_grupos.listar_todos_grupos():
		var territorio_grupo: Variant = grupo.get("territorio", {})
		var especie_grupo: Dictionary = especies_por_id.get(str(grupo.get("especieId", "")), {})
		var especie_habitat := _especie_para_habitat_do_grupo(especie_grupo, grupo) if not especie_grupo.is_empty() else {}
		var centro_grupo_dados: Dictionary = territorio_grupo.get("centro", {}) if territorio_grupo is Dictionary else {}
		var centro_grupo := Vector2(float(centro_grupo_dados.get("x", -1.0)), float(centro_grupo_dados.get("y", -1.0)))
		var raio_grupo := float(territorio_grupo.get("raio", 0.0)) if territorio_grupo is Dictionary else 0.0
		if not especie_habitat.is_empty() and validar_candidato(especie_habitat, centro_grupo, raio_grupo):
			if not _ja_reservado(ocupados, territorio_grupo):
				ocupados.append(territorio_grupo.duplicate(true))
		else:
			territorios_grupos_invalidos.append(str(grupo.get("grupoId", grupo.get("especieId", "grupo_sem_id"))))
	# Territórios do catálogo também precisam passar pela validação ecológica completa.
	# Um registro inválido é diagnosticado, mas não bloqueia uma área incompatível.
	for especie_existente in especies:
		var eco_existente: Dictionary = especie_existente.get("ecologia", {})
		var territorio_existente: Dictionary = eco_existente.get("territorio", {})
		if territorio_existente.is_empty():
			continue
		var centro_existente_dados: Dictionary = territorio_existente.get("centro", {})
		var centro_existente := Vector2(float(centro_existente_dados.get("x", -1.0)), float(centro_existente_dados.get("y", -1.0)))
		var raio_existente := float(territorio_existente.get("raio", 0.0))
		if validar_candidato(especie_existente, centro_existente, raio_existente) and not _ja_reservado(ocupados, territorio_existente):
			ocupados.append(territorio_existente.duplicate(true))
	var atribuidos := 0
	var sem_espaco: Array = []
	var pendentes_limite: Array = []
	var sem_configuracao_populacional: Array = []
	var territorios_existentes_invalidos: Array = []
	var com_territorio := 0
	var elegiveis := 0
	for especie in especies:
		var especie_id := str(especie.get("id", "")).strip_edges()
		if especie_id.is_empty():
			continue
		var ecologia: Dictionary = especie.get("ecologia", {})
		var populacao = ecologia.get("populacao", null)
		if not (populacao is Dictionary) or not SISTEMA_POPULACAO.validar_configuracao(populacao):
			sem_configuracao_populacional.append(especie_id)
			continue
		var territorio_existente: Dictionary = ecologia.get("territorio", {})
		if not territorio_existente.is_empty():
			var centro_existente: Dictionary = territorio_existente.get("centro", {})
			var ponto_existente := Vector2(float(centro_existente.get("x", -1.0)), float(centro_existente.get("y", -1.0)))
			var raio_existente := float(territorio_existente.get("raio", 0.0))
			if validar_candidato(especie, ponto_existente, raio_existente):
				com_territorio += 1
			else:
				territorios_existentes_invalidos.append(especie_id)
			continue
		elegiveis += 1
		if atribuidos >= limite_novos:
			pendentes_limite.append(especie_id)
			continue
		var territorio := _encontrar_territorio(especie, ocupados)
		if territorio.is_empty():
			sem_espaco.append(especie_id)
			continue
		var gravado: Dictionary = repositorio_criaturas.atribuir_territorio_ecologico(especie_id, territorio)
		if not bool(gravado.get("ok", false)):
			return {"ok":false,"erro":"Falha ao persistir território da espécie " + especie_id + ": " + str(gravado.get("erro", "")),"atribuídos":atribuidos,"semEspaco":sem_espaco}
		var criatura_atualizada: Dictionary = gravado.get("criatura", {})
		if not criatura_atualizada.is_empty():
			ocupados.append(territorio.duplicate(true))
			atribuidos += 1
	var completo := (
		sem_espaco.is_empty()
		and pendentes_limite.is_empty()
		and sem_configuracao_populacional.is_empty()
		and territorios_existentes_invalidos.is_empty()
		and territorios_grupos_invalidos.is_empty()
	)
	return {
		# "ok" indica que a operação terminou sem falha de persistência.
		# "completo" indica cobertura ecológica integral do catálogo elegível.
		"ok":true,
		"completo":completo,
		"atribuídos":atribuidos,
		"comTerritorio":com_territorio + atribuidos,
		"catalogadas":especies.size(),
		"elegiveisAindaSemTerritorio":elegiveis - atribuidos,
		"semEspaco":sem_espaco,
		"pendentesLimite":pendentes_limite,
		"semConfiguracaoPopulacional":sem_configuracao_populacional,
		"territoriosExistentesInvalidos":territorios_existentes_invalidos,
		"territoriosGruposInvalidos":territorios_grupos_invalidos,
		"territoriosReservados":ocupados.size()
	}

## Auditoria de ponta a ponta: catálogo -> território válido -> grupo persistido -> indivíduos vivos.
## Espécies sem população configurada são explicitadas, nunca contadas como cobertas.
static func auditar_cobertura(repositorio_criaturas: Object, repositorio_grupos: Object, grupos_ativos: Variant = null) -> Dictionary:
	if repositorio_criaturas == null or repositorio_grupos == null:
		return {"ok":false,"completo":false,"erro":"Dependências da auditoria indisponíveis."}
	var especies: Array = repositorio_criaturas.listar_todas_as_criaturas_catalogadas()
	var grupos_persistidos: Array = repositorio_grupos.listar_todos_grupos()
	# Quando fornecido, audita somente os grupos realmente carregados no mundo.
	var grupos: Array = grupos_ativos if grupos_ativos is Array else grupos_persistidos
	var especies_catalogadas_ids: Dictionary = {}
	for especie_catalogada in especies:
		var id_catalogado := str(especie_catalogada.get("id", "")).strip_edges()
		if not id_catalogado.is_empty():
			especies_catalogadas_ids[id_catalogado] = true
	var grupos_por_especie: Dictionary = {}
	var grupos_persistidos_por_especie: Dictionary = {}
	var grupos_persistidos_orfaos: Array = []
	var grupos_ativos_orfaos: Array = []
	for grupo in grupos_persistidos:
		var especie_id := str(grupo.get("especieId", "")).strip_edges()
		if especie_id.is_empty() or not especies_catalogadas_ids.has(especie_id):
			grupos_persistidos_orfaos.append({
				"grupoId":str(grupo.get("grupoId", "")),
				"especieId":especie_id,
				"motivo":"especie_id_ausente" if especie_id.is_empty() else "especie_fora_do_catalogo"
			})
			continue
		if not grupos_persistidos_por_especie.has(especie_id):
			grupos_persistidos_por_especie[especie_id] = []
		grupos_persistidos_por_especie[especie_id].append(grupo)
	for grupo in grupos:
		var especie_id := str(grupo.get("especieId", "")).strip_edges()
		if especie_id.is_empty() or not especies_catalogadas_ids.has(especie_id):
			grupos_ativos_orfaos.append({
				"grupoId":str(grupo.get("grupoId", "")),
				"especieId":especie_id,
				"motivo":"especie_id_ausente" if especie_id.is_empty() else "especie_fora_do_catalogo"
			})
			continue
		if not grupos_por_especie.has(especie_id):
			grupos_por_especie[especie_id] = []
		grupos_por_especie[especie_id].append(grupo)
	var sem_configuracao: Array = []
	var sem_territorio: Array = []
	var territorio_invalido: Array = []
	var sem_grupo: Array = []
	var sem_individuos_vivos: Array = []
	var territorios_de_grupo_invalidos: Array = []
	var individuos_fora_habitat: Array = []
	var cobertas: Array = []
	var resumo_ecossistemas: Dictionary = {}
	var total_individuos_vivos := 0
	var especies_com_grupo_no_escopo := 0
	var territorios_pendentes := 0
	for especie in especies:
		var especie_id := str(especie.get("id", ""))
		if especie_id.is_empty():
			continue
		var ecossistema := str(especie.get("ecossistemaId", "sem_ecossistema"))
		if not resumo_ecossistemas.has(ecossistema):
			resumo_ecossistemas[ecossistema] = {
				"especiesCatalogadas":0,
				"comPopulacaoConfigurada":0,
				"comTerritorioValido":0,
				"territoriosNecessarios":0,
				"territoriosPendentes":0,
				"comGrupoPersistido":0,
				"semGrupoPersistido":0,
				"gruposPersistidos":0,
				"gruposAtivos":0,
				"territoriosOcupados":0,
				"territoriosInvalidos":0,
				"semConfiguracaoPopulacional":0,
				"comIndividuosVivos":0,
				"individuosVivos":0
			}
		var resumo: Dictionary = resumo_ecossistemas[ecossistema]
		resumo["especiesCatalogadas"] = int(resumo["especiesCatalogadas"]) + 1
		var grupos_da_especie: Array = grupos_por_especie.get(especie_id, [])
		if not grupos_da_especie.is_empty():
			especies_com_grupo_no_escopo += 1
		var grupos_persistidos_da_especie: Array = grupos_persistidos_por_especie.get(especie_id, [])
		if grupos_persistidos_da_especie.is_empty():
			sem_grupo.append(especie_id)
			resumo["semGrupoPersistido"] = int(resumo["semGrupoPersistido"]) + 1
		else:
			resumo["comGrupoPersistido"] = int(resumo["comGrupoPersistido"]) + 1
		resumo["gruposPersistidos"] = int(resumo["gruposPersistidos"]) + grupos_persistidos_da_especie.size()
		resumo["gruposAtivos"] = int(resumo["gruposAtivos"]) + grupos_da_especie.size()
		for grupo_persistido in grupos_persistidos_da_especie:
			var especie_habitat_persistida := _especie_para_habitat_do_grupo(especie, grupo_persistido)
			var territorio_persistido: Variant = grupo_persistido.get("territorio", {})
			var centro_persistido_dados: Dictionary = territorio_persistido.get("centro", {}) if territorio_persistido is Dictionary else {}
			var centro_persistido := Vector2(float(centro_persistido_dados.get("x", -1.0)), float(centro_persistido_dados.get("y", -1.0)))
			var raio_persistido := float(territorio_persistido.get("raio", 0.0)) if territorio_persistido is Dictionary else 0.0
			if not especie_habitat_persistida.is_empty() and validar_candidato(especie_habitat_persistida, centro_persistido, raio_persistido):
				resumo["territoriosOcupados"] = int(resumo["territoriosOcupados"]) + 1
			else:
				resumo["territoriosInvalidos"] = int(resumo["territoriosInvalidos"]) + 1
		var ecologia: Dictionary = especie.get("ecologia", {})
		var populacao: Variant = ecologia.get("populacao", null)
		if not (populacao is Dictionary) or not SISTEMA_POPULACAO.validar_configuracao(populacao):
			sem_configuracao.append(especie_id)
			resumo["semConfiguracaoPopulacional"] = int(resumo["semConfiguracaoPopulacional"]) + 1
			resumo_ecossistemas[ecossistema] = resumo
			continue
		resumo["comPopulacaoConfigurada"] = int(resumo["comPopulacaoConfigurada"]) + 1
		var territorio: Dictionary = ecologia.get("territorio", {})
		var territorio_valido := false
		if territorio.is_empty():
			sem_territorio.append(especie_id)
		else:
			var centro_dados: Dictionary = territorio.get("centro", {})
			var centro := Vector2(float(centro_dados.get("x", -1.0)), float(centro_dados.get("y", -1.0)))
			territorio_valido = validar_candidato(especie, centro, float(territorio.get("raio", 0.0)))
			if not territorio_valido:
				territorio_invalido.append(especie_id)
		if territorio_valido:
			resumo["comTerritorioValido"] = int(resumo["comTerritorioValido"]) + 1
		else:
			resumo["territoriosNecessarios"] = int(resumo["territoriosNecessarios"]) + 1
			resumo["territoriosPendentes"] = int(resumo["territoriosPendentes"]) + 1
			territorios_pendentes += 1
		if grupos_da_especie.is_empty():
			resumo_ecossistemas[ecossistema] = resumo
			continue
		var vivos_da_especie := 0
		for grupo in grupos_da_especie:
			var especie_no_habitat_atual := _especie_para_habitat_do_grupo(especie, grupo)
			var territorio_grupo: Variant = grupo.get("territorio", null)
			var centro_grupo_dados: Dictionary = territorio_grupo.get("centro", {}) if territorio_grupo is Dictionary else {}
			var centro_grupo := Vector2(float(centro_grupo_dados.get("x", -1.0)), float(centro_grupo_dados.get("y", -1.0)))
			var raio_grupo := float(territorio_grupo.get("raio", 0.0)) if territorio_grupo is Dictionary else 0.0
			if especie_no_habitat_atual.is_empty() or not validar_candidato(especie_no_habitat_atual, centro_grupo, raio_grupo):
				territorios_de_grupo_invalidos.append({
					"especieId":especie_id,
					"grupoId":str(grupo.get("grupoId", "")),
					"territorio":territorio_grupo
				})
			for individuo in grupo.get("individuos", []):
				if not bool(individuo.get("vivo", true)):
					continue
				vivos_da_especie += 1
				var posicao_dados: Variant = individuo.get("posicaoMundo", null)
				if not (posicao_dados is Dictionary) or not posicao_dados.has("x") or not posicao_dados.has("y"):
					individuos_fora_habitat.append({
						"especieId":especie_id,
						"grupoId":str(grupo.get("grupoId", "")),
						"individuoId":str(individuo.get("individuoId", "")),
						"motivo":"posicao_ausente"
					})
					continue
				var ponto_individuo := Vector2(float(posicao_dados.get("x", NAN)), float(posicao_dados.get("y", NAN)))
				if especie_no_habitat_atual.is_empty() or not validar_ponto_habitat(especie_no_habitat_atual, ponto_individuo):
					individuos_fora_habitat.append({
						"especieId":especie_id,
						"grupoId":str(grupo.get("grupoId", "")),
						"individuoId":str(individuo.get("individuoId", "")),
						"motivo":"fora_do_habitat",
						"posicao":{"x":ponto_individuo.x,"y":ponto_individuo.y}
					})
		if vivos_da_especie <= 0:
			sem_individuos_vivos.append(especie_id)
		else:
			total_individuos_vivos += vivos_da_especie
			cobertas.append(especie_id)
			resumo["comIndividuosVivos"] = int(resumo["comIndividuosVivos"]) + 1
			resumo["individuosVivos"] = int(resumo["individuosVivos"]) + vivos_da_especie
		resumo_ecossistemas[ecossistema] = resumo
	var completo := sem_configuracao.is_empty() and sem_territorio.is_empty() and territorio_invalido.is_empty() and sem_grupo.is_empty() and sem_individuos_vivos.is_empty() and territorios_de_grupo_invalidos.is_empty() and individuos_fora_habitat.is_empty() and grupos_persistidos_orfaos.is_empty() and grupos_ativos_orfaos.is_empty()
	return {
		"ok":true,
		"completo":completo,
		"especiesCatalogadas":especies.size(),
		"especiesComPopulacaoConfigurada":especies.size() - sem_configuracao.size(),
		"especiesComGrupoPersistido":especies.size() - sem_grupo.size(),
		"especiesSemGrupoPersistido":sem_grupo.size(),
		"especiesComGrupoNoEscopoAuditado":especies_com_grupo_no_escopo,
		"especiesComGrupoPopulado":cobertas.size(),
		"territoriosNecessarios":territorios_pendentes,
		"gruposPersistidos":grupos_persistidos.size(),
		"gruposAtivos":grupos.size(),
		"gruposPersistidosOrfaos":grupos_persistidos_orfaos,
		"gruposAtivosOrfaos":grupos_ativos_orfaos,
		"individuosVivos":total_individuos_vivos,
		"resumoPorEcossistema":resumo_ecossistemas,
		"semConfiguracaoPopulacional":sem_configuracao,
		"semTerritorio":sem_territorio,
		"territorioInvalido":territorio_invalido,
		"semGrupoPersistido":sem_grupo,
		"semIndividuosVivos":sem_individuos_vivos,
		"territoriosDeGrupoInvalidos":territorios_de_grupo_invalidos,
		"individuosForaHabitat":individuos_fora_habitat
	}

## Estima capacidade territorial com amostragem espacial determinística.
## "posicoesDisponiveis" é um limite conservador de círculos sem sobreposição,
## não uma contagem bruta de pixels nem uma promessa de expansão automática.
static func auditar_capacidade_territorial(repositorio_criaturas: Object, repositorio_grupos: Object, passo: float = 48.0) -> Dictionary:
	if repositorio_criaturas == null or repositorio_grupos == null or not is_finite(passo) or passo < 24.0 or passo > 240.0:
		return {"ok":false,"erro":"Dependências ou passo de amostragem inválidos.","porEcossistema":{}}
	var especies: Array = repositorio_criaturas.listar_todas_as_criaturas_catalogadas()
	var grupos: Array = repositorio_grupos.listar_todos_grupos()
	var especies_por_id: Dictionary = {}
	var especies_com_territorio_grupo_original: Dictionary = {}
	var habitats: Dictionary = {}
	for especie in especies:
		var especie_id := str(especie.get("id", "")).strip_edges()
		if especie_id.is_empty():
			continue
		especies_por_id[especie_id] = especie
		var ecologia: Dictionary = especie.get("ecologia", {})
		var populacao: Variant = ecologia.get("populacao", null)
		if not (populacao is Dictionary) or not SISTEMA_POPULACAO.validar_configuracao(populacao):
			continue
		var chave := _chave_habitat(especie)
		if not habitats.has(chave):
			habitats[chave] = {
				"ecossistemaId":str(especie.get("ecossistemaId", "sem_ecossistema")),
				"bioma":str(especie.get("bioma", "")),
				"habitat":str(especie.get("habitat", "")),
				"especieReferencia":especie,
				"especiesElegiveis":[],
				"especiesSemTerritorio":[],
				"especiesComTerritorioDeGrupo":[],
				"territoriosOcupados":[],
				"centrosCandidatos":0,
				"posicoesDisponiveis":0
			}
		var dados: Dictionary = habitats[chave]
		dados["especiesElegiveis"].append(especie_id)
		var territorio: Dictionary = ecologia.get("territorio", {})
		var centro_dados: Dictionary = territorio.get("centro", {})
		var centro := Vector2(float(centro_dados.get("x", -1.0)), float(centro_dados.get("y", -1.0)))
		var raio := float(territorio.get("raio", 0.0))
		if not territorio.is_empty() and validar_candidato(especie, centro, raio):
			if not _ja_reservado(dados["territoriosOcupados"], territorio):
				dados["territoriosOcupados"].append(territorio.duplicate(true))
		elif not especies_com_territorio_grupo_original.has(especie_id):
			dados["especiesSemTerritorio"].append(especie_id)
		else:
			dados["especiesComTerritorioDeGrupo"].append(especie_id)
		habitats[chave] = dados
	# Grupos em rotas migratórias declaradas também reservam espaço no habitat atual.
	for grupo in grupos:
		var especie_base: Dictionary = especies_por_id.get(str(grupo.get("especieId", "")), {})
		if especie_base.is_empty():
			continue
		var especie_habitat := _especie_para_habitat_do_grupo(especie_base, grupo)
		if especie_habitat.is_empty():
			continue
		var ecologia_habitat: Dictionary = especie_habitat.get("ecologia", {})
		var populacao_habitat: Variant = ecologia_habitat.get("populacao", null)
		if not (populacao_habitat is Dictionary) or not SISTEMA_POPULACAO.validar_configuracao(populacao_habitat):
			continue
		var chave_grupo := _chave_habitat(especie_habitat)
		if not habitats.has(chave_grupo):
			habitats[chave_grupo] = {
				"ecossistemaId":str(especie_habitat.get("ecossistemaId", "sem_ecossistema")),
				"bioma":str(especie_habitat.get("bioma", "")),
				"habitat":str(especie_habitat.get("habitat", "")),
				"especieReferencia":especie_habitat,
				"especiesElegiveis":[],
				"especiesSemTerritorio":[],
				"especiesComTerritorioDeGrupo":[],
				"territoriosOcupados":[],
				"centrosCandidatos":0,
				"posicoesDisponiveis":0
			}
		var territorio_grupo: Variant = grupo.get("territorio", {})
		var centro_grupo_dados: Dictionary = territorio_grupo.get("centro", {}) if territorio_grupo is Dictionary else {}
		var centro_grupo := Vector2(float(centro_grupo_dados.get("x", -1.0)), float(centro_grupo_dados.get("y", -1.0)))
		var raio_grupo := float(territorio_grupo.get("raio", 0.0)) if territorio_grupo is Dictionary else 0.0
		if not territorio_grupo is Dictionary or not validar_candidato(especie_habitat, centro_grupo, raio_grupo):
			continue
		# Um grupo no habitat original já materializa o território físico da espécie.
		# Uma rota migratória alternativa não substitui a área natal permanente.
		if chave_grupo == _chave_habitat(especie_base):
			especies_com_territorio_grupo_original[str(grupo.get("especieId", ""))] = true
		var dados_grupo: Dictionary = habitats[chave_grupo]
		if not _ja_reservado(dados_grupo["territoriosOcupados"], territorio_grupo):
			dados_grupo["territoriosOcupados"].append(territorio_grupo.duplicate(true))
		habitats[chave_grupo] = dados_grupo
	# A lista de espécies sem território é montada antes dos grupos; reconcilia
	# depois para não exigir um segundo território quando o grupo natal já ocupa um.
	for especie_id_com_grupo in especies_com_territorio_grupo_original.keys():
		var especie_base_grupo: Dictionary = especies_por_id.get(str(especie_id_com_grupo), {})
		if especie_base_grupo.is_empty():
			continue
		var ecologia_base_grupo: Dictionary = especie_base_grupo.get("ecologia", {})
		var territorio_base_grupo: Dictionary = ecologia_base_grupo.get("territorio", {})
		var centro_base_dados: Dictionary = territorio_base_grupo.get("centro", {})
		var centro_base := Vector2(float(centro_base_dados.get("x", -1.0)), float(centro_base_dados.get("y", -1.0)))
		var territorio_catalogo_valido := not territorio_base_grupo.is_empty() and validar_candidato(especie_base_grupo, centro_base, float(territorio_base_grupo.get("raio", 0.0)))
		if territorio_catalogo_valido:
			continue
		var chave_base := _chave_habitat(especie_base_grupo)
		if not habitats.has(chave_base):
			continue
		var dados_base: Dictionary = habitats[chave_base]
		dados_base["especiesSemTerritorio"].erase(str(especie_id_com_grupo))
		if not dados_base["especiesComTerritorioDeGrupo"].has(str(especie_id_com_grupo)):
			dados_base["especiesComTerritorioDeGrupo"].append(str(especie_id_com_grupo))
		habitats[chave_base] = dados_base
	var chaves: Array = habitats.keys()
	chaves.sort()
	var resumo_ecossistemas: Dictionary = {}
	var total_demanda := 0
	var total_disponiveis := 0
	var total_deficit := 0
	for chave in chaves:
		var dados: Dictionary = habitats[chave]
		var referencia: Dictionary = dados["especieReferencia"]
		var candidatos: Array[Vector2] = []
		for y in range(90, 2311, maxi(1, roundi(passo))):
			for x in range(90, 2311, maxi(1, roundi(passo))):
				var ponto := Vector2(float(x), float(y))
				if validar_candidato(referencia, ponto, RAIO_TERRITORIO):
					candidatos.append(ponto)
		var ocupados: Array = dados["territoriosOcupados"].duplicate(true)
		var posicoes_livres: Array[Vector2] = []
		for ponto_candidato in candidatos:
			if not territorio_sem_sobreposicao(ponto_candidato, RAIO_TERRITORIO, ocupados):
				continue
			ocupados.append({
				"centro":{"x":ponto_candidato.x,"y":ponto_candidato.y},
				"raio":RAIO_TERRITORIO
			})
			posicoes_livres.append(ponto_candidato)
		var demanda_habitat: Array = dados["especiesSemTerritorio"]
		var plano_alocacao: Array = []
		for indice_demanda in range(mini(demanda_habitat.size(), posicoes_livres.size())):
			var centro_alocacao: Vector2 = posicoes_livres[indice_demanda]
			plano_alocacao.append({
				"especieId":str(demanda_habitat[indice_demanda]),
				"centro":{"x":centro_alocacao.x,"y":centro_alocacao.y},
				"raio":RAIO_TERRITORIO,
				"status":"candidato_nao_aplicado"
			})
		var disponiveis := posicoes_livres.size()
		dados["centrosCandidatos"] = candidatos.size()
		dados["posicoesDisponiveis"] = disponiveis
		dados["planoAlocacao"] = plano_alocacao
		var ecossistema := str(dados["ecossistemaId"])
		if not resumo_ecossistemas.has(ecossistema):
			resumo_ecossistemas[ecossistema] = {
				"habitats":[],
				"especiesElegiveis":0,
				"especiesSemTerritorio":0,
				"especiesComTerritorioDeGrupo":0,
				"territoriosOcupados":0,
				"centrosCandidatos":0,
				"posicoesDisponiveis":0,
				"deficitTerritorial":0
			}
		var resumo: Dictionary = resumo_ecossistemas[ecossistema]
		var demanda: int = dados["especiesSemTerritorio"].size()
		resumo["habitats"].append({
			"bioma":dados["bioma"],
			"habitat":dados["habitat"],
			"especiesElegiveis":dados["especiesElegiveis"].size(),
			"especiesSemTerritorio":demanda,
			"especiesComTerritorioDeGrupo":dados["especiesComTerritorioDeGrupo"].size(),
			"territoriosOcupados":dados["territoriosOcupados"].size(),
			"centrosCandidatos":candidatos.size(),
			"posicoesDisponiveis":disponiveis,
			"deficitTerritorial":maxi(0, demanda - disponiveis),
			"planoAlocacao":plano_alocacao
		})
		resumo["especiesElegiveis"] = int(resumo["especiesElegiveis"]) + dados["especiesElegiveis"].size()
		resumo["especiesSemTerritorio"] = int(resumo["especiesSemTerritorio"]) + demanda
		resumo["especiesComTerritorioDeGrupo"] = int(resumo["especiesComTerritorioDeGrupo"]) + dados["especiesComTerritorioDeGrupo"].size()
		resumo["territoriosOcupados"] = int(resumo["territoriosOcupados"]) + dados["territoriosOcupados"].size()
		resumo["centrosCandidatos"] = int(resumo["centrosCandidatos"]) + candidatos.size()
		resumo["posicoesDisponiveis"] = int(resumo["posicoesDisponiveis"]) + disponiveis
		resumo["deficitTerritorial"] = int(resumo["deficitTerritorial"]) + maxi(0, demanda - disponiveis)
		resumo_ecossistemas[ecossistema] = resumo
		habitats[chave] = dados
		total_demanda += demanda
		total_disponiveis += disponiveis
		# Capacidade de outro bioma/habitat não compensa déficit deste habitat.
		total_deficit += maxi(0, demanda - disponiveis)
	return {
		"ok":true,
		"passoAmostragem":passo,
		"demandaTerritorial":total_demanda,
		"posicoesDisponiveis":total_disponiveis,
		"deficitTerritorial":total_deficit,
		"porEcossistema":resumo_ecossistemas
	}

static func _chave_habitat(especie: Dictionary) -> String:
	return str(especie.get("ecossistemaId", "")) + "|" + str(especie.get("bioma", "")) + "|" + str(especie.get("habitat", ""))

## Reconhece apenas o habitat original ou uma rota migratória declarada pela espécie.
## Isso evita falsos positivos em migrações ecológicas legítimas sem confiar em campos
## de bioma/ecossistema arbitrários gravados no grupo.
static func _especie_para_habitat_do_grupo(especie: Dictionary, grupo: Dictionary) -> Dictionary:
	var ecossistema_grupo := str(grupo.get("ecossistemaId", ""))
	var bioma_grupo := str(grupo.get("bioma", ""))
	var habitat_grupo := str(grupo.get("habitat", ""))
	var ecologia: Dictionary = especie.get("ecologia", {})
	var habitats_alternativos: Array = ecologia.get("habitatsAlternativos", [])
	var habitat_original_valido := (
		ecossistema_grupo == str(especie.get("ecossistemaId", ""))
		and bioma_grupo == str(especie.get("bioma", ""))
		and (habitat_grupo == str(especie.get("habitat", "")) or habitats_alternativos.has(habitat_grupo))
	)
	var rota_declarada_valida := false
	if not habitat_original_valido:
		for rota in ecologia.get("rotasMigracao", []):
			if not (rota is Dictionary):
				continue
			if str(rota.get("ecossistemaId", "")) == ecossistema_grupo and str(rota.get("bioma", "")) == bioma_grupo and str(rota.get("habitat", "")) == habitat_grupo:
				rota_declarada_valida = true
				break
	if not habitat_original_valido and not rota_declarada_valida:
		return {}
	var especie_atualizada := especie.duplicate(true)
	especie_atualizada["ecossistemaId"] = ecossistema_grupo
	especie_atualizada["bioma"] = bioma_grupo
	especie_atualizada["habitat"] = habitat_grupo
	return especie_atualizada

static func validar_candidato(especie: Dictionary, centro: Vector2, raio: float = RAIO_TERRITORIO) -> bool:
	if not is_finite(centro.x) or not is_finite(centro.y) or not is_finite(raio) or raio < 20.0 or raio > 180.0:
		return false
	if not _ponto_compativel(especie, centro):
		return false
	# O território inteiro precisa caber no mesmo habitat e na geografia ativa.
	# Amostrar a circunferência completa evita aceitar bordas que invadem costa,
	# água incompatível, outro bioma ou continente ainda reservado.
	for indice in range(16):
		var angulo := TAU * float(indice) / 16.0
		var ponto := centro + Vector2(cos(angulo), sin(angulo)) * raio
		if not _ponto_compativel(especie, ponto):
			return false
	return true

## Valida uma posição individual para nascimento, migração ou reposicionamento.
## Não basta o ponto estar dentro do círculo: ele precisa continuar na geografia
## jogável e no ecossistema/bioma/habitat declarados pela espécie.
static func validar_ponto_habitat(especie: Dictionary, ponto: Vector2) -> bool:
	return _ponto_compativel(especie, ponto)

static func territorio_sem_sobreposicao(centro: Vector2, raio: float, ocupados: Array) -> bool:
	for territorio in ocupados:
		if not (territorio is Dictionary):
			continue
		var dados_centro: Dictionary = territorio.get("centro", {})
		var outro := Vector2(float(dados_centro.get("x", -1.0)), float(dados_centro.get("y", -1.0)))
		var outro_raio := float(territorio.get("raio", 0.0))
		if outro.x < 0.0 or outro.y < 0.0 or outro_raio <= 0.0:
			continue
		if centro.distance_to(outro) < raio + outro_raio + MARGEM_TERRITORIOS:
			return false
	return true

static func _encontrar_territorio(especie: Dictionary, ocupados: Array) -> Dictionary:
	var especie_id := str(especie.get("id", ""))
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente_estavel(especie_id)
	for tentativa in range(TENTATIVAS_POR_ESPECIE):
		var centro := Vector2(rng.randf_range(90.0, 2310.0), rng.randf_range(90.0, 2310.0))
		if not validar_candidato(especie, centro):
			continue
		if not territorio_sem_sobreposicao(centro, RAIO_TERRITORIO, ocupados):
			continue
		return {
			"grupoId":"fauna_" + especie_id,
			"centro":{"x":centro.x,"y":centro.y},
			"raio":RAIO_TERRITORIO
		}
	return {}

static func _ponto_compativel(especie: Dictionary, ponto: Vector2) -> bool:
	if not GEOMETRIA.dentro_do_limite_circular(ponto) or GEOMETRIA.posicao_em_terra_reservada(ponto):
		return false
	var contexto: Dictionary = AMBIENTES.obter_contexto(ponto)
	if not AMBIENTES.contexto_corresponde_a_especie(contexto, especie):
		return false
	var agua := bool(contexto.get("agua", false))
	var terra_ativa := GEOMETRIA.posicao_na_mini_versao(ponto)
	var mar_navegavel := GEOMETRIA.posicao_no_mar_navegavel_mini_versao(ponto)
	if agua:
		return terra_ativa or mar_navegavel
	return terra_ativa

static func _territorio_basico_valido(territorio: Variant) -> bool:
	if not (territorio is Dictionary):
		return false
	var centro: Variant = territorio.get("centro", {})
	if not (centro is Dictionary):
		return false
	var x := float(centro.get("x", -1.0))
	var y := float(centro.get("y", -1.0))
	var raio := float(territorio.get("raio", 0.0))
	return is_finite(x) and is_finite(y) and is_finite(raio) and x >= 0.0 and x <= 2400.0 and y >= 0.0 and y <= 2400.0 and raio >= 20.0 and raio <= 1000.0

static func _ja_reservado(ocupados: Array, territorio: Dictionary) -> bool:
	var centro: Dictionary = territorio.get("centro", {})
	var ponto := Vector2(float(centro.get("x", -1.0)), float(centro.get("y", -1.0)))
	for existente in ocupados:
		var c: Dictionary = existente.get("centro", {})
		if ponto.distance_to(Vector2(float(c.get("x", -2.0)), float(c.get("y", -2.0)))) < 1.0:
			return true
	return false

static func _semente_estavel(valor: String) -> int:
	var hash_estavel: int = 216613626
	for byte in valor.to_utf8_buffer():
		hash_estavel = int((hash_estavel ^ int(byte)) * 16777619) & 0x7fffffff
	return maxi(1, hash_estavel)
