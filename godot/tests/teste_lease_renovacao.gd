extends SceneTree

var _renovacao_finalizada := false

func _initialize() -> void:
	_testar_permissao_renovacao()
	call_deferred("_executar")

func _testar_permissao_renovacao() -> void:
	var rede = load("res://scripts/rede_multiplayer.gd")
	if not rede.renovacao_lease_permitida(false, false, false):
		push_error("FALHA: a renovação normal da lease foi bloqueada.")
		quit(1)
		return
	if rede.renovacao_lease_permitida(false, false, true):
		push_error("FALHA: foi permitida uma segunda renovação concorrente.")
		quit(1)
		return
	if not rede.renovacao_lease_permitida(true, true, false):
		push_error("FALHA: a lease deixou de renovar durante o flush final.")
		quit(1)
		return
	if rede.renovacao_lease_permitida(true, false, false):
		push_error("FALHA: a renovação foi permitida depois do encerramento do flush.")
		quit(1)
		return

func _executar() -> void:
	var script_servidor = load("res://tests/servidor_dedicado_teste_node.gd")
	if script_servidor == null:
		push_error("FALHA: não foi possível carregar o nó de teste.")
		quit(1)
		return

	var servidor = script_servidor.new()
	root.add_child(servidor)
	servidor._renovacao_em_andamento = true
	_concluir_renovacao(servidor)

	await servidor._aguardar_renovacao_lease()

	if servidor._renovacao_em_andamento or not _renovacao_finalizada:
		push_error("FALHA: a espera terminou antes da renovação.")
		quit(1)
		return

	servidor.queue_free()
	print("TESTE LEASE APROVADO: espera concluída após a renovação.")
	quit(0)

func _concluir_renovacao(servidor) -> void:
	await process_frame
	servidor._renovacao_em_andamento = false
	_renovacao_finalizada = true
