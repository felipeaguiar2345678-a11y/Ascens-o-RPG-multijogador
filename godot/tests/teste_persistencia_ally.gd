extends SceneTree

const RedeMultiplayer = preload("res://scripts/rede_multiplayer.gd")

func _initialize() -> void:
	var rede = RedeMultiplayer.new()
	var registros_validos: Array = [
		{"id":"ALLY_B","liderUid":"uid-b","membros":["uid-b","uid-c"]},
		{"id":"ALLY_A","liderUid":"uid-a","membros":["uid-a","uid-d","uid-e"]}
	]
	if not rede._restaurar_allys(registros_validos):
		_falhar("O documento válido de Allys deveria ser restaurado.")
		return
	if rede._ally_ativa.size() != 2 or rede._ally_por_uid.size() != 5:
		_falhar("A restauração válida não reconstruiu todos os índices.")
		return
	if str(rede._ally_por_uid.get("uid-e", "")) != "ALLY_A":
		_falhar("O índice reverso UID → Ally foi reconstruído incorretamente.")
		return

	var exportado: Array = rede._exportar_allys_globais()
	if exportado.size() != 2 or str(exportado[0].get("id", "")) != "ALLY_A" or str(exportado[1].get("id", "")) != "ALLY_B":
		_falhar("A exportação global precisa ter ordenação determinística.")
		return
	var segunda_instancia = RedeMultiplayer.new()
	if not segunda_instancia._restaurar_allys(exportado):
		_falhar("O snapshot exportado não sobreviveu ao ciclo de restauração.")
		return
	if segunda_instancia._ally_por_uid != rede._ally_por_uid or segunda_instancia._ally_ativa != rede._ally_ativa:
		_falhar("O ciclo exportar/restaurar alterou os vínculos das Allys.")
		return

	var documentos_invalidos: Array = [
		[{"id":"ALLY_X","liderUid":"uid-x","membros":["uid-x","uid-y"]}, {"id":"ALLY_Y","liderUid":"uid-y","membros":["uid-y","uid-z"]}],
		[{"id":"ALLY_X","liderUid":"uid-ausente","membros":["uid-x","uid-y"]}],
		[{"id":"ALLY_X","liderUid":"uid-x","membros":["uid-x","uid-x"]}],
		[{"id":"ALLY_X","liderUid":"uid-x","membros":["uid-x","uid-y"]}, {"id":"ALLY_X","liderUid":"uid-z","membros":["uid-z","uid-w"]}],
		[{"id":"ALLY_X","liderUid":"uid-x","membros":["uid-x","uid-y","uid-z","uid-w","uid-v"]}],
		[{"id":"ALLY_X","liderUid":"uid-x","membros":["uid-x",""]}],
		["registro-invalido"]
	]
	# Uma falha durante a substituição deve preservar integralmente o snapshot
	# anterior. Em uma inicialização vazia, a mesma falha não pode ativar nada.
	var allys_antes: Dictionary = rede._ally_ativa.duplicate(true)
	var indices_antes: Dictionary = rede._ally_por_uid.duplicate(true)
	for documento in documentos_invalidos:
		if rede._restaurar_allys(documento):
			_falhar("O restaurador aceitou um documento global de Ally inválido.")
			return
		if rede._ally_ativa != allys_antes or rede._ally_por_uid != indices_antes:
			_falhar("Uma restauração inválida alterou parcialmente o estado Ally anterior.")
			return
		var rede_vazia = RedeMultiplayer.new()
		if rede_vazia._restaurar_allys(documento):
			_falhar("Uma instância vazia aceitou um documento global de Ally inválido.")
			return
		if not rede_vazia._ally_ativa.is_empty() or not rede_vazia._ally_por_uid.is_empty():
			_falhar("Uma restauração inválida deixou estado parcial na inicialização.")
			return
		rede_vazia.free()

	rede.queue_free()
	segunda_instancia.queue_free()
	print("TESTE DE PERSISTÊNCIA ALLY: restauração atômica, índices reversos, ordenação, round-trip e rejeição sem estado parcial aprovados.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE PERSISTÊNCIA ALLY: " + mensagem)
	quit(1)
