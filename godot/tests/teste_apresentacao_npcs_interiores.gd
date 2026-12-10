extends SceneTree

const CATALOGO = preload("res://scripts/sistema_estabelecimentos_aurelia.gd")
const APRESENTACAO = preload("res://scripts/apresentacao_interior_estabelecimento.gd")
const AVATAR = preload("res://scripts/avatar_personagem.gd")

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
		apresentacao.call("desmontar")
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
