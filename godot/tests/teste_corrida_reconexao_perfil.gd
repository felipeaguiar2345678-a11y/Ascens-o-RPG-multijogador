extends SceneTree

class RedeTeste:
	extends "res://scripts/rede_multiplayer.gd"

	var falhas_capturadas: Array = []

	func _ready() -> void:
		pass

	func encerrar_servidor_por_falha_persistencia_global(mensagem: String) -> void:
		falhas_capturadas.append(mensagem)


class PerfilFalso:
	extends RefCounted

	var perfil: Dictionary = {}

	func exportar_perfil_persistente(uid: String) -> Dictionary:
		return {"versao": 1, "uid": uid, "perfil": perfil.duplicate(true)}

	func importar_perfil_persistente(uid: String, payload: Variant) -> bool:
		if not (payload is Dictionary):
			return false
		if str(payload.get("uid", "")) != uid:
			return false
		perfil = payload.get("perfil", {}).duplicate(true)
		return true

	func carregar_ou_criar(uid: String) -> Dictionary:
		return perfil.duplicate(true)


class RemotoFalso:
	extends Node

	var lease_ativa := true
	var primeira_gravacao_iniciada := false
	var liberar_primeira_gravacao := false
	var chamadas_gravacao := 0
	var chamadas_leitura := 0
	var revisao := 1
	var payload: Dictionary = {}

	func salvar_documento(_chave: String, snapshot: Dictionary, revisao_esperada: int) -> Dictionary:
		chamadas_gravacao += 1

		if chamadas_gravacao == 1:
			primeira_gravacao_iniciada = true
			while not liberar_primeira_gravacao:
				await get_tree().process_frame

		if revisao_esperada != revisao:
			return {"ok": false, "erro": "conflito de revisão no teste"}

		payload = snapshot.duplicate(true)
		revisao += 1
		return {"ok": true, "revisao": revisao}

	func carregar_documento(_chave: String) -> Dictionary:
		chamadas_leitura += 1
		return {
			"ok": true,
			"revisao": revisao,
			"payload": payload.duplicate(true)
		}


var _rede: Node
var _uid := "teste_corrida_reconexao"
var _resultado_sync := false
var _resultado_carga := false
var _sync_finalizada := false
var _carga_finalizada := false


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	_rede = RedeTeste.new()
	root.add_child(_rede)

	var remoto := RemotoFalso.new()
	root.add_child(remoto)

	var perfil := PerfilFalso.new()
	perfil.perfil = {
		"uid": _uid,
		"xp": 10,
		"revisaoServidor": 1
	}

	_rede._repositorio_perfis = perfil
	_rede._repositorio_mundo_remoto = remoto
	_rede._revisoes_perfil_remotas[_uid] = 1
	_rede._perfis_globais_pendentes[_uid] = true

	call_deferred("_executar_sync", _rede, _uid)

	var espera := 0
	while not remoto.primeira_gravacao_iniciada and espera < 120:
		espera += 1
		await process_frame

	if not remoto.primeira_gravacao_iniciada:
		_falhar("A primeira gravação remota não começou.")
		return

	# Simula uma alteração local enquanto o primeiro HTTP ainda está pendente.
	perfil.perfil["xp"] = 77
	perfil.perfil["revisaoServidor"] = 2
	_rede._perfis_globais_pendentes[_uid] = true

	call_deferred("_executar_carga", _rede, _uid)

	# A carga não pode consultar D1 enquanto a gravação anterior está aberta.
	for i in range(5):
		await process_frame

	if remoto.chamadas_leitura != 0:
		_falhar("A reconexão leu o perfil remoto antes de drenar a gravação pendente.")
		return

	remoto.liberar_primeira_gravacao = true

	espera = 0
	while (not _sync_finalizada or not _carga_finalizada) and espera < 300:
		espera += 1
		await process_frame

	if not _sync_finalizada or not _carga_finalizada:
		_falhar("Tempo limite aguardando sincronização e carga.")
		return

	if not _resultado_sync or not _resultado_carga:
		_falhar("A sincronização ou a carga do perfil falhou.")
		return

	if remoto.chamadas_gravacao != 2:
		_falhar("A sincronização não repetiu a gravação para salvar a versão mais recente.")
		return

	if remoto.chamadas_leitura != 1:
		_falhar("Quantidade inesperada de leituras remotas.")
		return

	if int(remoto.payload.get("perfil", {}).get("xp", -1)) != 77:
		_falhar("O documento remoto não recebeu a versão atualizada do perfil.")
		return

	if int(perfil.perfil.get("xp", -1)) != 77:
		_falhar("A carga sobrescreveu o perfil local com uma versão antiga.")
		return

	if not _rede.falhas_capturadas.is_empty():
		_falhar("O fluxo acionou tratamento de falha: " + str(_rede.falhas_capturadas))
		return

	print("TESTE CORRIDA DE RECONEXÃO: gravação pendente drenada, versão recente persistida e carga remota segura.")
	_rede.queue_free()
	remoto.queue_free()
	quit(0)


func _executar_sync(rede: Node, uid: String) -> void:
	_resultado_sync = await rede._sincronizar_perfil_global(uid)
	_sync_finalizada = true


func _executar_carga(rede: Node, uid: String) -> void:
	_resultado_carga = await rede._carregar_perfil_global(uid)
	_carga_finalizada = true


func _falhar(mensagem: String) -> void:
	push_error("TESTE CORRIDA DE RECONEXÃO: " + mensagem)
	if is_instance_valid(_rede):
		_rede.queue_free()
	quit(1)
