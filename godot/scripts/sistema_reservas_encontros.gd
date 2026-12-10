extends RefCounted
## Reserva indivíduos de um grupo selvagem enquanto uma batalha PvE está ativa.
## O servidor é a única autoridade; expiração também cobre quedas abruptas do processo.
const DURACAO_RESERVA_SEGUNDOS := 300
var reservas: Dictionary = {}

func esta_reservado(grupo_id: String, individuo_id: String, _peer_id: int, uid: String, agora_unix: int) -> bool:
	_limpar_expiradas(agora_unix)
	var chave := _chave(grupo_id, individuo_id)
	if chave.is_empty():
		return true
	var reserva: Dictionary = reservas.get(chave, {})
	if reserva.is_empty():
		return false
	# Somente a sessão proprietária pode continuar usando o indivíduo reservado.
	# Uma segunda conexão da mesma conta também fica bloqueada.
	return str(reserva.get("uid", "")) != uid or int(reserva.get("peerId", -1)) != _peer_id or uid.is_empty()

func reservar(grupo_id: String, individuos: Array, uid: String, peer_id: int, agora_unix: int, duracao_segundos: int = DURACAO_RESERVA_SEGUNDOS) -> bool:
	_limpar_expiradas(agora_unix)
	if grupo_id.strip_edges().is_empty() or uid.strip_edges().is_empty() or peer_id <= 0 or individuos.is_empty() or individuos.size() > 3 or duracao_segundos < 1 or duracao_segundos > 2147483647:
		return false
	var chaves: Array[String] = []
	var unicos := {}
	for individuo_id_var in individuos:
		var individuo_id := str(individuo_id_var).strip_edges()
		var chave := _chave(grupo_id, individuo_id)
		if chave.is_empty() or unicos.has(chave):
			return false
		unicos[chave] = true
		var existente: Dictionary = reservas.get(chave, {})
		if not existente.is_empty() and (str(existente.get("uid", "")) != uid or int(existente.get("peerId", -1)) != peer_id):
			return false
		chaves.append(chave)
	# Só grava depois de validar todos: uma reserva parcial nunca fica abandonada.
	for chave in chaves:
		reservas[chave] = {"grupoId":grupo_id,"individuoId":chave.get_slice("|", 1),"uid":uid,"peerId":peer_id,"expiraUnix":agora_unix + duracao_segundos}
	return true

func renovar(grupo_id: String, individuos: Array, uid: String, peer_id: int, agora_unix: int, duracao_segundos: int = DURACAO_RESERVA_SEGUNDOS) -> bool:
	_limpar_expiradas(agora_unix)
	if grupo_id.is_empty() or uid.is_empty() or peer_id <= 0 or individuos.is_empty() or duracao_segundos < 1 or duracao_segundos > 2147483647:
		return false
	var chaves: Array[String] = []
	for individuo_id_var in individuos:
		var chave := _chave(grupo_id, str(individuo_id_var))
		var reserva: Dictionary = reservas.get(chave, {})
		if reserva.is_empty() or str(reserva.get("uid", "")) != uid or int(reserva.get("peerId", -1)) != peer_id:
			return false
		chaves.append(chave)
	for chave in chaves:
		var reserva: Dictionary = reservas[chave]
		reserva["expiraUnix"] = agora_unix + duracao_segundos
		reservas[chave] = reserva
	return true

func transferir(grupo_id: String, individuos: Array, uid: String, peer_antigo: int, peer_novo: int, agora_unix: int) -> bool:
	_limpar_expiradas(agora_unix)
	if grupo_id.is_empty() or uid.is_empty() or peer_antigo <= 0 or peer_novo <= 0 or individuos.is_empty():
		return false
	var chaves: Array[String] = []
	for individuo_id_var in individuos:
		var chave := _chave(grupo_id, str(individuo_id_var))
		var reserva: Dictionary = reservas.get(chave, {})
		if reserva.is_empty() or str(reserva.get("uid", "")) != uid or int(reserva.get("peerId", -1)) != peer_antigo:
			return false
		chaves.append(chave)
	for chave in chaves:
		var reserva: Dictionary = reservas[chave]
		reserva["peerId"] = peer_novo
		reserva["expiraUnix"] = agora_unix + DURACAO_RESERVA_SEGUNDOS
		reservas[chave] = reserva
	return true

func liberar(grupo_id: String, individuos: Array, uid: String, peer_id: int) -> int:
	var liberados := 0
	for individuo_id_var in individuos:
		var chave := _chave(grupo_id, str(individuo_id_var))
		var reserva: Dictionary = reservas.get(chave, {})
		if not reserva.is_empty() and str(reserva.get("uid", "")) == uid and int(reserva.get("peerId", -1)) == peer_id:
			reservas.erase(chave)
			liberados += 1
	return liberados

func _limpar_expiradas(agora_unix: int) -> void:
	for chave in reservas.keys():
		var reserva: Dictionary = reservas.get(chave, {})
		if int(reserva.get("expiraUnix", 0)) <= agora_unix:
			reservas.erase(chave)

func _chave(grupo_id: String, individuo_id: String) -> String:
	if grupo_id.strip_edges().is_empty() or individuo_id.strip_edges().is_empty() or grupo_id.contains("|") or individuo_id.contains("|"):
		return ""
	return grupo_id + "|" + individuo_id
