extends SceneTree

const CATALOGO = preload("res://scripts/sistema_estabelecimentos_aurelia.gd")
const APRESENTACAO = preload("res://scripts/apresentacao_interior_estabelecimento.gd")
const AVATAR = preload("res://scripts/avatar_personagem.gd")
const REGISTRO = preload("res://scripts/registro_entidades_visuais_25d.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	for id in CATALOGO.listar_ids():
		var jogador := CharacterBody2D.new()
		jogador.name = "JogadorTeste_" + id
		var camera := Camera2D.new()
		camera.name = "Camera2D"
		jogador.add_child(camera)
		var avatar_original := AVATAR.new() as Node2D
		avatar_original.name = "AvatarPersonagem"
		avatar_original.call("configurar", {"racaId": "humano", "sexo": "masculino", "aparenciaId": "cabelo_curto"})
		jogador.add_child(avatar_original)
		root.add_child(jogador)
		var apresentacao := APRESENTACAO.new() as CanvasLayer
		root.add_child(apresentacao)
		var registro_visual := REGISTRO.new()
		apresentacao.call("definir_registro_entidades_visuais", registro_visual)
		if not bool(apresentacao.call("configurar", id, jogador)):
			_falhar("Não foi possível montar a apresentação do interior: " + id)
			return
		if avatar_original.get_parent() != jogador or avatar_original.visible or not jogador.visible:
			_falhar("O interior alterou o parent do avatar ou ocultou o ator inteiro: " + id)
			return
		if apresentacao.get("avatar_local") == avatar_original:
			_falhar("O protagonista não recebeu proxy visual independente: " + id)
			return
		var avatar := apresentacao.get("avatar_npc") as Node2D
		var nome := apresentacao.get_node_or_null("AtoresProjetados/NomeNPC") as Label
		var perfil: Dictionary = APRESENTACAO.obter_perfil_visual_npc(id)
		if not is_instance_valid(avatar) or not is_instance_valid(nome):
			_falhar("NPC não foi instanciado e rotulado no interior: " + id)
			return
		if str(avatar.get("raca_id")) != str(perfil.get("racaId")) or str(avatar.get("sexo")) != str(perfil.get("sexo")) or str(avatar.get("aparencia_id")) != str(perfil.get("aparenciaId")):
			_falhar("Avatar visível não recebeu a identidade visual de " + id)
			return
		if nome.text.is_empty():
			_falhar("NPC sem nome visível no interior: " + id)
			return

		# Snapshots de rede não podem recriar o avatar nem zerar sua animação.
		var perfil_remoto := {"racaId": "anao", "sexo": "feminino", "aparenciaId": "trancas_ruivo", "nome": "Viajante"}
		var ator_remoto_autoritativo := Node2D.new()
		root.add_child(ator_remoto_autoritativo)
		apresentacao.call("atualizar_snapshot", [{
			"peer_id": 4242,
			"ator_autoritativo": ator_remoto_autoritativo,
			"perfil_visual": perfil_remoto,
			"posicao_local": Vector2(72.0, 96.0)
		}])
		var remoto := apresentacao.get("avatares_remotos").get(4242) as Node2D
		if not is_instance_valid(remoto):
			_falhar("O snapshot não criou a representação do jogador remoto: " + id)
			return
		if registro_visual.obter_origem("jogador:4242") != ator_remoto_autoritativo:
			_falhar("O registro visual apontou para o proxy, não para o ator remoto autoritativo: " + id)
			return
		remoto.set("_tempo_animacao", 4.25)
		apresentacao.call("atualizar_snapshot", [{
			"peer_id": 4242,
			"ator_autoritativo": ator_remoto_autoritativo,
			"perfil_visual": perfil_remoto.duplicate(true),
			"posicao_local": Vector2(72.0, 96.0)
		}])
		if apresentacao.get("avatares_remotos").get(4242) != remoto or absf(float(remoto.get("_tempo_animacao")) - 4.25) > 0.001:
			_falhar("Snapshot repetido recriou ou reiniciou a animação do jogador remoto: " + id)
			return
		apresentacao.call("atualizar_snapshot", [{
			"peer_id": 4242,
			"ator_autoritativo": ator_remoto_autoritativo,
			"perfil_visual": perfil_remoto,
			"posicao_local": Vector2(108.0, 96.0)
		}])
		if float(remoto.get("_intensidade_movimento")) <= 0.0:
			_falhar("O deslocamento remoto não ativou a animação locomotora: " + id)
			return
		var perfil_atualizado := perfil_remoto.duplicate(true)
		perfil_atualizado["racaId"] = "elfo"
		apresentacao.call("atualizar_snapshot", [{
			"peer_id": 4242,
			"ator_autoritativo": ator_remoto_autoritativo,
			"perfil_visual": perfil_atualizado,
			"posicao_local": Vector2(108.0, 96.0)
		}])
		if apresentacao.get("avatares_remotos").get(4242) != remoto or str(remoto.get("raca_id")) != "elfo":
			_falhar("A atualização de aparência substituiu o ator ou ignorou o novo perfil: " + id)
			return
		apresentacao.call("atualizar_snapshot", [])
		if apresentacao.get("avatares_remotos").has(4242) or apresentacao.get("posicoes_remotas_interior").has(4242):
			_falhar("A saída do jogador remoto deixou estado visual órfão: " + id)
			return
		if not registro_visual.obter_registro("jogador:4242").is_empty():
			_falhar("A remoção do peer não limpou o registro visual: " + id)
			return

		apresentacao.call("desmontar")
		ator_remoto_autoritativo.queue_free()
		registro_visual.free()
		if avatar_original.get_parent() != jogador or not avatar_original.visible:
			_falhar("O avatar original não foi restaurado após sair de " + id)
			return
		apresentacao.queue_free()
		jogador.queue_free()
		await process_frame
	print("OK: os oito interiores instanciam NPCs visíveis com nome e perfil visual próprios.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
