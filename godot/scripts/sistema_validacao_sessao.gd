extends RefCounted
## Protege callbacks assíncronos contra reutilização de identificadores de conexão.

static func consumir_se_corresponder(pendentes: Dictionary, peer_id: int, requisicao: Object) -> bool:
	if not pendentes.has(peer_id) or pendentes[peer_id] != requisicao:
		return false
	pendentes.erase(peer_id)
	return true

## Confirma que o peer ainda representa a mesma sessão autenticada após um await.
static func sessao_ativa(peer_id: int, uid: String, geracao: int, peers_conectados: PackedInt32Array, uids_por_peer: Dictionary, geracoes_por_peer: Dictionary) -> bool:
	return peer_id > 0 and not uid.is_empty() and geracao > 0 and peers_conectados.has(peer_id) and str(uids_por_peer.get(peer_id, "")) == uid and int(geracoes_por_peer.get(peer_id, -1)) == geracao

## Verifica propriedade da identidade sem depender do estado de transporte.
static func identidade_sessao_corresponde(peer_id: int, uid: String, geracao: int, uids_por_peer: Dictionary, geracoes_por_peer: Dictionary) -> bool:
	return peer_id > 0 and not uid.is_empty() and geracao > 0 and str(uids_por_peer.get(peer_id, "")) == uid and int(geracoes_por_peer.get(peer_id, -1)) == geracao

## Valida o retorno do endpoint Secure Token antes de substituir credenciais.
static func validar_resposta_refresh(dados: Variant, uid_esperado: String) -> Dictionary:
	if not (dados is Dictionary):
		return {}
	var id_token := str(dados.get("id_token", ""))
	var refresh_token := str(dados.get("refresh_token", ""))
	var uid := str(dados.get("user_id", ""))
	var duracao := int(str(dados.get("expires_in", "0")))
	if id_token.is_empty() or refresh_token.is_empty() or uid.is_empty() or duracao < 300:
		return {}
	if not uid_esperado.is_empty() and uid != uid_esperado:
		return {}
	return {"id_token": id_token, "refresh_token": refresh_token, "uid": uid, "duracao": duracao}

## Confirma que accounts:lookup retornou exatamente a conta vinculada à sessão.
static func validar_usuario_renovacao(dados: Variant, uid_esperado: String) -> bool:
	if not (dados is Dictionary) or uid_esperado.is_empty():
		return false
	var usuarios = dados.get("users", [])
	if not (usuarios is Array) or usuarios.is_empty() or not (usuarios[0] is Dictionary):
		return false
	var usuario: Dictionary = usuarios[0]
	return str(usuario.get("localId", "")) == uid_esperado and not bool(usuario.get("disabled", false))

## Aceita somente o callback da geração e da identidade que ainda estão ativas.
static func refresh_corresponde_sessao(geracao_requisicao: int, geracao_atual: int, uid_requisicao: String, uid_atual: String) -> bool:
	return geracao_requisicao > 0 and geracao_requisicao == geracao_atual and not uid_requisicao.is_empty() and uid_requisicao == uid_atual

## Exige também a identidade do HTTPRequest específico, evitando callbacks cruzados.
static func refresh_corresponde_requisicao(requisicao_callback: Object, requisicao_atual: Object, geracao_requisicao: int, geracao_atual: int, uid_requisicao: String, uid_atual: String) -> bool:
	return requisicao_callback != null and requisicao_atual != null and requisicao_callback == requisicao_atual and refresh_corresponde_sessao(geracao_requisicao, geracao_atual, uid_requisicao, uid_atual)
