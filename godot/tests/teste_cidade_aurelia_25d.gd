extends SceneTree

const GERENCIADOR = preload("res://scripts/gerenciador_regioes_terreno_25d.gd")
const CIDADE_AURELIA = preload("res://scripts/cidade_aurelia_25d.gd")
const COORDENADAS = preload("res://scripts/ponte_coordenadas_25d.gd")

func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var gerenciador := GERENCIADOR.new() as Node3D
	gerenciador.raio_regioes = 0
	gerenciador.subdivisoes = 4
	root.add_child(gerenciador)
	await process_frame
	gerenciador.atualizar_regioes(CIDADE_AURELIA.CENTRO_MUNDO_2D)
	await process_frame
	var centro_local := COORDENADAS.mundo_2d_para_local_3d(CIDADE_AURELIA.CENTRO_MUNDO_2D, gerenciador.origem_mundo_2d, gerenciador.pixels_por_unidade)
	var chave_cidade := Vector2i(floori(centro_local.x / gerenciador.tamanho_regiao_3d), floori(centro_local.z / gerenciador.tamanho_regiao_3d))
	var caminho_cidade := "Regiao_%d_%d/Capital_Aurelia" % [chave_cidade.x, chave_cidade.y]
	var cidade := gerenciador.get_node_or_null(caminho_cidade) as Node3D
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

	var portao := cidade.get_node_or_null("Portao_Principal") as Node3D
	if not is_instance_valid(portao) or portao.get_node_or_null("Viga_Arco") == null or portao.get_node_or_null("FolhaAberta_Esquerda") == null or portao.get_node_or_null("FolhaAberta_Direita") == null:
		_falhar("Aurélia precisa ter um portão principal monumental com as duas folhas abertas.")
		gerenciador.queue_free()
		return
	var rua_portao := cidade.get_node_or_null("Rua_Entrada_Praca") as Node3D
	if not is_instance_valid(rua_portao) or rua_portao.get_child_count() != 6:
		_falhar("A entrada precisa se conectar à praça por pavimentação contínua.")
		gerenciador.queue_free()
		return
	var fonte := cidade.get_node_or_null("Fonte_Praca_Central") as Node3D
	if not is_instance_valid(fonte) or fonte.get_child_count() < 3:
		_falhar("A praça central precisa de um marco arquitetônico próprio.")
		gerenciador.queue_free()
		return

	gerenciador.atualizar_regioes(Vector2(900.0, 1320.0))
	await process_frame
	if is_instance_valid(gerenciador.get_node_or_null(caminho_cidade)):
		_falhar("A capital deve ser descarregada quando sua região sai do raio de streaming.")
		gerenciador.queue_free()
		return

	gerenciador.queue_free()
	print("OK: Aurélia 2.5D carrega sob demanda com oito estabelecimentos, portão principal, rua de entrada e praça central.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
