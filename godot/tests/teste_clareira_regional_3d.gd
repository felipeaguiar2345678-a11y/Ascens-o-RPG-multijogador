extends SceneTree

const CENA_CLAREIRA: PackedScene = preload("res://scenes/3d/regioes/clareira_inicial.tscn")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var regiao := CENA_CLAREIRA.instantiate() as Node3D
	if regiao == null:
		_falhar("A cena regional não instancia como Node3D.")
		return
	root.add_child(regiao)
	for _i in range(4):
		await process_frame

	if regiao.get_script() == null or not regiao.has_method("obter_id_regiao"):
		_falhar("O invólucro regional não carregou seu contrato.")
		return
	if regiao.call("obter_id_regiao") != "clareira_inicial":
		_falhar("O identificador da região não corresponde à Clareira Inicial.")
		return

	var conteudo := regiao.get_node_or_null("ConteudoRegiao") as Node3D
	if conteudo == null:
		_falhar("O conteúdo 3D da Clareira não foi instanciado.")
		return
	var jogador := regiao.call("obter_jogador") as CharacterBody3D
	if jogador == null:
		_falhar("A região não vinculou o jogador 3D.")
		return
	if str(jogador.get("regiao_atual")) != "clareira_inicial":
		_falhar("O jogador não recebeu o ID autoritativo da região.")
		return

	var camera := jogador.get_node_or_null("CameraRig/Camera3D") as Camera3D
	if camera == null or not camera.current:
		_falhar("A câmera do jogador não está ativa.")
		return
	if camera.projection != Camera3D.PROJECTION_PERSPECTIVE:
		_falhar("A câmera da Clareira precisa usar perspectiva, nunca ortográfica.")
		return

	var terreno := conteudo.get_node_or_null("TerrenoNatural3D") as Node3D
	var colisao := conteudo.get_node_or_null("ColisaoTerreno") as Node3D
	if terreno == null or colisao == null:
		_falhar("A região não criou os containers de terreno e colisão.")
		return
	if terreno.get_child_count() != 9 or colisao.get_child_count() != 9:
		_falhar("O streaming inicial deve manter nove chunks visuais e nove colisores.")
		return

	print("TESTE CLAREIRA REGIONAL 3D: cena, ID, jogador, câmera em perspectiva e nove chunks com colisão verificados.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE CLAREIRA REGIONAL 3D: " + mensagem)
	quit(1)
