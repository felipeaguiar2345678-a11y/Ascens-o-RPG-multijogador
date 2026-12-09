extends SceneTree

# Gate da distribuição orgânica contínua da mata distante e do solo 2.5D.

func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var packed := load("res://scenes/prototipo_clareira_25d.tscn") as PackedScene
	if packed == null:
		_falhar("A cena isolada do piloto 2.5D não pôde ser carregada.")
		return
	var piloto := packed.instantiate() as Node3D
	if piloto == null:
		_falhar("A raiz do piloto 2.5D não é Node3D.")
		return
	root.add_child(piloto)
	await process_frame

	# O avatar precisa ter presença legível na escala da câmera 2.5D.
	# A textura continua vindo do avatar oficial e conserva a escala racial.
	var personagem_visual := piloto.get_node_or_null("Personagem_2_5D") as Node3D
	var sprite_avatar := personagem_visual.get_node_or_null("AvatarPixelado_3D") as Sprite3D if is_instance_valid(personagem_visual) else null
	var avatar_oficial := piloto.get("_avatar_personagem_25d") as Node2D
	var camera_25d := piloto.get_node_or_null("Camera3D") as Camera3D
	if camera_25d == null or not is_equal_approx(camera_25d.size, 32.0):
		_falhar("A câmera 2.5D precisa aproximar o avatar sem perder o enquadramento amplo da clareira.")
		return
	if sprite_avatar == null or sprite_avatar.texture == null or not is_equal_approx(sprite_avatar.pixel_size, 0.10):
		_falhar("O avatar 2.5D precisa manter tamanho legível na câmera, sem perder sua textura oficial.")
		return
	if avatar_oficial == null or not is_equal_approx(avatar_oficial.scale.y, 1.0):
		_falhar("O avatar humano padrão perdeu a altura anatômica ao ser apresentado em 2.5D.")
		return

	var particulas := piloto.get("particulas_ambiente") as CPUParticles3D
	if particulas == null or particulas.get_parent() != piloto or particulas.name != "Particulas_Ambiente":
		_falhar("A clareira precisa manter uma referência válida ao sistema de partículas atmosféricas.")
		return
	var codigo_piloto := FileAccess.get_file_as_string("res://scripts/prototipo_clareira_25d.gd")
	var codigo_particulas := FileAccess.get_file_as_string("res://scripts/prototipo_clareira_25d.gd")
	# Copas e troncos precisam respeitar a topografia local, sem inclinação exagerada.
	var arvores_alinhadas := 0
	for arvore in piloto.get_children():
		if not arvore.name.begins_with("Arvore_"):
			continue
		arvores_alinhadas += 1
		if not arvore is Node3D or not is_finite(arvore.rotation.x) or not is_finite(arvore.rotation.z):
			_falhar("Uma árvore recebeu orientação inválida ao acompanhar o relevo.")
			return
		var indice_arvore := int(arvore.name.trim_prefix("Arvore_"))
		var modelo_arvore := arvore.get_node_or_null("ModeloQuaternius_%d" % posmod(indice_arvore, 8))
		var casca_arvore := modelo_arvore.get_node_or_null("Malha_Casca") if modelo_arvore != null else null
		var pivo_folhagem := modelo_arvore.get_node_or_null("Pivo_Folhagem") if modelo_arvore != null else null
		if modelo_arvore == null or casca_arvore == null or pivo_folhagem == null or _contar_malhas(casca_arvore) == 0 or _contar_malhas(pivo_folhagem) == 0 or not _malhas_tem_corte_distancia(modelo_arvore):
			_falhar("Cada árvore precisa manter casca estável e folhagem separada, ambas com corte de renderização por distância.")
			return
		if pivo_folhagem.rotation != Vector3.ZERO or casca_arvore.rotation != Vector3.ZERO:
			_falhar("A casca e o pivô da folhagem devem iniciar sem inclinação artificial.")
			return
	var arvores_animadas := piloto.get("_arvores_vento") as Array
	var vegetacao_baixa_animada := 0
	for registro in arvores_animadas:
		var pivo_baixo := (registro as Dictionary).get("pivo") as Node3D
		if pivo_baixo != null and pivo_baixo.name == "Pivo_Vegetacao":
			vegetacao_baixa_animada += 1
	if not codigo_piloto.contains("_anexar_pivo_vento_vegetacao(samambaia, modelo, posicao.x, posicao.y)") or not codigo_piloto.contains("_anexar_pivo_vento_vegetacao(touceira, modelo, posicao.x + modelo.position.x, posicao.y + modelo.position.z)"):
		_falhar("O sub-bosque distante também precisa participar do vento localizado.")
		return
	if vegetacao_baixa_animada < 20 or not codigo_piloto.contains("func _anexar_pivo_vento_vegetacao(") or not codigo_piloto.contains("_anexar_pivo_vento_vegetacao(samambaia,") or not codigo_piloto.contains("_anexar_pivo_vento_vegetacao(tufo,"):
		_falhar("Samambaias e touceiras precisam reagir ao vento por pivôs próprios, mantendo suas bases ancoradas.")
		return
	if arvores_alinhadas < 38 or arvores_animadas == null or arvores_animadas.size() < 38 or not codigo_piloto.contains("instancia.visibility_range_end = 88.0") or not codigo_piloto.contains("_alinhar_ao_relevo(arvore, posicao.x, posicao.y, 0.16)") or not codigo_piloto.contains("var variacao_vento := _ruido.get_noise_2d(posicao.x + 113.0, posicao.y - 79.0)") or not codigo_piloto.contains("func _atualizar_vento_arvores() -> void:") or not codigo_piloto.contains("pivo.rotation.x = rajada * 0.018 + ondulacao * 0.006") or not codigo_piloto.contains('pivo_vento.name = "Pivo_Folhagem"') or not codigo_piloto.contains("func _coletar_superficies_arvore(") or not codigo_piloto.contains("malha_origem.surface_get_arrays(indice_superficie"):
		_falhar("As árvores precisam acompanhar o relevo e ter copas animadas por rajadas localizadas, sem padrões sincronizados.")
		return

	# Verifica movimento real: a copa muda com o campo de vento, enquanto
	# a casca permanece estática. Isso impede regressões de pivô/hierarquia.
	var registro_vento_teste: Dictionary = arvores_animadas[0]
	var pivo_folhagem_teste := registro_vento_teste.get("pivo") as Node3D
	var casca_teste := pivo_folhagem_teste.get_parent().get_node_or_null("Malha_Casca") as Node3D if pivo_folhagem_teste != null else null
	var arvore_teste := pivo_folhagem_teste.get_parent().get_parent() as Node3D if pivo_folhagem_teste != null else null
	if pivo_folhagem_teste == null or casca_teste == null or arvore_teste == null:
		_falhar("A primeira árvore não preservou os nós independentes de casca e folhagem.")
		return
	var transformacao_casca_inicial := casca_teste.transform
	var transformacao_arvore_inicial := arvore_teste.transform
	piloto.set("_tempo_vento", 0.0)
	piloto.call("_atualizar_vento_arvores")
	var rotacao_copa_inicial := pivo_folhagem_teste.rotation
	piloto.set("_tempo_vento", 17.0)
	piloto.call("_atualizar_vento_arvores")
	var rotacao_copa_final := pivo_folhagem_teste.rotation
	if rotacao_copa_inicial.distance_to(rotacao_copa_final) < 0.000001:
		_falhar("O vento precisa alterar a orientação da folhagem ao longo do tempo.")
		return
	if casca_teste.rotation != Vector3.ZERO:
		_falhar("O vento não pode inclinar a casca/tronco junto com a copa.")
		return
	if casca_teste.transform != transformacao_casca_inicial or arvore_teste.transform != transformacao_arvore_inicial:
		_falhar("O vento não pode deslocar a casca, o tronco ou as raízes da árvore.")
		return
	# Também verifica uma planta baixa real: só o pivô foliar se move;
	# a raiz da samambaia permanece apoiada na mesma coordenada do terreno.
	var registro_vegetacao_teste: Dictionary = {}
	for registro in arvores_animadas:
		var candidato := (registro as Dictionary).get("pivo") as Node3D
		if candidato != null and candidato.name == "Pivo_Vegetacao":
			registro_vegetacao_teste = registro
			break
	var pivo_vegetacao_teste := registro_vegetacao_teste.get("pivo") as Node3D
	var raiz_vegetacao_teste := pivo_vegetacao_teste.get_parent() as Node3D if pivo_vegetacao_teste != null else null
	if pivo_vegetacao_teste == null or raiz_vegetacao_teste == null:
		_falhar("Não foi possível localizar uma samambaia com pivô de vento independente.")
		return
	var modelo_vegetacao_teste := raiz_vegetacao_teste.get_node_or_null("Pivo_Vegetacao/ModeloVegetacao")
	if modelo_vegetacao_teste == null or _contar_malhas_com_sombra(modelo_vegetacao_teste) > 0:
		_falhar("A folhagem baixa não pode projetar sombras individuais em massa.")
		return
	if _contar_malhas_com_sombra(casca_teste) == 0:
		_falhar("As árvores principais precisam continuar projetando sombras no terreno.")
		return
	var transformacao_raiz_vegetacao := raiz_vegetacao_teste.transform
	piloto.set("_tempo_vento", 0.0)
	piloto.call("_atualizar_vento_arvores")
	var rotacao_vegetacao_inicial := pivo_vegetacao_teste.rotation
	piloto.set("_tempo_vento", 17.0)
	piloto.call("_atualizar_vento_arvores")
	if rotacao_vegetacao_inicial.distance_to(pivo_vegetacao_teste.rotation) < 0.000001 or raiz_vegetacao_teste.transform != transformacao_raiz_vegetacao:
		_falhar("A vegetação baixa precisa balançar sem deslocar sua base no terreno.")
		return
	if not particulas.emitting or not codigo_particulas.contains("particulas_ambiente.emitting = true") or not codigo_particulas.contains("_criar_particulas_ambiente()"):
		_falhar("O sistema atmosférico precisa ser ativado pelo cenário.")
		return
	if particulas.amount < 32 or particulas.lifetime < 6.0 or particulas.mesh == null:
		_falhar("O pólen precisa ter densidade, duração e malha de renderização válidas.")
		return
	var malha_particulas := particulas.mesh as PrimitiveMesh
	var material_particulas := malha_particulas.material as StandardMaterial3D if malha_particulas != null else null
	if material_particulas == null or material_particulas.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED or material_particulas.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA:
		_falhar("As partículas atmosféricas precisam manter brilho suave e transparência.")
		return

	var seixos_margem := 0
	for filho_ambiente in piloto.get_children():
		if filho_ambiente.name.begins_with("Seixos_Riacho_"):
			seixos_margem += 1
	if seixos_margem < 14:
		_falhar("O riacho precisa ter cascalho descontínuo nas duas margens, integrado ao relevo.")
		return
	if not codigo_piloto_tem_distribuicao_rio():
		_falhar("O cascalho das margens precisa usar semente determinística e amostragem ao longo da curva do riacho.")
		return
	# A serapilheira deve ser uma malha real, colorida por vértice e
	# conformada ao relevo, não uma textura plana ou um caminho disfarçado.
	var serapilheira := piloto.get_node_or_null("Musgo_e_Serapilheira") as MeshInstance3D
	if serapilheira == null or serapilheira.mesh == null or serapilheira.mesh.get_surface_count() == 0:
		_falhar("Os tapetes orgânicos de musgo e folhas não foram gerados.")
		return
	var material_serapilheira := serapilheira.mesh.surface_get_material(0) as StandardMaterial3D
	if material_serapilheira == null or not material_serapilheira.vertex_color_use_as_albedo or material_serapilheira.roughness < 0.95:
		_falhar("O musgo e as folhas precisam usar cores por vértice e acabamento natural fosco.")
		return
	var manchas_umidas := piloto.get_node_or_null("Manchas_Terra_Umida") as MeshInstance3D
	if manchas_umidas == null or manchas_umidas.mesh == null or manchas_umidas.mesh.get_surface_count() == 0:
		_falhar("As transições de solo úmido precisam aparecer como manchas orgânicas separadas.")
		return
	var material_umido := manchas_umidas.material_override as StandardMaterial3D
	if material_umido == null or not material_umido.vertex_color_use_as_albedo or material_umido.roughness < 0.95:
		_falhar("As manchas de terra úmida precisam manter cores por vértice e acabamento fosco.")
		return
	if not codigo_piloto.contains("func _criar_manchas_lodo_margem() -> void:") or not codigo_piloto.contains("gerador.seed = 12042026") or not codigo_piloto.contains("_influencia_umidade_riacho(centro.x, centro.y)"):
		_falhar("A transição de solo úmido precisa depender do campo orgânico de umidade do riacho.")
		return
	# Juncos aparecem em touceiras pequenas, no campo de umidade do riacho,
	# usando modelos 3D importados e sem formar uma linha contínua.
	var quantidade_juncos := 0
	for filho_junco in piloto.get_children():
		if not filho_junco.name.begins_with("Junco_Riacho_"):
			continue
		quantidade_juncos += 1
		if filho_junco.get_child_count() < 2 or filho_junco.get_child_count() > 4:
			_falhar("Cada touceira do riacho precisa reunir de dois a quatro brotos.")
			return
		for broto in filho_junco.get_children():
			if not broto is Node3D or _encontrar_malha(broto) == null:
				_falhar("Os juncos precisam usar modelos de vegetação 3D com malha real.")
				return
	if quantidade_juncos < 8:
		_falhar("A transição úmida precisa de pelo menos oito touceiras de vegetação.")
		return
	if not codigo_piloto.contains("func _criar_touceiras_juncos_riacho() -> void:") or not codigo_piloto.contains("gerador.seed = 41212027") or not codigo_piloto.contains("_influencia_umidade_riacho(centro.x, centro.y)") or not codigo_piloto.contains("centro.distance_squared_to(existente) < 2.25") or not codigo_piloto.contains("_alinhar_ao_relevo(touceira, centro.x, centro.y, 0.42)"):
		_falhar("As touceiras precisam ser determinísticas, espaçadas, guiadas pela umidade e alinhadas ao relevo.")
		return
	var galhos := piloto.get_node_or_null("Galhos_Caidos") as MeshInstance3D
	if galhos == null or galhos.mesh == null or galhos.mesh.get_surface_count() == 0:
		_falhar("Os galhos caídos precisam formar uma camada discreta sobre o solo.")
		return
	var material_galhos := galhos.material_override as StandardMaterial3D
	if material_galhos == null or not material_galhos.vertex_color_use_as_albedo or material_galhos.roughness < 0.95:
		_falhar("Os galhos precisam preservar variação natural de cor e acabamento fosco.")
		return
	if not codigo_piloto.contains("func _criar_galhos_caidos() -> void:") or not codigo_piloto.contains("gerador.seed = 9142026") or not codigo_piloto.contains("_altura_terreno(centro_a.x, centro_a.y) + 0.035") or not codigo_piloto.contains("for tentativa in range(180)"):
		_falhar("Os galhos caídos precisam ser determinísticos, irregulares e conformados ao relevo.")
		return
	if not codigo_piloto.contains("func _criar_manchas_musgo_serapilheira() -> void:") or not codigo_piloto.contains("gerador.seed = 8042026") or not codigo_piloto.contains("_altura_terreno(ponto_a.x, ponto_a.y) + 0.019"):
		_falhar("A serapilheira precisa ser determinística, irregular e ajustada ao relevo.")
		return

	var terreno := piloto.get_node_or_null("Terreno") as MeshInstance3D
	if terreno == null or terreno.mesh == null or terreno.mesh.get_surface_count() == 0:
		_falhar("A malha do terreno 2.5D não foi gerada.")
		return
	var extensao_terreno := terreno.mesh.get_aabb().size
	if extensao_terreno.x < 118.0 or extensao_terreno.z < 118.0:
		_falhar("O terreno precisa ultrapassar o enquadramento para esconder bordas retangulares.")
		return
	var material_solo := terreno.mesh.surface_get_material(0) as ShaderMaterial
	if material_solo == null or material_solo.shader == null:
		_falhar("O terreno precisa usar o shader procedural dedicado.")
		return

	# A colisão deve reproduzir a mesma amostragem vertical da malha,
	# e não apenas existir como um volume físico separado.
	var corpo_terreno := piloto.get_node_or_null("ColisaoTerreno") as StaticBody3D
	var colisao_terreno := corpo_terreno.get_node_or_null("CollisionShape3D") as CollisionShape3D if corpo_terreno != null else null
	if corpo_terreno == null or colisao_terreno == null or not (colisao_terreno.shape is HeightMapShape3D) or corpo_terreno.collision_layer != 2:
		_falhar("O piso precisa ter HeightMapShape3D ativo na camada física exclusiva.")
		return
	var heightmap := colisao_terreno.shape as HeightMapShape3D
	var largura_esperada := 121
	if heightmap.map_width != largura_esperada or heightmap.map_depth != largura_esperada or heightmap.map_data.size() != largura_esperada * largura_esperada:
		_falhar("O heightmap precisa cobrir os 121 × 121 vértices da malha.")
		return
	var indice_centro := (largura_esperada / 2) * largura_esperada + largura_esperada / 2
	var altura_colisao_centro := float(heightmap.map_data[indice_centro]) * colisao_terreno.scale.y
	var altura_malha_centro := float(piloto.call("_altura_terreno", 0.0, 0.0))
	if absf(altura_colisao_centro - altura_malha_centro) > 0.001:
		_falhar("A altura física central diverge da superfície visual do terreno.")
		return
	await physics_frame
	await physics_frame
	var estado_fisico := piloto.get_world_3d().direct_space_state
	for ponto_teste in [Vector2.ZERO, Vector2(-4.0, 0.0), Vector2(4.0, 0.0), Vector2(0.0, -4.0), Vector2(0.0, 4.0)]:
		var consulta := PhysicsRayQueryParameters3D.create(
			Vector3(ponto_teste.x, 50.0, ponto_teste.y),
			Vector3(ponto_teste.x, -50.0, ponto_teste.y)
		)
		consulta.collision_mask = 2
		consulta.collide_with_areas = false
		consulta.collide_with_bodies = true
		consulta.hit_back_faces = true
		var impacto := estado_fisico.intersect_ray(consulta)
		if impacto.is_empty() or impacto.get("collider") != corpo_terreno:
			_falhar("A colisão caminhável do terreno falhou no ponto %s." % ponto_teste)
			return
	# O centro de circulação deve permanecer estável, mas a mata ao redor
	# precisa ter variação real de altura, não apenas textura e árvores 3D.
	var altura_centro := float(piloto.call("_altura_terreno", 0.0, 0.0))
	# Protege a borda contra regressão para uma elipse/círculo regular:
	# o relevo deve deformar o domínio em dois eixos e somar irregularidade
	# de baixa frequência, sem introduzir qualquer trilha direcional.
	if not codigo_piloto.contains("func _criar_marco_rochoso_oculto() -> void:") or not codigo_piloto.contains("func _aplicar_material_folhas_verdes(no: Node) -> void:"):
		_falhar("Os helpers usados na geração do marco rochoso e nos materiais das folhas precisam estar declarados no piloto.")
		return
	if not codigo_piloto.contains("_criar_manchas_transicao_interior()") or not codigo_piloto.contains("_criar_arbusto(arbusto_pos, indice + 300)") or not codigo_piloto.contains("var densidade := ruido_manchas.get_noise_2d") or not codigo_piloto.contains("gerador.seed = 6122027") or not codigo_piloto.contains("for tentativa in range(190)") or not codigo_piloto.contains("var espacamento := 2.9") or not codigo_piloto.contains("primeira.distance_squared_to(existente)") or not codigo_piloto.contains("gerador.seed = 9021026") or not codigo_piloto.contains("gerador.seed = 7319027") or not codigo_piloto.contains("for tentativa in range(420)") or not codigo_piloto.contains("var distancia_minima := 2.4") or not codigo_piloto.contains("for tentativa in range(720)") or not codigo_piloto.contains("posicao.distance_squared_to(existente) < espaco_minimo * espaco_minimo") or not codigo_piloto.contains("var espaco_minimo := lerpf(2.7, 4.8") or not codigo_piloto.contains("var limite_interno := 20.0") or not codigo_piloto.contains("var limite_externo := 59.0"):
		_falhar("Os maciços internos precisam combinar árvores e sub-bosque em posições orgânicas.")
		return
	if not codigo_piloto.contains("ruido_subbosque.get_noise_2d(centro.x - 67.0, centro.y + 21.0)") or not codigo_piloto.contains("ruido_subbosque.get_noise_2d(centro.x + 39.0, centro.y - 57.0)") or not codigo_piloto.contains("gerador.seed = 19062027") or not codigo_piloto.contains("for tentativa in range(420)") or not codigo_piloto.contains("var dentro_da_mata := distancia_nucleo > limite_interno and distancia_borda < limite_externo") or not codigo_piloto.contains("posicao.distance_squared_to(existente) < 12.25") or not codigo_piloto.contains("for tentativa in range(520)") or not codigo_piloto.contains("limite_interno") or not codigo_piloto.contains("limite_externo"):
		_falhar("O sub-bosque e a cobertura do solo precisam de distribuição orgânica sem oscilações em grade.")
		return
	if codigo_piloto.contains("sin(float(x * 17 + z * 31))") or codigo_piloto.contains("cos(float(x * 11 - z * 23))"):
		_falhar("A distribuição da mata não pode voltar a usar deslocamentos periódicos em grade.")
		return
	if not codigo_piloto.contains("var dobra_x") or not codigo_piloto.contains("var dobra_z") or not codigo_piloto.contains("var irregularidade") or not codigo_piloto.contains("var recorte_organico") or not codigo_piloto.contains(") * 2.15") or not codigo_piloto.contains(") * 1.25") or not codigo_piloto.contains(") * 0.65") or codigo_piloto.contains("angulo_borda"):
		_falhar("A borda da clareira precisa manter deformação orgânica em dois eixos e variação assimétrica por setor.")
		return
	var inicio_relevo := codigo_piloto.find("func _altura_terreno(")
	var fim_relevo := codigo_piloto.find("\n\nfunc _material_solo()", inicio_relevo)
	var codigo_relevo := codigo_piloto.substr(inicio_relevo, fim_relevo - inicio_relevo)
	if codigo_relevo.contains("sin(x * 0.17") or codigo_relevo.contains("sin(x * 0.24") or codigo_relevo.contains("cos(z * 0.19"):
		_falhar("O relevo não pode voltar a usar ondulações periódicas que criam padrões artificiais.")
		return
	if not codigo_relevo.contains(") * 2.15") or not codigo_relevo.contains(") * 1.05") or not codigo_relevo.contains(") * 0.38"):
		_falhar("O relevo da floresta precisa combinar lombas largas, médias e detalhes suaves.")
		return
	var altura_minima := INF
	var altura_maxima := -INF
	for z_relevo in range(-48, 49, 8):
		for x_relevo in range(-48, 49, 8):
			if Vector2(float(x_relevo), float(z_relevo)).length() < 24.0:
				continue
			var altura := float(piloto.call("_altura_terreno", float(x_relevo), float(z_relevo)))
			altura_minima = minf(altura_minima, altura)
			altura_maxima = maxf(altura_maxima, altura)
	if absf(altura_centro + 0.14) > 0.02 or altura_maxima - altura_minima < 0.8:
		_falhar("A clareira precisa manter o núcleo plano e apresentar relevo perceptível na mata ao redor.")
		return
	var codigo_solo := material_solo.shader.code
	if not codigo_solo.contains("noise2d") or not codigo_solo.contains("COLOR.rgb"):
		_falhar("O shader do piso precisa combinar ruído em escalas diferentes com a cor de vértice.")
		return
	if not codigo_solo.contains("vec2 dobra") or not codigo_solo.contains("float placas_humus") or not codigo_solo.contains("float solo_exposto") or not codigo_solo.contains("campo * 5.1"):
		_falhar("O piso precisa de manchas de húmus e solo exposto com distorção orgânica em múltiplas escalas.")
		return
	if not codigo_solo.contains("manchas_solo") or not codigo_solo.contains("terra_umida"):
		_falhar("O solo precisa ter manchas orgânicas discretas de terra e húmus, sem faixas de trilha.")
		return
	if not codigo_solo.contains("umidade_micro") or not codigo_solo.contains("ROUGHNESS = rugosidade") or not codigo_solo.contains("AO = 1.0 - oclusao_macia"):
		_falhar("O piso precisa variar suavemente umidade, rugosidade e oclusão para evitar aparência plana e plástica.")
		return
	var prado := piloto.get_node_or_null("Prado_Visual") as MeshInstance3D
	if prado == null or prado.mesh == null or prado.mesh.get_surface_count() == 0:
		_falhar("A textura vetorial orgânica da clareira não foi integrada ao terreno 3D.")
		return
	var material_prado := prado.mesh.surface_get_material(0) as StandardMaterial3D
	if material_prado == null or material_prado.albedo_texture == null or material_prado.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA:
		_falhar("O prado 3D precisa preservar a transparência da arte vetorial da clareira.")
		return
	if piloto.get_node_or_null("Camera3D") == null:
		_falhar("A câmera superior inclinada não foi criada.")
		return
	var camera := piloto.get_node("Camera3D") as Camera3D
	if not is_equal_approx(camera.size, 32.0):
		_falhar("A câmera externa deve manter o enquadramento 2.5D aprovado para a exploração.")
		return
	var centro_cidade := Vector2(1260.0, 1010.0)
	if not bool(piloto.call("deve_usar_camera_cidade", centro_cidade + Vector2(168.0, 0.0), false)):
		_falhar("A câmera deve iniciar a transição ao cruzar o limite do portão de Aurélia.")
		return
	if bool(piloto.call("deve_usar_camera_cidade", centro_cidade + Vector2(174.0, 0.0), false)):
		_falhar("A câmera não deve antecipar a transição antes de atravessar o portão.")
		return
	if not bool(piloto.call("deve_usar_camera_cidade", centro_cidade + Vector2(185.0, 0.0), true)):
		_falhar("A câmera deve preservar o modo cidade durante a pequena margem de retorno.")
		return
	if bool(piloto.call("deve_usar_camera_cidade", centro_cidade + Vector2(191.0, 0.0), true)):
		_falhar("A câmera deve retornar suavemente ao modo de exploração após deixar Aurélia.")
		return
	var personagem_25d := piloto.get_node_or_null("Personagem_2_5D") as Node3D
	if personagem_25d == null:
		_falhar("O avatar do personagem não foi integrado ao cenário 2.5D.")
		return
	var avatar_3d := personagem_25d.get_node_or_null("AvatarPixelado_3D") as Sprite3D
	if avatar_3d == null or avatar_3d.texture == null:
		_falhar("O avatar 3D precisa exibir a textura renderizada do personagem real.")
		return
	var viewport_avatar := piloto.get_node_or_null("ViewportAvatarEquipado") as SubViewport
	if viewport_avatar == null or viewport_avatar.size != Vector2i(96, 96) or not viewport_avatar.transparent_bg:
		_falhar("O avatar equipado precisa vir de um SubViewport transparente em resolução controlada.")
		return
	if viewport_avatar.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
		_falhar("O SubViewport precisa atualizar continuamente a aparência equipada do personagem.")
		return
	if avatar_3d.texture != viewport_avatar.get_texture() or avatar_3d.texture.get_size() != Vector2(96.0, 96.0):
		_falhar("O Sprite3D precisa consumir diretamente a textura viva do SubViewport, sem cópia ou resolução divergente.")
		return
	var origem_autoritativa := piloto.get("_origem_jogador_2d_25d") as Node2D
	if origem_autoritativa == null or origem_autoritativa.global_position != Vector2(1190.0, 1400.0):
		_falhar("A origem 2D autoritativa precisa existir separada da representação visual 3D.")
		return
	if avatar_3d.billboard != BaseMaterial3D.BILLBOARD_ENABLED:
		_falhar("O avatar precisa acompanhar a câmera 3D por billboard.")
		return

	# A posição 2D continua sendo a origem autoritativa: 100 px para leste
	# e 100 px para norte precisam virar +10 X e -10 Z no espaço local 3D.
	piloto.sincronizar_posicao_jogador_2d(Vector2(1290.0, 1300.0), 0.8, Vector2.RIGHT)
	if origem_autoritativa.global_position != Vector2(1290.0, 1300.0):
		_falhar("A sincronização visual não pode deslocar a origem 2D que representa o estado do mundo.")
		return
	var camera_seguindo := piloto.get_node("Camera3D") as Camera3D
	if absf(camera_seguindo.position.x - personagem_25d.position.x) > 0.001 or absf(camera_seguindo.position.z - (personagem_25d.position.z + 24.0)) > 0.001:
		_falhar("A câmera 2.5D precisa acompanhar a posição projetada do jogador sem alterar sua posição autoritativa.")
		return
	# Após novo movimento e um frame, a câmera deve continuar presa ao ator projetado.
	piloto.sincronizar_posicao_jogador_2d(Vector2(1390.0, 1350.0), 0.8, Vector2.RIGHT)
	await process_frame
	if absf(camera_seguindo.position.x - personagem_25d.position.x) > 0.001 or absf(camera_seguindo.position.z - (personagem_25d.position.z + 24.0)) > 0.001:
		_falhar("A câmera 2.5D perdeu o acompanhamento contínuo após o movimento do jogador.")
		return
	piloto.sincronizar_posicao_jogador_2d(Vector2(1290.0, 1300.0), 0.8, Vector2.RIGHT)
	await process_frame
	var posicao_visual_3d: Vector3 = personagem_25d.position
	if absf(posicao_visual_3d.x - 10.0) > 0.001 or absf(posicao_visual_3d.z + 10.0) > 0.001:
		_falhar("A conversão 2D para 3D não preservou escala ou orientação dos eixos.")
		return
	var posicao_recuperada: Vector2 = piloto.obter_posicao_mundo_2d_do_avatar()
	if posicao_recuperada.distance_to(Vector2(1290.0, 1300.0)) > 0.001:
		_falhar("A conversão inversa 3D para 2D perdeu a posição original.")
		return
	piloto.sincronizar_posicao_jogador_2d(Vector2(1190.0, 1400.0))
	if piloto.get_node_or_null("LuzPrincipal") == null:
		_falhar("A luz principal do ambiente não foi criada.")
		return

	var arvores := 0
	var arbustos := 0
	for filho in piloto.get_children():
		if filho.name.begins_with("Arvore_"):
			arvores += 1
		elif filho.name.begins_with("Arbusto_"):
			arbustos += 1
	if arvores < 80:
		_falhar("A região precisa continuar com mata densa além do núcleo da Clareira, sem terminar numa borda curta.")
		return
	var raizes_arvore_contadas := 0
	for arvore_raiz in piloto.get_children():
		if not arvore_raiz.name.begins_with("Arvore_"):
			continue
		var raizes := arvore_raiz.get_node_or_null("Raizes_Arvore_" + arvore_raiz.name.trim_prefix("Arvore_")) as Node3D
		if raizes == null or raizes.position.y < 0.0:
			_falhar("Cada árvore precisa de raízes superficiais assentadas acima do solo.")
			return
		var malha_raizes := raizes.get_node_or_null("Malha_Raizes") as MeshInstance3D
		if malha_raizes == null or malha_raizes.mesh == null or malha_raizes.mesh.get_surface_count() == 0:
			_falhar("As raízes precisam ser geometria 3D real, não um marcador visual vazio.")
			return
		var material_raizes := malha_raizes.mesh.surface_get_material(0) as StandardMaterial3D
		if material_raizes == null or material_raizes.roughness < 0.85:
			_falhar("As raízes precisam preservar acabamento de madeira fosca.")
			return
		raizes_arvore_contadas += 1
	if raizes_arvore_contadas < 80:
		_falhar("A integração tronco-solo precisa estar presente em toda a mata gerada.")
		return
	var codigo_raizes := FileAccess.get_file_as_string("res://scripts/prototipo_clareira_25d.gd")
	if not codigo_raizes.contains("func _criar_raizes_arvore(") or not codigo_raizes.contains("func _adicionar_triangulo(") or not codigo_raizes.contains("func _adicionar_triangulo_raiz(") or not codigo_raizes.contains("func _ponto_raiz_ajustado(") or not codigo_raizes.contains("_altura_terreno(arvore.position.x + ponto.x, arvore.position.z + ponto.z)") or not codigo_raizes.contains("_criar_raizes_arvore(arvore, variante, escala)"):
		_falhar("A base das árvores precisa ser construída por geometria de raízes em cunha, com escala determinística.")
		return
	if not codigo_raizes.contains("_alinhar_ao_relevo(samambaia, posicao.x, posicao.y, 0.34)") or not codigo_raizes.contains("_alinhar_ao_relevo(samambaia, posicoes[indice].x, posicoes[indice].y, 0.34)"):
		_falhar("As samambaias do bosque distante e do prado precisam acompanhar a inclinação local.")
		return
	if not codigo_raizes.contains("_alinhar_ao_relevo(grupo, posicoes[indice].x, posicoes[indice].y, 0.18)") or not codigo_raizes.contains("_alinhar_ao_relevo(grupo, centro.x, centro.y, 0.16)") or not codigo_raizes.contains("_alinhar_ao_relevo(pedra, posicoes[indice].x, posicoes[indice].y, 0.14)"):
		_falhar("Pedras, cascalho e rochas precisam assentar suavemente nas encostas sem perder sua silhueta.")
		return
	var arvores_distantes := 0
	for filho in piloto.get_children():
		if filho.name.begins_with("Arvore_") and filho is Node3D:
			var arvore_distante := filho as Node3D
			if Vector2(arvore_distante.position.x, arvore_distante.position.z).length() > 30.0:
				arvores_distantes += 1
	if arvores_distantes < 35:
		_falhar("A expansão da floresta precisa criar profundidade e continuidade ao redor da clareira.")
		return
		_falhar("O piloto precisa de pelo menos 36 árvores em primeiro, segundo e terceiro plano para formar mata ao redor da clareira.")
		return
	var arbustos_distantes := 0
	var samambaias_distantes := 0
	for filho_mata in piloto.get_children():
		if filho_mata is Node3D:
			var posicao_mata := Vector2((filho_mata as Node3D).position.x, (filho_mata as Node3D).position.z)
			if posicao_mata.length() > 30.0:
				if filho_mata.name.begins_with("Arbusto_"):
					arbustos_distantes += 1
				elif filho_mata.name.begins_with("Samambaia_Mata_"):
					samambaias_distantes += 1
	if arbustos_distantes < 10 or samambaias_distantes < 20:
		_falhar("A mata profunda precisa de sub-bosque próprio, com arbustos e samambaias entre as árvores.")
		return
	var distribuicao_modelos: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0]
	var escala_primeira := Vector3.ZERO
	var cor_folhas_primeira := Color.BLACK
	var cor_folhas_segunda := Color.BLACK
	for indice_arvore in range(38):
		var arvore_importada := piloto.get_node_or_null("Arvore_%02d" % indice_arvore) as Node3D
		if arvore_importada == null:
			_falhar("A árvore %02d do bosque não foi criada." % indice_arvore)
			return
		var indice_modelo := posmod(indice_arvore, 8)
		var modelo_importado := arvore_importada.get_node_or_null("ModeloQuaternius_%d" % indice_modelo)
		if modelo_importado == null:
			_falhar("A árvore %02d não usa a variação Quaternius esperada." % indice_arvore)
			return
		var casca_separada := modelo_importado.get_node_or_null("Malha_Casca") as Node3D
		var folhagem_separada := modelo_importado.get_node_or_null("Pivo_Folhagem") as Node3D
		var malha_casca_importada := _encontrar_malha(casca_separada) if casca_separada != null else null
		var malha_folhas_importada := _encontrar_malha(folhagem_separada) if folhagem_separada != null else null
		if malha_casca_importada == null or malha_folhas_importada == null or malha_casca_importada.mesh == null or malha_folhas_importada.mesh == null or malha_casca_importada.mesh.get_surface_count() != 1 or malha_folhas_importada.mesh.get_surface_count() != 1:
			_falhar("As árvores importadas precisam manter casca e folhagem em malhas independentes.")
			return
		var material_folhas_importado := malha_folhas_importada.get_active_material(0) as StandardMaterial3D
		if material_folhas_importado == null or material_folhas_importado.albedo_texture == null:
			_falhar("A textura original das folhas Quaternius não foi preservada.")
			return
		if material_folhas_importado.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
			_falhar("A transparência recortada das folhas precisa ser preservada no material importado.")
			return
		if indice_arvore == 0:
			cor_folhas_primeira = material_folhas_importado.albedo_color
		elif indice_arvore == 1:
			cor_folhas_segunda = material_folhas_importado.albedo_color
		if indice_arvore == 0:
			var material_casca := malha_casca_importada.get_active_material(0) as StandardMaterial3D
			if material_casca == null or material_casca.vertex_color_use_as_albedo:
				_falhar("Os troncos precisam usar uma madeira castanha consistente, sem cores rosadas de vértice.")
				return

		if indice_arvore == 0:
			escala_primeira = modelo_importado.scale
		elif indice_arvore == 1 and escala_primeira.distance_to(modelo_importado.scale) < 0.08:
			_falhar("As árvores importadas precisam variar escala e proporção.")
			return
		distribuicao_modelos[indice_modelo] += 1
	for quantidade_modelo in distribuicao_modelos:
		if quantidade_modelo < 4:
			_falhar("As oito espécies Quaternius precisam aparecer distribuídas pela mata.")
			return
	var cor_folhas_a := Vector3(cor_folhas_primeira.r, cor_folhas_primeira.g, cor_folhas_primeira.b)
	var cor_folhas_b := Vector3(cor_folhas_segunda.r, cor_folhas_segunda.g, cor_folhas_segunda.b)
	if cor_folhas_a.distance_to(cor_folhas_b) < 0.04:
		_falhar("As copas das árvores precisam ter variações tonais discretas.")
		return
	if arbustos < 18:
		_falhar("A mata precisa de pelo menos dezoito arbustos em grupos irregulares.")
		return
	var primeiro_arbusto := piloto.get_node_or_null("Arbusto_00") as Node3D
	if primeiro_arbusto == null:
		_falhar("O primeiro arbusto do sub-bosque não foi criado.")
		return
	var modelo_arbusto := primeiro_arbusto.get_node_or_null("ModeloArbusto")
	if modelo_arbusto == null:
		_falhar("O sub-bosque precisa usar o modelo Quaternius CC0, não massas geométricas provisórias.")
		return
	var malha_arbusto := _encontrar_malha(modelo_arbusto)
	if malha_arbusto == null or malha_arbusto.mesh == null:
		_falhar("Os arbustos precisam usar malhas 3D reais do MegaKit.")
		return
	if modelo_arbusto.scale.x < 0.7 or modelo_arbusto.scale.x > 1.5:
		_falhar("Os arbustos importados precisam manter escala legível e variar sem exagero.")
		return
	var material_arbusto := malha_arbusto.get_active_material(0) as StandardMaterial3D
	if material_arbusto == null or material_arbusto.albedo_texture == null:
		_falhar("A textura original verde dos arbustos precisa ser preservada.")
		return
	if material_arbusto.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
		_falhar("As folhas dos arbustos precisam preservar o recorte alfa.")
		return
	if material_arbusto.vertex_color_use_as_albedo:
		_falhar("As cores de vértice não podem tingir a textura dos arbustos.")
		return
	if _contar_malhas_com_sombra(modelo_arbusto) > 0:
		_falhar("Os arbustos não podem voltar a projetar sombras individuais em massa.")
		return
	var variacoes_arbusto: Array[bool] = [false, false, false]
	for raiz_arbusto in piloto.get_children():
		if not raiz_arbusto.name.begins_with("Arbusto_"):
			continue
		var sufixo_arbusto := raiz_arbusto.name.trim_prefix("Arbusto_")
		# O marco rochoso possui um arbusto de cobertura próprio, fora da
		# série numerada do sub-bosque; ele não participa da contagem de variantes.
		if not sufixo_arbusto.is_valid_int():
			continue
		var modelo := raiz_arbusto.get_node_or_null("ModeloArbusto") if raiz_arbusto is Node else null
		if modelo == null:
			_falhar("O arbusto %s não possui um modelo do pacote." % sufixo_arbusto)
			return
		var indice_variante := int(modelo.get_meta("variante_modelo", -1))
		if indice_variante < 0 or indice_variante >= variacoes_arbusto.size():
			_falhar("O arbusto %s não possui uma variação reconhecida." % sufixo_arbusto)
			return
		variacoes_arbusto[indice_variante] = true
	for possui_variacao in variacoes_arbusto:
		if not possui_variacao:
			_falhar("As três silhuetas reais de arbustos precisam aparecer na mata.")
			return
	if piloto.get_node_or_null("Arbusto_00/CompanheiroArbusto") == null:
		_falhar("As touceiras precisam combinar arbustos maiores com plantas companheiras.")
		return
	var quantidade_samambaias := 0
	for filho in piloto.get_children():
		if filho.name.begins_with("Samambaia_"):
			quantidade_samambaias += 1
	if quantidade_samambaias < 24:
		_falhar("O sub-bosque precisa manter pelo menos vinte e quatro samambaias 3D importadas.")
		return
	var samambaia := piloto.get_node_or_null("Samambaia_00") as Node3D
	var modelo_samambaia := samambaia.get_node_or_null("Pivo_Vegetacao/ModeloVegetacao") if samambaia != null else null
	var malha_samambaia := _encontrar_malha(modelo_samambaia) if modelo_samambaia != null else null
	if malha_samambaia == null or malha_samambaia.mesh == null:
		_falhar("A samambaia precisa usar um modelo 3D real do MegaKit.")
		return
	var material_samambaia := malha_samambaia.get_active_material(0) as StandardMaterial3D
	if material_samambaia == null or material_samambaia.albedo_texture == null:
		_falhar("A textura original das samambaias precisa ser preservada.")
		return
	if material_samambaia.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
		_falhar("As folhas das samambaias precisam preservar o recorte alfa.")
		return
	# As manchas do sub-bosque e do capim devem ser reproduzíveis entre
	# clientes, sem posições manuais ou padrões em anel.
	if not codigo_piloto.contains("gerador.seed = 28062027") or not codigo_piloto.contains("for tentativa in range(260)") or not codigo_piloto.contains("gerador.randf_range(-23.0, 23.0)") or not codigo_piloto.contains("limite_nucleo := 7.0 + ruido.get_noise_2d") or not codigo_piloto.contains("limite_mata := 23.0 + ruido.get_noise_2d") or not codigo_piloto.contains("posicao.distance_squared_to(existente) < 2.56"):
		_falhar("As samambaias precisam de amostragem cartesiana, máscaras orgânicas, espaçamento e semente determinística.")
		return
	if not codigo_piloto.contains("gerador.seed = 29062027") or not codigo_piloto.contains("for tentativa in range(240)") or not codigo_piloto.contains("gerador.randf_range(-22.0, 22.0)") or not codigo_piloto.contains("limite_nucleo := 7.8 + ruido.get_noise_2d") or not codigo_piloto.contains("limite_prado := 22.0 + ruido.get_noise_2d") or not codigo_piloto.contains("posicao.distance_squared_to(existente) < 4.0"):
		_falhar("O capim precisa de amostragem cartesiana, máscaras orgânicas, espaçamento e semente determinística.")
		return
	if codigo_piloto.contains("Vector2(-10.2, -10.0)") or codigo_piloto.contains("Vector2(-15.0, -8.8)"):
		_falhar("O sub-bosque ainda contém a antiga distribuição manual em anel.")
		return
	var quantidade_grama := 0
	var quantidade_flores := 0
	var quantidade_cogumelos := 0
	var quantidade_pedras := 0
	for filho in piloto.get_children():
		if filho.name.begins_with("Grama_"):
			quantidade_grama += 1
		elif filho.name.begins_with("Flores_"):
			quantidade_flores += 1
		elif filho.name.begins_with("Cogumelos_"):
			quantidade_cogumelos += 1
		elif filho.name.begins_with("Pedra_"):
			quantidade_pedras += 1
	if quantidade_grama < 12 or quantidade_flores < 8 or quantidade_cogumelos < 6 or quantidade_pedras < 9:
		_falhar("Capim, flores, cogumelos e rochas precisam aparecer em grupos suficientes para dar identidade ao bioma.")
		return
	if not codigo_piloto.contains("gerador.seed = 4122027") or not codigo_piloto.contains("for tentativa in range(420)") or not codigo_piloto.contains("gerador.randf_range(-25.0, 25.0)") or not codigo_piloto.contains("limite_nucleo := 6.8 + ruido.get_noise_2d") or not codigo_piloto.contains("limite_prado := 24.0 + ruido.get_noise_2d") or not codigo_piloto.contains("distancia_nucleo < limite_nucleo or distancia_borda > limite_prado") or not codigo_piloto.contains("candidata.distance_squared_to(existente) < 9.0") or codigo_piloto.contains("candidata.length() < 9.5 or candidata.length() > 27.0"):
		_falhar("Os cogumelos precisam surgir em manchas úmidas irregulares por amostragem contínua determinística, sem coroa circular.")
		return
	if not codigo_piloto.contains("gerador.seed = 30062027") or not codigo_piloto.contains("for tentativa in range(220)") or not codigo_piloto.contains("gerador.randf_range(-23.0, 23.0)") or not codigo_piloto.contains("borda_nucleo := 7.2 + ruido.get_noise_2d") or not codigo_piloto.contains("limite_prado := 22.8 + ruido.get_noise_2d") or not codigo_piloto.contains("distancia_nucleo < borda_nucleo or distancia_borda > limite_prado") or not codigo_piloto.contains("ruido.get_noise_2d(posicao.x + 59.0, posicao.y - 37.0) < 0.02") or not codigo_piloto.contains("posicao.distance_squared_to(existente) < 7.84") or codigo_piloto.contains("posicao.length() < 8.5 or posicao.length() > 25.0"):
		_falhar("As flores precisam usar amostragem cartesiana com bordas orgânicas deformadas por ruído, espaçamento determinístico e núcleo aberto, sem faixa circular.")
		return
	if codigo_piloto.contains("Vector2(-14.4, -6.0)") or codigo_piloto.contains("Vector2(13.8, -7.4)"):
		_falhar("Os canteiros ainda usam as antigas posições manuais repetitivas.")
		return
	var modelo_flor := piloto.get_node("Flores_00/ModeloFlores") as Node3D
	var malha_flor := _encontrar_malha(modelo_flor)
	if malha_flor == null or malha_flor.mesh == null or malha_flor.mesh.get_surface_count() < 2:
		_falhar("Os canteiros precisam usar os modelos de flores com pétalas e folhas separadas.")
		return
	if _contar_malhas_com_sombra(modelo_flor) > 0:
		_falhar("As flores não podem projetar sombras individuais em massa.")
		return
	var modelo_grama_teste := piloto.get_node_or_null("Grama_00/Pivo_Vegetacao/ModeloVegetacao")
	if modelo_grama_teste == null or _contar_malhas_com_sombra(modelo_grama_teste) > 0:
		_falhar("A grama precisa preservar a animação de vento sem projetar sombras individuais.")
		return
	var modelo_cogumelo_teste := piloto.get_node_or_null("Cogumelos_00/Cogumelo_00")
	if modelo_cogumelo_teste == null or _contar_malhas_com_sombra(modelo_cogumelo_teste) > 0:
		_falhar("Os cogumelos precisam manter o orçamento de sombras reduzido.")
		return
	for superficie_flor in range(malha_flor.mesh.get_surface_count()):
		var material_flor := malha_flor.get_active_material(superficie_flor) as StandardMaterial3D
		if material_flor == null or material_flor.albedo_texture == null:
			_falhar("As texturas das pétalas e folhas precisam ser preservadas.")
			return
	var modelo_pedra := piloto.get_node("Pedra_00/ModeloPedra") as Node3D
	var malha_pedra := _encontrar_malha(modelo_pedra)
	if malha_pedra == null or malha_pedra.mesh == null:
		_falhar("As pedras precisam usar as malhas facetadas do MegaKit.")
		return
	var material_pedra := malha_pedra.get_active_material(0) as StandardMaterial3D
	if material_pedra == null or material_pedra.albedo_texture == null:
		_falhar("A textura original das rochas precisa ser preservada.")
		return
	# Marco secundário descoberto fora do acampamento, sem placa ou trilha.
	var marco_oculto := piloto.get_node_or_null("Formacao_Rochosa_Oculta") as Node3D
	if marco_oculto == null or marco_oculto.get_child_count() != 10:
		_falhar("A floresta precisa conter uma formação rochosa natural escondida entre as árvores.")
		return
	if marco_oculto.get_node_or_null("Samambaia_Base_02") == null or marco_oculto.get_node_or_null("Arbusto_Encobrindo_Rocha") == null:
		_falhar("A formação precisa se misturar à vegetação nativa, sem parecer um conjunto de pedras exposto.")
		return
	if marco_oculto.position.distance_to(Vector3.ZERO) < 25.0:
		_falhar("O marco rochoso deve ficar afastado do acampamento para ser descoberto explorando.")
		return
	var quantidade_touceiras_mata := 0
	var modelos_graminea_mata := 0
	for filho_cobertura in piloto.get_children():
		if not filho_cobertura.name.begins_with("Cobertura_Mata_"):
			continue
		quantidade_touceiras_mata += 1
		if filho_cobertura.get_child_count() < 2 or filho_cobertura.get_child_count() > 4:
			_falhar("Cada mancha de cobertura da mata precisa reunir duas a quatro gramíneas.")
			return
		for pivo_graminea in filho_cobertura.get_children():
			if not pivo_graminea is Node3D:
				_falhar("A cobertura contém um nó que não é Node3D: %s (%s)." % [pivo_graminea.name, pivo_graminea.get_class()])
				return
			if not pivo_graminea.name.begins_with("Pivo_Vegetacao"):
				_falhar("A gramínea não está sob o pivô esperado: %s." % pivo_graminea.name)
				return
			if pivo_graminea.get_child_count() != 1:
				_falhar("O pivô %s contém %d filhos; era esperado exatamente um modelo 3D." % [pivo_graminea.name, pivo_graminea.get_child_count()])
				return
			var graminea := pivo_graminea.get_child(0) as Node3D
			if graminea == null or not graminea.name.begins_with("Graminea_"):
				_falhar("A cobertura rasteira precisa usar modelos 3D importados, não formas provisórias.")
				return
			if _encontrar_malha(graminea) == null:
				_falhar("Uma touceira da mata contém um modelo sem malha 3D.")
				return
			modelos_graminea_mata += 1
	if quantidade_touceiras_mata < 12 or modelos_graminea_mata < 24:
		_falhar("A transição da mata precisa de manchas de cobertura rasteira distribuídas entre árvores e sub-bosque.")
		return
	var inicio_cobertura := codigo_piloto.find("func _criar_cobertura_mata_distante()")
	var fim_cobertura := codigo_piloto.find("\nfunc ", inicio_cobertura + 1)
	var codigo_cobertura := codigo_piloto.substr(inicio_cobertura, fim_cobertura - inicio_cobertura)
	if inicio_cobertura < 0 or fim_cobertura < 0 or not codigo_cobertura.contains("for tentativa in range(520)") or not codigo_cobertura.contains("gerador.randf_range(-57.0, 57.0)") or not codigo_cobertura.contains("var limite_interno := 20.5") or not codigo_cobertura.contains("var limite_externo := 57.0") or codigo_cobertura.contains("sqrt(gerador.randf_range") or codigo_cobertura.contains("var angulo := gerador.randf_range"):
		_falhar("A cobertura da mata precisa usar amostragem cartesiana com bordas deformadas por ruído, sem anel radial.")
		return
	var quantidade_trevos := 0
	var quantidade_seixos := 0
	for filho in piloto.get_children():
		if filho.name.begins_with("Trevos_"):
			quantidade_trevos += 1
		elif filho.name.begins_with("Seixos_"):
			quantidade_seixos += 1
	if quantidade_trevos < 12 or quantidade_seixos < 12:
		_falhar("O solo precisa de doze manchas de trevos e doze grupos de seixos.")
		return
	if not codigo_piloto.contains("gerador.seed = 50262027") or not codigo_piloto.contains("for tentativa in range(420)") or not codigo_piloto.contains("gerador.randf_range(-23.0, 23.0)") or not codigo_piloto.contains("var limite_nucleo := 8.2") or not codigo_piloto.contains("var limite_externo := 22.5") or not codigo_piloto.contains("candidata.distance_squared_to(existente) < 3.24") or codigo_piloto.contains("sqrt(gerador.randf_range(10.2 * 10.2, 22.5 * 22.5))"):
		_falhar("Os trevos precisam de amostragem contínua determinística, espaçamento e preservação do núcleo aberto.")
		return
	if not codigo_piloto.contains("func _alinhar_ao_relevo(") or not codigo_piloto.contains("_altura_terreno(x + intervalo, z)") or not codigo_piloto.contains("_altura_terreno(x, z + intervalo)") or not codigo_piloto.contains("_alinhar_ao_relevo(tufo,") or not codigo_piloto.contains("_alinhar_ao_relevo(canteiro,") or not codigo_piloto.contains("_alinhar_ao_relevo(grupo,") or not codigo_piloto.contains("_alinhar_ao_relevo(mancha,"):
		_falhar("A vegetação rasteira precisa acompanhar a inclinação local do terreno com intensidade controlada.")
		return
	if not codigo_piloto.contains("gerador.seed = 60262027") or not codigo_piloto.contains("for tentativa in range(460)") or not codigo_piloto.contains("gerador.randf_range(-23.0, 23.0)") or not codigo_piloto.contains("var limite_nucleo := 8.8") or not codigo_piloto.contains("var limite_externo := 23.0") or not codigo_piloto.contains("candidata.distance_squared_to(existente) < 5.06") or codigo_piloto.contains("sqrt(gerador.randf_range(10.8 * 10.8, 23.0 * 23.0))"):
		_falhar("Os seixos precisam de amostragem contínua determinística, espaçamento e distribuição fora do núcleo aberto.")
		return
	var trevo := piloto.get_node("Trevos_00/ModeloTrevo_00") as Node3D
	var malha_trevo := _encontrar_malha(trevo)
	if malha_trevo == null or malha_trevo.mesh == null:
		_falhar("Os trevos precisam usar malhas 3D importadas.")
		return
	var material_trevo := malha_trevo.get_active_material(0) as StandardMaterial3D
	if material_trevo == null or material_trevo.albedo_texture == null or material_trevo.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
		_falhar("Os trevos precisam preservar textura e recorte alfa.")
		return
	var seixo := piloto.get_node("Seixos_00/ModeloSeixo_00") as Node3D
	var malha_seixo := _encontrar_malha(seixo)
	if malha_seixo == null or malha_seixo.mesh == null:
		_falhar("Os seixos precisam usar malhas 3D importadas.")
		return
	var material_seixo := malha_seixo.get_active_material(0) as StandardMaterial3D
	if material_seixo == null or material_seixo.albedo_texture == null:
		_falhar("Os seixos precisam preservar a textura mineral original.")
		return
	if piloto.get_node_or_null("Leito_Umido_Rio") == null:
		_falhar("A faixa de solo úmido do riacho não foi criada.")
		return
	if piloto.get_node_or_null("Rio") == null:
		_falhar("O pequeno curso d'água não foi criado.")
		return
	if not codigo_piloto.contains('"Leito_Umido_Rio", pontos, 4.05') or not codigo_piloto.contains('"Rio", pontos, 1.92') or codigo_piloto.contains('"Margem_Rio"'):
		_falhar("O riacho precisa de leito úmido largo e margens sem faixas contínuas que lembrem uma trilha.")
		return
	if not codigo_piloto.contains('_suavizar_curva_agua(pontos, 18)') or not codigo_piloto.contains('var variacao_largura := _ruido_solo.get_noise_2d') or not codigo_piloto.contains('variacao_largura += _ruido.get_noise_2d') or not codigo_piloto.contains('Vector2(-7.5, 3.0)') or codigo_piloto.contains('sin(progresso_largura * TAU'):
		_falhar("O riacho precisa ter curvas densamente suavizadas e largura orgânica, sem pulsação periódica.")
		return
	if not codigo_piloto.contains("_criar_manchas_transicao_interior()") or not codigo_piloto.contains("var densidade := ruido_manchas.get_noise_2d"):
		_falhar("A transição precisa ter maciços descontínuos avançando para dentro do prado, sem fechar o acampamento.")
		return
	if not codigo_piloto.contains('x * 0.34 + 83.0') or not codigo_piloto.contains('x * 0.62 - 14.0'):
		_falhar("A transição entre clareira e mata precisa ter irregularidade em múltiplas escalas.")
		return
	var rio := piloto.get_node("Rio") as MeshInstance3D
	var material_rio: ShaderMaterial = null
	if rio != null and rio.mesh != null:
		material_rio = rio.mesh.surface_get_material(0) as ShaderMaterial
	if material_rio == null or material_rio.shader == null:
		_falhar("O riacho precisa usar o shader animado de água.")
		return
	if not material_rio.shader.code.contains("TIME") or not material_rio.shader.code.contains("ALBEDO"):
		_falhar("A água precisa ter fluxo e reflexos sutis animados.")
		return
	var codigo_agua := material_rio.shader.code
	if not codigo_agua.contains("ruido_largo") or not codigo_agua.contains("mascara") or not codigo_agua.contains("TIME * 0.22"):
		_falhar("A água precisa de reflexos orgânicos quebrados e movimento suave, sem faixas repetitivas.")
		return
	if not codigo_agua.contains("fresnel_suave") or not codigo_agua.contains("detalhe_ondulacao") or not codigo_agua.contains("normalize(VIEW)"):
		_falhar("A superfície da água precisa de brilho angular sutil e ondulações em múltiplas escalas.")
		return
	if codigo_agua.contains("corrente * 9.4") or codigo_agua.contains("smoothstep(0.82, 0.99"):
		_falhar("O shader antigo ainda cria riscos transversais regulares no riacho.")
		return
	# A terra próxima ao riacho deve ficar mais úmida que o solo distante,
	# com influência suave para evitar uma faixa artificial.
	var umidade_centro := float(piloto.call("_influencia_umidade_riacho", -10.2, -4.8))
	var umidade_distante := float(piloto.call("_influencia_umidade_riacho", 28.0, 28.0))
	if umidade_centro < 0.60 or umidade_distante > 0.001:
		_falhar("A umidade do solo não acompanha o riacho de forma localizada.")
		return
	# Nem mesmo a textura do prado pode sugerir trilhas ou caminhos rurais.
	var arte_prado := FileAccess.get_file_as_string("res://assets/biomas/clareira_solo.svg")
	if arte_prado.contains("Rastros de uso antigo") or arte_prado.contains("M215 389") or arte_prado.contains("M577 555"):
		_falhar("A arte do prado ainda contém marcas de trilha que contradizem a exploração livre.")
		return
	# A clareira deve permitir descoberta por passagens naturais, sem faixas
	# de terra desenhadas nem nós de estrada/trilha artificiais.
	for filho in piloto.get_children():
		if filho.name.begins_with("Trilha_") or filho.name.begins_with("Estrada_"):
			_falhar("A Clareira Inicial não pode conter caminhos artificiais: " + filho.name)
			return
	# Não existe mais uma faixa contínua de margem: as bordas são lidas
	# pelo leito escuro, pedras isoladas e vegetação, sem desenhar uma trilha.
	if piloto.get_node_or_null("Margem_Rio") != null or codigo_piloto.contains('"Margem_Rio"') or not codigo_piloto.contains('func _criar_seixos_riacho() -> void:'):
		_falhar("O riacho não pode voltar a ter uma faixa contínua; as margens devem ser definidas por elementos pontuais.")
		return

	var ambiente_visual := piloto.get_node("Ambiente") as WorldEnvironment
	var luz_visual := piloto.get_node("LuzPrincipal") as DirectionalLight3D
	if ambiente_visual == null or ambiente_visual.environment == null or luz_visual == null:
		_falhar("O piloto precisa expor ambiente e luz 3D para o ciclo dia/noite.")
		return
	if not ambiente_visual.environment.fog_enabled or ambiente_visual.environment.fog_density <= 0.0 or ambiente_visual.environment.fog_depth_end <= ambiente_visual.environment.fog_depth_begin:
		_falhar("A mata distante precisa de névoa de profundidade suave e configurada corretamente.")
		return
	if not ambiente_visual.environment.adjustment_enabled or ambiente_visual.environment.adjustment_contrast < 1.0 or ambiente_visual.environment.adjustment_brightness > 1.0:
		_falhar("O color grading precisa conter os realces do prado e preservar contraste natural.")
		return
	var energia_dia := luz_visual.light_energy
	var energia_ambiente_dia := ambiente_visual.environment.ambient_light_energy
	var opacidade_sombra_dia := luz_visual.shadow_opacity
	var cor_nevoa_dia := ambiente_visual.environment.fog_light_color
	var saturacao_dia := ambiente_visual.environment.adjustment_saturation
	piloto.atualizar_contexto_visual({
		"periodo": "noite",
		"faseLunar": "lua_cheia",
		"eventoCeleste": {"id": "nenhum", "nome": "Céu comum"}
	})
	if float(piloto.get("_alvo_energia_ambiente")) < 0.50 or float(piloto.get("_alvo_energia_luz")) < 0.40:
		_falhar("A luz lunar precisa manter visibilidade para explorar o cenário.")
		return
	if float(piloto.get("_alvo_opacidade_sombra")) > 0.25:
		_falhar("As sombras noturnas precisam ser mais suaves que as diurnas.")
		return
	if float(piloto.get("_alvo_saturacao_color_grade")) >= saturacao_dia or float(piloto.get("_alvo_brilho_color_grade")) < 0.90:
		_falhar("A paleta noturna precisa reduzir a saturação sem escurecer excessivamente a exploração.")
		return
	for _i in range(30):
		await process_frame
	if piloto.contexto_ciclo_visual.get("periodo", "") != "noite":
		_falhar("A iluminação 2.5D não recebeu o período noturno do mundo.")
		return
	if luz_visual.light_energy >= energia_dia or ambiente_visual.environment.ambient_light_energy >= energia_ambiente_dia:
		_falhar("A iluminação direcional e ambiente precisam reduzir suavemente à noite.")
		return
	if luz_visual.shadow_opacity >= opacidade_sombra_dia:
		_falhar("As sombras precisam ficar mais suaves à noite para preservar a leitura da vegetação.")
		return
	var cor_nevoa_noite := Color("#7184aa")
	var distancia_nevoa_alvo := Vector3(ambiente_visual.environment.fog_light_color.r, ambiente_visual.environment.fog_light_color.g, ambiente_visual.environment.fog_light_color.b).distance_to(Vector3(cor_nevoa_noite.r, cor_nevoa_noite.g, cor_nevoa_noite.b))
	var distancia_nevoa_dia := Vector3(cor_nevoa_dia.r, cor_nevoa_dia.g, cor_nevoa_dia.b).distance_to(Vector3(cor_nevoa_noite.r, cor_nevoa_noite.g, cor_nevoa_noite.b))
	if distancia_nevoa_alvo >= distancia_nevoa_dia:
		_falhar("A névoa precisa começar a transição para o tom azulado da noite.")
		return
	if ambiente_visual.environment.adjustment_saturation >= saturacao_dia:
		_falhar("A saturação do cenário precisa fazer uma transição suave para a paleta noturna.")
		return
	piloto.atualizar_contexto_visual({"periodo": "dia"})

	print("TESTE PILOTO 2.5D: 38 árvores com oito espécies Quaternius CC0, arbustos oficiais de três silhuetas, %d samambaias importadas, capim, trevos, seixos, flores, cogumelos, rochas texturizadas, prado vetorial e riacho." % quantidade_samambaias)
	piloto.queue_free()
	quit(0)



func codigo_piloto_tem_distribuicao_rio() -> bool:
	var codigo := FileAccess.get_file_as_string("res://scripts/prototipo_clareira_25d.gd")
	return codigo.contains("func _criar_seixos_riacho()") and codigo.contains("gerador.seed = 7122026") and codigo.contains("_suavizar_curva_agua(pontos, 18)") and codigo.contains("var indice := gerador.randi_range(2, 5)") and codigo.contains("indice += gerador.randi_range(4, 9)") and codigo.contains("Seixos_Riacho_%02d")


func _contar_malhas(no: Node) -> int:
	var total := 1 if no is MeshInstance3D else 0
	for filho in no.get_children():
		total += _contar_malhas(filho)
	return total


func _malhas_tem_corte_distancia(no: Node) -> bool:
	if no is MeshInstance3D and (no as MeshInstance3D).visibility_range_end < 80.0:
		return false
	for filho in no.get_children():
		if not _malhas_tem_corte_distancia(filho):
			return false
	return true


func _encontrar_malha(no: Node) -> MeshInstance3D:
	if no is MeshInstance3D:
		return no as MeshInstance3D
	for filho in no.get_children():
		var encontrada := _encontrar_malha(filho)
		if encontrada != null:
			return encontrada
	return null


func _falhar(mensagem: String) -> void:
	push_error("TESTE PILOTO 2.5D: " + mensagem)
	quit(1)

func _contar_malhas_com_sombra(no: Node) -> int:
	var total := 0
	if no is GeometryInstance3D and (no as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
		total += 1
	for filho in no.get_children():
		total += _contar_malhas_com_sombra(filho)
	return total
