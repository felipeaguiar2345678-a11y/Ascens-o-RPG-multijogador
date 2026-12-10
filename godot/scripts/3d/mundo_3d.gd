extends Node3D
class_name MundoReconstrucao3D

const JOGADOR_SCRIPT = preload("res://scripts/3d/jogador_3d.gd")
const CAMERA_SCRIPT = preload("res://scripts/3d/camera_3d.gd")
const TAMANHO_MUNDO_METROS: float = 80.0

var jogador: JogadorMundo3D

func _ready() -> void:
	_criar_ambiente()
	_criar_terreno()
	_criar_jogador()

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
	ambiente.environment = configuracao
	add_child(ambiente)

	var sol := DirectionalLight3D.new()
	sol.name = "LuzSolar"
	sol.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sol.light_energy = 1.1
	sol.shadow_enabled = true
	add_child(sol)

func _criar_terreno() -> void:
	var terreno := MeshInstance3D.new()
	terreno.name = "TerrenoBase"
	var malha := PlaneMesh.new()
	malha.size = Vector2(TAMANHO_MUNDO_METROS, TAMANHO_MUNDO_METROS)
	terreno.mesh = malha
	terreno.position = Vector3(40.0, 0.0, 40.0)

	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.20, 0.29, 0.18)
	material.roughness = 1.0
	terreno.material_override = material
	add_child(terreno)

	var corpo := StaticBody3D.new()
	corpo.name = "ColisaoTerreno"
	corpo.position = terreno.position
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(TAMANHO_MUNDO_METROS, 0.2, TAMANHO_MUNDO_METROS)
	forma.shape = caixa
	corpo.add_child(forma)
	add_child(corpo)

func _criar_jogador() -> void:
	jogador = JOGADOR_SCRIPT.new()
	jogador.name = "Jogador3D"
	jogador.position = AdaptadorCoordenadas3D.mundo_2d_para_3d(Vector2(1190.0, 1520.0), 1.0)

	var colisao := CollisionShape3D.new()
	colisao.name = "Colisao"
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.3
	capsula.height = 1.8
	colisao.shape = capsula
	colisao.position.y = 0.9
	jogador.add_child(colisao)

	var rig := CAMERA_SCRIPT.new()
	rig.name = "CameraRig"
	jogador.add_child(rig)

	var camera := Camera3D.new()
	camera.name = "Camera3D"
	camera.current = true
	rig.add_child(camera)

	add_child(jogador)
