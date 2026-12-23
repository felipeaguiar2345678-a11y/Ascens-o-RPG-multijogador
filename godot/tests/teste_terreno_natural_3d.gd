extends SceneTree

const CENA_MUNDO: PackedScene = preload("res://scenes/3d/mundo_3d.tscn")

func _initialize() -> void:
	_testar()

func _testar() -> void:
	var falhas: Array[String] = []
	var mundo := CENA_MUNDO.instantiate() as MundoReconstrucao3D
	if mundo == null:
		push_error("Cena do mundo 3D não instancia MundoReconstrucao3D.")
		quit(1)
		return
	root.add_child(mundo)
	await process_frame
	var posicao_spawn_inicial := mundo.posicao_spawn_inicial_3d
	for quadro in range(12):
		await physics_frame

	var terreno := mundo.get_node_or_null("TerrenoNatural3D") as Node3D
	var corpo := mundo.get_node_or_null("ColisaoTerreno") as Node3D
	var vegetacao := mundo.get_node_or_null("Vegetacao") as Node3D
	var colisoes_vegetacao := mundo.get_node_or_null("ColisoesVegetacao") as Node3D
	var horizonte := mundo.get_node_or_null("HorizonteDistante") as Node3D
	if horizonte == null:
		falhas.append("O horizonte de cenário não foi instanciado.")
	else:
		var floresta_fundo := horizonte.get_node_or_null("FlorestaDeTransicao") as Node3D
		var terreno_exterior := horizonte.get_node_or_null("TerrenoTransicaoExterior") as MeshInstance3D
		var colinas := horizonte.get_node_or_null("ColinasDeTransicao") as Node3D
		var cordilheira := horizonte.get_node_or_null("CordilheiraProxima") as Node3D
		var montanhas_distantes := horizonte.get_node_or_null("MontanhasDistantes") as Node3D
		var limites := horizonte.get_node_or_null("LimitesNaturais") as Node3D
		if terreno_exterior == null or terreno_exterior.mesh == null:
			falhas.append("O horizonte precisa de uma malha de terreno decorativo contínua além do limite jogável.")
		else:
			var vertices_exteriores := terreno_exterior.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
			if vertices_exteriores.size() < 5000:
				falhas.append("O terreno externo não possui resolução suficiente para sustentar a floresta de transição.")
			var aabb_exterior := terreno_exterior.mesh.get_aabb()
			if aabb_exterior.size.x < 150.0 or aabb_exterior.size.z < 150.0:
				falhas.append("O cenário externo não cobre a faixa decorativa planejada.")
		if floresta_fundo == null:
			falhas.append("A faixa de floresta externa não foi criada.")
		else:
			var total_arvores_fundo := 0
			var raizes_alinhadas := true
			var maior_diferenca_raiz := 0.0
			for visual_fundo in floresta_fundo.get_children():
				if visual_fundo is MultiMeshInstance3D and visual_fundo.multimesh != null:
					var multi_fundo: MultiMesh = visual_fundo.multimesh
					total_arvores_fundo += multi_fundo.instance_count
					if multi_fundo.transform_format != MultiMesh.TRANSFORM_3D:
						falhas.append("MultiMesh da floresta não usa transformações 3D: " + visual_fundo.name)
					if multi_fundo.visible_instance_count != multi_fundo.instance_count:
						falhas.append("MultiMesh da floresta não tornou todas as árvores visíveis: " + visual_fundo.name)

					# A auditoria lê as posições de origem gravadas durante a montagem.
					# get_instance_transform consulta o RenderingServer, que retorna dados
					# fictícios em execução --headless e não serve para validar altimetria.
					var raizes_variant: Variant = visual_fundo.get_meta("raizes_geradas", null)
					if not raizes_variant is PackedVector3Array:
						falhas.append("MultiMesh sem registro das raízes geradas: " + visual_fundo.name)
						raizes_alinhadas = false
						continue
					var raizes: PackedVector3Array = raizes_variant
					if raizes.size() != multi_fundo.instance_count:
						falhas.append("Quantidade de raízes registradas diverge das instâncias: " + visual_fundo.name)
						raizes_alinhadas = false
						continue
					for raiz_local in raizes:
						var raiz_global: Vector3 = visual_fundo.global_transform * raiz_local
						var altura_esperada := mundo.altura_terreno(raiz_global.x, raiz_global.z)
						var diferenca_raiz := absf(raiz_global.y - altura_esperada)
						maior_diferenca_raiz = maxf(maior_diferenca_raiz, diferenca_raiz)
						if diferenca_raiz > 0.001:
							raizes_alinhadas = false
			if total_arvores_fundo < 100:
				falhas.append("A floresta decorativa não preenche o horizonte: %d árvores." % total_arvores_fundo)
			if not raizes_alinhadas:
				falhas.append("As raízes geradas da floresta externa não acompanham a altimetria contínua do terreno.")
			print("DIAG_RAIZES_FLORESTA max_diff=%.6f total=%d" % [maior_diferenca_raiz, total_arvores_fundo])
		if colinas == null or colinas.get_child_count() < 6:
			falhas.append("O relevo de transição precisa apresentar pelo menos seis colinas.")
		if cordilheira == null or cordilheira.get_child_count() < 6:
			falhas.append("A cordilheira próxima precisa apresentar pelo menos seis maciços.")
		if montanhas_distantes == null or montanhas_distantes.get_child_count() < 12:
			falhas.append("O fundo distante precisa apresentar doze maciços sobrepostos para fechar o horizonte.")
		else:
			var macico_frontal_encontrado := false
			var montanhas_com_duas_faces := true
			for montanha in montanhas_distantes.get_children():
				if not montanha is MeshInstance3D or montanha.mesh == null:
					continue
				var angulo_montanha := atan2(montanha.position.x - 40.0, montanha.position.z - 40.0)
				var diferenca_angular := absf(wrapf(angulo_montanha - PI, -PI, PI))
				if diferenca_angular < 0.25:
					macico_frontal_encontrado = true
				var material_montanha := montanha.mesh.surface_get_material(0) as StandardMaterial3D
				if material_montanha == null or material_montanha.cull_mode != BaseMaterial3D.CULL_DISABLED:
					montanhas_com_duas_faces = false
				if montanha.mesh.get_aabb().size.x < 100.0:
					falhas.append("Um maciço distante ficou estreito demais e pode abrir uma falha na silhueta.")
				if montanha.mesh.get_aabb().position.y > -29.9:
					falhas.append("A base do maciço distante continua exposta como uma placa horizontal.")
			if not macico_frontal_encontrado:
				falhas.append("A vista inicial precisa ter um maciço distante no setor frontal da câmera.")
			if not montanhas_com_duas_faces:
				falhas.append("As montanhas distantes precisam renderizar as duas faces das encostas.")
		if limites == null or limites.get_child_count() != 4:
			falhas.append("A borda natural precisa bloquear a saída pelos quatro lados.")
		else:
			for bloqueio in limites.get_children():
				var colisao_limite := bloqueio.get_child(0) as CollisionShape3D if bloqueio.get_child_count() > 0 else null
				if colisao_limite == null or not (colisao_limite.shape is BoxShape3D):
					falhas.append("Um dos limites naturais não possui colisão física.")
					break

	if terreno == null or terreno.get_child_count() != 9:
		falhas.append("O streaming precisa manter nove chunks visuais de terreno.")
	if corpo == null or corpo.get_child_count() != 9:
		falhas.append("O streaming precisa manter nove chunks de colisão de terreno.")
	if vegetacao == null or vegetacao.get_child_count() != 9:
		falhas.append("A vegetação precisa acompanhar os nove chunks ativos.")
	if colisoes_vegetacao == null or colisoes_vegetacao.get_child_count() != 9:
		falhas.append("As colisões de troncos precisam acompanhar os nove chunks ativos.")

	if terreno != null and corpo != null:
		for filho in terreno.get_children():
			var malha := filho.get_node_or_null("Malha") as MeshInstance3D
			if malha == null or malha.mesh == null:
				falhas.append("Chunk sem malha de terreno: " + filho.name)
				continue
			var material_solo := malha.mesh.surface_get_material(0) as StandardMaterial3D
			if material_solo == null or material_solo.albedo_texture == null:
				falhas.append("Chunk sem textura de albedo real no solo: " + filho.name)
			else:
				if not material_solo.albedo_texture.resource_path.ends_with("textura_solo_clareira_v4.svg"):
					falhas.append("Chunk não usa a textura de solo aprovada para o terreno: " + filho.name)
				if not material_solo.uv1_scale.is_equal_approx(Vector3(0.12, 0.12, 1.0)):
					falhas.append("Escala UV da textura de terreno divergente: " + filho.name)
				if not material_solo.texture_repeat:
					falhas.append("Textura do solo precisa repetir sem emendas entre chunks: " + filho.name)
				if not material_solo.detail_enabled or material_solo.detail_albedo == null:
					falhas.append("A camada de microdetalhes do solo precisa estar ativa: " + filho.name)
				elif not material_solo.detail_albedo.resource_path.ends_with("textura_detalhe_solo_clareira_v6.svg"):
					falhas.append("Chunk não usa a textura secundária de microdetalhes aprovada: " + filho.name)
				if material_solo.detail_uv_layer != BaseMaterial3D.DETAIL_UV_2:
					falhas.append("A camada de microdetalhes precisa usar UV2 independente: " + filho.name)
				if material_solo.detail_blend_mode != BaseMaterial3D.BLEND_MODE_MIX:
					falhas.append("A mistura dos microdetalhes do solo diverge do modo MIX: " + filho.name)
				if material_solo.texture_filter != BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC:
					falhas.append("Filtragem anisotrópica do solo divergente: " + filho.name)
			var arrays := malha.mesh.surface_get_arrays(0)
			if arrays.size() > Mesh.ARRAY_VERTEX:
				var vertices_terreno := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
				if vertices_terreno.size() < 6000:
					falhas.append("Malha visual do chunk precisa preservar a nova resolução de relevo: " + filho.name)
			if arrays.size() <= Mesh.ARRAY_COLOR:
				falhas.append("Chunk sem cores de vértice para variação natural do solo: " + filho.name)
			else:
				var cores_solo := arrays[Mesh.ARRAY_COLOR] as PackedColorArray
				if cores_solo.is_empty():
					falhas.append("Chunk com cores de vértice vazias no terreno: " + filho.name)
				else:
					var primeira_cor_solo: Color = cores_solo[0]
					var variacao_cor_solo := 0.0
					for cor_solo in cores_solo:
						variacao_cor_solo = maxf(variacao_cor_solo, absf(cor_solo.r - primeira_cor_solo.r))
						variacao_cor_solo = maxf(variacao_cor_solo, absf(cor_solo.g - primeira_cor_solo.g))
						variacao_cor_solo = maxf(variacao_cor_solo, absf(cor_solo.b - primeira_cor_solo.b))
					if variacao_cor_solo < 0.08:
						falhas.append("A cor do solo continua uniforme entre os vértices: " + filho.name)
			if arrays.size() <= Mesh.ARRAY_NORMAL:
				falhas.append("Chunk sem normais de superfície para a malha do terreno: " + filho.name)
			else:
				var normais_solo := arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array
				if normais_solo.is_empty():
					falhas.append("Chunk com normais vazias na malha do terreno: " + filho.name)
				else:
					for normal_solo in normais_solo:
						if normal_solo.y <= 0.0:
							falhas.append("Chunk com normal voltada para baixo; a face frontal deve apontar para cima: " + filho.name)
							break
			if arrays.size() <= Mesh.ARRAY_TEX_UV:
				falhas.append("Chunk sem coordenadas UV para textura contínua: " + filho.name)
			else:
				var uvs := arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array
				if uvs.is_empty():
					falhas.append("Chunk sem coordenadas UV para textura contínua: " + filho.name)
				else:
					var minimo_uv := Vector2(INF, INF)
					var maximo_uv := Vector2(-INF, -INF)
					for uv in uvs:
						minimo_uv.x = minf(minimo_uv.x, uv.x)
						minimo_uv.y = minf(minimo_uv.y, uv.y)
						maximo_uv.x = maxf(maximo_uv.x, uv.x)
						maximo_uv.y = maxf(maximo_uv.y, uv.y)
					if maximo_uv.x - minimo_uv.x < 19.0 or maximo_uv.y - minimo_uv.y < 19.0:
						falhas.append("UVs do chunk não cobrem sua dimensão mundial de 20 m: " + filho.name)
			if arrays.size() <= Mesh.ARRAY_TEX_UV2:
				falhas.append("Chunk sem UV2 para a camada de microdetalhes do solo: " + filho.name)
			else:
				var uvs_detalhe := arrays[Mesh.ARRAY_TEX_UV2] as PackedVector2Array
				if uvs_detalhe.is_empty():
					falhas.append("Chunk com UV2 vazia para a camada de microdetalhes: " + filho.name)
				else:
					var minimo_uv2 := Vector2(INF, INF)
					var maximo_uv2 := Vector2(-INF, -INF)
					for uv_detalhe in uvs_detalhe:
						minimo_uv2.x = minf(minimo_uv2.x, uv_detalhe.x)
						minimo_uv2.y = minf(minimo_uv2.y, uv_detalhe.y)
						maximo_uv2.x = maxf(maximo_uv2.x, uv_detalhe.x)
						maximo_uv2.y = maxf(maximo_uv2.y, uv_detalhe.y)
					if maximo_uv2.x - minimo_uv2.x < 4.5 or maximo_uv2.y - minimo_uv2.y < 4.5:
						falhas.append("UV2 do chunk precisa repetir os microdetalhes em escala adequada: " + filho.name)
		for filho in corpo.get_children():
			var corpo_chunk := filho.get_node_or_null("Colisao") as StaticBody3D
			var forma := corpo_chunk.get_node_or_null("Altimetria") as CollisionShape3D if corpo_chunk != null else null
			if forma == null or not (forma.shape is HeightMapShape3D):
				falhas.append("Chunk sem colisão HeightMap: " + filho.name)
			elif (forma.shape as HeightMapShape3D).map_width != 33 or (forma.shape as HeightMapShape3D).map_depth != 33:
				falhas.append("Colisão do chunk não acompanha a nova resolução de 32 divisões: " + filho.name)

	var malhas_vegetacao: Dictionary = mundo.get("_malhas_vegetacao")
	var categorias_arvore := ["comum", "arvores_variadas", "arvores_copa_larga", "arvores_copa_esguia", "pinheiro"]
	var identidades_malhas: Dictionary = {}
	for categoria_arvore in categorias_arvore:
		var malha_arvore: Mesh = malhas_vegetacao.get(categoria_arvore)
		if malha_arvore == null:
			falhas.append("Malha arbórea ausente: " + categoria_arvore)
			continue
		var id_malha := malha_arvore.get_instance_id()
		if identidades_malhas.has(id_malha):
			falhas.append("Duas categorias arbóreas reutilizam a mesma malha: " + categoria_arvore)
		identidades_malhas[id_malha] = categoria_arvore
	for arquivo_arvore in ["CommonTree_3.gltf", "CommonTree_4.gltf", "CommonTree_5.gltf"]:
		if not ResourceLoader.exists("res://assets/nature/quaternius/megakit/" + arquivo_arvore):
			falhas.append("O GLTF de uma silhueta adicional de árvore não está disponível: " + arquivo_arvore)

	# A copa não deve formar um círculo perfeito ao redor do spawn.
	# Exigimos presença em ao menos três quadrantes do mapa para preservar variedade espacial.
	var contagem_quadrantes_arvores := [0, 0, 0, 0]
	for dados_arvore_variant in mundo.get("_dados_vegetacao_chunks").values():
		if not dados_arvore_variant is Dictionary:
			continue
		for ponto_arvore in dados_arvore_variant.get("arvores", []):
			var quadrante := (1 if ponto_arvore.x >= 40.0 else 0) + (2 if ponto_arvore.z >= 40.0 else 0)
			contagem_quadrantes_arvores[quadrante] += 1
	var quadrantes_com_arvores := 0
	for total_quadrante in contagem_quadrantes_arvores:
		if total_quadrante >= 4:
			quadrantes_com_arvores += 1
	if quadrantes_com_arvores < 3:
		falhas.append("Árvores concentradas demais: a mata precisa ocupar pelo menos três quadrantes.")

	if vegetacao != null:
		var total_instancias := 0
		var tipos_visuais: Dictionary = {}
		for chunk in vegetacao.get_children():
			for visual in chunk.get_children():
				if visual is MultiMeshInstance3D and visual.multimesh != null:
					total_instancias += visual.multimesh.instance_count
					tipos_visuais[visual.name] = int(tipos_visuais.get(visual.name, 0)) + visual.multimesh.instance_count
		if total_instancias < 80:
			falhas.append("A vegetação natural básica dos chunks ativos ficou abaixo de 80 instâncias.")
		if int(tipos_visuais.get("GramaBaixa", 0)) < 180:
			falhas.append("A cobertura de grama baixa no entorno da clareira ficou rarefeita.")
		for tipo in ["FloresDiscretas", "Pedras", "GramaBaixa", "Samambaias", "Trevos"]:
			if not tipos_visuais.has(tipo) or int(tipos_visuais.get(tipo, 0)) <= 0:
				falhas.append("Detalhe natural discreto ausente nos chunks ativos: " + tipo)
	# Verifica a cobertura da faixa de transição em torno do spawn, não apenas nas bordas.
	var dados_vegetacao: Dictionary = mundo.get("_dados_vegetacao_chunks")
	var total_grama_baixa_transicao := 0
	var centro_spawn := Vector2(posicao_spawn_inicial.x, posicao_spawn_inicial.z)
	for dados_chunk_variant in dados_vegetacao.values():
		if not dados_chunk_variant is Dictionary:
			continue
		var dados_chunk: Dictionary = dados_chunk_variant
		for ponto in dados_chunk.get("grama_baixa", []):
			if not ponto is Vector3:
				continue
			var distancia_spawn := Vector2(ponto.x, ponto.z).distance_to(centro_spawn)
			if distancia_spawn >= 3.5 and distancia_spawn <= 15.0:
				total_grama_baixa_transicao += 1
	if total_grama_baixa_transicao < 150:
		falhas.append("A faixa de transição do spawn precisa ter ao menos 150 pontos de grama baixa; encontrados: %d." % total_grama_baixa_transicao)

	if colisoes_vegetacao != null:
		var total_troncos := 0
		for chunk in colisoes_vegetacao.get_children():
			total_troncos += chunk.get_child_count()
		if total_troncos <= 0:
			falhas.append("Nenhuma colisão de tronco foi instanciada nos chunks ativos.")

	if absf(mundo.altura_terreno(12.0, 14.0) - mundo.altura_terreno(68.0, 61.0)) < 0.05:
		falhas.append("Relevo procedural não apresenta variação entre regiões.")

	if mundo.jogador == null:
		falhas.append("Jogador não foi instanciado no mundo.")
	else:
		var pos := posicao_spawn_inicial
		var solo := mundo.altura_terreno(pos.x, pos.z)
		if not is_equal_approx(pos.y, solo + 0.03):
			falhas.append("Posição de spawn configurada não corresponde à altura do terreno.")
		if pos.x < 0.0 or pos.x > 80.0 or pos.z < 0.0 or pos.z > 80.0:
			falhas.append("Spawn fora dos limites do terreno.")
		if not mundo.jogador.is_on_floor():
			falhas.append("Jogador não estabilizou sobre a colisão do terreno após doze quadros físicos.")
		var deslocamento_spawn := Vector2(mundo.jogador.global_position.x, mundo.jogador.global_position.z).distance_to(Vector2(pos.x, pos.z))
		if deslocamento_spawn > 0.75:
			falhas.append("Jogador sofreu deslocamento horizontal excessivo ao assentar no terreno.")

	var chunks_antes: Array = mundo.call("obter_chunks_terreno_ativos")
	mundo.jogador.global_position.x = 45.0
	mundo.call("atualizar_streaming_terreno", true)
	await process_frame
	var chunks_depois: Array = mundo.call("obter_chunks_terreno_ativos")
	if chunks_depois.size() != 9 or chunks_depois == chunks_antes:
		falhas.append("Chunks do terreno não foram substituídos ao mudar de setor.")
	if vegetacao != null and vegetacao.get_child_count() != 9:
		falhas.append("A vegetação antiga não foi descarregada ou a nova não foi carregada.")
	if colisoes_vegetacao != null and colisoes_vegetacao.get_child_count() != 9:
		falhas.append("As colisões antigas não foram descarregadas com seus chunks.")

	# Força outro ciclo de vento após descarregar os chunks antigos. O ciclo
	# deve descartar referências liberadas antes de tentar convertê-las ou animá-las.
	mundo.call("_atualizar_vento", 0.016)
	for grupo_animacao in mundo.get("_vegetacao_animada"):
		var referencia_visual: Variant = grupo_animacao.get("visual")
		if not is_instance_valid(referencia_visual):
			falhas.append("O ciclo de vento manteve referência inválida após o streaming.")
			break

	mundo.queue_free()
	await process_frame
	if not falhas.is_empty():
		for falha in falhas:
			push_error(falha)
		quit(1)
		return
	print("OK: terreno, vegetação MultiMesh e colisões são carregados/descarregados por chunk.")
	quit(0)
