extends SceneTree
## Integra o ator 2D real ao terreno regional: o streaming deve acompanhar
## deslocamentos do personagem sem alterar sua posição autoritativa.

const PILOTO = preload("res://scenes/prototipo_clareira_25d.tscn")
const PONTE = preload("res://scripts/ponte_coordenadas_25d.gd")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var piloto := PILOTO.instantiate()
	root.add_child(piloto)
	await process_frame
	await process_frame

	var ator := Node2D.new()
	ator.name = "AtorAutoritativoStreamingTeste"
	ator.global_position = Vector2(1190.0, 1520.0)
	root.add_child(ator)
	if not piloto.conectar_ator_jogador_2d(ator):
		_falhar("Não foi possível conectar o ator autoritativo.", piloto, ator)
		return

	var terreno_piloto := piloto.get_node_or_null("Terreno") as MeshInstance3D
	var colisao_piloto := piloto.get_node_or_null("ColisaoTerreno/CollisionShape3D") as CollisionShape3D
	if terreno_piloto == null or colisao_piloto == null or not terreno_piloto.visible or colisao_piloto.disabled:
		_falhar("O cenário piloto precisa iniciar com terreno visual e colisão próprios ativos.", piloto, ator)
		return
	if not piloto.has_method("obter_quantidade_visuais_paisagem_piloto_visiveis"):
		_falhar("O piloto precisa permitir verificar a visibilidade da paisagem estática.", piloto, ator)
		return
	if int(piloto.call("obter_quantidade_visuais_paisagem_piloto_visiveis")) <= 0:
		_falhar("O piloto isolado precisa iniciar com vegetação e cenário visíveis.", piloto, ator)
		return

	if not piloto.ativar_mapa_regional_25d(true):
		_falhar("O terreno regional não foi ativado.", piloto, ator)
		return
	await process_frame
	await process_frame
	await physics_frame

	if terreno_piloto.visible or not colisao_piloto.disabled:
		_falhar("Ao ativar o streaming, o piso e o HeightMap antigos precisam ser desligados.", piloto, ator)
		return
	if int(piloto.call("obter_quantidade_visuais_paisagem_piloto_visiveis")) != 0:
		_falhar("A paisagem estática do piloto precisa ceder lugar à vegetação regional, sem duplicar árvores, pedras ou água.", piloto, ator)
		return
	var camera_regional := piloto.get_node_or_null("Camera3D") as Camera3D
	var avatar_regional := piloto.get_node_or_null("Personagem_2_5D/AvatarPixelado_3D") as Sprite3D
	if camera_regional == null or not camera_regional.current or avatar_regional == null or not avatar_regional.visible:
		_falhar("A troca para a paisagem regional não pode esconder câmera nem avatar.", piloto, ator)
		return

	var gerenciador := piloto.get_node_or_null("GerenciadorRegioesTerreno25D")
	if not is_instance_valid(gerenciador):
		_falhar("A apresentação não criou o gerenciador regional.", piloto, ator)
		return
	var regioes: Dictionary = gerenciador.get("_regioes_carregadas")
	if regioes.size() != 9:
		_falhar("A janela inicial não carregou as nove regiões esperadas.", piloto, ator)
		return

	var posicao_inicial := ator.global_position
	var chave_inicial := _chave_regiao(gerenciador, posicao_inicial)
	if not regioes.has(chave_inicial):
		_falhar("A região do personagem não foi carregada.", piloto, ator)
		return
	var regiao_inicial := regioes[chave_inicial] as Node3D
	var colisao_regional := regiao_inicial.get_node_or_null("ColisaoTerreno25D/FormaTerrenoRegional") as CollisionShape3D
	if colisao_regional == null or colisao_regional.disabled:
		_falhar("A colisão do terreno regional precisa continuar ativa enquanto o HeightMap do piloto está desligado.", piloto, ator)
		return

	# 520 pixels equivalem a mais de uma região no eixo X e forçam
	# a atualização real do streaming após o personagem cruzar a fronteira.
	ator.global_position += Vector2(520.0, 0.0)
	await process_frame
	await process_frame
	await process_frame

	regioes = gerenciador.get("_regioes_carregadas")
	var chave_nova := _chave_regiao(gerenciador, ator.global_position)
	if regioes.size() != 9 or not regioes.has(chave_nova):
		_falhar("O streaming não acompanhou o personagem após cruzar a fronteira.", piloto, ator)
		return
	if piloto.obter_posicao_mundo_2d_do_avatar().distance_to(ator.global_position) > 0.001:
		_falhar("A integração alterou ou perdeu a posição 2D autoritativa.", piloto, ator)
		return
	if ator.global_position == posicao_inicial:
		_falhar("O ator de teste não percorreu a distância prevista.", piloto, ator)
		return

	if not piloto.ativar_mapa_regional_25d(false):
		_falhar("Não foi possível encerrar o streaming regional.", piloto, ator)
		return
	await process_frame
	await physics_frame
	if not terreno_piloto.visible or colisao_piloto.disabled:
		_falhar("Ao desativar o streaming, o terreno e a colisão originais precisam ser restaurados.", piloto, ator)
		return
	if int(piloto.call("obter_quantidade_visuais_paisagem_piloto_visiveis")) <= 0:
		_falhar("Ao desativar o streaming, a paisagem de referência do piloto precisa ser restaurada.", piloto, ator)
		return

	ator.queue_free()
	piloto.queue_free()
	await process_frame
	print("OK: streaming regional alterna sem colisões duplicadas, mantém nove regiões e preserva a posição 2D autoritativa.")
	quit(0)


func _chave_regiao(gerenciador: Node, posicao: Vector2) -> Vector2i:
	var origem: Vector2 = gerenciador.get("origem_mundo_2d")
	var pixels_por_unidade: float = float(gerenciador.get("pixels_por_unidade"))
	var tamanho_regiao: float = float(gerenciador.get("tamanho_regiao_3d"))
	var local: Vector3 = PONTE.mundo_2d_para_local_3d(posicao, origem, pixels_por_unidade)
	return Vector2i(
		floori(local.x / tamanho_regiao),
		floori(local.z / tamanho_regiao)
	)


func _falhar(mensagem: String, piloto: Node, ator: Node) -> void:
	push_error("TESTE STREAMING + ATOR 2.5D: " + mensagem)
	if is_instance_valid(piloto):
		piloto.queue_free()
	if is_instance_valid(ator):
		ator.queue_free()
	quit(1)
