extends SceneTree

const Fauna3D = preload("res://scripts/3d/fauna_espacial_3d.gd")

func _initialize() -> void:
	_testar()


func _testar() -> void:
	var fauna = Fauna3D.new()
	root.add_child(fauna)

	var lista_criaturas := [{
		"id": "criatura_teste",
		"nome": "Lobo de teste",
		"posicaoMundo": {"x": 300.0, "y": 600.0},
		"comportamento": "vagando"
	}]
	var lista_grupos := [{
		"individuoId": "individuo_teste",
		"nome": "Lobo selvagem",
		"posicaoMundo": {"x": 900.0, "y": 1200.0},
		"lider": true
	}]
	fauna.substituir_lista("criatura", lista_criaturas)
	fauna.substituir_lista("grupo", lista_grupos)

	if fauna.quantidade() != 2 or fauna.quantidade("criatura") != 1 or fauna.quantidade("grupo") != 1:
		_falhar(fauna, "Snapshots iniciais não criaram âncoras separadas por tipo.")
		return

	var criatura: Node3D = fauna.obter_entidade("criatura", "criatura_teste")
	var individuo: Node3D = fauna.obter_entidade("grupo", "individuo_teste")
	if not is_instance_valid(criatura) or not is_instance_valid(individuo):
		_falhar(fauna, "Uma entidade do snapshot não foi encontrada pelo ID.")
		return
	if criatura.get_meta("dados", {}).get("nome", "") != "Lobo de teste":
		_falhar(fauna, "Os metadados públicos da criatura não foram preservados.")
		return
	if criatura.position.distance_to(Vector3(10.0, 0.0, 20.0)) > 0.01:
		_falhar(fauna, "A conversão de Vector2 para o plano XZ não respeitou a escala 30:1.")
		return

	fauna.aplicar_atualizacoes("criatura", [{
		"id": "criatura_teste",
		"posicaoMundo": {"x": 600.0, "y": 900.0},
		"comportamento": "cacando"
	}])
	fauna._process(1.0)
	if criatura.position.distance_to(Vector3(20.0, 0.0, 30.0)) > 0.05:
		_falhar(fauna, "A atualização de movimento não interpolou a âncora espacial.")
		return
	if criatura.get_meta("dados", {}).get("comportamento", "") != "cacando":
		_falhar(fauna, "O estado comportamental da atualização não foi preservado.")
		return

	fauna.aplicar_atualizacoes("grupo", [{
		"individuoId": "individuo_teste",
		"posicao": {"x": 1200.0, "y": 1500.0},
		"comportamento": "acompanhando_grupo",
		"lider": true,
		"identidadeVisual": {"auraLider": true}
	}])
	fauna._process(1.0)
	if individuo.position.distance_to(Vector3(40.0, 0.0, 50.0)) > 0.05:
		_falhar(fauna, "A atualização por individuoId não moveu o membro do grupo.")
		return
	var dados_individuo: Dictionary = individuo.get_meta("dados", {})
	if not bool(dados_individuo.get("lider", false)) or not bool(dados_individuo.get("identidadeVisual", {}).get("auraLider", false)):
		_falhar(fauna, "Os metadados de liderança do grupo não foram preservados.")
		return

	fauna.substituir_lista("criatura", [])
	if fauna.quantidade("criatura") != 0 or fauna.quantidade("grupo") != 1:
		_falhar(fauna, "A reconciliação removeu entidades de outro tipo ou manteve criatura ausente.")
		return

	# Simula a remoção de uma âncora por streaming e deixa o SceneTree liberar
	# o Node antes do próximo ciclo de atualização da fauna.
	individuo.queue_free()
	await process_frame
	if fauna.obter_entidade("grupo", "individuo_teste") != null:
		_falhar(fauna, "A consulta retornou uma âncora que já foi liberada.")
		return
	fauna._process(0.016)
	if fauna.quantidade("grupo") != 0:
		_falhar(fauna, "A fauna não limpou uma referência liberada no ciclo seguinte.")
		return

	print("TESTE DE FAUNA ESPACIAL 3D: aprovado.")
	fauna.queue_free()
	await process_frame
	quit(0)


func _falhar(fauna: Node, mensagem: String) -> void:
	push_error("TESTE DE FAUNA ESPACIAL 3D: " + mensagem)
	fauna.free()
	quit(1)
