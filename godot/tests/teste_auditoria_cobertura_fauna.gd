extends SceneTree

const Alocador = preload("res://scripts/sistema_alocacao_territorios_ecologicos.gd")
const Ambientes = preload("res://scripts/sistema_ambientes_mundo.gd")

class RepositorioCriaturasFake extends RefCounted:
	var especies: Array = []
	func listar_todas_as_criaturas_catalogadas() -> Array:
		return especies.duplicate(true)

class RepositorioGruposFake extends RefCounted:
	var grupos: Array = []
	func listar_todos_grupos() -> Array:
		return grupos.duplicate(true)

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var centro := Vector2(400.0, 900.0)
	var contexto := Ambientes.obter_contexto(centro)
	var especie := {
		"id":"especie_auditoria_teste",
		"ecossistemaId":str(contexto.get("ecossistemaId", "")),
		"bioma":str(contexto.get("bioma", "")),
		"habitat":str(contexto.get("habitat", "")),
		"ecologia":{
			"populacao":{"quantidadeInicial":3,"minima":1,"maxima":8,"nascimentosPorDia":0.1,"mortesPorDia":0.02},
			"territorio":{"grupoId":"grupo_auditoria_teste","centro":{"x":centro.x,"y":centro.y},"raio":72.0}
		}
	}
	var criaturas := RepositorioCriaturasFake.new()
	var grupos := RepositorioGruposFake.new()
	criaturas.especies = [especie]
	grupos.grupos = [{
		"grupoId":"grupo_auditoria_teste",
		"especieId":"especie_auditoria_teste",
		"ecossistemaId":str(contexto.get("ecossistemaId", "")),
		"bioma":str(contexto.get("bioma", "")),
		"habitat":str(contexto.get("habitat", "")),
		"territorio":{"grupoId":"grupo_auditoria_teste","centro":{"x":centro.x,"y":centro.y},"raio":72.0},
		"individuos":[
			{"individuoId":"ind_1","vivo":true,"posicaoMundo":{"x":centro.x,"y":centro.y}},
			{"individuoId":"ind_2","vivo":true,"posicaoMundo":{"x":centro.x + 8.0,"y":centro.y}},
			{"individuoId":"ind_3","vivo":true,"posicaoMundo":{"x":centro.x - 8.0,"y":centro.y}}
		]
	}]
	var completa := Alocador.auditar_cobertura(criaturas, grupos)
	if not bool(completa.get("ok", false)) or not bool(completa.get("completo", false)):
		_falhar("A auditoria não reconheceu espécie com território, grupo e indivíduos vivos: " + str(completa))
		return
	var resumo_ecossistema: Dictionary = completa.get("resumoPorEcossistema", {}).get(str(contexto.get("ecossistemaId", "")), {})
	if int(resumo_ecossistema.get("gruposPersistidos", -1)) != 1 or int(resumo_ecossistema.get("gruposAtivos", -1)) != 1:
		_falhar("O resumo por ecossistema não separou grupos persistidos e ativos.")
		return
	if int(resumo_ecossistema.get("territoriosOcupados", -1)) != 1 or int(resumo_ecossistema.get("territoriosInvalidos", -1)) != 0:
		_falhar("O resumo por ecossistema não contou os territórios ocupados válidos.")
		return
	# Um grupo sem território válido não pode contar como presença ecológica.
	var territorio_original: Dictionary = grupos.grupos[0]["territorio"].duplicate(true)
	grupos.grupos[0]["territorio"] = {}
	var territorio_grupo_invalido := Alocador.auditar_cobertura(criaturas, grupos)
	if bool(territorio_grupo_invalido.get("completo", true)) or territorio_grupo_invalido.get("territoriosDeGrupoInvalidos", []).size() != 1:
		_falhar("A auditoria aceitou grupo sem território ativo válido.")
		return
	grupos.grupos[0]["territorio"] = territorio_original
	# Um grupo com território correto não pode esconder indivíduos que saíram do habitat.
	grupos.grupos[0]["individuos"][1]["posicaoMundo"] = {"x":1200.0,"y":1200.0}
	var posicao_invalida := Alocador.auditar_cobertura(criaturas, grupos)
	if bool(posicao_invalida.get("completo", true)) or posicao_invalida.get("individuosForaHabitat", []).size() != 1:
		_falhar("A auditoria deixou passar indivíduo vivo fora do habitat real.")
		return
	grupos.grupos[0]["individuos"][1]["posicaoMundo"] = {"x":centro.x + 8.0,"y":centro.y}
	var especie_sem_grupo: Dictionary = especie.duplicate(true)
	especie_sem_grupo["id"] = "especie_sem_grupo_teste"
	especie_sem_grupo["ecologia"]["territorio"]["grupoId"] = "grupo_ausente_teste"
	criaturas.especies.append(especie_sem_grupo)
	var parcial := Alocador.auditar_cobertura(criaturas, grupos)
	if bool(parcial.get("completo", true)) or not parcial.get("semGrupoPersistido", []).has("especie_sem_grupo_teste"):
		_falhar("A auditoria deixou passar espécie sem grupo persistido.")
		return
	var especie_sem_populacao: Dictionary = especie.duplicate(true)
	especie_sem_populacao["id"] = "especie_sem_populacao_teste"
	especie_sem_populacao["ecologia"].erase("populacao")
	criaturas.especies.append(especie_sem_populacao)
	var sem_populacao := Alocador.auditar_cobertura(criaturas, grupos)
	if not sem_populacao.get("semConfiguracaoPopulacional", []).has("especie_sem_populacao_teste"):
		_falhar("A auditoria aceitou espécie sem configuração populacional explícita.")
		return
	var resumo_sem_populacao: Dictionary = sem_populacao.get("resumoPorEcossistema", {}).get(str(contexto.get("ecossistemaId", "")), {})
	if int(resumo_sem_populacao.get("semConfiguracaoPopulacional", -1)) != 1:
		_falhar("O resumo por ecossistema não identificou a espécie sem população configurada.")
		return
	# Grupos órfãos não podem desaparecer silenciosamente da auditoria do catálogo.
	grupos.grupos.append({
		"grupoId":"grupo_especie_desconhecida",
		"especieId":"especie_que_nao_existe",
		"territorio":territorio_original,
		"individuos":[]
	})
	var com_grupo_orfao := Alocador.auditar_cobertura(criaturas, grupos)
	if bool(com_grupo_orfao.get("completo", true)) or com_grupo_orfao.get("gruposPersistidosOrfaos", []).size() != 1 or com_grupo_orfao.get("gruposAtivosOrfaos", []).size() != 1:
		_falhar("A auditoria ignorou grupo persistido/ativo cuja espécie não existe no catálogo.")
		return
	grupos.grupos.pop_back()
	grupos.grupos.append({
		"grupoId":"grupo_sem_especie_id",
		"territorio":territorio_original,
		"individuos":[]
	})
	var sem_id_de_especie := Alocador.auditar_cobertura(criaturas, grupos)
	if bool(sem_id_de_especie.get("completo", true)) or sem_id_de_especie.get("gruposPersistidosOrfaos", []).size() != 1:
		_falhar("A auditoria ignorou grupo sem especieId.")
		return
	# A capacidade é amostrada por habitat real e usa círculos completos sem sobreposição.
	grupos.grupos.clear()
	criaturas.especies = [especie]
	var capacidade := Alocador.auditar_capacidade_territorial(criaturas, grupos, 48.0)
	if not bool(capacidade.get("ok", false)):
		_falhar("A auditoria de capacidade territorial falhou: " + str(capacidade))
		return
	var capacidade_eco: Dictionary = capacidade.get("porEcossistema", {}).get(str(contexto.get("ecossistemaId", "")), {})
	if int(capacidade_eco.get("especiesElegiveis", 0)) != 1 or int(capacidade_eco.get("territoriosOcupados", 0)) != 1 or int(capacidade_eco.get("posicoesDisponiveis", 0)) <= 0:
		_falhar("A auditoria não encontrou ocupação e posições territoriais válidas no habitat de teste: " + str(capacidade))
		return
	if int(capacidade_eco.get("especiesSemTerritorio", -1)) != 0:
		_falhar("A auditoria contou como demanda uma espécie que já possui território válido.")
		return
	# Ao retirar o território do catálogo, a demanda sobe sem consumir a capacidade livre.
	var especie_sem_territorio_capacidade: Dictionary = especie.duplicate(true)
	especie_sem_territorio_capacidade["ecologia"]["territorio"] = {}
	criaturas.especies = [especie_sem_territorio_capacidade]
	var capacidade_com_demanda := Alocador.auditar_capacidade_territorial(criaturas, grupos, 48.0)
	var resumo_demanda: Dictionary = capacidade_com_demanda.get("porEcossistema", {}).get(str(contexto.get("ecossistemaId", "")), {})
	if int(resumo_demanda.get("especiesSemTerritorio", 0)) != 1 or int(resumo_demanda.get("deficitTerritorial", -1)) != 0:
		_falhar("A capacidade não distinguiu corretamente demanda pendente e espaço livre: " + str(capacidade_com_demanda))
		return
	var habitats_demanda: Array = resumo_demanda.get("habitats", [])
	if habitats_demanda.is_empty():
		_falhar("A auditoria não retornou o plano por habitat.")
		return
	var plano_habitat: Array = habitats_demanda[0].get("planoAlocacao", [])
	if plano_habitat.size() != 1 or str(plano_habitat[0].get("especieId", "")) != "especie_auditoria_teste" or str(plano_habitat[0].get("status", "")) != "candidato_nao_aplicado":
		_falhar("O plano territorial não preparou uma posição candidata sem aplicar a alteração: " + str(habitats_demanda))
		return
	var centro_plano: Dictionary = plano_habitat[0].get("centro", {})
	var ponto_plano := Vector2(float(centro_plano.get("x", -1.0)), float(centro_plano.get("y", -1.0)))
	if not Alocador.validar_candidato(especie_sem_territorio_capacidade, ponto_plano, float(plano_habitat[0].get("raio", 0.0))) or not especie_sem_territorio_capacidade.get("ecologia", {}).get("territorio", {}).is_empty():
		_falhar("O candidato de expansão não é válido ou alterou indevidamente o catálogo.")
		return
	# O território válido do grupo no habitat natal já atende à necessidade física.
	grupos.grupos = [{
		"grupoId":"grupo_com_territorio_sem_registro_catalogo",
		"especieId":"especie_auditoria_teste",
		"ecossistemaId":str(contexto.get("ecossistemaId", "")),
		"bioma":str(contexto.get("bioma", "")),
		"habitat":str(contexto.get("habitat", "")),
		"territorio":{"centro":{"x":centro.x,"y":centro.y},"raio":72.0},
		"individuos":[]
	}]
	var capacidade_grupo := Alocador.auditar_capacidade_territorial(criaturas, grupos, 48.0)
	var resumo_grupo: Dictionary = capacidade_grupo.get("porEcossistema", {}).get(str(contexto.get("ecossistemaId", "")), {})
	if int(resumo_grupo.get("especiesSemTerritorio", -1)) != 0 or int(resumo_grupo.get("especiesComTerritorioDeGrupo", 0)) != 1:
		_falhar("O território de grupo no habitat natal foi contado como nova demanda física: " + str(capacidade_grupo))
		return
	# Espaço livre de outro habitat não pode compensar um habitat sem área válida.
	var especie_habitat_impossivel: Dictionary = especie.duplicate(true)
	especie_habitat_impossivel["id"] = "especie_habitat_sem_area"
	especie_habitat_impossivel["bioma"] = "bioma_inexistente_teste"
	especie_habitat_impossivel["habitat"] = "habitat_inexistente_teste"
	especie_habitat_impossivel["ecologia"]["territorio"] = {}
	criaturas.especies = [especie, especie_habitat_impossivel]
	grupos.grupos.clear()
	var capacidade_separada := Alocador.auditar_capacidade_territorial(criaturas, grupos, 48.0)
	var resumo_separado: Dictionary = capacidade_separada.get("porEcossistema", {}).get(str(contexto.get("ecossistemaId", "")), {})
	if int(resumo_separado.get("posicoesDisponiveis", 0)) <= 0 or int(resumo_separado.get("deficitTerritorial", 0)) != 1 or int(capacidade_separada.get("deficitTerritorial", 0)) != 1:
		_falhar("A capacidade de outro habitat compensou incorretamente um habitat sem espaço: " + str(capacidade_separada))
		return
	var passo_invalido := Alocador.auditar_capacidade_territorial(criaturas, grupos, 0.0)
	if bool(passo_invalido.get("ok", true)):
		_falhar("A auditoria aceitou passo de amostragem inválido.")
		return
	print("OK: auditoria distingue território, grupos órfãos, demanda pendente e capacidade disponível.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
