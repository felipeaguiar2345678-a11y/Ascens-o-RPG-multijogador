extends Node3D
class_name MundoReconstrucao3D

const JOGADOR_CENA: PackedScene = preload("res://scenes/3d/jogador_mundo_3d.tscn")
const CONTROLES_CENA: PackedScene = preload("res://scenes/3d/controles_mundo_3d.tscn")
const AVATAR_REMOTO_3D = preload("res://scripts/3d/avatar_personagem_3d.gd")
const ContratoEspacial3D = preload("res://scripts/3d/contrato_espacial_3d.gd")
const ModeloTerreno = preload("res://scripts/3d/modelo_terreno_clareira_3d.gd")
const FaunaEspacial3D = preload("res://scripts/3d/fauna_espacial_3d.gd")
const HorizonteClareira3D = preload("res://scripts/3d/horizonte_clareira_3d.gd")
const IdentidadeClareira3D = preload("res://scripts/3d/identidade_clareira_3d.gd")
const TAMANHO_MUNDO_METROS: float = 80.0
const SEGMENTOS_TERRENO: int = 80
const TAMANHO_CHUNK_TERRENO: float = 20.0
const SEGMENTOS_CHUNK_TERRENO: int = 32
const RAIO_CHUNKS_TERRENO_ATIVOS: int = 1
const SEMENTE_TERRENO: int = 73421
const CAMINHO_NATUREZA := "res://assets/nature/quaternius/megakit/"

var jogador: JogadorMundo3D
var perfil_personagem: Dictionary = {}
var posicao_spawn_inicial_3d: Vector3 = Vector3.ZERO
var _modelo_terreno := ModeloTerreno.new()
var ruido_cor_solo := FastNoiseLite.new()
var ruido_fibra_solo := FastNoiseLite.new()
var _tempo_vento: float = 0.0
var _vegetacao_animada: Array[Dictionary] = []
var _direcao_vento: Vector3 = Vector3(0.82, 0.0, 0.57).normalized()
var _jogadores_remotos: Dictionary = {}
var _snapshots_espaciais_pendentes: Dictionary = {}
var _perfis_remotos_pendentes: Dictionary = {}
var _container_jogadores_remotos: Node3D
var _fauna_espacial_3d: Node3D
var _container_terreno_visual: Node3D
var _container_terreno_colisao: Node3D
var _chunks_terreno: Dictionary = {}
var _chunk_central_terreno: Vector2i = Vector2i(-999, -999)
var _material_terreno_3d: StandardMaterial3D
var _container_vegetacao: Node3D
var _container_colisoes_vegetacao: Node3D
var _agrupador_vegetacao_atual: Node3D
var _agrupador_colisoes_atual: Node3D
var _chunks_vegetacao: Dictionary = {}
var _dados_vegetacao_chunks: Dictionary = {}
var _malhas_vegetacao: Dictionary = {}



func _process(delta: float) -> void:
	_atualizar_vento(delta)
	_atualizar_jogadores_remotos(delta)
	atualizar_streaming_terreno()


func _atualizar_vento(delta: float) -> void:
	_tempo_vento += delta
	for indice_grupo in range(_vegetacao_animada.size() - 1, -1, -1):
		var grupo: Dictionary = _vegetacao_animada[indice_grupo]
		# Não faça cast tipado antes de validar: referências a nós já liberados
		# podem disparar "Trying to cast a freed object" no Godot.
		var referencia_visual: Variant = grupo.get("visual")
		if not is_instance_valid(referencia_visual) or not referencia_visual is MultiMeshInstance3D:
			_vegetacao_animada.remove_at(indice_grupo)
			continue
		var visual := referencia_visual as MultiMeshInstance3D
		var multimesh := visual.multimesh
		if multimesh == null:
			_vegetacao_animada.remove_at(indice_grupo)
			continue
		var bases: Array = grupo.get("bases", [])
		var amplitude := float(grupo.get("amplitude", 0.0))
		for indice_instancia in range(mini(bases.size(), multimesh.instance_count)):
			var transform_base: Transform3D = bases[indice_instancia]
			var transform_animado := _calcular_transform_vento(transform_base, indice_instancia, amplitude, _tempo_vento)
			multimesh.set_instance_transform(indice_instancia, transform_animado)


func _calcular_transform_vento(transform_base: Transform3D, indice: int, amplitude: float, tempo: float) -> Transform3D:
	var eixo_inclinacao := Vector3(-_direcao_vento.z, 0.0, _direcao_vento.x).normalized()
	var fase := float(indice) * 1.731 + transform_base.origin.x * 0.19 + transform_base.origin.z * 0.13
	var rajada := sin(tempo * 0.78 + fase) * 0.72 + sin(tempo * 0.31 + fase * 0.63) * 0.28
	var inclinacao := rajada * amplitude
	var rotacao_vento := Basis(eixo_inclinacao, inclinacao)
	return Transform3D(rotacao_vento * transform_base.basis, transform_base.origin)


func _ready() -> void:

	# Ruídos visuais independentes do relevo: criam manchas de cor em escala
	# natural e fibras menores sem alterar altura, colisão ou navegação.
	ruido_cor_solo.seed = SEMENTE_TERRENO + 911
	ruido_cor_solo.noise_type = FastNoiseLite.TYPE_SIMPLEX
	ruido_cor_solo.frequency = 0.16
	ruido_cor_solo.fractal_octaves = 3
	ruido_cor_solo.fractal_lacunarity = 2.0
	ruido_cor_solo.fractal_gain = 0.45
	ruido_fibra_solo.seed = SEMENTE_TERRENO + 1627
	ruido_fibra_solo.noise_type = FastNoiseLite.TYPE_SIMPLEX
	ruido_fibra_solo.frequency = 0.78
	ruido_fibra_solo.fractal_octaves = 2
	ruido_fibra_solo.fractal_lacunarity = 2.0
	ruido_fibra_solo.fractal_gain = 0.40
	_conectar_rede_multiplayer()
	_criar_container_jogadores_remotos()
	_criar_ambiente()
	_criar_terreno()
	_criar_vegetacao()
	_criar_horizonte()
	_criar_identidade_visual_clareira()
	# As âncoras da fauna consultam a altura do terreno; portanto, só podem
	# ser criadas depois que o relevo e o ruído estiverem prontos.
	_criar_integracao_fauna_3d()
	_criar_jogador()
	atualizar_streaming_terreno(true)



func altura_terreno(x: float, z: float) -> float:
	return _modelo_terreno.altura(x, z)


func _calcular_cor_visual_solo(x: float, z: float) -> Color:
	var mancha := ruido_cor_solo.get_noise_2d(x, z)
	var fibra := ruido_fibra_solo.get_noise_2d(x, z)
	# Variação mais legível na câmera elevada: manchas largas de musgo e
	# terra seca se misturam gradualmente, sem círculos ou bordas artificiais.
	var terra := clampf((-mancha - 0.015) * 0.92, 0.0, 0.62)
	var musgo := clampf((mancha - 0.04) * 0.42, 0.0, 0.34)
	var micro := fibra * 0.045
	return Color(
		clampf(0.91 + micro + terra * 0.16 - musgo * 0.035, 0.72, 1.0),
		clampf(0.96 + micro * 0.72 - terra * 0.36 + musgo * 0.035, 0.62, 1.0),
		clampf(0.88 + micro * 0.38 - terra * 0.20 - musgo * 0.08, 0.66, 1.0),
		1.0
	)


func _criar_ambiente() -> void:
	var ambiente := WorldEnvironment.new()
	ambiente.name = "Ambiente"
	var configuracao := Environment.new()
	configuracao.background_mode = Environment.BG_SKY
	var ceu := Sky.new()
	var material_ceu := ProceduralSkyMaterial.new()
	material_ceu.sky_top_color = Color(0.12, 0.22, 0.34)
	material_ceu.sky_horizon_color = Color(0.55, 0.65, 0.72)
	material_ceu.ground_bottom_color = Color(0.14, 0.20, 0.13)
	material_ceu.ground_horizon_color = Color(0.38, 0.47, 0.36)
	ceu.sky_material = material_ceu
	configuracao.sky = ceu
	configuracao.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	configuracao.ambient_light_color = Color(0.76, 0.80, 0.74)
	configuracao.ambient_light_energy = 0.42
	# Névoa desativada nesta etapa: a densidade anterior cobria o solo
	# inteiro no renderizador Compatibility e escondia o material do terreno.
	configuracao.fog_enabled = false
	configuracao.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ambiente.environment = configuracao
	add_child(ambiente)

	var sol := DirectionalLight3D.new()
	sol.name = "LuzSolar"
	sol.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sol.light_energy = 0.56
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 85.0
	add_child(sol)


func _criar_terreno() -> void:
	_container_terreno_visual = Node3D.new()
	_container_terreno_visual.name = "TerrenoNatural3D"
	add_child(_container_terreno_visual)

	_container_terreno_colisao = Node3D.new()
	_container_terreno_colisao.name = "ColisaoTerreno"
	add_child(_container_terreno_colisao)

	# Textura de solo já criada para os biomas do projeto. O material padrão
	# é mais previsível no renderizador Compatibility do que o shader procedural
	# anterior, que estava produzindo uma superfície praticamente monocromática.
	var textura_solo := load("res://assets/biomas/textura_solo_clareira_v4.svg") as Texture2D
	if textura_solo == null:
		push_error("Não foi possível carregar a textura de solo da região central.")
		return
	var textura_detalhe_solo := load("res://assets/biomas/textura_detalhe_solo_clareira_v6.svg") as Texture2D
	if textura_detalhe_solo == null:
		push_error("Não foi possível carregar a camada de microdetalhes do solo.")
		return
	_material_terreno_3d = StandardMaterial3D.new()
	_material_terreno_3d.albedo_texture = textura_solo
	# Mantém a textura base com cores naturais; evita o véu frio/azulado no solo.
	_material_terreno_3d.albedo_color = Color(0.94, 0.96, 0.90, 1.0)
	# Segunda camada em UV2: fibras finas, grãos minerais e manchas irregulares ampliadas de terra e musgo.
	_material_terreno_3d.detail_enabled = true
	_material_terreno_3d.detail_albedo = textura_detalhe_solo
	_material_terreno_3d.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	_material_terreno_3d.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	# Aumenta a definição aparente da fibra e do musgo no enquadramento de terceira pessoa.
	_material_terreno_3d.uv1_scale = Vector3(0.12, 0.12, 1.0)
	_material_terreno_3d.texture_repeat = true
	_material_terreno_3d.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_material_terreno_3d.vertex_color_use_as_albedo = true
	_material_terreno_3d.roughness = 1.0
	_material_terreno_3d.metallic = 0.0


## Mantém somente os chunks próximos ao jogador. O terreno inteiro é determinístico:
## chunks vizinhos compartilham as mesmas amostras do ruído e não criam emendas.
func atualizar_streaming_terreno(forcar: bool = false) -> void:
	if not is_instance_valid(jogador):
		return
	var centro := Vector2i(
		clampi(floori(jogador.global_position.x / TAMANHO_CHUNK_TERRENO), 0, 3),
		clampi(floori(jogador.global_position.z / TAMANHO_CHUNK_TERRENO), 0, 3)
	)
	if not forcar and centro == _chunk_central_terreno:
		return
	_chunk_central_terreno = centro

	var desejados: Dictionary = {}
	for z in range(maxi(0, centro.y - RAIO_CHUNKS_TERRENO_ATIVOS), mini(4, centro.y + RAIO_CHUNKS_TERRENO_ATIVOS + 1)):
		for x in range(maxi(0, centro.x - RAIO_CHUNKS_TERRENO_ATIVOS), mini(4, centro.x + RAIO_CHUNKS_TERRENO_ATIVOS + 1)):
			var chave := Vector2i(x, z)
			desejados[chave] = true
			if not _chunks_terreno.has(chave):
				_criar_chunk_terreno(chave)
			if not _chunks_vegetacao.has(chave):
				_criar_vegetacao_chunk(chave)

	for chave in _chunks_terreno.keys():
		if desejados.has(chave):
			continue
		var partes: Dictionary = _chunks_terreno[chave]
		_descarregar_vegetacao_chunk(chave)
		var visual := partes.get("visual") as Node3D
		var colisao := partes.get("colisao") as Node3D
		if is_instance_valid(visual):
			visual.queue_free()
		if is_instance_valid(colisao):
			colisao.queue_free()
		_chunks_terreno.erase(chave)


func _criar_chunk_terreno(coordenada: Vector2i) -> void:
	var origem_x := float(coordenada.x) * TAMANHO_CHUNK_TERRENO
	var origem_z := float(coordenada.y) * TAMANHO_CHUNK_TERRENO
	var largura := SEGMENTOS_CHUNK_TERRENO + 1
	var vertices := PackedVector3Array()
	for z in range(largura):
		for x in range(largura):
			var px := float(x) * TAMANHO_CHUNK_TERRENO / SEGMENTOS_CHUNK_TERRENO
			var pz := float(z) * TAMANHO_CHUNK_TERRENO / SEGMENTOS_CHUNK_TERRENO
			var altura := altura_terreno(origem_x + px, origem_z + pz)
			vertices.append(Vector3(px, altura, pz))

	var ferramenta := SurfaceTool.new()
	ferramenta.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(SEGMENTOS_CHUNK_TERRENO):
		for x in range(SEGMENTOS_CHUNK_TERRENO):
			var a := z * largura + x
			var b := a + 1
			var c := a + largura
			var d := c + 1
			# A ordem anterior gerava faces traseiras vistas pela câmera externa.
			# Os triângulos passam a apontar a face frontal para cima; invertemos
			# as normais calculadas para mantê-las alinhadas com +Y e a iluminação.
			for indice_vertice in [a, b, c, b, d, c]:
				var vertice_local: Vector3 = vertices[indice_vertice]
				ferramenta.set_uv(Vector2(origem_x + vertice_local.x, origem_z + vertice_local.z))
				# Aumenta a frequência dos microdetalhes sem alterar a escala da textura base.
				ferramenta.set_uv2(Vector2((origem_x + vertice_local.x) * 0.24, (origem_z + vertice_local.z) * 0.24))
				ferramenta.set_color(_calcular_cor_visual_solo(origem_x + vertice_local.x, origem_z + vertice_local.z))
				ferramenta.add_vertex(vertice_local)
	ferramenta.generate_normals()
	var malha := ferramenta.commit()
	malha.surface_set_material(0, _material_terreno_3d)

	var visual := Node3D.new()
	visual.name = "Chunk_%d_%d" % [coordenada.x, coordenada.y]
	var terreno := MeshInstance3D.new()
	terreno.name = "Malha"
	terreno.mesh = malha
	visual.add_child(terreno)
	visual.position = Vector3(origem_x, 0.0, origem_z)
	_container_terreno_visual.add_child(visual)

	var corpo_chunk := Node3D.new()
	corpo_chunk.name = "Chunk_%d_%d" % [coordenada.x, coordenada.y]
	var corpo := StaticBody3D.new()
	corpo.name = "Colisao"
	corpo.collision_layer = 1
	corpo.collision_mask = 0
	var forma := CollisionShape3D.new()
	forma.name = "SuperficieExata"
	# A colisão trimesh reutiliza os mesmos triângulos da malha visual.
	# Isso mantém a borda física exatamente nos 20 m do chunk, sem a
	# extensão extra que o HeightMapShape3D introduzia neste espaçamento.
	forma.shape = malha.create_trimesh_shape()
	corpo.add_child(forma)
	corpo_chunk.add_child(corpo)
	corpo_chunk.position = Vector3(origem_x, 0.0, origem_z)
	_container_terreno_colisao.add_child(corpo_chunk)

	_chunks_terreno[coordenada] = {"visual": visual, "colisao": corpo_chunk}


func obter_quantidade_chunks_terreno() -> int:
	return _chunks_terreno.size()


func obter_chunks_terreno_ativos() -> Array[Vector2i]:
	var resultado: Array[Vector2i] = []
	for chave in _chunks_terreno.keys():
		resultado.append(chave)
	resultado.sort()
	return resultado


func _criar_vegetacao() -> void:
	# Clareira natural simples: árvores, arbustos, grama e poucos detalhes baixos.
	# A distribuição é determinística e evita formar fileiras ou caminhos artificiais.
	var rng := RandomNumberGenerator.new()
	rng.seed = SEMENTE_TERRENO + 1907
	var ruido_distribuicao_mata := FastNoiseLite.new()
	ruido_distribuicao_mata.seed = SEMENTE_TERRENO + 2713
	ruido_distribuicao_mata.noise_type = FastNoiseLite.TYPE_SIMPLEX
	ruido_distribuicao_mata.frequency = 0.052
	ruido_distribuicao_mata.fractal_octaves = 3
	ruido_distribuicao_mata.fractal_lacunarity = 2.0
	ruido_distribuicao_mata.fractal_gain = 0.45
	var pontos_arvores: Array[Vector3] = []
	var tentativas := 0
	# Árvores surgem em manchas naturais pelo terreno inteiro, não em um anel
	# ao redor do centro. A clareira do spawn continua aberta, mas a borda fica irregular.
	while pontos_arvores.size() < 48 and tentativas < 2200:
		tentativas += 1
		var x := rng.randf_range(3.0, 77.0)
		var z := rng.randf_range(3.0, 77.0)
		if Vector2(x - 40.0, z - 50.0).length() < 9.5:
			continue
		if ruido_distribuicao_mata.get_noise_2d(x, z) < -0.18:
			continue
		var altura := altura_terreno(x, z)
		if absf(altura_terreno(x + 0.8, z) - altura) > 0.75 or absf(altura_terreno(x, z + 0.8) - altura) > 0.75:
			continue
		if not _perto_de_arvore(pontos_arvores, x, z, 4.2):
			pontos_arvores.append(Vector3(x, altura, z))

	_adicionar_arvores_perimetrais(pontos_arvores, rng)

	var comum := _extrair_malha_gltf(CAMINHO_NATUREZA + "CommonTree_1.gltf")
	# A tonalidade é aplicada em cópias locais das malhas, sem alterar os GLTF originais.
	comum = _tonalizar_superficie_vegetacao(comum, 1, Color(0.76, 0.80, 0.72, 1.0))
	# Segunda silhueta folhosa real: evita duplicar a mesma malha no grupo secundário.
	var arvores_variadas := _extrair_malha_gltf(CAMINHO_NATUREZA + "CommonTree_3.gltf")
	arvores_variadas = _tonalizar_superficie_vegetacao(arvores_variadas, 1, Color(0.76, 0.80, 0.72, 1.0))
	var arvores_copa_larga := _extrair_malha_gltf(CAMINHO_NATUREZA + "CommonTree_4.gltf")
	arvores_copa_larga = _tonalizar_superficie_vegetacao(arvores_copa_larga, 1, Color(0.78, 0.82, 0.74, 1.0))
	var arvores_copa_esguia := _extrair_malha_gltf(CAMINHO_NATUREZA + "CommonTree_5.gltf")
	arvores_copa_esguia = _tonalizar_superficie_vegetacao(arvores_copa_esguia, 1, Color(0.74, 0.79, 0.71, 1.0))
	var pinheiro := _extrair_malha_gltf(CAMINHO_NATUREZA + "GiantPine_1.gltf")
	pinheiro = _tonalizar_superficie_vegetacao(pinheiro, 1, Color(0.76, 0.80, 0.72, 1.0))
	var arbusto := _extrair_malha_gltf(CAMINHO_NATUREZA + "Bush_Large.gltf")
	arbusto = _tonalizar_superficie_vegetacao(arbusto, 0, Color(0.78, 0.82, 0.74, 1.0))
	var grama := _extrair_malha_gltf(CAMINHO_NATUREZA + "Grass_Common_Tall.gltf")
	grama = _tonalizar_superficie_vegetacao(grama, 0, Color(0.76, 0.80, 0.74, 1.0))
	var grama_baixa := _extrair_malha_gltf(CAMINHO_NATUREZA + "Grass_Common_Short.gltf")
	grama_baixa = _tonalizar_superficie_vegetacao(grama_baixa, 0, Color(0.76, 0.80, 0.74, 1.0))
	var samambaia := _extrair_malha_gltf(CAMINHO_NATUREZA + "Fern_1.gltf")
	var trevo := _extrair_malha_gltf(CAMINHO_NATUREZA + "Clover_1.gltf")
	var flor := _extrair_malha_gltf(CAMINHO_NATUREZA + "Flower_1_Group.gltf")
	var pedra := _extrair_malha_gltf(CAMINHO_NATUREZA + "Rock_Medium_2.gltf")
	if comum == null or arvores_variadas == null or arvores_copa_larga == null or arvores_copa_esguia == null or pinheiro == null or arbusto == null or grama == null:
		push_warning("Vegetação básica incompleta: confira os GLTF e os arquivos dependentes.")
		return

	var pontos_pinheiros: Array[Vector3] = []
	var pontos_arvores_variadas: Array[Vector3] = []
	var pontos_arvores_copa_larga: Array[Vector3] = []
	var pontos_arvores_copa_esguia: Array[Vector3] = []
	var pontos_comuns: Array[Vector3] = []

	# A espécie acompanha manchas espaciais contínuas, não a ordem aleatória
	# em que os pontos foram encontrados. Isso forma pequenos bosques coerentes.
	var ruido_bioma_arvores := FastNoiseLite.new()
	ruido_bioma_arvores.seed = SEMENTE_TERRENO + 3907
	ruido_bioma_arvores.noise_type = FastNoiseLite.TYPE_SIMPLEX
	ruido_bioma_arvores.frequency = 0.075
	ruido_bioma_arvores.fractal_octaves = 2
	ruido_bioma_arvores.fractal_lacunarity = 2.0
	ruido_bioma_arvores.fractal_gain = 0.42

	var ruido_pinheiros := FastNoiseLite.new()
	ruido_pinheiros.seed = SEMENTE_TERRENO + 4211
	ruido_pinheiros.noise_type = FastNoiseLite.TYPE_SIMPLEX
	ruido_pinheiros.frequency = 0.052
	ruido_pinheiros.fractal_octaves = 2
	ruido_pinheiros.fractal_lacunarity = 2.0
	ruido_pinheiros.fractal_gain = 0.40

	for ponto in pontos_arvores:
		var clima_local := ruido_bioma_arvores.get_noise_2d(ponto.x, ponto.z)
		var mancha_coniferas := ruido_pinheiros.get_noise_2d(ponto.x, ponto.z)
		if mancha_coniferas > 0.38:
			pontos_pinheiros.append(ponto)
		elif clima_local > 0.24:
			pontos_arvores_copa_larga.append(ponto)
		elif clima_local < -0.34:
			pontos_arvores_copa_esguia.append(ponto)
		elif clima_local > -0.08:
			pontos_arvores_variadas.append(ponto)
		else:
			pontos_comuns.append(ponto)

	var pontos_arbustos: Array[Vector3] = []
	for i in range(104):
		var x := rng.randf_range(2.0, 78.0)
		var z := rng.randf_range(2.0, 78.0)
		if Vector2(x - 40.0, z - 50.0).length() < rng.randf_range(5.6, 7.0):
			continue
		if ruido_distribuicao_mata.get_noise_2d(x + 19.0, z - 23.0) < -0.24:
			continue
		if _perto_de_arvore(pontos_arvores, x, z, 2.6):
			continue
		pontos_arbustos.append(Vector3(x, altura_terreno(x, z), z))

	var pontos_grama: Array[Vector3] = []
	# Menos tufos altos deixam áreas de solo e relevo visíveis na câmera de jogo.
	for i in range(82):
		var x := rng.randf_range(2.0, 78.0)
		var z := rng.randf_range(2.0, 78.0)
		# A densidade acompanha manchas de vegetação, preservando o corredor inicial.
		if ruido_distribuicao_mata.get_noise_2d(x - 31.0, z + 47.0) < -0.30:
			continue
		if Vector2(x - 40.0, z - 50.0).length() < rng.randf_range(3.4, 4.1):
			continue
		if _perto_de_arvore(pontos_arvores, x, z, 1.8):
			continue
		pontos_grama.append(Vector3(x, altura_terreno(x, z), z))

	# Cobertura baixa em manchas de tamanhos e formatos diferentes.
	# A elipse evita repetir círculos idênticos e cria transições menos artificiais
	# entre solo aparente e vegetação, sem fechar o espaço caminhável do spawn.
	var pontos_grama_baixa: Array[Vector3] = []
	for indice_mancha in range(90):
		var angulo_mancha := rng.randf_range(0.0, TAU)
		var raio_mancha := sqrt(rng.randf()) * 34.0
		var centro_x := 40.0 + cos(angulo_mancha) * raio_mancha
		var centro_z := 40.0 + sin(angulo_mancha) * raio_mancha
		if centro_x < 2.0 or centro_x > 78.0 or centro_z < 2.0 or centro_z > 78.0:
			continue
		if Vector2(centro_x - 40.0, centro_z - 50.0).length() < rng.randf_range(1.6, 2.2):
			continue
		if _perto_de_arvore(pontos_arvores, centro_x, centro_z, 1.8):
			continue
		var raio_x_mancha := rng.randf_range(1.8, 4.8)
		var raio_z_mancha := rng.randf_range(1.4, 3.9)
		var rotacao_mancha := rng.randf_range(0.0, TAU)
		var folhas_na_mancha := rng.randi_range(7, 16)
		for indice_folha in range(folhas_na_mancha):
			var direcao_folha := rng.randf_range(0.0, TAU)
			var distancia_folha := sqrt(rng.randf())
			var local_x := cos(direcao_folha) * distancia_folha * raio_x_mancha
			var local_z := sin(direcao_folha) * distancia_folha * raio_z_mancha
			var x := centro_x + local_x * cos(rotacao_mancha) - local_z * sin(rotacao_mancha)
			var z := centro_z + local_x * sin(rotacao_mancha) + local_z * cos(rotacao_mancha)
			if Vector2(x - 40.0, z - 40.0).length() > 35.0:
				continue
			if Vector2(x - 40.0, z - 50.0).length() < rng.randf_range(1.2, 1.7):
				continue
			if _perto_de_arvore(pontos_arvores, x, z, 1.1):
				continue
			pontos_grama_baixa.append(Vector3(x, altura_terreno(x, z), z))

	# Faixa de transição próxima ao spawn: manchas menores quebram o vazio do primeiro plano.
	# O anel mantém o entorno imediato livre e evita uma concentração uniforme de grama.
	for indice_mancha_transicao in range(32):
		var angulo_transicao := rng.randf_range(0.0, TAU)
		var raio_transicao := sqrt(rng.randf_range(4.2 * 4.2, 13.5 * 13.5))
		var centro_x_transicao := 40.0 + cos(angulo_transicao) * raio_transicao
		var centro_z_transicao := 50.0 + sin(angulo_transicao) * raio_transicao
		if _perto_de_arvore(pontos_arvores, centro_x_transicao, centro_z_transicao, 1.8):
			continue
		var raio_local_transicao := rng.randf_range(1.6, 2.6)
		var folhas_transicao := rng.randi_range(7, 11)
		for indice_folha_transicao in range(folhas_transicao):
			var direcao_folha_transicao := rng.randf_range(0.0, TAU)
			var distancia_folha_transicao := sqrt(rng.randf()) * raio_local_transicao
			var x_transicao := centro_x_transicao + cos(direcao_folha_transicao) * distancia_folha_transicao
			var z_transicao := centro_z_transicao + sin(direcao_folha_transicao) * distancia_folha_transicao
			if Vector2(x_transicao - 40.0, z_transicao - 50.0).length() < 3.5:
				continue
			if Vector2(x_transicao - 40.0, z_transicao - 40.0).length() > 35.0:
				continue
			if _perto_de_arvore(pontos_arvores, x_transicao, z_transicao, 1.1):
				continue
			pontos_grama_baixa.append(Vector3(x_transicao, altura_terreno(x_transicao, z_transicao), z_transicao))

	var pontos_samambaias: Array[Vector3] = []
	for i in range(64):
		var x := rng.randf_range(2.0, 78.0)
		var z := rng.randf_range(2.0, 78.0)
		if Vector2(x - 40.0, z - 50.0).length() < 7.5:
			continue
		if ruido_distribuicao_mata.get_noise_2d(x + 37.0, z + 11.0) < -0.12:
			continue
		if _perto_de_arvore(pontos_arvores, x, z, 1.7):
			continue
		pontos_samambaias.append(Vector3(x, altura_terreno(x, z), z))

	var pontos_trevos: Array[Vector3] = []
	for i in range(90):
		var x := rng.randf_range(2.0, 78.0)
		var z := rng.randf_range(2.0, 78.0)
		if Vector2(x - 40.0, z - 40.0).length() > 35.0:
			continue
		if Vector2(x - 40.0, z - 50.0).length() < 5.0:
			continue
		if _perto_de_arvore(pontos_arvores, x, z, 1.5):
			continue
		pontos_trevos.append(Vector3(x, altura_terreno(x, z), z))

	var pontos_flores: Array[Vector3] = []
	for i in range(24):
		var x := rng.randf_range(3.0, 77.0)
		var z := rng.randf_range(3.0, 77.0)
		if Vector2(x - 40.0, z - 40.0).length() > 32.0:
			continue
		if Vector2(x - 40.0, z - 50.0).length() < rng.randf_range(2.6, 3.4):
			continue
		if _perto_de_arvore(pontos_arvores, x, z, 2.0):
			continue
		pontos_flores.append(Vector3(x, altura_terreno(x, z) + 0.01, z))

	var pontos_pedras: Array[Vector3] = []
	for i in range(42):
		if pontos_pedras.size() >= 20:
			break
		var x := rng.randf_range(2.0, 78.0)
		var z := rng.randf_range(2.0, 78.0)
		if Vector2(x - 40.0, z - 50.0).length() < 8.2:
			continue
		if ruido_distribuicao_mata.get_noise_2d(x - 13.0, z + 29.0) < -0.20:
			continue
		if _perto_de_arvore(pontos_arvores, x, z, 2.4):
			continue
		if _perto_de_arvore(pontos_pedras, x, z, 2.2):
			continue
		pontos_pedras.append(Vector3(x, altura_terreno(x, z), z))

	_container_vegetacao = Node3D.new()
	_container_vegetacao.name = "Vegetacao"
	add_child(_container_vegetacao)
	_container_colisoes_vegetacao = Node3D.new()
	_container_colisoes_vegetacao.name = "ColisoesVegetacao"
	add_child(_container_colisoes_vegetacao)

	_dados_vegetacao_chunks.clear()
	for z in range(4):
		for x in range(4):
			var coordenada := Vector2i(x, z)
			_dados_vegetacao_chunks[coordenada] = {
				"arvores": _filtrar_pontos_chunk(pontos_arvores, coordenada),
				"arvores_variadas": _filtrar_pontos_chunk(pontos_arvores_variadas, coordenada),
				"arvores_copa_larga": _filtrar_pontos_chunk(pontos_arvores_copa_larga, coordenada),
				"arvores_copa_esguia": _filtrar_pontos_chunk(pontos_arvores_copa_esguia, coordenada),
				"comuns": _filtrar_pontos_chunk(pontos_comuns, coordenada),
				"pinheiros": _filtrar_pontos_chunk(pontos_pinheiros, coordenada),
				"arbustos": _filtrar_pontos_chunk(pontos_arbustos, coordenada),
				"grama": _filtrar_pontos_chunk(pontos_grama, coordenada),
				"grama_baixa": _filtrar_pontos_chunk(pontos_grama_baixa, coordenada),
				"samambaias": _filtrar_pontos_chunk(pontos_samambaias, coordenada),
				"trevos": _filtrar_pontos_chunk(pontos_trevos, coordenada),
				"flor": _filtrar_pontos_chunk(pontos_flores, coordenada),
				"pedra": _filtrar_pontos_chunk(pontos_pedras, coordenada)
			}
	_malhas_vegetacao = {
		"comum": comum,
		"arvores_variadas": arvores_variadas,
		"arvores_copa_larga": arvores_copa_larga,
		"arvores_copa_esguia": arvores_copa_esguia,
		"pinheiro": pinheiro,
		"arbusto": arbusto,
		"grama": grama
	}
	if flor != null:
		_malhas_vegetacao["flor"] = flor
	if pedra != null:
		_malhas_vegetacao["pedra"] = pedra
	if grama_baixa != null:
		_malhas_vegetacao["grama_baixa"] = grama_baixa
	if samambaia != null:
		_malhas_vegetacao["samambaia"] = samambaia
	if trevo != null:
		_malhas_vegetacao["trevo"] = trevo


func _criar_horizonte() -> void:
	var horizonte := HorizonteClareira3D.new()
	horizonte.name = "HorizonteDistante"
	add_child(horizonte)
	horizonte.construir(
		_malhas_vegetacao,
		Callable(self, "altura_terreno"),
		Callable(self, "_calcular_cor_visual_solo"),
		_material_terreno_3d
	)


func _criar_identidade_visual_clareira() -> void:
	var identidade := IdentidadeClareira3D.new()
	identidade.name = "IdentidadeAmbientalClareira"
	add_child(identidade)
	identidade.construir(
		Callable(self, "altura_terreno"),
		_malhas_vegetacao.get("pedra") as Mesh
	)


## Reforça a mata dentro do perímetro jogável: árvores irregulares escondem
## a transição para a floresta decorativa sem fechar o espaço inicial do spawn.
func _adicionar_arvores_perimetrais(pontos: Array[Vector3], rng: RandomNumberGenerator) -> void:
	for lado in range(4):
		for indice in range(6):
			var progresso := 7.0 + float(indice) * 13.0 + rng.randf_range(-3.2, 3.2)
			var margem := rng.randf_range(3.0, 7.0)
			var x := progresso
			var z := margem
			match lado:
				0:
					z = margem
				1:
					x = 80.0 - margem
					z = progresso
				2:
					x = progresso
					z = 80.0 - margem
				_:
					x = margem
					z = progresso
			if _perto_de_arvore(pontos, x, z, 4.0):
				continue
			pontos.append(Vector3(x, altura_terreno(x, z), z))


func _filtrar_pontos_chunk(pontos: Array[Vector3], coordenada: Vector2i) -> Array[Vector3]:
	var resultado: Array[Vector3] = []
	var minimo_x := float(coordenada.x) * TAMANHO_CHUNK_TERRENO
	var minimo_z := float(coordenada.y) * TAMANHO_CHUNK_TERRENO
	for ponto in pontos:
		if ponto.x >= minimo_x and ponto.x < minimo_x + TAMANHO_CHUNK_TERRENO and ponto.z >= minimo_z and ponto.z < minimo_z + TAMANHO_CHUNK_TERRENO:
			resultado.append(ponto)
	return resultado


func _criar_vegetacao_chunk(coordenada: Vector2i) -> void:
	if not _dados_vegetacao_chunks.has(coordenada) or _chunks_vegetacao.has(coordenada):
		return
	var dados: Dictionary = _dados_vegetacao_chunks[coordenada]
	var visual_chunk := Node3D.new()
	visual_chunk.name = "VegetacaoChunk_%d_%d" % [coordenada.x, coordenada.y]
	_container_vegetacao.add_child(visual_chunk)
	var colisao_chunk := Node3D.new()
	colisao_chunk.name = "ColisoesChunk_%d_%d" % [coordenada.x, coordenada.y]
	_container_colisoes_vegetacao.add_child(colisao_chunk)
	_agrupador_vegetacao_atual = visual_chunk
	_agrupador_colisoes_atual = colisao_chunk
	var rng := RandomNumberGenerator.new()
	rng.seed = SEMENTE_TERRENO + coordenada.x * 92821 + coordenada.y * 68917
	_criar_multimesh("ArvoresComuns", _malhas_vegetacao.get("comum"), dados.get("comuns", []), rng, 0.7, 0.96)
	_criar_multimesh("ArvoresVariadas", _malhas_vegetacao.get("arvores_variadas"), dados.get("arvores_variadas", []), rng, 0.72, 0.96)
	_criar_multimesh("ArvoresCopasLargas", _malhas_vegetacao.get("arvores_copa_larga"), dados.get("arvores_copa_larga", []), rng, 0.70, 0.96)
	_criar_multimesh("ArvoresCopasEsguias", _malhas_vegetacao.get("arvores_copa_esguia"), dados.get("arvores_copa_esguia", []), rng, 0.70, 0.96)
	_criar_multimesh("PinheirosAltos", _malhas_vegetacao.get("pinheiro"), dados.get("pinheiros", []), rng, 0.68, 0.92)
	_criar_multimesh("Arbustos", _malhas_vegetacao.get("arbusto"), dados.get("arbustos", []), rng, 0.5, 0.78)
	_criar_multimesh("GramaAlta", _malhas_vegetacao.get("grama"), dados.get("grama", []), rng, 0.20, 0.34)
	_criar_multimesh("GramaBaixa", _malhas_vegetacao.get("grama_baixa"), dados.get("grama_baixa", []), rng, 0.48, 0.68)
	_criar_multimesh("Samambaias", _malhas_vegetacao.get("samambaia"), dados.get("samambaias", []), rng, 0.58, 0.82)
	_criar_multimesh("Trevos", _malhas_vegetacao.get("trevo"), dados.get("trevos", []), rng, 0.68, 0.98)
	_criar_multimesh("FloresDiscretas", _malhas_vegetacao.get("flor"), dados.get("flor", []), rng, 0.36, 0.56)
	_criar_multimesh("Pedras", _malhas_vegetacao.get("pedra"), dados.get("pedra", []), rng, 0.28, 0.44)
	_criar_colisoes_troncos(dados.get("arvores", []))
	_chunks_vegetacao[coordenada] = {"visual": visual_chunk, "colisao": colisao_chunk}


func _descarregar_vegetacao_chunk(coordenada: Vector2i) -> void:
	if not _chunks_vegetacao.has(coordenada):
		return
	var dados: Dictionary = _chunks_vegetacao[coordenada]
	var visual := dados.get("visual") as Node3D
	var colisao := dados.get("colisao") as Node3D
	if is_instance_valid(visual):
		visual.queue_free()
	if is_instance_valid(colisao):
		colisao.queue_free()
	_chunks_vegetacao.erase(coordenada)


func _extrair_malha_gltf(caminho: String) -> Mesh:
	if not ResourceLoader.exists(caminho):
		push_warning("Modelo GLTF não encontrado: " + caminho)
		return null
	var cena := load(caminho) as PackedScene
	if cena == null:
		return null
	var instancia := cena.instantiate()
	var encontrada := _encontrar_malha(instancia)
	var resultado: Mesh = encontrada.mesh if encontrada != null else null
	instancia.free()
	return resultado


func _tonalizar_superficie_vegetacao(malha: Mesh, indice_superficie: int, tonalidade: Color) -> Mesh:
	if malha == null or indice_superficie < 0 or indice_superficie >= malha.get_surface_count():
		return malha
	var copia := malha.duplicate() as Mesh
	if copia == null:
		return malha
	var material_base := copia.surface_get_material(indice_superficie) as BaseMaterial3D
	if material_base == null:
		return copia
	var material_tonalizado := material_base.duplicate() as BaseMaterial3D
	if material_tonalizado == null:
		return copia
	material_tonalizado.albedo_color = material_tonalizado.albedo_color * tonalidade
	copia.surface_set_material(indice_superficie, material_tonalizado)
	return copia


func _encontrar_malha(no: Node) -> MeshInstance3D:
	if no is MeshInstance3D and (no as MeshInstance3D).mesh != null:
		return no as MeshInstance3D
	for filho in no.get_children():
		var encontrada := _encontrar_malha(filho)
		if encontrada != null:
			return encontrada
	return null


func _criar_multimesh(nome: String, malha: Mesh, pontos: Array[Vector3], rng: RandomNumberGenerator, escala_minima: float, escala_maxima: float) -> void:
	if malha == null or pontos.is_empty():
		return
	var agrupador := _agrupador_vegetacao_atual
	if not is_instance_valid(agrupador):
		return
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = malha
	multi.custom_aabb = AABB(Vector3(0.0, -1.0, 0.0), Vector3(TAMANHO_MUNDO_METROS, 22.0, TAMANHO_MUNDO_METROS))
	multi.instance_count = pontos.size()
	var transformacoes_solicitadas: Array[Transform3D] = []
	for i in range(pontos.size()):
		var escala := rng.randf_range(escala_minima, escala_maxima)
		var rotacao := rng.randf_range(0.0, TAU)
		var base := Basis(Vector3.UP, rotacao).scaled(Vector3.ONE * escala)
		transformacoes_solicitadas.append(Transform3D(base, pontos[i]))
	var visual := MultiMeshInstance3D.new()
	visual.name = nome
	visual.multimesh = multi
	agrupador.add_child(visual)
	# Guarda as transformações-fonte em memória e envia cada uma ao MultiMesh.
	# O estado de leitura do RenderingServer não é usado como fonte do teste headless.
	for i in range(transformacoes_solicitadas.size()):
		visual.multimesh.set_instance_transform(i, transformacoes_solicitadas[i])
	var transformacoes_base: Array[Transform3D] = transformacoes_solicitadas.duplicate()
	var amplitude_vento := 0.035
	if nome == "Arbustos":
		amplitude_vento = 0.075
	elif nome == "GramaAlta":
		amplitude_vento = 0.12
	elif nome == "GramaBaixa" or nome == "Samambaias":
		amplitude_vento = 0.085
	_vegetacao_animada.append({"visual": visual, "bases": transformacoes_base, "amplitude": amplitude_vento})


func _perto_de_arvore(arvores: Array[Vector3], x: float, z: float, distancia: float) -> bool:
	for arvore in arvores:
		if Vector2(arvore.x, arvore.z).distance_to(Vector2(x, z)) < distancia:
			return true
	return false


func _criar_colisoes_troncos(pontos: Array[Vector3]) -> void:
	var agrupador := _agrupador_colisoes_atual
	if not is_instance_valid(agrupador):
		return
	for i in range(pontos.size()):
		var corpo := StaticBody3D.new()
		corpo.name = "Tronco_%02d" % i
		corpo.collision_layer = 1
		corpo.collision_mask = 0
		corpo.position = pontos[i] + Vector3(0.0, 1.55, 0.0)
		var colisao := CollisionShape3D.new()
		var cilindro := CylinderShape3D.new()
		cilindro.radius = 0.32
		cilindro.height = 3.1
		colisao.shape = cilindro
		corpo.add_child(colisao)
		agrupador.add_child(corpo)

## Conecta o mundo 3D aos eventos existentes e ao novo fluxo espacial.
## Os eventos Vector2 servem apenas para criar o avatar/perfil; a posição visual
## passa a ser dirigida exclusivamente pelo snapshot XYZ validado pelo servidor.
func _conectar_rede_multiplayer() -> void:
	var rede := get_node_or_null("/root/RedeMultiplayer")
	if rede == null:
		return
	var conexoes := [
		["estado_inicial_recebido", Callable(self, "_ao_estado_inicial_recebido")],
		["estado_inicial_espacial_recebido", Callable(self, "_ao_estado_inicial_espacial_recebido")],
		["jogador_entrou_com_perfil_visual", Callable(self, "_ao_jogador_entrou")],
		["jogador_atualizou_perfil_visual", Callable(self, "_ao_perfil_remoto_atualizado")],
		["jogador_atualizou_posicao_espacial", Callable(self, "_ao_snapshot_remoto_recebido")],
		["jogador_saiu_do_mundo", Callable(self, "_ao_jogador_saiu")],
		["criaturas_persistentes_recebidas", Callable(self, "_ao_fauna_inicial_recebida")],
		["posicoes_criaturas_atualizadas", Callable(self, "_ao_posicoes_fauna_atualizadas")],
		["grupos_selvagens_recebidos", Callable(self, "_ao_grupos_iniciais_recebidos")],
		["posicoes_grupos_selvagens_atualizadas", Callable(self, "_ao_posicoes_grupos_atualizadas")]
	]
	for item in conexoes:
		var nome_sinal: String = item[0]
		var callback: Callable = item[1]
		if rede.has_signal(nome_sinal) and not rede.is_connected(nome_sinal, callback):
			rede.connect(nome_sinal, callback)



## A fauna autoritativa passa a ter âncoras espaciais no mundo 3D.
## Os modelos visuais reais serão anexados por espécie quando os GLTF forem integrados.
func _criar_integracao_fauna_3d() -> void:
	_fauna_espacial_3d = FaunaEspacial3D.new()
	_fauna_espacial_3d.name = "FaunaEspacial3D"
	add_child(_fauna_espacial_3d)
	var rede := get_node_or_null("/root/RedeMultiplayer")
	if rede == null:
		return
	if rede.has_method("obter_criaturas_persistentes_publicas"):
		_ao_fauna_inicial_recebida(rede.call("obter_criaturas_persistentes_publicas"))
	if rede.has_method("obter_grupos_selvagens_publicos"):
		_ao_grupos_iniciais_recebidos(rede.call("obter_grupos_selvagens_publicos"))


func _ao_fauna_inicial_recebida(lista: Array) -> void:
	if is_instance_valid(_fauna_espacial_3d):
		_fauna_espacial_3d.call("substituir_lista", "criatura", lista)


func _ao_grupos_iniciais_recebidos(lista: Array) -> void:
	if is_instance_valid(_fauna_espacial_3d):
		_fauna_espacial_3d.call("substituir_lista", "grupo", lista)


func _ao_posicoes_fauna_atualizadas(atualizacoes: Array) -> void:
	if is_instance_valid(_fauna_espacial_3d):
		_fauna_espacial_3d.call("aplicar_atualizacoes", "criatura", atualizacoes)


func _ao_posicoes_grupos_atualizadas(atualizacoes: Array) -> void:
	if is_instance_valid(_fauna_espacial_3d):
		_fauna_espacial_3d.call("aplicar_atualizacoes", "grupo", atualizacoes)


func _criar_container_jogadores_remotos() -> void:
	_container_jogadores_remotos = Node3D.new()
	_container_jogadores_remotos.name = "JogadoresRemotos3D"
	add_child(_container_jogadores_remotos)


func _ao_estado_inicial_recebido(jogadores: Array) -> void:
	for item in jogadores:
		if not item is Dictionary:
			continue
		var id_jogador := int(item.get("id", 0))
		var perfil: Dictionary = item.get("perfil", {})
		if id_jogador > 0 and not perfil.is_empty():
			_perfis_remotos_pendentes[id_jogador] = perfil.duplicate(true)
			_criar_ou_atualizar_avatar_remoto(id_jogador, perfil)


func _ao_estado_inicial_espacial_recebido(jogadores: Array) -> void:
	for item in jogadores:
		if not item is Dictionary:
			continue
		_ao_snapshot_remoto_recebido(
			int(item.get("id", 0)), item.get("snapshot", {})
		)


func _ao_jogador_entrou(id_jogador: int, _posicao_legada: Vector2, perfil: Dictionary) -> void:
	if id_jogador <= 0 or perfil.is_empty():
		return
	_perfis_remotos_pendentes[id_jogador] = perfil.duplicate(true)
	_criar_ou_atualizar_avatar_remoto(id_jogador, perfil)


func _ao_perfil_remoto_atualizado(id_jogador: int, perfil: Dictionary) -> void:
	if id_jogador <= 0 or perfil.is_empty():
		return
	_perfis_remotos_pendentes[id_jogador] = perfil.duplicate(true)
	_criar_ou_atualizar_avatar_remoto(id_jogador, perfil)


func _criar_ou_atualizar_avatar_remoto(id_jogador: int, perfil: Dictionary) -> void:
	var rede := get_node_or_null("/root/RedeMultiplayer")
	if rede != null and id_jogador == int(rede.get_multiplayer().get_unique_id()):
		return
	if not _jogadores_remotos.has(id_jogador):
		var ator := Node3D.new()
		ator.name = "JogadorRemoto_%d" % id_jogador
		var avatar := AVATAR_REMOTO_3D.new() as Node3D
		if avatar == null:
			ator.free()
			return
		avatar.name = "Avatar"
		ator.add_child(avatar)
		_container_jogadores_remotos.add_child(ator)
		_jogadores_remotos[id_jogador] = {
			"node": ator,
			"target_position": Vector3.ZERO,
			"target_rotation": 0.0,
			"has_snapshot": false
		}
	avatar_configurar_remoto(id_jogador, perfil)
	if _snapshots_espaciais_pendentes.has(id_jogador):
		_aplicar_snapshot_ao_ator_remoto(id_jogador, _snapshots_espaciais_pendentes[id_jogador])


func avatar_configurar_remoto(id_jogador: int, perfil: Dictionary) -> void:
	var estado: Dictionary = _jogadores_remotos.get(id_jogador, {})
	var ator := estado.get("node") as Node3D
	if not is_instance_valid(ator):
		return
	var avatar := ator.get_node_or_null("Avatar")
	if avatar != null:
		avatar.call("configurar", perfil)


func _ao_snapshot_remoto_recebido(id_jogador: int, snapshot: Dictionary) -> void:
	if id_jogador <= 0 or not snapshot is Dictionary or not ContratoEspacial3D.validar_snapshot(snapshot):
		return
	var rede := get_node_or_null("/root/RedeMultiplayer")
	if rede != null and id_jogador == int(rede.get_multiplayer().get_unique_id()):
		return
	_snapshots_espaciais_pendentes[id_jogador] = snapshot.duplicate(true)
	_aplicar_snapshot_ao_ator_remoto(id_jogador, snapshot)


func _aplicar_snapshot_ao_ator_remoto(id_jogador: int, snapshot: Dictionary) -> void:
	if not _jogadores_remotos.has(id_jogador) or not ContratoEspacial3D.validar_snapshot(snapshot):
		return
	var estado: Dictionary = _jogadores_remotos[id_jogador]
	estado["target_position"] = ContratoEspacial3D.posicao_de_snapshot(snapshot)
	estado["target_rotation"] = float(snapshot.get("rotation_y", 0.0))
	estado["has_snapshot"] = true
	_jogadores_remotos[id_jogador] = estado
	var ator := estado.get("node") as Node3D
	if is_instance_valid(ator) and not bool(estado.get("initialized", false)):
		ator.global_position = estado["target_position"]
		ator.rotation.y = float(estado["target_rotation"])
		estado["initialized"] = true
		_jogadores_remotos[id_jogador] = estado


func _atualizar_jogadores_remotos(delta: float) -> void:
	for id_jogador in _jogadores_remotos.keys():
		var estado: Dictionary = _jogadores_remotos[id_jogador]
		if not bool(estado.get("has_snapshot", false)):
			continue
		var ator := estado.get("node") as Node3D
		if not is_instance_valid(ator):
			_jogadores_remotos.erase(id_jogador)
			continue
		var fator := 1.0 - exp(-14.0 * delta)
		ator.global_position = ator.global_position.lerp(estado["target_position"], fator)
		ator.rotation.y = lerp_angle(
			ator.rotation.y, float(estado["target_rotation"]), fator
		)


func _ao_jogador_saiu(id_jogador: int) -> void:
	_snapshots_espaciais_pendentes.erase(id_jogador)
	_perfis_remotos_pendentes.erase(id_jogador)
	var estado: Dictionary = _jogadores_remotos.get(id_jogador, {})
	var ator := estado.get("node") as Node3D
	if is_instance_valid(ator):
		ator.queue_free()
	_jogadores_remotos.erase(id_jogador)


func configurar_perfil_personagem(perfil: Dictionary) -> void:
	perfil_personagem = perfil.duplicate(true)
	if is_instance_valid(jogador):
		jogador.configurar_perfil_visual(perfil_personagem)


## Recupera a última posição persistida sem descartar personagens que já exploraram o mundo.
## O fallback mantém o ponto inicial oficial para perfis ainda sem coordenadas salvas.
func _obter_posicao_legada_perfil(perfil: Dictionary) -> Vector2:
	# O perfil real persiste a posição validada nos campos de primeiro nível x/y.
	# posicaoMundo permanece aceito para snapshots antigos ou futuros contratos.
	var valores: Variant = perfil.get("posicaoMundo", perfil.get("posicao_mundo", null))
	var x: float = 1190.0
	var y: float = 1520.0
	var possui_posicao := false
	if valores is Dictionary and valores.has("x") and valores.has("y"):
		x = float(valores["x"])
		y = float(valores["y"])
		possui_posicao = true
	elif valores is Vector2:
		x = valores.x
		y = valores.y
		possui_posicao = true
	elif perfil.has("x") and perfil.has("y"):
		x = float(perfil["x"])
		y = float(perfil["y"])
		possui_posicao = true
	if possui_posicao and is_finite(x) and is_finite(y) and x >= 0.0 and x <= 2400.0 and y >= 0.0 and y <= 2400.0:
		return Vector2(x, y)
	return Vector2(1190.0, 1520.0)


func _criar_jogador() -> void:
	jogador = JOGADOR_CENA.instantiate() as JogadorMundo3D
	if jogador == null:
		push_error("Não foi possível instanciar a cena definitiva do jogador 3D.")
		return
	jogador.name = "Jogador3D"
	jogador.add_to_group("jogadores_locais")
	var rede := get_node_or_null("/root/RedeMultiplayer")
	var perfil_rede: Dictionary = {}
	if rede != null:
		var perfil_recebido: Variant = rede.get("perfil_personagem_atual")
		if perfil_recebido is Dictionary:
			perfil_rede = perfil_recebido.duplicate(true)
	var posicao_legada := _obter_posicao_legada_perfil(perfil_rede)
	var posicao_inicial := AdaptadorCoordenadas3D.mundo_2d_para_3d(posicao_legada)
	posicao_spawn_inicial_3d = Vector3(posicao_inicial.x, altura_terreno(posicao_inicial.x, posicao_inicial.z) + 0.03, posicao_inicial.z)
	jogador.position = posicao_spawn_inicial_3d
	add_child(jogador)
	if not perfil_rede.is_empty():
		configurar_perfil_personagem(perfil_rede)
	var camada_controles := CONTROLES_CENA.instantiate() as CanvasLayer
	if camada_controles != null:
		camada_controles.name = "InterfaceControles3D"
		add_child(camada_controles)
		var joystick := camada_controles.get_node_or_null("Joystick") as ControleToqueMovimento3D
		if joystick != null:
			joystick.definir_jogador(jogador)
		else:
			push_error("A camada de controles 3D não contém o joystick esperado.")
	else:
		push_error("Não foi possível instanciar os controles móveis do mundo 3D.")


## Restaura o ponto externo depois que um interior independente é descarregado.
func restaurar_jogador_apos_interior(dados: Dictionary) -> void:
	if not is_instance_valid(jogador):
		return
	var posicao: Variant = dados.get("posicao", jogador.global_position)
	if posicao is Vector3 and is_finite(posicao.x) and is_finite(posicao.y) and is_finite(posicao.z):
		jogador.global_position = posicao
	var rotacao: Variant = dados.get("rotacao", jogador.global_rotation)
	if rotacao is Vector3 and is_finite(rotacao.x) and is_finite(rotacao.y) and is_finite(rotacao.z):
		jogador.global_rotation = rotacao
	jogador.regiao_atual = str(dados.get("regiao", "clareira_inicial"))
