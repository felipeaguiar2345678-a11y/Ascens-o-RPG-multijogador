extends SceneTree

const ClienteMundo = preload("res://scripts/repositorio_mundo_remoto.gd")

func _initialize() -> void:
	var solicitacao: Dictionary = ClienteMundo.construir_solicitacao_criatura(
		"floresta_arcana", "bosque_ancestral", "copas_altas",
		"fauna_arboricola", "B", 42, false, 0.0
	)
	if solicitacao.is_empty():
		_falhar("Rejeitou um contexto válido de geração.")
		return
	if str(solicitacao.get("ecosystemId", "")) != "floresta_arcana" or str(solicitacao.get("variationSlot", "")) != "fauna_arboricola":
		_falhar("Não preservou o contexto ecológico e o papel anatômico.")
		return
	if not ClienteMundo.construir_solicitacao_criatura("floresta_arcana", "bosque", "copas", "fauna_arboricola", "Z", 42, false).is_empty():
		_falhar("Aceitou rank inexistente.")
		return
	if not ClienteMundo.construir_solicitacao_criatura("floresta_arcana", "bosque", "copas", "fauna_arboricola", "B", 0, false).is_empty():
		_falhar("Aceitou perigo fora da faixa.")
		return
	if not ClienteMundo.construir_solicitacao_criatura("floresta_arcana", "bosque", "copas", "fauna arboricola", "B", 42, false).is_empty():
		_falhar("Aceitou slot de variação inválido.")
		return
	var Variacoes = preload("res://scripts/sistema_variacoes_ecossistema.gd")
	var plano: Dictionary = Variacoes.criar_plano({
		"ecosystemId":"floresta_arcana",
		"biome":"bosque_ancestral",
		"habitat":"copas_altas",
		"rank":"B",
		"danger":42
	}, 7)
	if not bool(plano.get("ok", false)) or plano.get("plano", []).size() != 7:
		_falhar("Não montou o plano de diversidade da floresta.")
		return
	for parametro in plano.get("plano", []):
		var slot := str(parametro.get("variationSlot", ""))
		if not slot.is_valid_identifier() or "ó" in slot:
			_falhar("Gerou um slot incompatível com o contrato ASCII do Worker: " + slot)
			return
	if ClienteMundo.resposta_criatura_gerada_valida(null):
		_falhar("Aceitou resposta nula do Worker.")
		return
	if ClienteMundo.resposta_criatura_gerada_valida({"id":"sem_anatomia","tabelaDrops":[],"ecologia":{}}):
		_falhar("Aceitou espécie sem anatomia válida.")
		return
	print("TESTE DO CLIENTE DE GERAÇÃO DE CRIATURAS WORKER: aprovado.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DO CLIENTE DE GERAÇÃO DE CRIATURAS WORKER: " + mensagem)
	quit(1)
