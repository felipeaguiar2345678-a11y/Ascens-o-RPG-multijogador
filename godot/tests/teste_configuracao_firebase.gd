extends SceneTree
## Verifica a configuração Firebase sem depender de credenciais reais ou rede.

const Rede = preload("res://scripts/rede_multiplayer.gd")

func _initialize() -> void:
	var ausente := Rede.validar_configuracao_firebase({})
	if bool(ausente.get("ok", false)):
		_falhar("A configuração aceitou apiKey ausente.")
		return

	var exemplo := Rede.validar_configuracao_firebase({"apiKey": "COLE_A_CHAVE_WEB_DO_SEU_PROJETO_FIREBASE_AQUI"})
	if bool(exemplo.get("ok", false)):
		_falhar("A configuração aceitou a chave de exemplo.")
		return

	var tipo_invalido := Rede.validar_configuracao_firebase(["apiKey", "valor"])
	if bool(tipo_invalido.get("ok", false)):
		_falhar("A configuração aceitou JSON que não é um objeto.")
		return

	var chave_com_espaco := Rede.validar_configuracao_firebase({"apiKey": "AIzaSyDUMMY KEY FOR TEST"})
	if bool(chave_com_espaco.get("ok", false)):
		_falhar("A configuração aceitou uma chave com espaço.")
		return

	var chave_valida := Rede.validar_configuracao_firebase({"apiKey": "AIzaSyDUMMY_TEST_KEY_1234567890"})
	if not bool(chave_valida.get("ok", false)) or str(chave_valida.get("apiKey", "")) != "AIzaSyDUMMY_TEST_KEY_1234567890":
		_falhar("A configuração recusou uma chave de teste válida.")
		return

	var chave_ambiente := Rede.resolver_chave_firebase("AIzaSyDUMMY_ENV_KEY_1234567890", {})
	if not bool(chave_ambiente.get("ok", false)) or str(chave_ambiente.get("apiKey", "")) != "AIzaSyDUMMY_ENV_KEY_1234567890":
		_falhar("A configuração recusou uma chave Firebase válida por variável de ambiente.")
		return

	var ambiente_tem_precedencia := Rede.resolver_chave_firebase(
		"AIzaSyDUMMY_ENV_KEY_1234567890",
		{"apiKey": "AIzaSyDUMMY_FILE_KEY_1234567890"}
	)
	if str(ambiente_tem_precedencia.get("apiKey", "")) != "AIzaSyDUMMY_ENV_KEY_1234567890":
		_falhar("A configuração local sobrescreveu indevidamente a variável de ambiente.")
		return

	var ambiente_invalido := Rede.resolver_chave_firebase("COLE_A_CHAVE_WEB_AQUI", {})
	if bool(ambiente_invalido.get("ok", false)):
		_falhar("A configuração aceitou uma chave de ambiente ainda não configurada.")
		return

	var fallback_arquivo := Rede.resolver_chave_firebase("", {"apiKey": "AIzaSyDUMMY_FILE_KEY_1234567890"})
	if not bool(fallback_arquivo.get("ok", false)) or str(fallback_arquivo.get("apiKey", "")) != "AIzaSyDUMMY_FILE_KEY_1234567890":
		_falhar("A configuração local deixou de funcionar como fallback.")
		return

	var resposta_valida := Rede.validar_usuario_firebase_lookup({"users": [{"localId": "uid-teste-123", "email": "teste@example.com"}]})
	if not bool(resposta_valida.get("ok", false)) or str(resposta_valida.get("uid", "")) != "uid-teste-123":
		_falhar("A resposta válida accounts:lookup não extraiu o UID.")
		return
	if str(resposta_valida.get("email", "")) != "teste@example.com":
		_falhar("O e-mail da resposta accounts:lookup não foi preservado.")
		return

	var resposta_sem_usuarios := Rede.validar_usuario_firebase_lookup({"users": []})
	if bool(resposta_sem_usuarios.get("ok", false)):
		_falhar("A resposta accounts:lookup sem usuários foi aceita.")
		return

	var resposta_sem_uid := Rede.validar_usuario_firebase_lookup({"users": [{"email": "teste@example.com"}]})
	if bool(resposta_sem_uid.get("ok", false)):
		_falhar("A resposta accounts:lookup sem localId foi aceita.")
		return

	var resposta_uid_vazio := Rede.validar_usuario_firebase_lookup({"users": [{"localId": "   "}]})
	if bool(resposta_uid_vazio.get("ok", false)):
		_falhar("A resposta accounts:lookup com localId vazio após normalização foi aceita.")
		return

	var resposta_users_tipo_invalido := Rede.validar_usuario_firebase_lookup({"users": {"localId": "uid-teste"}})
	if bool(resposta_users_tipo_invalido.get("ok", false)):
		_falhar("A resposta accounts:lookup com users fora de um array foi aceita.")
		return

	var conta_desativada := Rede.validar_usuario_firebase_lookup({"users": [{"localId": "uid-desativado", "disabled": true}]})
	if bool(conta_desativada.get("ok", false)):
		_falhar("A conta Firebase desativada foi aceita.")
		return

	var resposta_invalida := Rede.validar_usuario_firebase_lookup(["users"])
	if bool(resposta_invalida.get("ok", false)):
		_falhar("Uma resposta accounts:lookup que não é objeto foi aceita.")
		return

	print("TESTE CONFIGURAÇÃO FIREBASE: chave, precedência de ambiente e resposta accounts:lookup foram aprovadas.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE CONFIGURAÇÃO FIREBASE: " + mensagem)
	quit(1)
