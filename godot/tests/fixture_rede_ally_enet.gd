extends "res://scripts/rede_multiplayer.gd"
## Substitui somente a confirmação remota e a checagem de geração de sessão
## para exercitar os RPCs reais sem Firebase, D1 ou credenciais externas.

func _confirmar_ally_global() -> bool:
	return true

func _sessao_peer_ativa(peer_id: int, uid: String, geracao: int) -> bool:
	if not multiplayer.is_server() or not multiplayer.get_peers().has(peer_id):
		return false
	return str(_uid_por_peer.get(peer_id, "")) == uid and int(_geracao_sessao_por_peer.get(peer_id, -1)) == geracao

func _salvar_perfil_jogador(_peer_id: int) -> bool:
	return true
