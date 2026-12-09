extends SceneTree
## Gera capturas reais dos oito interiores para auditoria visual no CI.
## Não altera cenas, estado persistente, rede ou dados do jogo.

const APRESENTACAO = preload("res://scripts/apresentacao_interior_estabelecimento.gd")
const AVATAR = preload("res://scripts/avatar_personagem.gd")
const IDS := [
	"aurelia_ferraria",
	"aurelia_clinica",
	"aurelia_mercado_armas",
	"aurelia_mercado_armaduras",
	"aurelia_alquimia",
	"aurelia_guilda",
	"aurelia_biblioteca",
	"aurelia_estalagem"
]
const DIRETORIO := "/tmp/ascensao-interiores"


func _initialize() -> void:
	call_deferred("_capturar_todos")


func _capturar_todos() -> void:
	var janela := get_root()
	janela.size = Vector2i(640, 360)
	var erro_diretorio := DirAccess.make_dir_recursive_absolute(DIRETORIO)
	if erro_diretorio != OK and erro_diretorio != ERR_ALREADY_EXISTS:
		push_error("Não foi possível criar diretório de capturas: %s" % erro_diretorio)
		quit(1)
		return

	for id in IDS:
		var jogador := CharacterBody2D.new()
		jogador.name = "JogadorAuditoria"
		jogador.position = Vector2(120.0, 160.0)
		var avatar := AVATAR.new() as Node2D
		avatar.name = "AvatarPersonagem"
		avatar.configurar(APRESENTACAO.obter_perfil_visual_npc("aurelia_ferraria"))
		jogador.add_child(avatar)
		janela.add_child(jogador)

		var apresentacao := APRESENTACAO.new() as CanvasLayer
		janela.add_child(apresentacao)
		if not bool(apresentacao.configurar(id, jogador)):
			push_error("Falha ao montar interior para captura: " + id)
			apresentacao.queue_free()
			jogador.queue_free()
			quit(1)
			return

		# Aguarda a montagem do SubViewport e pelo menos um quadro renderizado.
		for _quadro in range(5):
			await process_frame
		await RenderingServer.frame_post_draw

		var imagem := janela.get_texture().get_image()
		if imagem.is_empty():
			push_error("Captura vazia para interior: " + id)
			apresentacao.desmontar()
			apresentacao.queue_free()
			jogador.queue_free()
			quit(1)
			return
		var caminho := DIRETORIO.path_join(id + ".png")
		var erro_imagem := imagem.save_png(caminho)
		if erro_imagem != OK:
			push_error("Não foi possível salvar %s: %s" % [caminho, erro_imagem])
			apresentacao.desmontar()
			apresentacao.queue_free()
			jogador.queue_free()
			quit(1)
			return
		print("CAPTURA_INTERIOR_OK: %s -> %s (%dx%d)" % [id, caminho, imagem.get_width(), imagem.get_height()])

		apresentacao.desmontar()
		apresentacao.queue_free()
		jogador.queue_free()
		await process_frame

	print("OK: oito capturas renderizadas para auditoria visual.")
	quit(0)
