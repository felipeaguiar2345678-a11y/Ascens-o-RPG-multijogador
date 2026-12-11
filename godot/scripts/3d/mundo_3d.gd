extends Node3D
class_name MundoReconstrucao3D

const JOGADOR_CENA: PackedScene = preload("res://scenes/3d/jogador_mundo_3d.tscn")
const TAMANHO_MUNDO_METROS: float = 80.0
const SEGMENTOS_TERRENO: int = 80
const SEMENTE_TERRENO: int = 73421

var jogador: JogadorMundo3D
var ruido_terreno := FastNoiseLite.new()


func _ready() -> void:
	_configurar_ruido_terreno()
	_criar_ambiente()
	_criar_terreno()
	_criar_jogador()


func _configurar_ruido_terreno() -> void:
	ruido_terreno.seed = SEMENTE_TERRENO
	ruido_terreno.noise_type = FastNoiseLite.TYPE_SIMPLEX
	ruido_terreno.frequency = 0.035
	ruido_terreno.fractal_octaves = 4
	ruido_terreno.fractal_lacunarity = 2.0
	ruido_terreno.fractal_gain = 0.42


func altura_terreno(x: float, z: float) -> float:
	# Relevo baixo e caminhável na clareira; a borda sobe gradualmente
	# para formar limites naturais sem desenhar estradas ou muros.
	var distancia_centro := Vector2(x - 40.0, z - 40.0).length()
	var ondulacao := ruido_terreno.get_noise_2d(x, z) * 1.05
	var borda := smoothstep(25.0, 56.0, distancia_centro)
	var colinas := ruido_terreno.get_noise_2d(x * 0.42 + 91.0, z * 0.42 - 37.0) * 0.72
	return ondulacao + borda * (0.25 + colinas)


func _criar_ambiente() -> void:
	var ambiente := WorldEnvironment.new()
	ambiente.name = "Ambiente"
	var configuracao := Environment.new()
	configuracao.background_mode = Environment.BG_SKY
	var ceu := Sky.new()
	var material_ceu := ProceduralSkyMaterial.new()
	material_ceu.sky_top_color = Color(0.12, 0.22, 0.34)
	material_ceu.sky_horizon_color = Color(0.55, 0.65, 0.72)
	material_ceu.ground_bottom_color = Color(0.08, 0.10, 0.08)
	material_ceu.ground_horizon_color = Color(0.35, 0.40, 0.32)
	ceu.sky_material = material_ceu
	configuracao.sky = ceu
	configuracao.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	configuracao.ambient_light_color = Color(0.62, 0.68, 0.72)
	configuracao.ambient_light_energy = 0.7
	configuracao.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ambiente.environment = configuracao
	add_child(ambiente)

	var sol := DirectionalLight3D.new()
	sol.name = "LuzSolar"
	sol.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sol.light_energy = 1.1
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 85.0
	add_child(sol)


func _criar_terreno() -> void:
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	var largura_vertices := SEGMENTOS_TERRENO + 1
	for z in range(largura_vertices):
		for x in range(largura_vertices):
			var px := TAMANHO_MUNDO_METROS * float(x) / SEGMENTOS_TERRENO
			var pz := TAMANHO_MUNDO_METROS * float(z) / SEGMENTOS_TERRENO
			vertices.append(Vector3(px, altura_terreno(px, pz), pz))

	for z in range(SEGMENTOS_TERRENO):
		for x in range(SEGMENTOS_TERRENO):
			var a := z * largura_vertices + x
			var b := a + 1
			var c := a + largura_vertices
			var d := c + 1
			# Ordem dos triângulos voltada para cima (eixo Y).
			indices.append_array(PackedInt32Array([a, c, b, b, c, d]))

	var ferramenta := SurfaceTool.new()
	ferramenta.begin(Mesh.PRIMITIVE_TRIANGLES)
	for indice in indices:
		ferramenta.add_vertex(vertices[indice])
	ferramenta.generate_normals()
	var malha := ferramenta.commit()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.27, 0.36, 0.20)
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	malha.surface_set_material(0, material)

	var terreno := MeshInstance3D.new()
	terreno.name = "TerrenoNatural3D"
	terreno.mesh = malha
	add_child(terreno)

	var corpo := StaticBody3D.new()
	corpo.name = "ColisaoTerreno"
	corpo.collision_layer = 1
	corpo.collision_mask = 0
	var forma := CollisionShape3D.new()
	forma.name = "ColisaoTrimesh"
	forma.shape = malha.create_trimesh_shape()
	corpo.add_child(forma)
	add_child(corpo)


func _criar_jogador() -> void:
	jogador = JOGADOR_CENA.instantiate() as JogadorMundo3D
	if jogador == null:
		push_error("Não foi possível instanciar a cena definitiva do jogador 3D.")
		return
	jogador.name = "Jogador3D"
	var posicao_inicial := AdaptadorCoordenadas3D.mundo_2d_para_3d(Vector2(1190.0, 1520.0))
	jogador.position = Vector3(posicao_inicial.x, altura_terreno(posicao_inicial.x, posicao_inicial.z) + 0.03, posicao_inicial.z)
	add_child(jogador)
