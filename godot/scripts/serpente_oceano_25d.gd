extends Node3D
## Presença 3D da Jǫrmungandr no oceano do primeiro mundo.
## É exclusivamente visual: não cria colisores nem bloqueia a navegação marítima.
## A arena fica junto à cabeça e usa a mesma referência geográfica do mundo 2D.

const GEOMETRIA = preload("res://scripts/sistema_geometria_mundo.gd")
const ESCALA_X := 0.038
const ESCALA_Z := 0.032
const NIVEL_MAR := -1.05
const RAIO_CORPO_X := GEOMETRIA.RAIO_CORPO_SERPENTE * ESCALA_X
const RAIO_CORPO_Z := GEOMETRIA.RAIO_CORPO_SERPENTE * ESCALA_Z
const LARGURA_CORPO := 2.15
const SEGMENTOS_CORPO := 256
const LADOS_CORPO := 10
const POSICAO_CABeca := Vector3(0.0, 1.45, -37.0)
const POSICAO_ARENA := Vector3(0.0, -0.18, -28.8)
const RAIO_ARENA := 7.1

var _cabeca: Node3D
var _corpo: MeshInstance3D
var _tempo := 0.0


func _ready() -> void:
	name = "Jormungandr_Oceano_25D"
	_criar_corpo_perimetral()
	_criar_pescoco_e_cabeca()
	_criar_arena_da_cabeca()
	_criar_espuma_da_aproximacao()


func _process(delta: float) -> void:
	_tempo += delta
	if is_instance_valid(_cabeca):
		_cabeca.position = POSICAO_CABeca + Vector3(
			sin(_tempo * 0.72) * 0.12,
			sin(_tempo * 1.18) * 0.28,
			cos(_tempo * 0.54) * 0.16
		)
	if is_instance_valid(_corpo):
		_corpo.scale.y = 1.0 + sin(_tempo * 0.62) * 0.025


func obter_posicao_arena_mundo() -> Vector2:
	return GEOMETRIA.CENTRO_MUNDO + Vector2(0.0, -GEOMETRIA.RAIO_CORPO_SERPENTE + 220.0)


func obter_raio_arena_visual() -> float:
	return RAIO_ARENA


func _criar_corpo_perimetral() -> void:
	var malha := SurfaceTool.new()
	malha.begin(Mesh.PRIMITIVE_TRIANGLES)
	for indice in range(SEGMENTOS_CORPO):
		var angulo_a := TAU * float(indice) / float(SEGMENTOS_CORPO)
		var angulo_b := TAU * float(indice + 1) / float(SEGMENTOS_CORPO)
		var centro_a := Vector3(cos(angulo_a) * RAIO_CORPO_X, NIVEL_MAR + 0.58, sin(angulo_a) * RAIO_CORPO_Z)
		var centro_b := Vector3(cos(angulo_b) * RAIO_CORPO_X, NIVEL_MAR + 0.58, sin(angulo_b) * RAIO_CORPO_Z)
		var tangente := (centro_b - centro_a).normalized()
		var radial_a := Vector3(cos(angulo_a), 0.0, sin(angulo_a)).normalized()
		var radial_b := Vector3(cos(angulo_b), 0.0, sin(angulo_b)).normalized()
		for lado in range(LADOS_CORPO):
			var t0 := TAU * float(lado) / float(LADOS_CORPO)
			var t1 := TAU * float(lado + 1) / float(LADOS_CORPO)
			var a0 := centro_a + radial_a * cos(t0) * LARGURA_CORPO + Vector3.UP * sin(t0) * LARGURA_CORPO
			var a1 := centro_a + radial_a * cos(t1) * LARGURA_CORPO + Vector3.UP * sin(t1) * LARGURA_CORPO
			var b0 := centro_b + radial_b * cos(t0) * LARGURA_CORPO + Vector3.UP * sin(t0) * LARGURA_CORPO
			var b1 := centro_b + radial_b * cos(t1) * LARGURA_CORPO + Vector3.UP * sin(t1) * LARGURA_CORPO
			var cor := _cor_escama(indice, lado)
			_adicionar_vertice(malha, a0, cor)
			_adicionar_vertice(malha, b0, cor.lightened(0.035))
			_adicionar_vertice(malha, a1, cor.darkened(0.08))
			_adicionar_vertice(malha, a1, cor.darkened(0.08))
			_adicionar_vertice(malha, b0, cor.lightened(0.035))
			_adicionar_vertice(malha, b1, cor)
	malha.generate_normals()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.58
	material.metallic = 0.12
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	malha.set_material(material)
	_corpo = MeshInstance3D.new()
	_corpo.name = "Corpo_Colossal_Anel_Oceanico"
	_corpo.mesh = malha.commit()
	_corpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(_corpo)


func _cor_escama(indice: int, lado: int) -> Color:
	if posmod(indice + lado * 3, 17) == 0:
		return Color("#b49a60")
	if posmod(indice, 4) == 0:
		return Color("#557b60")
	return Color("#294b3e") if posmod(lado, 3) == 0 else Color("#385f4b")


func _adicionar_vertice(superficie: SurfaceTool, ponto: Vector3, cor: Color) -> void:
	superficie.set_color(cor)
	superficie.add_vertex(ponto)


func _criar_pescoco_e_cabeca() -> void:
	var pescoco := MeshInstance3D.new()
	pescoco.name = "Pescoco_Emergindo_Do_Oceano"
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = 2.5
	cilindro.bottom_radius = 3.7
	cilindro.height = 9.2
	cilindro.radial_segments = 24
	var material_pescoco := StandardMaterial3D.new()
	material_pescoco.albedo_color = Color("#345b47")
	material_pescoco.roughness = 0.62
	cilindro.material = material_pescoco
	pescoco.mesh = cilindro
	pescoco.position = Vector3(0.0, 0.45, -33.2)
	pescoco.rotation.x = deg_to_rad(-18.0)
	add_child(pescoco)

	_cabeca = Node3D.new()
	_cabeca.name = "Cabeca_Jormungandr"
	_cabeca.position = POSICAO_CABeca
	add_child(_cabeca)
	_adicionar_esfera(_cabeca, "Craneo", Vector3(0.0, 0.0, 0.0), Vector3(4.7, 2.65, 4.25), Color("#426d52"))
	_adicionar_esfera(_cabeca, "Focinho", Vector3(0.0, -0.72, 2.7), Vector3(3.55, 1.45, 2.25), Color("#294b3c"))
	_adicionar_esfera(_cabeca, "Mandibula", Vector3(0.0, -1.55, 2.35), Vector3(3.0, 0.58, 1.8), Color("#1e382f"))
	for lado in [-1.0, 1.0]:
		_adicionar_esfera(_cabeca, "Olho_Dourado", Vector3(2.45 * lado, 0.58, 1.2), Vector3(0.68, 0.58, 0.34), Color("#f5cb62"))
		_adicionar_esfera(_cabeca, "Pupila", Vector3(2.45 * lado, 0.58, 1.49), Vector3(0.16, 0.42, 0.13), Color("#171a16"))
		var chifre := MeshInstance3D.new()
		chifre.name = "Chifre"
		var cone := CylinderMesh.new()
		cone.top_radius = 0.05
		cone.bottom_radius = 0.48
		cone.height = 2.5
		cone.radial_segments = 8
		var material_chifre := StandardMaterial3D.new()
		material_chifre.albedo_color = Color("#c6b47c")
		material_chifre.roughness = 0.52
		cone.material = material_chifre
		chifre.mesh = cone
		chifre.position = Vector3(3.0 * lado, 1.65, -1.1)
		chifre.rotation.z = deg_to_rad(-28.0 * lado)
		_cabeca.add_child(chifre)


func _adicionar_esfera(pai: Node3D, nome: String, posicao: Vector3, escala: Vector3, cor: Color) -> void:
	var instancia := MeshInstance3D.new()
	instancia.name = nome
	var esfera := SphereMesh.new()
	esfera.radius = 1.0
	esfera.height = 2.0
	esfera.radial_segments = 24
	esfera.rings = 12
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	material.roughness = 0.56
	material.metallic = 0.08
	esfera.material = material
	instancia.mesh = esfera
	instancia.position = posicao
	instancia.scale = escala
	instancia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	pai.add_child(instancia)


func _criar_arena_da_cabeca() -> void:
	var arena := Node3D.new()
	arena.name = "Arena_Mundial_Ancorada_A_Cabeca"
	arena.position = POSICAO_ARENA
	add_child(arena)
	var plataforma := MeshInstance3D.new()
	plataforma.name = "Plataforma_Da_Arena"
	var disco := CylinderMesh.new()
	disco.top_radius = RAIO_ARENA
	disco.bottom_radius = RAIO_ARENA + 1.2
	disco.height = 0.72
	disco.radial_segments = 64
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#334b43")
	material.roughness = 0.82
	material.metallic = 0.08
	disco.material = material
	plataforma.mesh = disco
	plataforma.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	arena.add_child(plataforma)
	var aro := MeshInstance3D.new()
	aro.name = "Aro_Ritual_Dourado"
	var torus := TorusMesh.new()
	torus.inner_radius = RAIO_ARENA - 0.42
	torus.outer_radius = RAIO_ARENA + 0.08
	torus.rings = 64
	torus.ring_segments = 12
	var material_aro := StandardMaterial3D.new()
	material_aro.albedo_color = Color("#b89b5d")
	material_aro.emission_enabled = true
	material_aro.emission = Color("#8a713d")
	material_aro.roughness = 0.42
	torus.material = material_aro
	aro.mesh = torus
	aro.position.y = 0.42
	arena.add_child(aro)
	for indice in range(8):
		var angulo := TAU * float(indice) / 8.0
		var pilar := MeshInstance3D.new()
		pilar.name = "Pilar_Arena_%02d" % indice
		var cilindro := CylinderMesh.new()
		cilindro.top_radius = 0.22
		cilindro.bottom_radius = 0.42
		cilindro.height = 1.65
		cilindro.radial_segments = 8
		var material_pilar := StandardMaterial3D.new()
		material_pilar.albedo_color = Color("#76694c")
		material_pilar.roughness = 0.76
		cilindro.material = material_pilar
		pilar.mesh = cilindro
		pilar.position = Vector3(cos(angulo) * (RAIO_ARENA - 0.65), 0.95, sin(angulo) * (RAIO_ARENA - 0.65))
		arena.add_child(pilar)


func _criar_espuma_da_aproximacao() -> void:
	var espuma := MeshInstance3D.new()
	espuma.name = "Espuma_Rota_Arena"
	var anel := TorusMesh.new()
	anel.inner_radius = 4.2
	anel.outer_radius = 6.8
	anel.rings = 48
	anel.ring_segments = 8
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.55, 0.82, 0.84, 0.42)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 0.28
	anel.material = material
	espuma.mesh = anel
	espuma.position = Vector3(0.0, NIVEL_MAR + 0.18, -29.0)
	add_child(espuma)
