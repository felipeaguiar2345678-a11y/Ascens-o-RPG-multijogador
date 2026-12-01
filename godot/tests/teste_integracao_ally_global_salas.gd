extends SceneTree
## Integra duas salas técnicas distintas com uma única Ally global.
## Verifica que a composição da Ally e seu snapshot público não dependem da sala.

const Salas = preload("res://scripts/sistema_salas_multiplayer.gd")
const Rede = preload("res://scripts/rede_multiplayer.gd")

func _initialize() -> void:
	var salas = Salas.new()
	var sala_a: Dictionary = salas.criar_sala(701, "uid-ally-global-a", "ALY712")
	if not bool(sala_a.get("sucesso", false)):
		_falhar("Não foi possível criar a primeira sala técnica.")
		return
	var sala_b: Dictionary = salas.criar_sala(702, "uid-ally-global-b", "ALY713")
	if not bool(sala_b.get("sucesso", false)):
		_falhar("Não foi possível criar a segunda sala técnica.")
		return
	if str(sala_a.get("codigo", "")) == str(sala_b.get("codigo", "")):
		_falhar("O teste precisa manter duas salas técnicas distintas.")
		return
	if str(sala_a.get("sala", {}).get("mundoId", "")) != Salas.ID_MUNDO_COMPARTILHADO or str(sala_b.get("sala", {}).get("mundoId", "")) != Salas.ID_MUNDO_COMPARTILHADO:
		_falhar("As duas salas precisam pertencer ao mesmo mundo persistente.")
		return
	if str(salas.obter_sala_do_jogador(701).get("codigo", "")) != "ALY712" or str(salas.obter_sala_do_jogador(702).get("codigo", "")) != "ALY713":
		_falhar("Os jogadores não permaneceram em salas técnicas separadas.")
		return

	var rede = Rede.new()
	rede._ally_ativa = {
		"ALLY_GLOBAL_TESTE": {
			"id": "ALLY_GLOBAL_TESTE",
			"liderUid": "uid-ally-global-a",
			"membros": ["uid-ally-global-a", "uid-ally-global-b"]
		}
	}
	rede._ally_por_uid = {
		"uid-ally-global-a": "ALLY_GLOBAL_TESTE",
		"uid-ally-global-b": "ALLY_GLOBAL_TESTE"
	}
	rede._uid_por_peer = {
		701: "uid-ally-global-a",
		702: "uid-ally-global-b"
	}
	rede._perfil_por_peer = {
		701: {"nome": "Aventureiro A", "nivel": 12, "vida": 90, "vidaMaxima": 100},
		702: {"nome": "Aventureiro B", "nivel": 14, "vida": 80, "vidaMaxima": 100}
	}

	if not rede._origem_tem_ally_consistente("uid-ally-global-a") or not rede._origem_tem_ally_consistente("uid-ally-global-b"):
		_falhar("A Ally global não reconheceu os dois membros conectados em salas diferentes.")
		return
	var snapshot: Dictionary = rede._criar_snapshot_publico_ally("ALLY_GLOBAL_TESTE")
	var membros: Array = snapshot.get("membros", [])
	if membros.size() != 2:
		_falhar("O snapshot global não reuniu os dois membros de salas distintas.")
		return
	var peers_encontrados := {}
	for membro in membros:
		peers_encontrados[int(membro.get("peerId", -1))] = true
	if not peers_encontrados.has(701) or not peers_encontrados.has(702):
		_falhar("O snapshot perdeu um integrante por ele estar em outra sala.")
		return
	if JSON.stringify(snapshot).contains("uid-ally-global"):
		_falhar("O snapshot público expôs identificadores privados de conta.")
		return

	# A saída de um jogador da sala técnica não deve dissolver a Ally global.
	var saida: Dictionary = salas.remover_jogador(702)
	if not bool(saida.get("removido", false)):
		_falhar("Não foi possível simular a saída da segunda sala.")
		return
	if not rede._ally_ativa.has("ALLY_GLOBAL_TESTE") or not rede._ally_por_uid.has("uid-ally-global-b"):
		_falhar("A saída da sala técnica apagou indevidamente a associação global da Ally.")
		return
	rede._uid_por_peer.erase(702)
	rede._perfil_por_peer.erase(702)
	var snapshot_apos_saida: Dictionary = rede._criar_snapshot_publico_ally("ALLY_GLOBAL_TESTE")
	if (snapshot_apos_saida.get("membros", []) as Array).size() != 1:
		_falhar("O snapshot não refletiu a desconexão sem apagar a Ally persistente.")
		return

	rede.free()
	salas.free()
	print("OK: Ally global, salas técnicas distintas, snapshot público e desconexão preservados.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE INTEGRADO ALLY GLOBAL: " + mensagem)
	quit(1)
