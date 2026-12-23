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

	# Diagnóstico de enquadramento: comprova se os raios da câmera atingem
	# o terreno físico ou se a parte inferior da imagem é apenas o fundo do céu.
	var pos_jogador_diag := jogador.global_position
	var altura_solo_diag := float(mundo.call("altura_terreno", pos_jogador_diag.x, pos_jogador_diag.z))
	var ponto_solo_tela := camera.unproject_position(Vector3(pos_jogador_diag.x, altura_solo_diag, pos_jogador_diag.z))
	print("DIAG_JOGADOR=%s" % str(pos_jogador_diag))
	print("DIAG_CAMERA=%s" % str(camera.global_position))
	print("DIAG_PONTO_SOLO_TELA=%s" % str(ponto_solo_tela))
	var consulta_solo := PhysicsRayQueryParameters3D.create(
		Vector3(pos_jogador_diag.x, altura_solo_diag + 3.0, pos_jogador_diag.z),
		Vector3(pos_jogador_diag.x, altura_solo_diag - 3.0, pos_jogador_diag.z)
	)
	consulta_solo.collision_mask = 1
	consulta_solo.exclude = [jogador.get_rid()]
	var acerto_solo: Dictionary = camera.get_world_3d().direct_space_state.intersect_ray(consulta_solo)
	print("DIAG_RAY_VERTICAL=%s" % (str(acerto_solo.get("position")) if not acerto_solo.is_empty() else "SEM_COLISAO"))
	var tamanho_tela := get_root().size
	for fracao_y in [0.35, 0.55, 0.75, 0.90]:
		var ponto_tela := Vector2(float(tamanho_tela.x) * 0.5, float(tamanho_tela.y) * fracao_y)
		var origem_raio := camera.project_ray_origin(ponto_tela)
		var fim_raio := origem_raio + camera.project_ray_normal(ponto_tela) * 120.0
		var consulta_tela := PhysicsRayQueryParameters3D.create(origem_raio, fim_raio)
		consulta_tela.collision_mask = 1
		consulta_tela.exclude = [jogador.get_rid()]
		var acerto_tela: Dictionary = camera.get_world_3d().direct_space_state.intersect_ray(consulta_tela)
		print("DIAG_RAY_TELA_%d=%s" % [int(fracao_y * 100.0), str(acerto_tela.get("position")) if not acerto_tela.is_empty() else "SEM_COLISAO"])

	var terreno := mundo.get_node_or_null("TerrenoNatural3D") as Node3D
	var vegetacao := mundo.get_node_or_null("Vegetacao") as Node3D
	var colisoes := mundo.get_node_or_null("ColisaoTerreno") as Node3D
	var horizonte := mundo.get_node_or_null("HorizonteDistante") as Node3D
	if horizonte == null:
		push_error("A captura exige o horizonte de cenário da Clareira.")
		quit(1)
		return
	var cordilheira := horizonte.get_node_or_null("CordilheiraProxima") as Node3D
	var montanhas_distantes := horizonte.get_node_or_null("MontanhasDistantes") as Node3D
	var floresta_fundo := horizonte.get_node_or_null("FlorestaDeTransicao") as Node3D
	var terreno_exterior := horizonte.get_node_or_null("TerrenoTransicaoExterior") as MeshInstance3D
	if cordilheira == null or cordilheira.get_child_count() < 6:
		push_error("A captura exige a cordilheira próxima em 3D.")
		quit(1)
		return
	if montanhas_distantes == null or montanhas_distantes.get_child_count() < 5:
		push_error("A captura exige montanhas distantes no horizonte.")
		quit(1)
		return
	if floresta_fundo == null or floresta_fundo.get_child_count() < 4:
		push_error("A captura exige a faixa de floresta além da Clareira.")
		quit(1)
		return
	if terreno_exterior == null or terreno_exterior.mesh == null:
		push_error("A captura exige o terreno de transição que sustenta a floresta externa.")
		quit(1)
		return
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

	# Registra textura e faixa UV do primeiro chunk para diagnosticar o piso.
	var primeiro_chunk := terreno.get_child(0) as Node3D
	var primeira_malha := primeiro_chunk.get_node_or_null("Malha") as MeshInstance3D
	if primeira_malha == null or primeira_malha.mesh == null:
		push_error("O primeiro chunk não possui malha de terreno.")
		quit(1)
		return
	var material_solo := primeira_malha.mesh.surface_get_material(0) as StandardMaterial3D
	if material_solo == null or material_solo.albedo_texture == null:
		push_error("A malha do terreno não recebeu uma textura de solo real.")
		quit(1)
		return
	var arrays_solo := primeira_malha.mesh.surface_get_arrays(0)
	var uvs_solo := arrays_solo[Mesh.ARRAY_TEX_UV] as PackedVector2Array
	if uvs_solo.is_empty():
		push_error("A malha do terreno não tem coordenadas UV.")
		quit(1)
		return
	var minimo_uv := Vector2(INF, INF)
	var maximo_uv := Vector2(-INF, -INF)
	for uv in uvs_solo:
		minimo_uv.x = minf(minimo_uv.x, uv.x)
		minimo_uv.y = minf(minimo_uv.y, uv.y)
		maximo_uv.x = maxf(maximo_uv.x, uv.x)
		maximo_uv.y = maxf(maximo_uv.y, uv.y)
	print("TEXTURA_SOLO=%s" % material_solo.albedo_texture.resource_path)
	print("UV_SOLO_MIN=%s" % str(minimo_uv))
	print("UV_SOLO_MAX=%s" % str(maximo_uv))

	var total_instancias := 0
	var arvores := 0
	for chunk in vegetacao.get_children():
		for visual in chunk.get_children():
			if visual is MultiMeshInstance3D and visual.multimesh != null:
				var quantidade: int = visual.multimesh.instance_count
				total_instancias += quantidade
				if visual.name in ["ArvoresComuns", "ArvoresVariadas", "ArvoresCopasLargas", "ArvoresCopasEsguias", "PinheirosAltos"]:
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

	# Diagnóstico isolado do material: captura a mesma cena sem iluminação
	# para distinguir falha de UV/textura de escurecimento por luz e sombras.
	print("DIAG_TEXTURE_REPEAT=%s" % str(material_solo.texture_repeat))
	print("DIAG_UV_SCALE=%s" % str(material_solo.uv1_scale))
	var modo_sombreamento_original := material_solo.shading_mode
	material_solo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for _i in range(3):
		await process_frame
	var imagem_sem_luz := root.get_texture().get_image()
	var destino_sem_luz := pasta.path_join("ascensao-clareira-inicial-3d-sem-iluminacao.png")
	var erro_sem_luz := imagem_sem_luz.save_png(destino_sem_luz)
	if erro_sem_luz != OK:
		push_error("Não foi possível salvar a captura diagnóstica sem iluminação.")
		material_solo.shading_mode = modo_sombreamento_original
		quit(1)
		return
	print("CAPTURA_CLAREIRA_SEM_ILUMINACAO=%s" % destino_sem_luz)

	# Teste exclusivo de culling: mantém o material sem iluminação e permite
	# visualizar os dois lados da malha para identificar winding invertido.
	var modo_culling_original := material_solo.cull_mode
	material_solo.cull_mode = BaseMaterial3D.CULL_DISABLED
	for _i in range(3):
		await process_frame
	var imagem_sem_culling := root.get_texture().get_image()
	var destino_sem_culling := pasta.path_join("ascensao-clareira-inicial-3d-sem-culling.png")
	var erro_sem_culling := imagem_sem_culling.save_png(destino_sem_culling)
	if erro_sem_culling != OK:
		push_error("Não foi possível salvar a captura diagnóstica sem culling.")
		material_solo.cull_mode = modo_culling_original
		material_solo.shading_mode = modo_sombreamento_original
		quit(1)
		return
	print("CAPTURA_CLAREIRA_SEM_CULLING=%s" % destino_sem_culling)
	material_solo.cull_mode = modo_culling_original
	material_solo.shading_mode = modo_sombreamento_original
	for _i in range(2):
		await process_frame

	# A validação olha o centro inferior, onde deve existir chão visível,
	# e não aceita passar somente por folhas nas bordas da imagem.
	var amostras_solo := 0
	var amostras_solo_verdes := 0
	var soma_verde := 0.0
	var soma_quadrado_verde := 0.0
	for y in range(int(imagem.get_height() * 0.56), int(imagem.get_height() * 0.94), 8):
		for x in range(int(imagem.get_width() * 0.22), int(imagem.get_width() * 0.78), 8):
			var pixel_solo := imagem.get_pixel(x, y)
			amostras_solo += 1
			soma_verde += pixel_solo.g
			soma_quadrado_verde += pixel_solo.g * pixel_solo.g
			if pixel_solo.g > 0.15 and pixel_solo.g > pixel_solo.r * 1.08 and pixel_solo.g > pixel_solo.b * 1.08:
				amostras_solo_verdes += 1
	var divisor_solo := float(maxi(1, amostras_solo))
	var proporcao_solo_verde := float(amostras_solo_verdes) / divisor_solo
	var media_verde := soma_verde / divisor_solo
	var variancia_verde := maxf(0.0, soma_quadrado_verde / divisor_solo - media_verde * media_verde)
	var variacao_piso := sqrt(variancia_verde)
	if proporcao_solo_verde < 0.30 or media_verde < 0.16:
		push_error("O chão central ainda está escuro ou encoberto; verde=%.1f%%, intensidade média=%.3f." % [proporcao_solo_verde * 100.0, media_verde])
		quit(1)
		return
	if variacao_piso < 0.007:
		push_error("O piso continua praticamente uniforme; variação verde=%.4f. A textura não está aparecendo no render." % variacao_piso)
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
	print("VARIACAO_PISO_G=%.4f" % variacao_piso)
	print("PIXELS_DIFERENTES=%d/%d" % [diferentes, amostrados])
	quit(0)
