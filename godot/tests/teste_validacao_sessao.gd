extends SceneTree
## Garante que callbacks HTTP antigos não autentiquem uma conexão reutilizada.

const ValidacaoSessao = preload("res://scripts/sistema_validacao_sessao.gd")

func _initialize() -> void:
	var requisicao_atual := RefCounted.new()
	var pendentes := {17: requisicao_atual}

	var requisicao_antiga := RefCounted.new()
	if ValidacaoSessao.consumir_se_corresponder(pendentes, 17, requisicao_antiga):
		_falhar("Uma resposta antiga foi aceita para o peer reutilizado.")
		return
	if not pendentes.has(17) or pendentes[17] != requisicao_atual:
		_falhar("A resposta antiga removeu a requisição atual.")
		return

	if not ValidacaoSessao.consumir_se_corresponder(pendentes, 17, requisicao_atual):
		_falhar("A requisição atual correspondente foi recusada.")
		return
	if pendentes.has(17):
		_falhar("A requisição consumida permaneceu pendente.")
		return

	if ValidacaoSessao.consumir_se_corresponder(pendentes, 17, requisicao_atual):
		_falhar("Uma requisição já consumida foi aceita novamente.")
		return

	var uids := {17: "uid-original"}
	var uids_reconectados := {17: "uid-novo"}
	var geracoes_reconectadas := {17: 9}
	if ValidacaoSessao.identidade_sessao_corresponde(17, "uid-original", 4, uids_reconectados, geracoes_reconectadas):
		_falhar("Uma coroutine antiga foi autorizada a limpar a identidade de uma nova conexão.")
		return
	if not ValidacaoSessao.identidade_sessao_corresponde(17, "uid-novo", 9, uids_reconectados, geracoes_reconectadas):
		_falhar("A nova geração não foi reconhecida como proprietária do peer reutilizado.")
		return
	if not ValidacaoSessao.sessao_ativa(17, "uid-original", 4, PackedInt32Array([17, 23]), uids, {17: 4}):
		_falhar("Uma sessão conectada e com UID correspondente foi recusada.")
		return
	if ValidacaoSessao.sessao_ativa(17, "uid-original", 4, PackedInt32Array([23]), uids, {17: 4}):
		_falhar("Uma sessão desconectada foi considerada ativa.")
		return
	if ValidacaoSessao.sessao_ativa(17, "uid-original", 4, PackedInt32Array([17]), {17: "uid-novo"}, {17: 4}):
		_falhar("Um peer reutilizado por outra conta foi considerado a sessão antiga.")
		return
	if ValidacaoSessao.sessao_ativa(17, "", 4, PackedInt32Array([17]), uids, {17: 4}):
		_falhar("Uma sessão sem UID foi considerada ativa.")
		return

	if ValidacaoSessao.sessao_ativa(17, "uid-original", 3, PackedInt32Array([17]), uids, {17: 4}):
		_falhar("Uma reconexão da mesma conta e peer_id foi confundida com a sessão antiga.")
		return

	if ValidacaoSessao.sessao_ativa(0, "uid-original", 4, PackedInt32Array([17]), uids, {17: 4}):
		_falhar("Um peer_id inválido foi considerado uma sessão ativa.")
		return
	if ValidacaoSessao.sessao_ativa(17, "uid-original", 0, PackedInt32Array([17]), uids, {17: 0}):
		_falhar("Uma geração de sessão inválida foi considerada ativa.")
		return
	if ValidacaoSessao.sessao_ativa(17, "uid-original", 4, PackedInt32Array([17]), uids, {17: 5}):
		_falhar("Uma geração diferente foi aceita como a sessão atual.")
		return
	if ValidacaoSessao.sessao_ativa(17, "uid-original", 4, PackedInt32Array([17]), uids, {}):
		_falhar("Uma sessão sem registro de geração foi considerada ativa.")
		return

	var refresh_valido := {"id_token":"id-novo","refresh_token":"refresh-novo","user_id":"uid-original","expires_in":"3600"}
	var credenciais := ValidacaoSessao.validar_resposta_refresh(refresh_valido, "uid-original")
	if credenciais.get("id_token", "") != "id-novo" or credenciais.get("refresh_token", "") != "refresh-novo" or credenciais.get("duracao", 0) != 3600:
		_falhar("Uma renovação válida não foi normalizada corretamente.")
		return
	if not ValidacaoSessao.validar_resposta_refresh(refresh_valido, "uid-diferente").is_empty():
		_falhar("Uma renovação para outra conta foi aceita.")
		return
	for resposta_invalida in [null, {}, {"id_token":"id","refresh_token":"refresh","user_id":"uid-original","expires_in":"299"}, {"id_token":"","refresh_token":"refresh","user_id":"uid-original","expires_in":"3600"}, {"id_token":"id","refresh_token":"","user_id":"uid-original","expires_in":"3600"}, {"id_token":"id","refresh_token":"refresh","user_id":"","expires_in":"3600"}]:
		if not ValidacaoSessao.validar_resposta_refresh(resposta_invalida, "uid-original").is_empty():
			_falhar("Uma resposta incompleta ou inválida de renovação foi aceita.")
			return

	# Duas requisições da mesma conta/geração: somente o objeto HTTPRequest ativo pode concluir.
	var refresh_antigo := RefCounted.new()
	var refresh_atual := RefCounted.new()
	if ValidacaoSessao.refresh_corresponde_requisicao(refresh_antigo, refresh_atual, 8, 8, "uid-original", "uid-original"):
		_falhar("Uma resposta HTTP antiga foi aceita enquanto a nova requisição estava ativa.")
		return
	if not ValidacaoSessao.refresh_corresponde_requisicao(refresh_atual, refresh_atual, 8, 8, "uid-original", "uid-original"):
		_falhar("A resposta da requisição HTTP ativa foi recusada.")
		return
	if ValidacaoSessao.refresh_corresponde_requisicao(null, refresh_atual, 8, 8, "uid-original", "uid-original") or ValidacaoSessao.refresh_corresponde_requisicao(refresh_atual, null, 8, 8, "uid-original", "uid-original"):
		_falhar("Uma requisição HTTP nula foi considerada ativa.")
		return
	if ValidacaoSessao.refresh_corresponde_requisicao(refresh_atual, refresh_atual, 7, 8, "uid-original", "uid-original") or ValidacaoSessao.refresh_corresponde_requisicao(refresh_atual, refresh_atual, 8, 8, "uid-antigo", "uid-novo"):
		_falhar("Uma requisição ativa com geração ou UID divergente foi aceita.")
		return
	if ValidacaoSessao.refresh_corresponde_requisicao(refresh_atual, refresh_antigo, 8, 8, "uid-original", "uid-original"):
		_falhar("A resposta fora de ordem alterou a identidade da requisição ativa.")
		return

	if not ValidacaoSessao.refresh_corresponde_sessao(8, 8, "uid-original", "uid-original"):
		_falhar("O callback da geração e conta atuais foi recusado.")
		return
	if ValidacaoSessao.refresh_corresponde_sessao(7, 8, "uid-original", "uid-original"):
		_falhar("Um callback atrasado de uma geração anterior foi aceito.")
		return
	if ValidacaoSessao.refresh_corresponde_sessao(8, 8, "uid-antigo", "uid-novo"):
		_falhar("Um callback da conta anterior foi aceito após troca de conta.")
		return
	if ValidacaoSessao.refresh_corresponde_sessao(0, 0, "uid-original", "uid-original") or ValidacaoSessao.refresh_corresponde_sessao(8, 8, "", ""):
		_falhar("Uma geração ou identidade de refresh inválida foi aceita.")
		return

	if not ValidacaoSessao.validar_usuario_renovacao({"users":[{"localId":"uid-original","disabled":false}]}, "uid-original"):
		_falhar("A conta correta e ativa foi recusada na revalidação do servidor.")
		return
	for resposta_usuario_invalida in [null, {}, {"users":[]}, {"users":[{}]}, {"users":[{"localId":"uid-outro","disabled":false}]}, {"users":[{"localId":"uid-original","disabled":true}]}]:
		if ValidacaoSessao.validar_usuario_renovacao(resposta_usuario_invalida, "uid-original"):
			_falhar("Uma conta ausente, diferente ou desativada foi aceita na revalidação.")
			return
	print("TESTE SESSÃO MULTIPLAYER: callbacks antigos, consumo único e identidade após await validados.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE SESSÃO MULTIPLAYER: " + mensagem)
	quit(1)
