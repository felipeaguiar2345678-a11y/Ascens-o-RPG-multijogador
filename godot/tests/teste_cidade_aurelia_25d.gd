extends SceneTree

const GERENCIADOR = preload("res://scripts/gerenciador_regioes_terreno_25d.gd")

func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var gerenciador := GERENCIADOR.new() as Node3D
	gerenciador.raio_regioes = 0
	gerenciador.subdivisoes = 4
	root.add_child(gerenciador)
	await process_frame
	gerenciador.atualizar_regioes(Vector2(1260.0, 1010.0))
	await process_frame

	var cidade := gerenciador.get_node_or_null("Regiao_0_-1/Capital_Aurelia") as Node3D
	if not is_instance_valid(cidade):
		_falhar("Aurélia não foi instanciada na região 3D que contém seu centro.")
		gerenciador.queue_free()
		return
	var estabelecimentos := cidade.get_node_or_null("Estabelecimentos")
	if not is_instance_valid(estabelecimentos) or estabelecimentos.get_child_count() != 8:
		_falhar("A capital precisa carregar os oito estabelecimentos físicos.")
		gerenciador.queue_free()
		return
	var ids := {}
	for estabelecimento in estabelecimentos.get_children():
		var id := str(estabelecimento.get_meta("estabelecimento_id", ""))
		if id.is_empty() or ids.has(id):
			_falhar("Estabelecimento sem ID estável ou com ID duplicado.")
			gerenciador.queue_free()
			return
		ids[id] = true
		var porta := estabelecimento.get_node_or_null("Porta") as MeshInstance3D
		if not is_instance_valid(porta) or str(porta.get_meta("estabelecimento_id", "")) != id:
			_falhar("A fachada %s não possui porta vinculada ao próprio ID." % id)
			gerenciador.queue_free()
			return
		var area_entrada := estabelecimento.get_node_or_null("AreaEntrada") as Area3D
		if not is_instance_valid(area_entrada) or str(area_entrada.get_meta("estabelecimento_id", "")) != id or str(area_entrada.get_meta("tipo_interacao", "")) != "entrar_estabelecimento":
			_falhar("A porta %s não possui área de entrada identificada." % id)
			gerenciador.queue_free()
			return
		if estabelecimento.get_node_or_null("Fachada") != null:
			_falhar("A fachada %s ainda usa uma parede única que bloquearia o vão da porta." % id)
			gerenciador.queue_free()
			return
	if not ids.has("aurelia_ferraria") or not ids.has("aurelia_biblioteca") or not ids.has("aurelia_estalagem"):
		_falhar("Os estabelecimentos essenciais não foram encontrados.")
		gerenciador.queue_free()
		return

	gerenciador.atualizar_regioes(Vector2(900.0, 1320.0))
	await process_frame
	if is_instance_valid(gerenciador.get_node_or_null("Regiao_0_-1/Capital_Aurelia")):
		_falhar("A capital deve ser descarregada quando sua região sai do raio de streaming.")
		gerenciador.queue_free()
		return

	gerenciador.queue_free()
	print("OK: Aurélia 2.5D carrega sob demanda com oito fachadas com vão de porta e áreas de entrada vinculadas por ID.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
