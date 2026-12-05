extends SceneTree

func _initialize() -> void:
	call_deferred("_capturar")


func _capturar() -> void:
	var packed := load("res://scenes/prototipo_clareira_25d.tscn") as PackedScene
	if packed == null:
		push_error("Não foi possível carregar o piloto 2.5D.")
		quit(1)
		return
	var piloto := packed.instantiate() as Node3D
	if piloto == null or piloto.get_script() == null:
		push_error("O script Node3D do piloto 2.5D não foi carregado; captura cancelada.")
		quit(1)
		return
	root.add_child(piloto)
	for _i in range(60):
		await process_frame

	# Nunca publicar uma captura vazia ou sem os componentes reais da cena.
	if piloto.get_node_or_null("Camera3D") == null:
		push_error("A câmera 3D do piloto não foi criada; captura cancelada.")
		quit(1)
		return
	var camera := piloto.get_node_or_null("Camera3D") as Camera3D
	if camera == null or camera.projection != Camera3D.PROJECTION_ORTHOGONAL or not camera.current:
		push_error("A câmera 2.5D não está ativa em projeção ortogonal; captura cancelada.")
		quit(1)
		return
	var terreno := piloto.get_node_or_null("Terreno") as MeshInstance3D
	if terreno == null or terreno.mesh == null or terreno.mesh.get_surface_count() == 0:
		push_error("A malha real do terreno não foi criada; captura cancelada.")
		quit(1)
		return
	var corpo_terreno := piloto.get_node_or_null("ColisaoTerreno") as StaticBody3D
	var colisao_terreno := corpo_terreno.get_node_or_null("CollisionShape3D") as CollisionShape3D if corpo_terreno != null else null
	if colisao_terreno == null or colisao_terreno.shape == null or not corpo_terreno.is_inside_tree() or corpo_terreno.collision_layer != 2:
		push_error("O terreno visual não possui colisão física ativa; captura cancelada.")
		quit(1)
		return
	if not (colisao_terreno.shape is HeightMapShape3D):
		push_error("A colisão do terreno precisa usar HeightMapShape3D para acompanhar o relevo; captura cancelada.")
		quit(1)
		return
	var mapa_colisao := colisao_terreno.shape as HeightMapShape3D
	var largura_mapa := 121
	if mapa_colisao.map_width != largura_mapa or mapa_colisao.map_depth != largura_mapa or mapa_colisao.map_data.size() != largura_mapa * largura_mapa:
		push_error("O heightmap de colisão não cobre toda a malha do terreno; captura cancelada.")
		quit(1)
		return
	# Amostra o núcleo livre em cinco pontos. Um único acerto no centro
	# esconderia falhas de colisão nas bordas da área caminhável.
	# A inserção de StaticBody3D/ConcavePolygonShape3D pode chegar ao broadphase
	# depois do primeiro tick; sincronizamos dois ciclos antes das consultas.
	await physics_frame
	await physics_frame
	var pontos_teste := [
		Vector2.ZERO,
		Vector2(-4.0, 0.0),
		Vector2(4.0, 0.0),
		Vector2(0.0, -4.0),
		Vector2(0.0, 4.0)
	]
	var espaco_fisico := piloto.get_world_3d().direct_space_state
	for ponto in pontos_teste:
		var origem_raio := Vector3(ponto.x, 50.0, ponto.y)
		var destino_raio := Vector3(ponto.x, -50.0, ponto.y)
		var consulta_fisica := PhysicsRayQueryParameters3D.create(origem_raio, destino_raio)
		consulta_fisica.collide_with_areas = false
		consulta_fisica.collide_with_bodies = true
		# Isola o terreno dos colisores de decoração que compartilham o mundo 3D.
		consulta_fisica.collision_mask = 2
		consulta_fisica.hit_back_faces = true
		var impacto_terreno := espaco_fisico.intersect_ray(consulta_fisica)
		if impacto_terreno.is_empty() or impacto_terreno.get("collider") != corpo_terreno:
			var nome_colisor := str(impacto_terreno.get("collider", "nenhum")) if not impacto_terreno.is_empty() else "nenhum"
			var posicao_terreno := corpo_terreno.global_position
			var dados_mapa := mapa_colisao.map_data.size()
			push_error("Colisão do terreno falhou em %s; hit=%s, layer=%d, mask=%d, heightmap=%dx%d (%d amostras), origem=%s, corpo=%s." % [ponto, nome_colisor, corpo_terreno.collision_layer, consulta_fisica.collision_mask, mapa_colisao.map_width, mapa_colisao.map_depth, dados_mapa, origem_raio, posicao_terreno])
			quit(1)
			return

	if piloto.get_node_or_null("Ambiente") == null or piloto.get_node_or_null("LuzPrincipal") == null:
		push_error("A iluminação e o ambiente 3D não foram inicializados; captura cancelada.")
		quit(1)
		return
	if piloto.get_child_count() < 25:
		push_error("A cena do piloto está incompleta; captura cancelada.")
		quit(1)
		return

	var imagem := root.get_texture().get_image()
	if imagem.is_empty():
		push_error("A captura do piloto 2.5D ficou vazia.")
		quit(1)
		return
	var pixels_diferentes := 0
	var pixels_amostrados := 0
	var cor_fundo := imagem.get_pixel(0, 0)
	for y in range(0, imagem.get_height(), 12):
		for x in range(0, imagem.get_width(), 12):
			pixels_amostrados += 1
			var pixel := imagem.get_pixel(x, y)
			var diferenca := maxf(absf(pixel.r - cor_fundo.r), maxf(absf(pixel.g - cor_fundo.g), absf(pixel.b - cor_fundo.b)))
			if diferenca > 0.08:
				pixels_diferentes += 1
	if pixels_amostrados == 0 or float(pixels_diferentes) / float(pixels_amostrados) < 0.025:
		push_error("A captura não contém geometria visível suficiente; PNG não será publicado.")
		quit(1)
		return

	var workspace := OS.get_environment("GITHUB_WORKSPACE")
	if workspace.is_empty():
		workspace = "artifacts"
	DirAccess.make_dir_recursive_absolute(workspace.path_join("artifacts"))
	var destino := workspace.path_join("artifacts/ascensao-piloto-clareira-25d.png")
	var erro := imagem.save_png(destino)
	if erro != OK:
		push_error("Falha ao salvar captura do piloto 2.5D: %s" % erro)
		quit(1)
		return
	print("CAPTURA_PILOTO_25D=%s" % destino)
	var luminancia_dia := _luminancia_media(imagem)

	# Segunda captura da mesma cena, agora com o contexto noturno autoritativo.
	piloto.atualizar_contexto_visual({
		"periodo": "noite",
		"faseLunar": "lua_cheia",
		"eventoCeleste": {"id": "nenhum", "nome": "Céu comum"}
	})
	await create_timer(18.0).timeout
	var imagem_noite := root.get_texture().get_image()
	if imagem_noite.is_empty():
		push_error("A captura noturna do piloto 2.5D ficou vazia.")
		quit(1)
		return
	var destino_noite := workspace.path_join("artifacts/ascensao-piloto-clareira-25d-noite.png")
	var erro_noite := imagem_noite.save_png(destino_noite)
	if erro_noite != OK:
		push_error("Falha ao salvar captura noturna do piloto 2.5D: %s" % erro_noite)
		quit(1)
		return
	var luminancia_noite := _luminancia_media(imagem_noite)
	if luminancia_noite >= luminancia_dia * 0.82:
		push_error("A iluminação noturna não escureceu o cenário o suficiente: dia=%.4f noite=%.4f." % [luminancia_dia, luminancia_noite])
		quit(1)
		return
	print("CAPTURA_PILOTO_25D_NOITE=%s" % destino_noite)
	print("CAPTURA_PILOTO_PIXELS_DIFERENTES=%d/%d" % [pixels_diferentes, pixels_amostrados])
	print("CAPTURA_PILOTO_LUMINANCIA_DIA=%.4f" % luminancia_dia)
	print("CAPTURA_PILOTO_LUMINANCIA_NOITE=%.4f" % luminancia_noite)
	quit(0)


func _luminancia_media(imagem: Image) -> float:
	var soma := 0.0
	var amostras := 0
	for y in range(0, imagem.get_height(), 8):
		for x in range(0, imagem.get_width(), 8):
			var pixel := imagem.get_pixel(x, y)
			soma += pixel.r * 0.2126 + pixel.g * 0.7152 + pixel.b * 0.0722
			amostras += 1
	return soma / float(maxi(amostras, 1))
