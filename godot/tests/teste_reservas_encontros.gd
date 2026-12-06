extends SceneTree
const Reservas = preload("res://scripts/sistema_reservas_encontros.gd")

func _initialize() -> void:
	var sistema = Reservas.new()
	if not sistema.reservar("alcateia_1", ["lobo_1", "lobo_2", "lobo_3"], "uid_a", 11, 1000):
		_falhar("Não reservou os três indivíduos.")
		return
	if not sistema.esta_reservado("alcateia_1", "lobo_2", 22, "uid_b", 1001):
		_falhar("Outro jogador conseguiu selecionar indivíduo já reservado.")
		return
	if sistema.esta_reservado("alcateia_1", "lobo_2", 11, "uid_a", 1001):
		_falhar("A própria batalha perdeu acesso ao indivíduo reservado.")
		return
	if not sistema.esta_reservado("alcateia_1", "lobo_2", 33, "uid_a", 1001):
		_falhar("Uma segunda sessão da mesma conta conseguiu reutilizar o indivíduo.")
		return
	if sistema.reservar("alcateia_1", ["lobo_2"], "uid_a", 33, 1001):
		_falhar("Uma segunda sessão da mesma conta conseguiu reservar o indivíduo.")
		return
	if sistema.reservar("alcateia_1", ["lobo_3", "lobo_4"], "uid_b", 22, 1001):
		_falhar("Reserva parcial foi aceita apesar de conflito.")
		return
	if sistema.esta_reservado("alcateia_1", "lobo_4", 22, "uid_b", 1001):
		_falhar("Falha atômica deixou um indivíduo parcialmente reservado.")
		return
	if not sistema.renovar("alcateia_1", ["lobo_1", "lobo_2", "lobo_3"], "uid_a", 11, 1200):
		_falhar("A batalha ativa não conseguiu renovar suas reservas.")
		return
	if not sistema.esta_reservado("alcateia_1", "lobo_2", 22, "uid_b", 1499):
		_falhar("A renovação não estendeu a validade por mais cinco minutos.")
		return
	if not sistema.transferir("alcateia_1", ["lobo_1", "lobo_2", "lobo_3"], "uid_a", 11, 44, 1499):
		_falhar("A reserva não acompanhou a reconexão da mesma conta.")
		return
	if not sistema.esta_reservado("alcateia_1", "lobo_2", 11, "uid_a", 1501):
		_falhar("A transferência não atualizou o dono da sessão.")
		return
	if sistema.renovar("alcateia_1", ["lobo_1", "lobo_2", "lobo_3"], "uid_a", 11, 1501):
		_falhar("A sessão antiga conseguiu renovar uma reserva transferida.")
		return
	if not sistema.renovar("alcateia_1", ["lobo_1", "lobo_2", "lobo_3"], "uid_a", 44, 1501):
		_falhar("A sessão reconectada não conseguiu renovar a reserva.")
		return
	if sistema.liberar("alcateia_1", ["lobo_1", "lobo_2", "lobo_3"], "uid_a", 11) != 0:
		_falhar("A sessão antiga conseguiu liberar uma reserva transferida.")
		return
	if sistema.liberar("alcateia_1", ["lobo_1", "lobo_2", "lobo_3"], "uid_a", 44) != 3:
		_falhar("A sessão reconectada não conseguiu liberar os indivíduos.")
		return
	if sistema.esta_reservado("alcateia_1", "lobo_2", 22, "uid_b", 1002):
		_falhar("Reserva continuou ativa depois da liberação.")
		return
	if not sistema.reservar("alcateia_1", ["lobo_1"], "uid_a", 11, 2000):
		_falhar("Não criou reserva para teste de expiração.")
		return
	if sistema.esta_reservado("alcateia_1", "lobo_1", 22, "uid_b", 2301):
		_falhar("Reserva não foi removida automaticamente após expirar.")
		return
	if sistema.reservar("alcateia_1", ["lobo_1", "lobo_1"], "uid_a", 11, 2400):
		_falhar("Aceitou IDs duplicados no mesmo combate.")
		return
	if not sistema.reservar("alcateia_1", ["lobo_2"], "uid_ally", 55, 5000, 2147483647):
		_falhar("Não criou reserva persistente de Ally.")
		return
	if not sistema.esta_reservado("alcateia_1", "lobo_2", 66, "uid_b", 2147493646):
		_falhar("A reserva persistente de Ally expirou antes da batalha ser encerrada.")
		return
	if not sistema.renovar("alcateia_1", ["lobo_2"], "uid_ally", 55, 2147493646, 2147483647):
		_falhar("Não renovou a reserva persistente após reconexão/ação.")
		return
	if sistema.liberar("alcateia_1", ["lobo_2"], "uid_ally", 55) != 1:
		_falhar("Não liberou a reserva persistente de Ally após a conclusão.")
		return
	print("TESTE DE RESERVAS DE ENCONTROS: aprovado.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE RESERVAS DE ENCONTROS: " + mensagem)
	quit(1)
