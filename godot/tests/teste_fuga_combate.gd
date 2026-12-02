extends SceneTree

const Combate = preload("res://scripts/sistema_combate.gd")

func _initialize() -> void:
	if not _testar_fuga_solo():
		return
	if not _testar_fuga_contra_grupo():
		return
	print("TESTE DE FUGA: sucesso e falha por D20, turno inimigo e preservação do encontro aprovados.")
	quit(0)

func _criar_perfil() -> Dictionary:
	return {
		"personagemCriado": true,
		"nome": "Aventureiro de Teste",
		"vida": 1000,
		"vidaMaxima": 1000,
		"mana": 50,
		"manaMaxima": 50,
		"forca": 12,
		"inteligencia": 10,
		"agilidade": 20,
		"vitalidade": 12,
		"espirito": 10,
		"equipamentos": {}
	}

func _testar_fuga_solo() -> bool:
	var perfil := _criar_perfil()
	var criatura := {
		"id": "predador_fuga_teste",
		"nome": "Predador de Teste",
		"vidaMaxima": 500,
		"ataque": 1,
		"defesa": 0,
		"agilidade": 0
	}
	var estado := Combate.criar_estado(perfil, criatura, {"periodo": "dia"})
	if estado.is_empty():
		return _falhar("Não foi possível criar o encontro solo para testar a fuga.")
	var encontrou_sucesso := false
	var encontrou_falha := false
	for semente in range(1, 400):
		var resultado := Combate.executar_rodada(estado, Combate.ACAO_FUGIR, semente)
		if not bool(resultado.get("ok", false)):
			return _falhar("O servidor recusou a ação FUGIR: " + str(resultado.get("erro", "")))
		var atualizado: Dictionary = resultado.get("estado", {})
		var status := str(atualizado.get("status", ""))
		if status == Combate.STATUS_FUGA:
			encontrou_sucesso = true
			if int(atualizado.get("jogador", {}).get("vida", 0)) != int(estado.get("jogador", {}).get("vida", 0)):
				return _falhar("Uma fuga bem-sucedida recebeu dano da criatura.")
			if int(atualizado.get("inimigo", {}).get("vida", 0)) != int(estado.get("inimigo", {}).get("vida", 0)):
				return _falhar("A fuga bem-sucedida alterou a vida da criatura.")
			if str(atualizado.get("retornoGrupo", "")) != "aventura_compartilhada":
				return _falhar("A fuga não definiu o retorno correto ao mundo.")
		elif status == Combate.STATUS_EM_ANDAMENTO:
			encontrou_falha = true
			if int(atualizado.get("jogador", {}).get("vida", 1000)) >= int(estado.get("jogador", {}).get("vida", 1000)):
				return _falhar("A falha na fuga não consumiu a rodada nem permitiu a resposta inimiga.")
		else:
			return _falhar("A tentativa de fuga terminou em estado inesperado: " + status)
		if encontrou_sucesso and encontrou_falha:
			break
	if not encontrou_sucesso or not encontrou_falha:
		return _falhar("O teste não encontrou tanto um D20 de sucesso quanto uma falha.")
	return true

func _testar_fuga_contra_grupo() -> bool:
	var perfil := _criar_perfil()
	var criaturas := [
		{"id": "especie_lobo", "individuoId": "lobo_fuga_1", "nome": "Lobo de Teste", "vidaMaxima": 300, "ataque": 1, "defesa": 0, "agilidade": 0},
		{"id": "especie_lobo", "individuoId": "lobo_fuga_2", "nome": "Lobo Guardião", "vidaMaxima": 300, "ataque": 1, "defesa": 0, "agilidade": 10}
	]
	var estado := Combate.criar_estado_grupo(perfil, criaturas, {"periodo": "dia"})
	if estado.is_empty() or estado.get("inimigos", []).size() != 2:
		return _falhar("Não foi possível criar o grupo de criaturas para testar a fuga.")
	var encontrou_sucesso := false
	var encontrou_falha := false
	for semente in range(1, 400):
		var resultado := Combate.executar_rodada(estado, Combate.ACAO_FUGIR, semente)
		if not bool(resultado.get("ok", false)):
			return _falhar("A fuga contra grupo foi recusada: " + str(resultado.get("erro", "")))
		var atualizado: Dictionary = resultado.get("estado", {})
		var status := str(atualizado.get("status", ""))
		if status == Combate.STATUS_FUGA:
			encontrou_sucesso = true
			if atualizado.get("inimigos", []).size() != 2:
				return _falhar("A fuga apagou criaturas do encontro.")
			for inimigo in atualizado.get("inimigos", []):
				if int(inimigo.get("vida", 0)) <= 0:
					return _falhar("A fuga marcou indevidamente uma criatura como derrotada.")
		elif status == Combate.STATUS_EM_ANDAMENTO:
			encontrou_falha = true
			if int(atualizado.get("jogador", {}).get("vida", 1000)) >= int(estado.get("jogador", {}).get("vida", 1000)):
				return _falhar("Os inimigos do grupo não responderam a uma tentativa de fuga fracassada.")
		else:
			return _falhar("A fuga contra grupo terminou em estado inesperado: " + status)
		if encontrou_sucesso and encontrou_falha:
			break
	if not encontrou_sucesso or not encontrou_falha:
		return _falhar("O teste do grupo não encontrou os dois resultados possíveis do D20.")
	return true

func _falhar(mensagem: String) -> bool:
	push_error("TESTE DE FUGA: " + mensagem)
	quit(1)
	return false
