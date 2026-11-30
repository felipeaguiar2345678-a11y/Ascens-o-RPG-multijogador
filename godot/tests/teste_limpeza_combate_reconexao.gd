extends SceneTree

const Rede = preload("res://scripts/rede_multiplayer.gd")

func _initialize() -> void:
	var rede = Rede.new()
	var agora := 2_000_000_000
	rede._combates_pendentes_por_uid = {
		"uid-valido": {"expiraUnix": agora + 300, "estado": {"status": "em_andamento"}},
		"uid-expirado": {"expiraUnix": agora - 1, "estado": {"status": "em_andamento"}},
		"uid-limite": {"expiraUnix": agora, "estado": {"status": "em_andamento"}},
		"uid-malformado": {}
	}
	var removidos: int = rede._limpar_combates_pendentes_expirados(agora)
	if removidos != 3:
		_falhar("Esperava remover três snapshots expirados/malformados; removeu %d." % removidos)
		return
	if rede._combates_pendentes_por_uid.size() != 1 or not rede._combates_pendentes_por_uid.has("uid-valido"):
		_falhar("O snapshot ainda dentro do prazo foi removido ou os expirados permaneceram.")
		return
	rede._limpar_combates_pendentes_expirados(agora + 300)
	if not rede._combates_pendentes_por_uid.is_empty():
		_falhar("O snapshot não foi removido exatamente no vencimento.")
		return
	print("OK: limpeza de snapshots PvE expirados, incluindo vencimento exato e dados inválidos.")
	rede.free()
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE LIMPEZA RECONEXÃO COMBATE: " + mensagem)
	quit(1)
