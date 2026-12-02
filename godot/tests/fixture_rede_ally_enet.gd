extends "res://scripts/rede_multiplayer.gd"
## Isola somente autenticação e persistência externa para exercitar os RPCs reais
## e o transporte ENet sem Firebase, D1 ou credenciais externas.

func _confirmar_ally_global() -> bool:
	return true

func _confirmar_salas_globais() -> bool:
	# A desconexão remove o jogador da sala e o teste valida Ally/RPCs;
	# não há lease D1 neste fixture e não se deve encerrar o peer ENet.
	return true

func _sessao_peer_ativa(peer_id: int, uid: String, geracao: int) -> bool:
	if not multiplayer.is_server() or not multiplayer.get_peers().has(peer_id):
		return false
	return str(_uid_por_peer.get(peer_id, "")) == uid and int(_geracao_sessao_por_peer.get(peer_id, -1)) == geracao

func _salvar_perfil_jogador(_peer_id: int) -> bool:
	return true
