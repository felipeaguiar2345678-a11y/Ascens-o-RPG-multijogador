extends SceneTree
## Testa a cena terrestre 3D como fatia física independente da ponte 2D.

const CENA_MUNDO: PackedScene = preload("res://scenes/mundo_terrestre_25d.tscn")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var mundo := CENA_MUNDO.instantiate() as Node3D
	if mundo == null:
		_falhar("A cena terrestre não possui raiz Node3D.")
		return
	root.add_child(mundo)
	await process_frame
	await physics_frame
	var jogador := mundo.get_node_or_null("Jogador3D") as CharacterBody3D
	var terreno := mundo.get_node_or_null("GerenciadorRegioesTerreno25D")
	if jogador == null or terreno == null:
		_falhar("A cena não iniciou o ator 3D e o gerenciador de terreno.")
		return
	if not terreno.has_method("atualizar_regioes_3d"):
		_falhar("O terreno não expõe streaming nativo por Vector3.")
		return
	if int(terreno.call("obter_quantidade_regioes_carregadas")) != 9:
		_falhar("O primeiro carregamento não criou as nove regiões ao redor do ator.")
		return
	var regioes_carregadas: Dictionary = terreno.get("_regioes_carregadas")
	for chave in regioes_carregadas.keys():
		var regiao: Node3D = regioes_carregadas[chave]
		if regiao.get_node_or_null("ColisaoTerreno25D") == null:
			_falhar("Uma região carregada não possui colisão física.")
			return
	if jogador.get_node_or_null("ColisaoCorpo25D") == null:
		_falhar("O personagem 3D não possui cápsula física.")
		return
	if not (mundo.get_node_or_null("Camera3D") as Camera3D).current:
		_falhar("A câmera 3D não foi ativada.")
		return
	terreno.call("atualizar_regioes_3d", Vector3(24.1, 0.0, 0.0))
	var ultima_regiao: Vector2i = terreno.get("_ultima_regiao_jogador")
	if ultima_regiao != Vector2i(1, 0):
		_falhar("O streaming não acompanhou o ator ao cruzar uma fronteira 3D.")
		return
	if int(terreno.call("obter_quantidade_regioes_carregadas")) != 9:
		_falhar("O streaming deixou de manter nove regiões após a travessia.")
		return
	mundo.queue_free()
	print("OK: cena terrestre 3D, ator físico, colisões regionais, câmera e streaming nativo por Vector3.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE MUNDO TERRESTRE 2.5D: " + mensagem)
	quit(1)
