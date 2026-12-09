extends SceneTree

const Alocador = preload("res://scripts/sistema_alocacao_territorios_ecologicos.gd")
const Ambientes = preload("res://scripts/sistema_ambientes_mundo.gd")

class RepositorioCriaturasTeste:
	extends RefCounted
	var especies: Array = []
	func listar_todas_as_criaturas_catalogadas() -> Array:
		return especies

class RepositorioGruposTeste:
	extends RefCounted
	var grupos: Array = []
	func listar_todos_grupos() -> Array:
		return grupos

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var centro_floresta := Vector2(400.0, 900.0)
	var contexto := Ambientes.obter_contexto(centro_floresta)
	var especie := {
		"id":"fauna_teste_floresta",
		"ecossistemaId":str(contexto.get("ecossistemaId", "")),
		"bioma":str(contexto.get("bioma", "")),
		"habitat":str(contexto.get("habitat", "")),
		"ecologia":{"territorio":{}}
	}
	if not Alocador.validar_candidato(especie, centro_floresta, 72.0):
		_falhar("Rejeitou território florestal compatível dentro da geografia ativa.")
		return
	var centro_reservado := Vector2(1200.0, 2000.0)
	if Alocador.validar_candidato(especie, centro_reservado, 72.0):
		_falhar("Aceitou território em continente reservado para expansão futura.")
		return
	if Alocador.validar_ponto_habitat(especie, centro_reservado):
		_falhar("Aceitou indivíduo em ponto de continente reservado.")
		return
	var ocupado := [{
		"centro":{"x":centro_floresta.x,"y":centro_floresta.y},
		"raio":72.0
	}]
	if Alocador.territorio_sem_sobreposicao(centro_floresta, 72.0, ocupado):
		_falhar("Aceitou sobreposição com território existente.")
		return
	if not Alocador.territorio_sem_sobreposicao(centro_floresta + Vector2(350.0, 0.0), 72.0, ocupado):
		_falhar("Rejeitou território distante e sem sobreposição.")
		return
	if Alocador.validar_candidato(especie, centro_floresta, 181.0):
		_falhar("Aceitou raio acima do limite de território gerado.")
		return

	# Auditoria real do catálogo: espécie cadastrada sem grupo não pode ser
	# contada como fauna presente, e a demanda territorial aparece por ecossistema.
	var repositorio_criaturas := RepositorioCriaturasTeste.new()
	var repositorio_grupos := RepositorioGruposTeste.new()
	var especie_auditoria := especie.duplicate(true)
	especie_auditoria["ecologia"] = {
		"territorio":{
			"grupoId":"fauna_teste_floresta",
			"centro":{"x":centro_floresta.x,"y":centro_floresta.y},
			"raio":72.0
		},
		"populacao":{
			"quantidadeInicial":2,"minima":1,"maxima":4,
			"nascimentosPorDia":0.1,"mortesPorDia":0.05
		}
	}
	repositorio_criaturas.especies = [especie_auditoria]
	var auditoria_sem_grupo := Alocador.auditar_cobertura(repositorio_criaturas, repositorio_grupos)
	if int(auditoria_sem_grupo.get("especiesSemGrupoPersistido", -1)) != 1:
		_falhar("A auditoria não contou a espécie sem grupo persistido.")
		return
	var resumo_floresta: Dictionary = auditoria_sem_grupo.get("resumoPorEcossistema", {}).get("floresta_arcana", {})
	if int(resumo_floresta.get("territoriosNecessarios", -1)) != 0 or int(resumo_floresta.get("semGrupoPersistido", -1)) != 1:
		_falhar("A demanda territorial ou a lacuna de grupos por ecossistema está incorreta.")
		return
	repositorio_grupos.grupos = [{
		"grupoId":"fauna_teste_floresta",
		"especieId":"fauna_teste_floresta",
		"ecossistemaId":str(contexto.get("ecossistemaId", "")),
		"bioma":str(contexto.get("bioma", "")),
		"habitat":str(contexto.get("habitat", "")),
		"territorio":especie_auditoria["ecologia"]["territorio"].duplicate(true),
		"individuos":[{
			"individuoId":"ind_1","vivo":true,
			"posicaoMundo":{"x":centro_floresta.x,"y":centro_floresta.y}
		}]
	}]
	var especie_sem_territorio := especie_auditoria.duplicate(true)
	especie_sem_territorio["id"] = "fauna_teste_floresta_sem_territorio"
	especie_sem_territorio["ecologia"]["territorio"] = {}
	repositorio_criaturas.especies.append(especie_sem_territorio)
	var auditoria_com_grupo := Alocador.auditar_cobertura(repositorio_criaturas, repositorio_grupos)
	if int(auditoria_com_grupo.get("especiesSemGrupoPersistido", -1)) != 1 or int(auditoria_com_grupo.get("individuosVivos", -1)) != 1:
		_falhar("A auditoria não separou espécie sem grupo da espécie com grupo persistido.")
		return
	var resumo_com_demanda: Dictionary = auditoria_com_grupo.get("resumoPorEcossistema", {}).get("floresta_arcana", {})
	if int(resumo_com_demanda.get("territoriosNecessarios", -1)) != 1 or int(resumo_com_demanda.get("semGrupoPersistido", -1)) != 1:
		_falhar("A demanda territorial não contou a espécie sem território no ecossistema.")
		return
	var auditoria_escopo_vazio := Alocador.auditar_cobertura(repositorio_criaturas, repositorio_grupos, [])
	if int(auditoria_escopo_vazio.get("gruposPersistidos", -1)) != 1 or int(auditoria_escopo_vazio.get("gruposAtivos", -1)) != 0 or int(auditoria_escopo_vazio.get("especiesComGrupoNoEscopoAuditado", -1)) != 0:
		_falhar("A auditoria confundiu grupos persistidos com grupos ativos no mundo.")
		return
	# Territórios de grupos sem correspondência ecológica não podem bloquear
	# regiões válidas; o grupo válido e o território do catálogo contam uma vez.
	var repositorio_reservas := RepositorioGruposTeste.new()
	repositorio_reservas.grupos = [
		{
			"grupoId":"grupo_floresta_valido",
			"especieId":"fauna_teste_floresta",
			"ecossistemaId":str(contexto.get("ecossistemaId", "")),
			"bioma":str(contexto.get("bioma", "")),
			"habitat":str(contexto.get("habitat", "")),
			"territorio":especie_auditoria["ecologia"]["territorio"].duplicate(true)
		},
		{
			"grupoId":"grupo_reserva_invalida",
			"especieId":"fauna_teste_floresta",
			"ecossistemaId":"central",
			"bioma":"planicie",
			"habitat":"planicie",
			"territorio":{"grupoId":"grupo_reserva_invalida","centro":{"x":1200.0,"y":2000.0},"raio":72.0}
		}
	]
	var repositorio_catalogo_reservas := RepositorioCriaturasTeste.new()
	repositorio_catalogo_reservas.especies = [especie_auditoria.duplicate(true)]
	var relatorio_reservas := Alocador.alocar_territorios(repositorio_catalogo_reservas, repositorio_reservas, 1)
	if int(relatorio_reservas.get("territoriosReservados", -1)) != 1:
		_falhar("Território inválido de grupo ou reserva duplicada bloqueou espaço ecológico.")
		return
	if bool(relatorio_reservas.get("completo", true)):
		_falhar("A alocação declarou cobertura completa apesar de um território de grupo inválido.")
		return
	if not (relatorio_reservas.get("territoriosGruposInvalidos", []) as Array).has("grupo_reserva_invalida"):
		_falhar("A alocação não diagnosticou o território incompatível do grupo.")
		return
	print("OK: auditoria separa catálogo, grupos persistidos/ativos, indivíduos vivos e territórios necessários por ecossistema.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
