extends Node

var _renovacao_finalizada := false

func _ready() -> void:
	call_deferred("_executar")

func _testar_permissao_renovacao() -> bool:
	var rede = load("res://scripts/rede_multiplayer.gd")
	if not rede.renovacao_lease_permitida(false, false, false):
		push_error("FALHA: a renovação normal da lease foi bloqueada.")
		return false
	if rede.renovacao_lease_permitida(false, false, true):
		push_error("FALHA: foi permitida uma segunda renovação concorrente.")
		return false
	if not rede.renovacao_lease_permitida(true, true, false):
		push_error("FALHA: a lease deixou de renovar durante o flush final.")
		return false
	if rede.renovacao_lease_permitida(true, true, true):
		push_error("FALHA: foi permitida renovação concorrente durante o flush final.")
		return false
	if rede.renovacao_lease_permitida(true, false, false):
		push_error("FALHA: a renovação foi permitida depois do encerramento do flush.")
		return false
	if not rede.servidor_aceita_operacoes(true, false):
		push_error("FALHA: o servidor ativo recusou operações normais.")
		return false
	if rede.servidor_aceita_operacoes(true, true):
		push_error("FALHA: o servidor aceitou operações mutáveis durante o encerramento.")
		return false
	return true

func _executar() -> void:
	if not _testar_permissao_renovacao():
		get_tree().quit(1)
		return

	var script_servidor = load("res://tests/servidor_dedicado_teste_node.gd")
	if script_servidor == null:
		push_error("FALHA: não foi possível carregar o nó de teste.")
		get_tree().quit(1)
		return

	var servidor = script_servidor.new()
	get_tree().root.add_child(servidor)
	servidor._renovacao_em_andamento = true
	_concluir_renovacao(servidor)

	await servidor._aguardar_renovacao_lease()

	if servidor._renovacao_em_andamento or not _renovacao_finalizada:
		push_error("FALHA: a espera terminou antes da renovação.")
		get_tree().quit(1)
		return

	servidor.queue_free()
	print("TESTE LEASE APROVADO: espera concluída após a renovação.")
	get_tree().quit(0)

func _concluir_renovacao(servidor) -> void:
	await get_tree().process_frame
	servidor._renovacao_em_andamento = false
	_renovacao_finalizada = true
