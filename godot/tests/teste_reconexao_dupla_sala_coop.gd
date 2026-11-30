extends SceneTree

const Salas = preload("res://scripts/sistema_salas_multiplayer.gd")
const Combate = preload("res://scripts/sistema_combate_cooperativo.gd")

func _initialize() -> void:
	var salas = Salas.new()
	if not bool(salas.criar_sala(601, "uid-dupla-a", "RCD234").get("sucesso", false)):
		_falhar("Não foi possível criar a sala.")
		return
	if not bool(salas.entrar_sala(602, "uid-dupla-b", "RCD234").get("sucesso", false)):
		_falhar("O segundo integrante não entrou na sala.")
		return

	var encontro: Dictionary = salas.registrar_encontro(601, {
		"id":"guardiao_reconexao_dupla",
		"nome":"Guardião da Reconexão",
		"rank":"E",
		"nivel":1,
		"vidaMaxima":1000,
		"ataque":1,
		"defesa":0,
		"experienciaBase":30
	}, [
		{"uid":"uid-dupla-a","nome":"Aventureiro A","vida":100,"vidaMaxima":100,"ataque":20,"defesa":5},
		{"uid":"uid-dupla-b","nome":"Aventureiro B","vida":100,"vidaMaxima":100,"ataque":20,"defesa":5}
	])
	if not bool(encontro.get("sucesso", false)):
		_falhar("O encontro cooperativo não começou.")
		return

	var acao_a: Dictionary = salas.executar_acao_encontro(601, "uid-dupla-a", Combate.ACAO_ATAQUE, 111)
	if not bool(acao_a.get("sucesso", false)):
		_falhar("O primeiro integrante não conseguiu agir antes da desconexão.")
		return
	var vida_apos_ataque := int(acao_a.get("estado", {}).get("encontro", {}).get("combate", {}).get("criatura", {}).get("vida", -1))
	if vida_apos_ataque >= 1000 or vida_apos_ataque < 0:
		_falhar("O dano inicial não foi aplicado ao estado compartilhado.")
		return

	if not bool(salas.remover_jogador(601).get("removido", false)):
		_falhar("A desconexão do primeiro integrante não foi registrada.")
		return
	if not bool(salas.remover_jogador(602).get("removido", false)):
		_falhar("A desconexão do segundo integrante não foi registrada.")
		return
	var combate_offline: Dictionary = salas.obter_sala("RCD234").get("estadoAventura", {}).get("encontro", {}).get("combate", {})
	if str(combate_offline.get("status", "")) != Combate.EM_ANDAMENTO or int(combate_offline.get("indiceTurno", 0)) != -1 or not bool(combate_offline.get("aguardandoReconexao", false)):
		_falhar("A equipe totalmente desconectada não deixou o combate aguardando retorno.")
	for participante_offline in combate_offline.get("participantes", []):
		if bool(participante_offline.get("conectado", true)):
			_falhar("Um participante desconectado permaneceu marcado como conectado.")
			return

	var persistido: Array = salas.exportar_estado_persistente()
	var servidor_reiniciado = Salas.new()
	var restauracao: Dictionary = servidor_reiniciado.restaurar_estado_persistente(persistido)
	if not bool(restauracao.get("sucesso", false)):
		_falhar("O servidor não restaurou a sala após a desconexão total.")
		return
	var combate_restaurado: Dictionary = servidor_reiniciado.obter_sala("RCD234").get("estadoAventura", {}).get("encontro", {}).get("combate", {})
	if int(combate_restaurado.get("criatura", {}).get("vida", -1)) != vida_apos_ataque:
		_falhar("A reinicialização perdeu o dano aplicado antes da desconexão.")
		return
	if not bool(combate_restaurado.get("aguardandoReconexao", false)) or int(combate_restaurado.get("indiceTurno", 0)) != -1:
		_falhar("A restauração não manteve a batalha suspensa até o retorno de um integrante.")

	# O segundo integrante retorna primeiro, com um peer novo. A ordem de
	# reconexão não pode duplicar participantes nem conceder dois turnos.
	var retorno_b: Dictionary = servidor_reiniciado.entrar_sala(702, "uid-dupla-b", "RCD234")
	if not bool(retorno_b.get("sucesso", false)):
		_falhar("O segundo integrante não conseguiu retornar primeiro.")
		return
	var apos_retorno_b: Dictionary = servidor_reiniciado.obter_estado_aventura(702).get("estado", {}).get("encontro", {}).get("combate", {})
	if int(apos_retorno_b.get("indiceTurno", -1)) != 1 or bool(apos_retorno_b.get("aguardandoReconexao", true)):
		_falhar("O primeiro integrante que retornou não retomou o turno suspenso.")
		return

	var retorno_a: Dictionary = servidor_reiniciado.entrar_sala(701, "uid-dupla-a", "RCD234")
	if not bool(retorno_a.get("sucesso", false)):
		_falhar("O primeiro integrante não conseguiu retornar depois do aliado.")
		return
	var apos_retorno_a: Dictionary = servidor_reiniciado.obter_estado_aventura(701).get("estado", {}).get("encontro", {}).get("combate", {})
	if int(apos_retorno_a.get("indiceTurno", -1)) != 1:
		_falhar("A segunda reconexão tomou indevidamente o turno que já havia sido retomado.")
		return
	if not bool(apos_retorno_a.get("participantes", [])[0].get("conectado", false)) or not bool(apos_retorno_a.get("participantes", [])[1].get("conectado", false)):
		_falhar("A sala não marcou os dois UIDs originais como reconectados.")
		return

	var acao_b: Dictionary = servidor_reiniciado.executar_acao_encontro(702, "uid-dupla-b", Combate.ACAO_ATAQUE, 222)
	if not bool(acao_b.get("sucesso", false)):
		_falhar("O integrante que retomou o turno não conseguiu agir.")
		return
	var acao_b_fora_turno: Dictionary = servidor_reiniciado.executar_acao_encontro(702, "uid-dupla-b", Combate.ACAO_ATAQUE, 333)
	if bool(acao_b_fora_turno.get("sucesso", false)):
		_falhar("O integrante que já agiu conseguiu agir novamente antes do aliado.")
		return
	var acao_a_retomada: Dictionary = servidor_reiniciado.executar_acao_encontro(701, "uid-dupla-a", Combate.ACAO_ATAQUE, 444)
	if not bool(acao_a_retomada.get("sucesso", false)):
		_falhar("O aliado não conseguiu agir após o turno passar para ele.")
		return
	var vida_final := int(servidor_reiniciado.obter_estado_aventura(701).get("estado", {}).get("encontro", {}).get("combate", {}).get("criatura", {}).get("vida", -1))
	if vida_final >= vida_apos_ataque or vida_final < 0:
		_falhar("Os ataques após as duas reconexões não foram persistidos.")
		return

	print("OK: desconexão total, reinício, dano persistido e reconexão dos dois integrantes em ordem inversa.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE RECONEXÃO DUPLA SALA COOPERATIVA: " + mensagem)
	quit(1)
