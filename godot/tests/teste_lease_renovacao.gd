extends SceneTree

var _renovacao_finalizada := false

func _initialize() -> void:
	call_deferred("_executar")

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
