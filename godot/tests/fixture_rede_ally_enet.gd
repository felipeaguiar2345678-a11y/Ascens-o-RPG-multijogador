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

var diagnostico_publicacoes: Array[String] = []
var diagnostico_liquidacao: Array[String] = []

func _publicar_estado_aventura_codigo(codigo_sala: String) -> void:
	var sala: Dictionary = _salas_publicas.obter_sala(codigo_sala)
	var mensagem := "publicar:%s peers=%s" % [codigo_sala, JSON.stringify(sala.get("jogadores", []))]
	diagnostico_publicacoes.append(mensagem)
	print("FIXTURE ENET: " + mensagem)
	super._publicar_estado_aventura_codigo(codigo_sala)

func _processar_derrota_total_encontro_cooperativo(codigo_sala: String, encontro: Dictionary) -> bool:
	diagnostico_liquidacao.append("iniciada:" + codigo_sala)
	print("FIXTURE ENET: liquidação de derrota iniciada")
	var sucesso: bool = super._processar_derrota_total_encontro_cooperativo(codigo_sala, encontro)
	diagnostico_liquidacao.append("concluida:" + str(sucesso))
	print("FIXTURE ENET: liquidação de derrota concluída=%s" % str(sucesso))
	return sucesso

func _confirmar_salas_globais() -> bool:
	print("FIXTURE ENET: confirmação global de salas")
	return true
