extends Node3D
## Bancada isolada para validar a composição inicial do cenário 3D.
## Não altera a cena principal nem substitui os assets originais.

const RAIZ_ASSETS := "res://assets/FantasyForge/assets"
const LARGURA_TERRENO := 42.0
const PROFUNDIDADE_TERRENO := 34.0
const PASSOS_X := 64
const PASSOS_Z := 52

const AMOSTRAS: Array[Dictionary] = [
	{"id": "building_wayfarer_tavern", "nome": "Taverna Wayfarer", "pos": Vector3(0.0, 0.0, 0.0), "animacao": "SignWind"},
	{"id": "ancient_oak", "nome": "Carvalho antigo", "pos": Vector3(-11.0, 0.0, -5.0), "animacao": "Wind"},
	{"id": "relic_moonwell_portal", "nome": "Portal Moonwell", "pos": Vector3(11.0, 0.0, -7.0), "animacao": "PortalIdle"},
	{"id": "ashen_direwolf", "nome": "Lobo das cinzas", "pos": Vector3(8.0, 0.0, 7.0), "animacao": "Idle"}
]

var modelos_carregados := 0
var modelos_ausentes: Array[String] = []
var ruido := FastNoiseLite.new()


func _ready() -> void:
	_configurar_ruido()
	_criar_ambiente()
	_criar_terreno()
	_criar_caminho()
	_criar_detalhes_terreno()
	_criar_camera()
	_montar_amostras()
	print("FATIA VISUAL 3D: %d/%d modelos reais carregados." % [modelos_carregados, AMOSTRAS.size()])
	print("TERRENO 3D: relevo procedural, caminho integrado e colisão trimesh.")
	if not modelos_ausentes.is_empty():
		push_warning("Assets ausentes: " + ", ".join(modelos_ausentes))


func _configurar_ruido() -> void:
	ruido.seed = 73421
	ruido.frequency = 0.075
	ruido.fractal_octaves = 3
	ruido.fractal_lacunarity = 2.0
	ruido.fractal_gain = 0.42


func _altura_terreno(x: float, z: float) -> float:
	var distancia_centro := Vector2(x, z).length()
	var ondulacao := ruido.get_noise_2d(x, z) * 0.72
	var borda := clampf((distancia_centro - 10.0) / 12.0, 0.0, 1.0)
	return ondulacao + borda * (0.45 + ruido.get_noise_2d(x * 0.55 + 80.0, z * 0.55) * 0.42)


func _criar_ambiente() -> void:
	var mundo := WorldEnvironment.new()
	mundo.name = "AmbienteClareira"
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_SKY
	var ceu := Sky.new()
	var material_ceu := ProceduralSkyMaterial.new()
	material_ceu.sky_top_color = Color(0.055, 0.13, 0.22)
	material_ceu.sky_horizon_color = Color(0.48, 0.59, 0.57)
	material_ceu.ground_bottom_color = Color(0.055, 0.075, 0.055)
	material_ceu.ground_horizon_color = Color(0.23, 0.32, 0.24)
	ceu.sky_material = material_ceu
	ambiente.sky = ceu
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color(0.72, 0.77, 0.72)
	ambiente.ambient_light_energy = 1.0
	ambiente.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	ambiente.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ambiente.ssao_enabled = true
	ambiente.ssao_radius = 1.4
	ambiente.ssao_intensity = 1.1
	mundo.environment = ambiente
	add_child(mundo)

	var sol := DirectionalLight3D.new()
	sol.name = "LuzSolar"
	sol.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sol.light_energy = 1.35
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 55.0
	add_child(sol)


func _criar_terreno() -> void:
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	for z in range(PASSOS_Z + 1):
		for x in range(PASSOS_X + 1):
			var px := -LARGURA_TERRENO * 0.5 + LARGURA_TERRENO * float(x) / PASSOS_X
			var pz := -PROFUNDIDADE_TERRENO * 0.5 + PROFUNDIDADE_TERRENO * float(z) / PASSOS_Z
			vertices.append(Vector3(px, _altura_terreno(px, pz), pz))

	for z in range(PASSOS_Z):
		for x in range(PASSOS_X):
			var a := z * (PASSOS_X + 1) + x
			var b := a + 1
			var c := a + PASSOS_X + 1
			var d := c + 1
			indices.append_array(PackedInt32Array([a, c, b, b, c, d]))

	var malha := _criar_malha_com_normais(vertices, indices)
	malha.surface_set_material(0, _material_terreno())
	var terreno := MeshInstance3D.new()
	terreno.name = "TerrenoOrganico"
	terreno.mesh = malha
	add_child(terreno)

	var corpo := StaticBody3D.new()
	corpo.name = "ColisaoTerreno"
	var colisao := CollisionShape3D.new()
	colisao.shape = malha.create_trimesh_shape()
	corpo.add_child(colisao)
	add_child(corpo)


func _criar_malha_com_normais(vertices: PackedVector3Array, indices: PackedInt32Array) -> ArrayMesh:
	# SurfaceTool calcula normais explícitas para iluminação correta.
	# Os vértices são enviados na ordem dos índices, formando triângulos independentes.
	var ferramenta := SurfaceTool.new()
	ferramenta.begin(Mesh.PRIMITIVE_TRIANGLES)
	for indice in indices:
		ferramenta.add_vertex(vertices[indice])
	ferramenta.generate_normals()
	return ferramenta.commit()


func _material_terreno() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.34, 0.43, 0.27)
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = false
	return material


func _criar_caminho() -> void:
	var pontos := PackedVector3Array([
		Vector3(-1.5, 0.0, 10.0),
		Vector3(-0.8, 0.0, 7.0),
		Vector3(1.2, 0.0, 4.0),
		Vector3(3.8, 0.0, 1.0),
		Vector3(6.5, 0.0, -2.0),
		Vector3(9.5, 0.0, -5.2)
	])
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	var meia_largura := 1.35
	for i in range(pontos.size()):
		var anterior: Vector3 = pontos[maxi(i - 1, 0)]
		var seguinte: Vector3 = pontos[mini(i + 1, pontos.size() - 1)]
		var direcao := Vector2(seguinte.x - anterior.x, seguinte.z - anterior.z).normalized()
		var lateral := Vector2(-direcao.y, direcao.x) * meia_largura
		var p: Vector3 = pontos[i]
		var esquerda := Vector3(p.x + lateral.x, _altura_terreno(p.x + lateral.x, p.z + lateral.y) + 0.045, p.z + lateral.y)
		var direita := Vector3(p.x - lateral.x, _altura_terreno(p.x - lateral.x, p.z - lateral.y) + 0.045, p.z - lateral.y)
		vertices.append(esquerda)
		vertices.append(direita)
	for i in range(pontos.size() - 1):
		var a := i * 2
		indices.append_array(PackedInt32Array([a, a + 2, a + 1, a + 1, a + 2, a + 3]))
	var malha := _criar_malha_com_normais(vertices, indices)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.43, 0.30, 0.18)
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	malha.surface_set_material(0, material)
	var caminho := MeshInstance3D.new()
	caminho.name = "TrilhaDeTerra"
	caminho.mesh = malha
	add_child(caminho)


func _criar_detalhes_terreno() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9173
	var malha_rocha := SphereMesh.new()
	malha_rocha.radius = 0.5
	malha_rocha.height = 0.75
	malha_rocha.radial_segments = 7
	malha_rocha.rings = 3
	var material_rocha := StandardMaterial3D.new()
	material_rocha.albedo_color = Color(0.27, 0.29, 0.25)
	material_rocha.roughness = 1.0
	for i in range(30):
		var x := rng.randf_range(-19.0, 19.0)
		var z := rng.randf_range(-15.0, 15.0)
		if _perto_da_trilha(x, z) or Vector2(x, z).length() < 5.0:
			continue
		var rocha := MeshInstance3D.new()
		rocha.name = "PedraNatural_%02d" % i
		rocha.mesh = malha_rocha
		rocha.material_override = material_rocha
		rocha.position = Vector3(x, _altura_terreno(x, z) + 0.12, z)
		rocha.scale = Vector3(rng.randf_range(0.35, 1.0), rng.randf_range(0.25, 0.65), rng.randf_range(0.35, 0.9))
		rocha.rotation.y = rng.randf_range(0.0, TAU)
		add_child(rocha)


func _perto_da_trilha(x: float, z: float) -> bool:
	var amostras := [Vector2(-1.5, 10.0), Vector2(-0.8, 7.0), Vector2(1.2, 4.0), Vector2(3.8, 1.0), Vector2(6.5, -2.0), Vector2(9.5, -5.2)]
	var ponto := Vector2(x, z)
	for amostra in amostras:
		if ponto.distance_to(amostra) < 2.1:
			return true
	return false


func _criar_camera() -> void:
	var camera := Camera3D.new()
	camera.name = "CameraFatia"
	camera.fov = 53.0
	camera.look_at_from_position(Vector3(25.0, 25.0, 32.0), Vector3(0.0, 1.0, 0.0), Vector3.UP)
	camera.current = true
	add_child(camera)


func _montar_amostras() -> void:
	for dados in AMOSTRAS:
		var id := str(dados["id"])
		var caminho := "%s/%s/%s.glb" % [RAIZ_ASSETS, id, id]
		if not ResourceLoader.exists(caminho):
			modelos_ausentes.append(id)
			continue
		var recurso := load(caminho) as PackedScene
		if recurso == null:
			modelos_ausentes.append(id + " (importação inválida)")
			continue
		var modelo := recurso.instantiate() as Node3D
		if modelo == null:
			modelos_ausentes.append(id + " (raiz incompatível)")
			continue
		var suporte := Node3D.new()
		suporte.name = "Amostra_" + id
		var posicao: Vector3 = dados["pos"]
		suporte.position = Vector3(posicao.x, _altura_terreno(posicao.x, posicao.z), posicao.z)
		add_child(suporte)
		suporte.add_child(modelo)
		var altura_modelo := _obter_limites(modelo).size.y
		_ajustar_base_no_chao(modelo)
		_tocar_animacao(modelo, str(dados["animacao"]))
		_adicionar_rotulo(suporte, str(dados["nome"]), altura_modelo)
		modelos_carregados += 1


func _ajustar_base_no_chao(modelo: Node3D) -> void:
	var limites := _obter_limites(modelo)
	if limites.size.length() > 0.001:
		modelo.position.y -= limites.position.y


func _obter_limites(raiz: Node3D) -> AABB:
	var acumulador := {"tem": false, "limites": AABB()}
	_acumular_limites(raiz, Transform3D.IDENTITY, acumulador)
	return acumulador["limites"]


func _acumular_limites(no: Node, transformacao_pai: Transform3D, acumulador: Dictionary) -> void:
	var atual := transformacao_pai
	if no is Node3D:
		atual = transformacao_pai * (no as Node3D).transform
	if no is MeshInstance3D and (no as MeshInstance3D).mesh != null:
		var caixa := (no as MeshInstance3D).get_aabb() * atual
		if not acumulador["tem"]:
			acumulador["limites"] = caixa
			acumulador["tem"] = true
		else:
			var anterior: AABB = acumulador["limites"]
			acumulador["limites"] = anterior.merge(caixa)
	for filho in no.get_children():
		_acumular_limites(filho, atual, acumulador)


func _tocar_animacao(raiz: Node, nome: String) -> void:
	var animador := _encontrar_animador(raiz)
	if animador == null:
		return
	if animador.has_animation(nome):
		animador.play(nome)
	elif animador.get_animation_list().size() > 0:
		animador.play(animador.get_animation_list()[0])


func _encontrar_animador(no: Node) -> AnimationPlayer:
	if no is AnimationPlayer:
		return no as AnimationPlayer
	for filho in no.get_children():
		var encontrado := _encontrar_animador(filho)
		if encontrado != null:
			return encontrado
	return null


func _adicionar_rotulo(alvo: Node3D, texto: String, altura_modelo: float) -> void:
	var rotulo := Label3D.new()
	rotulo.name = "Identificacao"
	rotulo.text = texto
	rotulo.font_size = 38
	rotulo.pixel_size = 0.004
	rotulo.outline_size = 8
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.position = Vector3(0.0, altura_modelo + 0.55, 0.0)
	alvo.add_child(rotulo)
