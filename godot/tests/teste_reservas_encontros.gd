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
	if sistema.reservar("alcateia_1", ["lobo_3", "lobo_4"], "uid_b", 22, 1001):
		_falhar("Reserva parcial foi aceita apesar de conflito.")
		return
	if sistema.esta_reservado("alcateia_1", "lobo_4", 22, "uid_b", 1001):
		_falhar("Falha atômica deixou um indivíduo parcialmente reservado.")
		return
	if sistema.liberar("alcateia_1", ["lobo_1", "lobo_2", "lobo_3"], "uid_a", 11) != 3:
		_falhar("Não liberou todos os indivíduos da batalha.")
		return
	if sistema.esta_reservado("alcateia_1", "lobo_2", 22, "uid_b", 1002):
		_falhar("Reserva continuou ativa depois da liberação.")
		return
	if not sistema.reservar("alcateia_1", ["lobo_1"], "uid_a", 11, 2000):
		_falhar("Não criou reserva para teste de expiração.")
		return
	if not sistema.esta_reservado("alcateia_1", "lobo_1", 22, "uid_b", 2301):
		_falhar("Reserva não foi removida automaticamente após expirar.")
		return
	if sistema.reservar("alcateia_1", ["lobo_1", "lobo_1"], "uid_a", 11, 2400):
		_falhar("Aceitou IDs duplicados no mesmo combate.")
		return
	print("TESTE DE RESERVAS DE ENCONTROS: aprovado.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE RESERVAS DE ENCONTROS: " + mensagem)
	quit(1)
