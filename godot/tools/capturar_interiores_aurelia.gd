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
	# Capturas na resolução nativa do SubViewport: evita reduzir os avatares
	# 2D à metade e permite avaliar rosto, roupa, escala e posição dos atores.
	janela.size = Vector2i(1280, 720)
	var erro_diretorio := DirAccess.make_dir_recursive_absolute(DIRETORIO)
	if erro_diretorio != OK and erro_diretorio != ERR_ALREADY_EXISTS:
		push_error("Não foi possível criar diretório de capturas: %s" % erro_diretorio)
		quit(1)
		return

	for id in IDS:
		var jogador := CharacterBody2D.new()
		jogador.name = "JogadorAuditoria"
		# Mantém o jogador dentro do salão e separado do NPC, sem abrir a porta.
		jogador.position = Vector2(72.0, 132.0)
		var avatar := AVATAR.new() as Node2D
		avatar.name = "AvatarPersonagem"
		avatar.configurar({
			"racaId": "humano",
			"sexo": "masculino",
			"aparenciaId": "cabelo_curto",
			"anatomiaRacial": {"altura": 1.0, "porte": "medio", "orelhas": "humanas"},
			"equipamentos": {
				"torso": "peitoral_couro",
				"pernas": "calcas_couro",
				"pes": "botas_caminhante"
			}
		})
		avatar.definir_movimento(0.0, Vector2(0.0, 1.0))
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
		for _quadro in range(8):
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
