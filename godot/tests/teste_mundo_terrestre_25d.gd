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
	if not jogador.has_method("definir_posicao_autoritativa_3d") or not jogador.has_method("criar_snapshot_espacial_3d") or not jogador.has_method("aplicar_snapshot_espacial_3d"):
		_falhar("O controlador não oferece a API espacial nativa para sincronização 3D.")
		return
	if not jogador.has_method("configurar_por_perfil") or not jogador.has_method("definir_camera_movimento"):
		_falhar("O personagem 3D não integra atributos do perfil e direção relativa à câmera.")
		return
	if not jogador.has_signal("interacao_solicitada") or mundo.get_node_or_null("GerenciadorInteracoes3D") == null:
		_falhar("A cena não conectou o personagem ao gerenciador espacial de interações.")
		return
	if not mundo.has_signal("snapshot_jogador_3d_pronto") or not mundo.has_signal("jogador_remoto_atualizado_3d"):
		_falhar("O mundo não publica os canais de snapshots multiplayer 3D.")
		return
	# A cena deve funcionar sem autoload no teste isolado; a configuração do
	# projeto ainda precisa declarar a rede e preservar os dois canais.
	var autoload_rede := str(ProjectSettings.get_setting("autoload/RedeMultiplayer", ""))
	if autoload_rede != "*res://scripts/rede_multiplayer.gd":
		_falhar("O autoload multiplayer do projeto não está configurado.")
		return
	var script_rede := FileAccess.get_file_as_string("res://scripts/rede_multiplayer.gd")
	if not script_rede.contains("enviar_snapshot_posicao_3d") or not script_rede.contains("jogador_atualizou_posicao_3d"):
		_falhar("A camada multiplayer não declara o novo canal espacial 3D.")
		return
	if not script_rede.contains("enviar_posicao_jogador"):
		_falhar("A compatibilidade com o movimento legado foi removida antes da migração completa.")
		return
	var posicao_teste := Vector3(3.25, 2.75, -4.5)
	if not bool(jogador.call("definir_posicao_autoritativa_3d", posicao_teste)):
		_falhar("O controlador rejeitou uma posição 3D válida.")
		return
	jogador.velocity = Vector3(1.0, 0.0, -2.0)
	var snapshot: Dictionary = jogador.call("criar_snapshot_espacial_3d")
	if int(snapshot.get("coordVersion", -1)) != 3:
		_falhar("O controlador não produziu snapshot espacial versão 3.")
		return
	if not bool(jogador.call("aplicar_snapshot_espacial_3d", snapshot)):
		_falhar("O controlador não conseguiu reaplicar o próprio snapshot 3D.")
		return
	if jogador.global_position.distance_to(posicao_teste) > 0.0001:
		_falhar("O ciclo de sincronização alterou a posição tridimensional.")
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
