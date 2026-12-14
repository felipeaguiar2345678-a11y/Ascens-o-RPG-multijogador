extends SceneTree
## Renderiza a cena regional 3D real da Clareira Inicial em perspectiva de terceira pessoa.
## O artefato é somente para revisão visual; não altera nem publica o jogo.
## Esta captura não usa o protótipo 2.5D ortográfico nem a cena legada 2D.

func _initialize() -> void:
	call_deferred("_capturar")


func _capturar() -> void:
	var pacote := load("res://scenes/3d/regioes/clareira_inicial.tscn") as PackedScene
	if pacote == null:
		push_error("Não foi possível carregar a cena regional da Clareira Inicial.")
		quit(1)
		return

	var regiao := pacote.instantiate() as Node3D
	if regiao == null:
		push_error("A raiz da Clareira Inicial não é Node3D.")
		quit(1)
		return
	root.add_child(regiao)

	# Aguarda criação dos chunks, importação das malhas e atualização da câmera.
	for _i in range(120):
		await process_frame
		await physics_frame

	var mundo := regiao.get_node_or_null("ConteudoRegiao") as Node3D
	if mundo == null:
		push_error("A região não instanciou ConteudoRegiao.")
		quit(1)
		return
	var jogador := mundo.get_node_or_null("Jogador3D") as CharacterBody3D
	if jogador == null:
		push_error("A Clareira não instanciou Jogador3D.")
		quit(1)
		return

	# Esta revisão é exclusiva do cenário: não carrega nem desenha avatar,
	# perfil, joystick ou HUD. O jogador invisível só ancora a câmera real.
	var raiz_visual := jogador.get_node_or_null("VisualRoot") as Node3D
	if raiz_visual != null:
		raiz_visual.visible = false
	var controles := mundo.get_node_or_null("InterfaceControles3D") as CanvasLayer
	if controles != null:
		controles.visible = false
	var rig := jogador.get_node_or_null("CameraRig")
	var camera := jogador.get_node_or_null("CameraRig/Camera3D") as Camera3D
	if rig == null or camera == null:
		push_error("A câmera de terceira pessoa não foi instanciada.")
		quit(1)
		return
	if camera.projection != Camera3D.PROJECTION_PERSPECTIVE:
		push_error("A câmera da Clareira não está em perspectiva.")
		quit(1)
		return
	camera.current = true
	rig.call("_atualizar_camera", true, 0.016)
	await process_frame
	await process_frame

	var terreno := mundo.get_node_or_null("TerrenoNatural3D") as Node3D
	var vegetacao := mundo.get_node_or_null("Vegetacao") as Node3D
	var colisoes := mundo.get_node_or_null("ColisaoTerreno") as Node3D
	if terreno == null or terreno.get_child_count() != 9:
		push_error("A captura exige nove chunks visuais ativos de terreno.")
		quit(1)
		return
	if colisoes == null or colisoes.get_child_count() != 9:
		push_error("A captura exige nove chunks ativos de colisão do terreno.")
		quit(1)
		return
	if vegetacao == null or vegetacao.get_child_count() != 9:
		push_error("A captura exige nove chunks ativos de vegetação.")
		quit(1)
		return

	var total_instancias := 0
	var arvores := 0
	for chunk in vegetacao.get_children():
		for visual in chunk.get_children():
			if visual is MultiMeshInstance3D and visual.multimesh != null:
				var quantidade: int = visual.multimesh.instance_count
				total_instancias += quantidade
				if visual.name in ["ArvoresComuns", "Betulas", "PinheirosAltos"]:
					arvores += quantidade
	if total_instancias < 80 or arvores <= 0:
		push_error("A vegetação real não foi carregada: instâncias=%d, árvores=%d." % [total_instancias, arvores])
		quit(1)
		return

	# Garante que a câmera esteja atrás do avatar, cuja orientação inicial é -Z.
	if camera.global_position.z <= jogador.global_position.z:
		push_error("A câmera não está posicionada atrás do personagem no enquadramento inicial.")
		quit(1)
		return

	# Dá tempo ao renderizador para apresentar céu, iluminação, relevo e vegetação.
	for _i in range(8):
		await process_frame
	var imagem := root.get_texture().get_image()
	if imagem == null or imagem.is_empty():
		push_error("A captura da Clareira ficou vazia.")
		quit(1)
		return

	# Salva a imagem antes dos portões de qualidade. Assim, uma captura reprovada
	# também fica disponível para diagnóstico, em vez de desaparecer no CI.
	var workspace := OS.get_environment("GITHUB_WORKSPACE")
	if workspace.is_empty():
		workspace = "artifacts"
	var pasta := workspace.path_join("artifacts")
	DirAccess.make_dir_recursive_absolute(pasta)
	var destino := pasta.path_join("ascensao-clareira-inicial-3d-perspectiva.png")
	var erro := imagem.save_png(destino)
	if erro != OK:
		push_error("Não foi possível salvar a captura da Clareira: %s." % erro)
		quit(1)
		return
	print("CAPTURA_CLAREIRA_3D=%s" % destino)

	# A validação olha o centro inferior, onde deve existir chão visível,
	# e não aceita passar somente por folhas nas bordas da imagem.
	var amostras_solo := 0
	var amostras_solo_verdes := 0
	var soma_verde := 0.0
	for y in range(int(imagem.get_height() * 0.56), int(imagem.get_height() * 0.94), 8):
		for x in range(int(imagem.get_width() * 0.22), int(imagem.get_width() * 0.78), 8):
			var pixel_solo := imagem.get_pixel(x, y)
			amostras_solo += 1
			soma_verde += pixel_solo.g
			if pixel_solo.g > 0.15 and pixel_solo.g > pixel_solo.r * 1.08 and pixel_solo.g > pixel_solo.b * 1.08:
				amostras_solo_verdes += 1
	var proporcao_solo_verde := float(amostras_solo_verdes) / float(maxi(1, amostras_solo))
	var media_verde := soma_verde / float(maxi(1, amostras_solo))
	if proporcao_solo_verde < 0.30 or media_verde < 0.16:
		push_error("O chão central ainda está escuro ou encoberto; verde=%.1f%%, intensidade média=%.3f." % [proporcao_solo_verde * 100.0, media_verde])
		quit(1)
		return

	var cor_fundo := imagem.get_pixel(0, 0)
	var diferentes := 0
	var amostrados := 0
	for y in range(0, imagem.get_height(), 10):
		for x in range(0, imagem.get_width(), 10):
			amostrados += 1
			var pixel := imagem.get_pixel(x, y)
			var diferenca := maxf(absf(pixel.r - cor_fundo.r), maxf(absf(pixel.g - cor_fundo.g), absf(pixel.b - cor_fundo.b)))
			if diferenca > 0.07:
				diferentes += 1
	if amostrados == 0 or float(diferentes) / float(amostrados) < 0.02:
		push_error("A imagem não contém variação visual suficiente; captura rejeitada.")
		quit(1)
		return

	print("CAMERA=perspectiva_terceira_pessoa")
	print("CHUNKS_TERRENO=%d" % terreno.get_child_count())
	print("INSTANCIAS_VEGETACAO=%d" % total_instancias)
	print("INSTANCIAS_ARVORES=%d" % arvores)
	print("AVATAR_VISUAL=oculto")
	print("CONTROLES=ocultos")
	print("VERDE_CENTRAL=%.1f%%" % (proporcao_solo_verde * 100.0))
	print("PIXELS_DIFERENTES=%d/%d" % [diferentes, amostrados])
	quit(0)
