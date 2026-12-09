extends Node3D
## Base terrestre regional 2.5D: Aurélia, Floresta Arcana e Clareira Inicial.
## Oceano e Jormungandr serão integrados em fases posteriores; não são instanciados aqui.
## A simulação 2D continua autoritativa até a migração completa.

const GEOMETRIA = preload("res://scripts/sistema_geometria_mundo.gd")
const CATALOGO_ESTABELECIMENTOS = preload("res://scripts/sistema_estabelecimentos_aurelia.gd")
const ESCALA_X := 0.038
const ESCALA_Z := 0.032
const NIVEL_MAR := -1.05

const TEXTURA_MONTANHAS: Texture2D = preload("res://assets/biomas/terreno_montanhas_gelidas.svg")
const TEXTURA_FLORESTA: Texture2D = preload("res://assets/biomas/terreno_floresta_arcana.svg")
const TEXTURA_AURELIA: Texture2D = preload("res://assets/biomas/terreno_aurelia.svg")
const TEXTURA_SOMBRAS: Texture2D = preload("res://assets/biomas/terreno_sombras.svg")
const TEXTURA_CENTRAL: Texture2D = preload("res://assets/biomas/terreno_regiao_central.svg")
const TEXTURA_DESERTO: Texture2D = preload("res://assets/biomas/terreno_deserto_ancestral.svg")
const TEXTURA_OCEANO: Texture2D = preload("res://assets/biomas/oceano_mareterno.svg")
const ARTE_CASTELO_AURELIA: Texture2D = preload("res://assets/biomas/castelo_aurelia.svg")
const ARTE_CASA_AURELIA_01: Texture2D = preload("res://assets/biomas/casa_aurelia_01.svg")
const ARTE_CASA_AURELIA_02: Texture2D = preload("res://assets/biomas/casa_aurelia_02.svg")
const ARTE_TORRE_AURELIA: Texture2D = preload("res://assets/biomas/torre_aurelia.svg")
const ARTE_PORTAO_AURELIA: Texture2D = preload("res://assets/biomas/portao_aurelia.svg")
const ARTE_MURALHA_AURELIA: Texture2D = preload("res://assets/biomas/muralha_aurelia.svg")

const MODELOS_ARVORES: Array[PackedScene] = [
	preload("res://assets/nature/quaternius/megakit/CommonTree_1.gltf"),
	preload("res://assets/nature/quaternius/megakit/CommonTree_2.gltf"),
	preload("res://assets/nature/quaternius/megakit/CommonTree_3.gltf"),
	preload("res://assets/nature/quaternius/megakit/CommonTree_4.gltf"),
	preload("res://assets/nature/quaternius/megakit/CommonTree_5.gltf"),
	preload("res://assets/nature/quaternius/megakit/Pine_1.gltf"),
	preload("res://assets/nature/quaternius/megakit/GiantPine_1.gltf"),
	preload("res://assets/nature/quaternius/megakit/TallThick_1.gltf")
]
const MODELOS_ARBUSTOS: Array[PackedScene] = [
	preload("res://assets/nature/quaternius/megakit/Bush_Large.gltf"),
	preload("res://assets/nature/quaternius/megakit/Bush_Long_1.gltf"),
	preload("res://assets/nature/quaternius/megakit/Bush_Long_2.gltf")
]
const MODELOS_FOLHAGENS: Array[PackedScene] = [
	preload("res://assets/nature/quaternius/megakit/Fern_1.gltf"),
	preload("res://assets/nature/quaternius/megakit/Fern_2.gltf"),
	preload("res://assets/nature/quaternius/megakit/Clover_1.gltf"),
	preload("res://assets/nature/quaternius/megakit/Clover_2.gltf"),
	preload("res://assets/nature/quaternius/megakit/Flower_1_Group.gltf"),
	preload("res://assets/nature/quaternius/megakit/Flower_3_Group.gltf"),
	preload("res://assets/nature/quaternius/megakit/Mushroom_RedCap.gltf")
]
const MODELOS_PEDRAS: Array[PackedScene] = [
	preload("res://assets/nature/quaternius/megakit/Rock_Big_1.gltf"),
	preload("res://assets/nature/quaternius/megakit/Pebble_Round_1.gltf"),
	preload("res://assets/nature/quaternius/megakit/Pebble_Round_2.gltf"),
	preload("res://assets/nature/quaternius/megakit/Rock_Medium_2.gltf")
]

var _ruido := FastNoiseLite.new()
var _ambiente: Environment
var _luz: DirectionalLight3D


func _ready() -> void:
	_ruido.seed = 3122026
	_ruido.frequency = 0.0042
	_ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_ruido.fractal_octaves = 3
	_criar_ambiente()
	_criar_continentes()
	_criar_corredor_terrestre_inicial()
	_criar_regioes_visuais()
	_criar_camera()


func _criar_ambiente() -> void:
	_ambiente = Environment.new()
	_ambiente.background_mode = Environment.BG_COLOR
	_ambiente.background_color = Color("#092b3a")
	_ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_ambiente.ambient_light_color = Color("#c4d6d4")
	_ambiente.ambient_light_energy = 0.48
	_ambiente.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var mundo := WorldEnvironment.new()
	mundo.name = "AmbienteRegional"
	mundo.environment = _ambiente
	add_child(mundo)

	_luz = DirectionalLight3D.new()
	_luz.name = "LuzRegional"
	_luz.rotation_degrees = Vector3(-48.0, -34.0, 0.0)
	_luz.light_color = Color("#ffe4bd")
	_luz.light_energy = 0.92
	_luz.shadow_enabled = true
	_luz.shadow_opacity = 0.48
	_luz.shadow_blur = 1.4
	add_child(_luz)


func atualizar_contexto_visual(contexto: Dictionary) -> void:
	var periodo := str(contexto.get("periodo", "dia"))
	if _ambiente == null or _luz == null:
		return
	if periodo == "noite" or periodo == "madrugada":
		_ambiente.background_color = Color("#08172e")
		_ambiente.ambient_light_color = Color("#8297c1")
		_ambiente.ambient_light_energy = 0.48
		_luz.light_color = Color("#9eb6e8")
		_luz.light_energy = 0.34
		_luz.rotation_degrees = Vector3(-30.0, 145.0, 0.0)
	elif periodo == "crepusculo":
		_ambiente.background_color = Color("#4b2a31")
		_ambiente.ambient_light_color = Color("#d19a83")
		_ambiente.ambient_light_energy = 0.58
		_luz.light_color = Color("#ef9b70")
		_luz.light_energy = 0.65
		_luz.rotation_degrees = Vector3(-18.0, -62.0, 0.0)
	else:
		_ambiente.background_color = Color("#092b3a")
		_ambiente.ambient_light_color = Color("#c4d6d4")
		_ambiente.ambient_light_energy = 0.48
		_luz.light_color = Color("#ffe4bd")
		_luz.light_energy = 0.92
		_luz.rotation_degrees = Vector3(-48.0, -34.0, 0.0)


func _criar_oceano() -> void:
	var plano := PlaneMesh.new()
	plano.size = Vector2(112.0, 98.0)
	plano.subdivide_width = 12
	plano.subdivide_depth = 12
	var mar := MeshInstance3D.new()
	mar.name = "Mar_Eterno"
	mar.mesh = plano
	mar.position = Vector3(0.0, NIVEL_MAR - 0.08, 0.0)
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D textura_oceano : source_color, repeat_enable;
void fragment() {
	vec2 uv = UV * vec2(1.0, 1.0) + vec2(TIME * 0.0008, -TIME * 0.0006);
	vec3 padrao = texture(textura_oceano, uv).rgb;
	vec2 onda = UV * 31.0;
	float crista_a = pow(max(0.0, sin(onda.x * 1.15 + onda.y * 0.42 + TIME * 0.22)), 20.0);
	float crista_b = pow(max(0.0, sin(onda.y * 1.35 - onda.x * 0.31 - TIME * 0.18)), 24.0);
	float reflexo = clamp(crista_a * 0.08 + crista_b * 0.06, 0.0, 0.16);
	vec3 profundo = vec3(0.008, 0.055, 0.09);
	vec3 azul = vec3(0.028, 0.19, 0.24);
	ALBEDO = mix(profundo, padrao * 0.94 + azul * 0.06, 0.56) + vec3(0.08, 0.18, 0.18) * reflexo;
	ROUGHNESS = 0.24;
	METALLIC = 0.08;
	EMISSION = padrao * 0.035 + vec3(0.0, 0.04, 0.05) * reflexo;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("textura_oceano", TEXTURA_OCEANO)
	mar.material_override = material
	mar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mar)


func _criar_continentes() -> void:
	for continente in GEOMETRIA.obter_continentes_mini_versao():
		var id := str(continente.get("id", ""))
		var pontos: PackedVector2Array = continente.get("pontos", PackedVector2Array())
		if id.is_empty() or pontos.size() < 3:
			continue
		var raiz := Node3D.new()
		raiz.name = "Continente_" + id
		add_child(raiz)
		var textura := _textura_continente(id)
		var material := _material_terreno(textura)
		var superficie := _criar_malha_superficie(pontos, id, material)
		superficie.name = "Superficie"
		raiz.add_child(superficie)
		var falesias := _criar_malha_costeira(pontos, id)
		falesias.name = "Falesias"
		raiz.add_child(falesias)
		var espuma := _criar_espuma_costeira(pontos, id)
		espuma.name = "Espuma_Costeira"
		raiz.add_child(espuma)

func _criar_corredor_terrestre_inicial() -> void:
	# Istmo de terreno contínuo: liga a borda sul da Floresta Arcana
	# à costa norte de Aurélia sem desenhar estrada ou trilha artificial.
	var pontos := GEOMETRIA.obter_corredor_terrestre_mini_versao()
	if pontos.size() < 3:
		push_error("O istmo natural da mini versão não possui geometria válida.")
		return
	var istmo := _criar_malha_superficie(
		pontos,
		"ocidente",
		_material_terreno(TEXTURA_FLORESTA),
		0.025
	)
	istmo.name = "Istmo_Natural_Floresta_Aurelia"
	istmo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(istmo)


func _textura_continente(id: String) -> Texture2D:
	match id:
		"montanhas_gelidas":
			return TEXTURA_MONTANHAS
		"ocidente":
			return TEXTURA_FLORESTA
		"imperio":
			return TEXTURA_AURELIA
		"sombras":
			return TEXTURA_SOMBRAS
		"regiao_central":
			return TEXTURA_CENTRAL
		_:
			return TEXTURA_AURELIA


func _material_terreno(textura: Texture2D) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = textura
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color.WHITE
	material.roughness = 0.98
	material.metallic = 0.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	material.texture_repeat = true
	return material


func _criar_malha_superficie(
	pontos: PackedVector2Array,
	id: String,
	material: Material,
	altura_extra: float = 0.0
) -> MeshInstance3D:
	var superficie := SurfaceTool.new()
	superficie.begin(Mesh.PRIMITIVE_TRIANGLES)
	var indices := Geometry2D.triangulate_polygon(pontos)
	if indices.size() < 3:
		return MeshInstance3D.new()
	for indice in range(0, indices.size(), 3):
		var a: Vector2 = pontos[indices[indice]]
		var b: Vector2 = pontos[indices[indice + 1]]
		var c: Vector2 = pontos[indices[indice + 2]]
		# Mais vértices permitem que o relevo orgânico apareça sem degraus triangulares.
		_subdividir_triangulo(superficie, id, a, b, c, 4, altura_extra)
	superficie.generate_normals()
	superficie.set_material(material)
	var instancia := MeshInstance3D.new()
	instancia.mesh = superficie.commit()
	instancia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return instancia


func _subdividir_triangulo(
	superficie: SurfaceTool,
	id: String,
	a: Vector2,
	b: Vector2,
	c: Vector2,
	profundidade: int,
	altura_extra: float
) -> void:
	if profundidade > 0:
		var ab := (a + b) * 0.5
		var bc := (b + c) * 0.5
		var ca := (c + a) * 0.5
		_subdividir_triangulo(superficie, id, a, ab, ca, profundidade - 1, altura_extra)
		_subdividir_triangulo(superficie, id, ab, b, bc, profundidade - 1, altura_extra)
		_subdividir_triangulo(superficie, id, ca, bc, c, profundidade - 1, altura_extra)
		_subdividir_triangulo(superficie, id, ab, bc, ca, profundidade - 1, altura_extra)
		return
	# Cada triângulo deve existir uma única vez. A duplicação invertida causava
	# z-fighting e as listras diagonais vistas na primeira captura regional.
	_adicionar_vertice_topo(superficie, id, a, altura_extra)
	_adicionar_vertice_topo(superficie, id, c, altura_extra)
	_adicionar_vertice_topo(superficie, id, b, altura_extra)


func _adicionar_vertice_topo(superficie: SurfaceTool, id: String, ponto: Vector2, altura_extra: float) -> void:
	var posicao := _mapear_posicao(id, ponto, altura_extra)
	superficie.set_color(_cor_terreno(id, ponto))
	superficie.set_uv(Vector2(ponto.x / 520.0, ponto.y / 520.0))
	superficie.add_vertex(posicao)


func _criar_malha_costeira(pontos: PackedVector2Array, id: String) -> MeshInstance3D:
	var superficie := SurfaceTool.new()
	superficie.begin(Mesh.PRIMITIVE_TRIANGLES)
	for indice in range(pontos.size()):
		var inicio := pontos[indice]
		var fim := pontos[(indice + 1) % pontos.size()]
		for segmento in range(5):
			var t0 := float(segmento) / 5.0
			var t1 := float(segmento + 1) / 5.0
			var a := inicio.lerp(fim, t0)
			var b := inicio.lerp(fim, t1)
			var topo_a := _mapear_posicao(id, a, 0.0)
			var topo_b := _mapear_posicao(id, b, 0.0)
			var fora_a := (a - GEOMETRIA.CENTRO_MUNDO).normalized() * 0.12
			var fora_b := (b - GEOMETRIA.CENTRO_MUNDO).normalized() * 0.12
			var ondulacao_a := _ruido.get_noise_2d(a.x * 0.035, a.y * 0.035) * 0.035
			var ondulacao_b := _ruido.get_noise_2d(b.x * 0.035, b.y * 0.035) * 0.035
			var base_a := Vector3(topo_a.x + fora_a.x, NIVEL_MAR + ondulacao_a, topo_a.z + fora_a.y)
			var base_b := Vector3(topo_b.x + fora_b.x, NIVEL_MAR + ondulacao_b, topo_b.z + fora_b.y)
			var cor := _cor_falesia(id, (a + b) * 0.5)
			for camada in range(3):
				var faixa_t0 := float(camada) / 3.0
				var faixa_t1 := float(camada + 1) / 3.0
				var topo_faixa_a := topo_a.lerp(base_a, faixa_t0)
				var topo_faixa_b := topo_b.lerp(base_b, faixa_t0)
				var base_faixa_a := topo_a.lerp(base_a, faixa_t1)
				var base_faixa_b := topo_b.lerp(base_b, faixa_t1)
				var cor_faixa := cor.lightened(0.24 - float(camada) * 0.17)
				if camada == 2:
					cor_faixa = cor.darkened(0.22)
				_adicionar_vertice_colorido(superficie, topo_faixa_a, Vector2(t0, faixa_t0), cor_faixa)
				_adicionar_vertice_colorido(superficie, base_faixa_a, Vector2(t0, faixa_t1), cor_faixa.darkened(0.06))
				_adicionar_vertice_colorido(superficie, topo_faixa_b, Vector2(t1, faixa_t0), cor_faixa)
				_adicionar_vertice_colorido(superficie, topo_faixa_b, Vector2(t1, faixa_t0), cor_faixa)
				_adicionar_vertice_colorido(superficie, base_faixa_a, Vector2(t0, faixa_t1), cor_faixa.darkened(0.06))
				_adicionar_vertice_colorido(superficie, base_faixa_b, Vector2(t1, faixa_t1), cor_faixa.darkened(0.12))
	superficie.generate_normals()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color.WHITE
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	superficie.set_material(material)
	var instancia := MeshInstance3D.new()
	instancia.mesh = superficie.commit()
	instancia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instancia


func _adicionar_vertice_colorido(superficie: SurfaceTool, ponto: Vector3, uv: Vector2, cor: Color) -> void:
	superficie.set_color(cor)
	superficie.set_uv(uv)
	superficie.add_vertex(ponto)


func _criar_espuma_costeira(pontos: PackedVector2Array, id: String) -> MeshInstance3D:
	var faixa := SurfaceTool.new()
	faixa.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centro := Vector2.ZERO
	for ponto in pontos:
		centro += ponto
	centro /= float(maxi(pontos.size(), 1))
	for indice in range(pontos.size()):
		var inicio := pontos[indice]
		var fim := pontos[(indice + 1) % pontos.size()]
		var direcao := (fim - inicio).normalized()
		var normal_externa := ((inicio + fim) * 0.5 - centro).normalized()
		var recuo_inicio := inicio + normal_externa * 3.5
		var recuo_fim := fim + normal_externa * 3.5
		var fora_inicio := recuo_inicio + normal_externa * 5.5
		var fora_fim := recuo_fim + normal_externa * 5.5
		var p0 := Vector3((recuo_inicio.x - GEOMETRIA.CENTRO_MUNDO.x) * ESCALA_X, NIVEL_MAR + 0.035, (recuo_inicio.y - GEOMETRIA.CENTRO_MUNDO.y) * ESCALA_Z)
		var p1 := Vector3((recuo_fim.x - GEOMETRIA.CENTRO_MUNDO.x) * ESCALA_X, NIVEL_MAR + 0.035, (recuo_fim.y - GEOMETRIA.CENTRO_MUNDO.y) * ESCALA_Z)
		var p2 := Vector3((fora_inicio.x - GEOMETRIA.CENTRO_MUNDO.x) * ESCALA_X, NIVEL_MAR + 0.018, (fora_inicio.y - GEOMETRIA.CENTRO_MUNDO.y) * ESCALA_Z)
		var p3 := Vector3((fora_fim.x - GEOMETRIA.CENTRO_MUNDO.x) * ESCALA_X, NIVEL_MAR + 0.018, (fora_fim.y - GEOMETRIA.CENTRO_MUNDO.y) * ESCALA_Z)
		var cor := Color("#49a6b2") if posmod(indice, 3) == 0 else Color("#287a8e")
		_adicionar_vertice_colorido(faixa, p0, Vector2.ZERO, cor.lightened(0.22))
		_adicionar_vertice_colorido(faixa, p1, Vector2.RIGHT, cor.lightened(0.22))
		_adicionar_vertice_colorido(faixa, p2, Vector2.DOWN, cor)
		_adicionar_vertice_colorido(faixa, p1, Vector2.RIGHT, cor.lightened(0.22))
		_adicionar_vertice_colorido(faixa, p3, Vector2.ONE, cor)
		_adicionar_vertice_colorido(faixa, p2, Vector2.DOWN, cor)
	faixa.generate_normals()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color.WHITE
	material.roughness = 0.32
	material.metallic = 0.04
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	faixa.set_material(material)
	var instancia := MeshInstance3D.new()
	instancia.mesh = faixa.commit()
	instancia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instancia


func _mapear_posicao(id: String, ponto: Vector2, altura_extra: float = 0.0) -> Vector3:
	var regiao_altura := "ocidente" if id == "deserto" else id
	return Vector3(
		(ponto.x - GEOMETRIA.CENTRO_MUNDO.x) * ESCALA_X,
		_altura_terreno(regiao_altura, ponto) + altura_extra,
		(ponto.y - GEOMETRIA.CENTRO_MUNDO.y) * ESCALA_Z
	)


func _altura_terreno(id: String, ponto: Vector2) -> float:
	# Três escalas de relevo: massas largas, colinas e pequenas irregularidades.
	var macro := _ruido.get_noise_2d(ponto.x * 0.0027, ponto.y * 0.0027)
	var colinas := _ruido.get_noise_2d(ponto.x * 0.0068 + 37.0, ponto.y * 0.0068 - 19.0)
	var detalhe := _ruido.get_noise_2d(ponto.x * 0.019 + 29.0, ponto.y * 0.019 - 17.0)
	var altura := 0.46 + macro * 0.43 + colinas * 0.23 + detalhe * 0.075
	match id:
		"montanhas_gelidas":
			var crista := absf(_ruido.get_noise_2d(ponto.x * 0.008, ponto.y * 0.007))
			altura += 1.12 + crista * 1.28 + maxf(colinas, 0.0) * 0.58
		"ocidente":
			altura += 0.42 + macro * 0.38 + absf(colinas) * 0.28
		"imperio":
			altura += 0.30 + macro * 0.19 + colinas * 0.15
		"sombras":
			altura += 0.62 + absf(macro) * 0.58 + absf(colinas) * 0.38
		"regiao_central":
			altura += 0.50 + macro * 0.39 + colinas * 0.28
		"deserto":
			var ondulacao := absf(sin(ponto.x * 0.009 + macro * 2.0 + colinas))
			altura += 0.24 + macro * 0.12 + ondulacao * 0.13
	return altura


func _cor_terreno(id: String, ponto: Vector2) -> Color:
	# A textura SVG já carrega a paleta própria de cada bioma.
	# A cor dos vértices só acrescenta variação suave, sem escurecer a textura.
	var brilho := 0.92 + _ruido.get_noise_2d(ponto.x * 0.017, ponto.y * 0.017) * 0.055
	return Color("#d1d8be") * brilho


func _cor_falesia(id: String, ponto: Vector2) -> Color:
	match id:
		"montanhas_gelidas":
			return Color("#657b82")
		"ocidente":
			return Color("#624f39")
		"imperio":
			return Color("#726044")
		"sombras":
			return Color("#403649")
		"regiao_central":
			return Color("#695844")
		_:
			return Color("#735b3d")


func _criar_regioes_visuais() -> void:
	# A mini versão apresenta somente a floresta, Aurélia e a Clareira Inicial.
	# Os métodos dos outros biomas permanecem no código para a versão final,
	# mas não são instanciados nem exibidos nesta entrega.
	_criar_arvores_ocidente()
	_criar_arvores_misticas_floresta()
	_criar_vegetacao_baixa_floresta()
	_criar_cobertura_natural_floresta()
	_criar_vegetacao_distribuida_inicial()
	_criar_cidade_aurelia()
	_criar_rios_regionais()
	_criar_lago_aurelia()
	_criar_clareira_inicial()
	_criar_rotulos_regionais()


func _criar_arvores_ocidente() -> void:
	# Maciços distribuídos manualmente: clareiras e corredores ficam visíveis.
	var posicoes: Array[Vector2] = [
		Vector2(350, 875), Vector2(420, 920), Vector2(490, 860), Vector2(565, 900),
		Vector2(650, 875), Vector2(735, 930), Vector2(805, 990), Vector2(720, 1050),
		Vector2(635, 1115), Vector2(540, 1080), Vector2(445, 1050), Vector2(355, 1130),
		Vector2(465, 1200), Vector2(575, 1230), Vector2(690, 1190), Vector2(790, 1160),
		Vector2(865, 1085), Vector2(780, 1255), Vector2(640, 1280), Vector2(500, 1285),
		Vector2(390, 1250), Vector2(285, 1000), Vector2(345, 970), Vector2(870, 970),
		Vector2(915, 1040), Vector2(850, 1190), Vector2(735, 1325), Vector2(590, 1360),
		Vector2(245, 1085), Vector2(300, 1170), Vector2(395, 1220), Vector2(470, 1275),
		Vector2(570, 1320), Vector2(680, 1360), Vector2(810, 1295), Vector2(870, 1135)
	]
	for indice in range(posicoes.size()):
		var modelo := MODELOS_ARVORES[posmod(indice, MODELOS_ARVORES.size())]
		var raiz := Node3D.new()
		raiz.name = "Arvore_Floresta_%02d" % indice
		raiz.position = _mapear_posicao("ocidente", posicoes[indice], 0.015)
		raiz.rotation.y = float(indice) * 1.71
		var instancia := modelo.instantiate() as Node3D
		if instancia == null:
			continue
		var escala := 0.48 + float(posmod(indice * 7, 5)) * 0.04
		instancia.scale = Vector3(escala * 0.94, escala * 1.08, escala)
		_aplicar_materiais_arvore_mapa(instancia, indice)
		raiz.add_child(instancia)
		add_child(raiz)

	# Uma moldura de mata menos densa em torno da clareira e dos limites naturais do terreno.
	var posicoes_imperiais: Array[Vector2] = [
		Vector2(1040, 1290), Vector2(1100, 1350), Vector2(1300, 1320),
		Vector2(1400, 1390), Vector2(1480, 1510), Vector2(1370, 1630),
		Vector2(1050, 1660), Vector2(1000, 1530), Vector2(1510, 1135)
	]
	for indice in range(posicoes_imperiais.size()):
		# Mantém uma área de respiro ao redor do acampamento e do ponto de surgimento.
		# A clareira precisa continuar legível mesmo quando a câmera se aproxima.
		if posicoes_imperiais[indice].distance_to(Vector2(1190.0, 1520.0)) < 220.0:
			continue
		var raiz := Node3D.new()
		raiz.name = "Arvore_Imperio_%02d" % indice
		raiz.position = _mapear_posicao("imperio", posicoes_imperiais[indice], 0.015)
		raiz.rotation.y = float(indice) * 1.29
		var instancia := MODELOS_ARVORES[posmod(indice + 2, MODELOS_ARVORES.size())].instantiate() as Node3D
		if instancia == null:
			continue
		var escala := 0.40 + float(posmod(indice * 3, 4)) * 0.035
		instancia.scale = Vector3(escala, escala * 1.05, escala * 0.96)
		_aplicar_materiais_arvore_mapa(instancia, indice + 23)
		raiz.add_child(instancia)
		add_child(raiz)


func _aplicar_materiais_arvore_mapa(no: Node, variante: int) -> void:
	var paleta_folhas: Array[Color] = [
		Color("#4f743f"), Color("#63864a"), Color("#557c45"),
		Color("#759351"), Color("#456c3c")
	]
	var cor_folha := paleta_folhas[posmod(variante, paleta_folhas.size())]
	if no is MeshInstance3D:
		var malha := no as MeshInstance3D
		if malha.mesh != null:
			for superficie in range(malha.mesh.get_surface_count()):
				var original := malha.get_active_material(superficie) as StandardMaterial3D
				var nome_material := original.resource_name.to_lower() if original != null else ""
				var e_casca := nome_material.contains("bark") or nome_material.contains("trunk") or superficie == 0
				var material := StandardMaterial3D.new()
				material.roughness = 0.98
				material.metallic = 0.0
				material.cull_mode = BaseMaterial3D.CULL_DISABLED
				material.albedo_color = Color("#765438") if e_casca else cor_folha
				if original != null:
					material.albedo_texture = original.albedo_texture
					material.normal_enabled = original.normal_enabled
					material.normal_texture = original.normal_texture
					material.normal_scale = original.normal_scale
					material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
					if original.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
						material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
						material.alpha_scissor_threshold = original.alpha_scissor_threshold
				if not e_casca:
					material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					material.alpha_scissor_threshold = 0.22
				malha.set_surface_override_material(superficie, material)
	for filho in no.get_children():
		_aplicar_materiais_arvore_mapa(filho, variante)



func _criar_arvores_misticas_floresta() -> void:
	var pontos: Array[Vector2] = [
		Vector2(455, 980), Vector2(705, 1200), Vector2(795, 1005)
	]
	for indice in range(pontos.size()):
		var modelo := MODELOS_ARVORES[7 - indice]
		var arvore := modelo.instantiate() as Node3D
		if arvore == null:
			continue
		var raiz := Node3D.new()
		raiz.name = "Arvore_Arcana_3D_%02d" % indice
		raiz.position = _mapear_posicao("ocidente", pontos[indice], 0.045)
		raiz.rotation.y = float(indice) * 1.71
		var escala := 0.58 + float(indice) * 0.045
		arvore.scale = Vector3(escala, escala * 1.14, escala)
		_aplicar_materiais_arvore_mapa(arvore, indice + 80)
		raiz.add_child(arvore)
		add_child(raiz)


func _criar_vegetacao_baixa_floresta() -> void:
	var arbustos: Array[Vector2] = [
		Vector2(330, 930), Vector2(395, 965), Vector2(475, 925),
		Vector2(560, 945), Vector2(680, 965), Vector2(775, 1005),
		Vector2(820, 1100), Vector2(765, 1190), Vector2(675, 1250),
		Vector2(560, 1285), Vector2(440, 1235), Vector2(350, 1150),
		Vector2(405, 1330), Vector2(720, 1340)
	]
	for indice in range(arbustos.size()):
		var modelo := MODELOS_ARBUSTOS[posmod(indice, MODELOS_ARBUSTOS.size())]
		var planta := modelo.instantiate() as Node3D
		if planta == null:
			continue
		var raiz := Node3D.new()
		raiz.name = "Arbusto_Floresta_%02d" % indice
		raiz.position = _mapear_posicao("ocidente", arbustos[indice], 0.045)
		raiz.rotation.y = float(indice) * 1.37
		var escala := 0.18 + float(posmod(indice * 3, 4)) * 0.025
		planta.scale = Vector3(escala, escala, escala)
		raiz.add_child(planta)
		add_child(raiz)

	var folhagens: Array[Vector2] = [
		Vector2(285, 1005), Vector2(360, 1055), Vector2(450, 1000),
		Vector2(535, 1085), Vector2(625, 1030), Vector2(745, 1080),
		Vector2(850, 1045), Vector2(805, 1220), Vector2(690, 1320),
		Vector2(575, 1375), Vector2(465, 1305), Vector2(355, 1240),
		Vector2(895, 1160), Vector2(745, 1265), Vector2(520, 1180)
	]
	for indice in range(folhagens.size()):
		var modelo := MODELOS_FOLHAGENS[posmod(indice * 5, MODELOS_FOLHAGENS.size())]
		var planta := modelo.instantiate() as Node3D
		if planta == null:
			continue
		var raiz := Node3D.new()
		raiz.name = "Folhagem_Floresta_%02d" % indice
		raiz.position = _mapear_posicao("ocidente", folhagens[indice], 0.05)
		raiz.rotation.y = float(indice) * 0.91
		var escala := 0.22 + float(posmod(indice * 7, 5)) * 0.035
		planta.scale = Vector3(escala, escala, escala)
		raiz.add_child(planta)
		add_child(raiz)

## Cobertura de solo em pequenos agrupamentos, para quebrar a repetição do gramado.
## A distribuição é determinística e respeita o lago, os rios e as áreas habitadas.
func _criar_cobertura_natural_floresta() -> void:
	var indice := 0
	for y in range(930, 1390, 86):
		for x in range(285, 900, 86):
			var ponto := Vector2(
				float(x) + sin(float(x * 3 + y) * 0.021) * 19.0,
				float(y) + cos(float(x - y * 5) * 0.017) * 17.0
			)
			if posmod(x * 5 + y * 7, 5) == 0:
				continue
			if not GEOMETRIA.posicao_na_mini_versao(ponto, 10.0):
				continue
			if ponto.distance_to(Vector2(1260.0, 1010.0)) < 275.0:
				continue
			if ponto.distance_to(Vector2(1190.0, 1520.0)) < 250.0:
				continue
			if _perto_de_curso_dagua_mapa(ponto, 52.0):
				continue
			var modelo := MODELOS_FOLHAGENS[posmod(indice * 3 + x + y, MODELOS_FOLHAGENS.size())]
			var cobertura := modelo.instantiate() as Node3D
			if cobertura == null:
				continue
			var raiz := Node3D.new()
			raiz.name = "Cobertura_Solo_Floresta_%03d" % indice
			raiz.position = _mapear_posicao("ocidente", ponto, 0.025)
			raiz.rotation.y = float(posmod(x * 11 + y * 13, 628)) * 0.01
			var escala := 0.10 + float(posmod(x + y * 3, 5)) * 0.025
			cobertura.scale = Vector3(escala, escala, escala)
			raiz.add_child(cobertura)
			add_child(raiz)
			indice += 1


## Vegetação adicional determinística para preencher os setores distantes do spawn.
## A distribuição é calculada uma única vez na montagem do mapa, nunca por frame.
## Cada árvore respeita a costa ativa e evita cidade, clareira, lago e leitos dos rios.
func _criar_vegetacao_distribuida_inicial() -> void:
	_adicionar_maciço_arvores(
		"ocidente",
		Vector2(220.0, 760.0),
		Vector2(940.0, 1460.0),
		74.0,
		"Arvore_Floresta_Expansao_",
		0.36,
		0.58,
		0
	)
	_adicionar_maciço_arvores(
		"imperio",
		Vector2(970.0, 1160.0),
		Vector2(1710.0, 1830.0),
		74.0,
		"Arvore_Imperio_Expansao_",
		0.30,
		0.49,
		37
	)


func _adicionar_maciço_arvores(
	regiao: String,
	inicio: Vector2,
	fim: Vector2,
	passo: float,
	prefixo: String,
	escala_minima: float,
	escala_maxima: float,
	semente: int
) -> void:
	if passo < 48.0 or inicio.x >= fim.x or inicio.y >= fim.y:
		return
	var indice_arvore := 0
	var indice_celula := 0
	for y in range(roundi(inicio.y), roundi(fim.y), roundi(passo)):
		for x in range(roundi(inicio.x), roundi(fim.x), roundi(passo)):
			indice_celula += 1
			# Alternância irregular, porém reproduzível entre todas as máquinas.
			if posmod(x * 7 + y * 11 + semente, 4) == 0:
				continue
			var deslocamento := Vector2(
				 sin(float(x * 13 + y * 3 + semente) * 0.017) * 17.0,
				 cos(float(x * 5 - y * 9 + semente) * 0.013) * 17.0
			)
			var ponto := Vector2(float(x), float(y)) + deslocamento
			if not GEOMETRIA.posicao_na_mini_versao(ponto, 22.0):
				continue
			if ponto.distance_to(Vector2(1260.0, 1010.0)) < 250.0:
				continue
			if ponto.distance_to(Vector2(1190.0, 1520.0)) < 220.0:
				continue
			if ponto.distance_to(Vector2(1540.0, 920.0)) < 185.0:
				continue
			if _perto_de_curso_dagua_mapa(ponto, 38.0):
				continue
			var modelo_indice := posmod(indice_celula + semente, MODELOS_ARVORES.size())
			var instancia := MODELOS_ARVORES[modelo_indice].instantiate() as Node3D
			if instancia == null:
				continue
			var raiz := Node3D.new()
			raiz.name = prefixo + "%03d" % indice_arvore
			raiz.position = _mapear_posicao(regiao, ponto, 0.018)
			raiz.rotation.y = float(posmod(indice_celula * 37 + semente, 628)) * 0.01
			var variacao := float(posmod(indice_celula * 19 + semente, 100)) / 100.0
			var escala := lerpf(escala_minima, escala_maxima, variacao)
			instancia.scale = Vector3(escala * 0.94, escala * 1.12, escala)
			_aplicar_materiais_arvore_mapa(instancia, indice_celula + semente)
			raiz.add_child(instancia)
			add_child(raiz)
			indice_arvore += 1


func _perto_de_curso_dagua_mapa(ponto: Vector2, margem: float) -> bool:
	var rios: Array[PackedVector2Array] = [
		PackedVector2Array([
			Vector2(755, 810), Vector2(830, 885), Vector2(850, 970),
			Vector2(805, 1050), Vector2(770, 1135), Vector2(835, 1210)
		]),
		PackedVector2Array([
			Vector2(1460, 790), Vector2(1510, 850), Vector2(1550, 920),
			Vector2(1590, 1010), Vector2(1610, 1110), Vector2(1595, 1230),
			Vector2(1555, 1350), Vector2(1530, 1450)
		])
	]
	for rio in rios:
		for indice in range(rio.size() - 1):
			if _distancia_ponto_segmento_mapa(ponto, rio[indice], rio[indice + 1]) < margem:
				return true
	return false


func _distancia_ponto_segmento_mapa(ponto: Vector2, a: Vector2, b: Vector2) -> float:
	var segmento := b - a
	var comprimento_quadrado := segmento.length_squared()
	if comprimento_quadrado <= 0.0001:
		return ponto.distance_to(a)
	var proporcao := clampf((ponto - a).dot(segmento) / comprimento_quadrado, 0.0, 1.0)
	return ponto.distance_to(a + segmento * proporcao)


func _criar_montanhas_gelidas() -> void:
	var picos: Array[Dictionary] = [
		{"p": Vector2(1050, 510), "r": 2.0, "h": 4.3},
		{"p": Vector2(1135, 410), "r": 2.3, "h": 5.3},
		{"p": Vector2(1210, 330), "r": 2.55, "h": 6.0},
		{"p": Vector2(1300, 455), "r": 2.1, "h": 5.0},
		{"p": Vector2(1390, 355), "r": 2.55, "h": 5.8},
		{"p": Vector2(1480, 485), "r": 2.2, "h": 4.5},
		{"p": Vector2(1580, 550), "r": 1.9, "h": 3.9},
		{"p": Vector2(1440, 600), "r": 1.8, "h": 3.8},
		{"p": Vector2(1260, 585), "r": 1.95, "h": 4.1}
	]
	for indice in range(picos.size()):
		var pico: Dictionary = picos[indice]
		_criar_pico("Pico_Gelido_%02d" % indice, pico.p, "montanhas_gelidas", float(pico.r), float(pico.h), Color("#71828a"), Color("#edf4ee"))
	_criar_pinheiros_gelidos()


func _criar_pinheiros_gelidos() -> void:
	var pontos: Array[Vector2] = [
		Vector2(1040, 625), Vector2(1110, 660), Vector2(1190, 635),
		Vector2(1350, 650), Vector2(1460, 640), Vector2(1570, 605)
	]
	for indice in range(pontos.size()):
		var modelo := MODELOS_ARVORES[5 + posmod(indice, 2)]
		var arvore := modelo.instantiate() as Node3D
		if arvore == null:
			continue
		var raiz := Node3D.new()
		raiz.name = "Pinheiro_Gelido_%02d" % indice
		raiz.position = _mapear_posicao("montanhas_gelidas", pontos[indice], 0.045)
		raiz.rotation.y = float(indice) * 0.82
		var escala := 0.25 + float(posmod(indice, 3)) * 0.035
		arvore.scale = Vector3(escala, escala * 1.08, escala)
		_aplicar_materiais_arvore_mapa(arvore, indice + 61)
		raiz.add_child(arvore)
		add_child(raiz)


func _criar_pico(
	nome: String,
	ponto: Vector2,
	regiao: String,
	raio: float,
	altura: float,
	cor_rocha: Color,
	cor_topo: Color
) -> void:
	var raiz := Node3D.new()
	raiz.name = nome
	raiz.position = _mapear_posicao(regiao, ponto)
	add_child(raiz)

	var rocha := MeshInstance3D.new()
	var malha_rocha := CylinderMesh.new()
	malha_rocha.top_radius = 0.035
	malha_rocha.bottom_radius = raio
	malha_rocha.height = altura
	malha_rocha.radial_segments = 7
	malha_rocha.rings = 3
	rocha.mesh = malha_rocha
	rocha.position.y = altura * 0.5
	rocha.rotation.y = float(hash(nome) % 17) * 0.11
	rocha.material_override = _material_solido(cor_rocha)
	raiz.add_child(rocha)

	var neve := MeshInstance3D.new()
	var malha_neve := CylinderMesh.new()
	malha_neve.top_radius = 0.025
	malha_neve.bottom_radius = raio * 0.48
	malha_neve.height = altura * 0.34
	malha_neve.radial_segments = 7
	malha_neve.rings = 2
	neve.mesh = malha_neve
	neve.position.y = altura * 0.79
	neve.material_override = _material_solido(cor_topo)
	raiz.add_child(neve)


func _criar_cidade_aurelia() -> void:
	var cidade := Node3D.new()
	cidade.name = "Capital_Aurelia"
	cidade.position = _mapear_posicao("imperio", Vector2(1260, 1010), 0.045)
	cidade.scale = Vector3(1.34, 1.34, 1.34)
	add_child(cidade)
	var distrito_residencial := Node3D.new()
	distrito_residencial.name = "Distrito_Residencial"
	cidade.add_child(distrito_residencial)
	var distrito_comercial := Node3D.new()
	distrito_comercial.name = "Distrito_Comercial"
	cidade.add_child(distrito_comercial)
	var distrito_civico := Node3D.new()
	distrito_civico.name = "Distrito_Civico"
	cidade.add_child(distrito_civico)
	_criar_estabelecimentos_aurelia(cidade)
	_criar_praca_portao_aurelia(cidade)

	# Anel de muralhas com torres espaçadas, deixando as entradas legíveis.
	for indice in range(18):
		var angulo := TAU * float(indice) / 18.0
		var raio := 4.85
		var torre := MeshInstance3D.new()
		var malha := CylinderMesh.new()
		malha.top_radius = 0.23
		malha.bottom_radius = 0.27
		malha.height = 1.12
		malha.radial_segments = 10
		torre.mesh = malha
		torre.position = Vector3(cos(angulo) * raio, 0.56, sin(angulo) * raio)
		torre.material_override = _material_solido(Color("#a88e6c"))
		cidade.add_child(torre)

		var telhado_torre := MeshInstance3D.new()
		var telhado_cone := CylinderMesh.new()
		telhado_cone.top_radius = 0.025
		telhado_cone.bottom_radius = 0.34
		telhado_cone.height = 0.48
		telhado_cone.radial_segments = 8
		telhado_torre.mesh = telhado_cone
		telhado_torre.position = Vector3(cos(angulo) * raio, 1.34, sin(angulo) * raio)
		telhado_torre.material_override = _material_solido(Color("#8f4f3d"))
		cidade.add_child(telhado_torre)

		# Mantém um vão frontal para o portão principal da capital.
		if indice != 4 and indice != 5:
			var muro := MeshInstance3D.new()
			var trecho_muro := BoxMesh.new()
			trecho_muro.size = Vector3(1.72, 0.66, 0.34)
			muro.mesh = trecho_muro
			muro.position = Vector3(cos(angulo + PI / 18.0) * raio, 0.39, sin(angulo + PI / 18.0) * raio)
			muro.rotation.y = angulo + PI / 2.0
			muro.material_override = _material_solido(Color("#9f876a"))
			cidade.add_child(muro)

	# Palácio central com corpo elevado, telhado dourado e uma cúpula de referência.
	_criar_predio_local(cidade, Vector3(0.0, 0.82, 0.0), 2.9, 2.55, 2.55, 1.8, Color("#e0d0aa"), Color("#a9772d"), true)
	_criar_sprite_aurelia(cidade, "Castelo_Ilustrado", ARTE_CASTELO_AURELIA, Vector3(0.0, 3.3, -0.25), 0.043)
	_criar_sprite_aurelia(cidade, "Portao_Ilustrado", ARTE_PORTAO_AURELIA, Vector3(0.0, 1.9, 4.35), 0.021)
	_criar_sprite_aurelia(cidade, "Torre_Ocidental_Ilustrada", ARTE_TORRE_AURELIA, Vector3(-4.0, 1.9, 0.25), 0.019)
	_criar_sprite_aurelia(cidade, "Torre_Oriental_Ilustrada", ARTE_TORRE_AURELIA, Vector3(4.0, 1.9, 0.25), 0.019)
	var domo := MeshInstance3D.new()
	var malha_domo := SphereMesh.new()
	malha_domo.radius = 0.78
	malha_domo.height = 1.05
	malha_domo.radial_segments = 16
	malha_domo.rings = 8
	domo.mesh = malha_domo
	domo.position = Vector3(0.0, 4.85, 0.0)
	domo.scale = Vector3(1.0, 0.72, 1.0)
	domo.material_override = _material_solido(Color("#c89a45"), 0.32, Color("#d69a37"), 0.36)
	cidade.add_child(domo)
	for canto in [
		Vector3(-1.05, 0.95, -0.92), Vector3(1.05, 0.95, -0.92),
		Vector3(-1.05, 0.95, 0.92), Vector3(1.05, 0.95, 0.92)
	]:
		var torre_palacio := MeshInstance3D.new()
		var corpo_torre := CylinderMesh.new()
		corpo_torre.top_radius = 0.24
		corpo_torre.bottom_radius = 0.34
		corpo_torre.height = 2.1
		corpo_torre.radial_segments = 8
		torre_palacio.mesh = corpo_torre
		torre_palacio.position = canto + Vector3(0.0, 0.95, 0.0)
		torre_palacio.material_override = _material_solido(Color("#d5c39f"))
		cidade.add_child(torre_palacio)
		var cume := MeshInstance3D.new()
		var cume_mesh := CylinderMesh.new()
		cume_mesh.top_radius = 0.025
		cume_mesh.bottom_radius = 0.38
		cume_mesh.height = 0.62
		cume_mesh.radial_segments = 4
		cume.mesh = cume_mesh
		cume.position = canto + Vector3(0.0, 2.31, 0.0)
		cume.material_override = _material_solido(Color("#b88738"))
		cidade.add_child(cume)

	for indice in range(10):
		var angulo := TAU * float(indice) / 10.0
		var raio := 3.55
		var posicao := Vector3(cos(angulo) * raio, 0.0, sin(angulo) * raio)
		var arte_casa := ARTE_CASA_AURELIA_01 if posmod(indice, 2) == 0 else ARTE_CASA_AURELIA_02
		var tamanho := 0.0125 + float(posmod(indice * 3, 3)) * 0.001
		_criar_sprite_aurelia(
			distrito_residencial,
			"Casa_Ilustrada_%02d" % indice,
			arte_casa,
			posicao + Vector3(0.0, 1.25, 0.0),
			tamanho
		)
	# O núcleo cívico recebe uma marca arquitetônica própria, separada das moradias.
	var marco_civico := MeshInstance3D.new()
	marco_civico.name = "Marco_Civico_Aurelia"
	var coluna_civica := CylinderMesh.new()
	coluna_civica.top_radius = 0.12
	coluna_civica.bottom_radius = 0.18
	coluna_civica.height = 1.15
	coluna_civica.radial_segments = 12
	marco_civico.mesh = coluna_civica
	marco_civico.position = Vector3(0.0, 0.58, -2.05)
	marco_civico.material_override = _material_solido(Color("#c8b58e"), 0.62)
	distrito_civico.add_child(marco_civico)
	var emblema_civico := MeshInstance3D.new()
	emblema_civico.name = "Emblema_Civico_Aurelia"
	var esfera_civica := SphereMesh.new()
	esfera_civica.radius = 0.22
	esfera_civica.height = 0.44
	emblema_civico.mesh = esfera_civica
	emblema_civico.position = Vector3(0.0, 1.28, -2.05)
	emblema_civico.material_override = _material_solido(Color("#d8b75d"), 0.3, Color("#bd8d32"), 0.28)
	distrito_civico.add_child(emblema_civico)

	# O nome principal já aparece no rótulo do Império; removemos o segundo texto
	# para não atravessar visualmente o castelo.




## Pequeno núcleo comercial: bancas físicas que poderão receber vendedores e inventário.
## A geometria é leve e modular; não cria NPCs fictícios nem interações ainda.
## Cada serviço ocupa uma construção própria, posicionada pelo catálogo compartilhado.
## A fachada e a porta 3D representam o mesmo ponto de entrada usado pelo mundo 2D.
func _criar_estabelecimentos_aurelia(cidade: Node3D) -> void:
	var distritos: Dictionary = {
		"oficios": "Distrito_Oficios",
		"cura": "Distrito_Cura",
		"comercio": "Distrito_Comercial",
		"aventureiros": "Distrito_Aventureiros",
		"cultura": "Distrito_Cultural",
		"residencial": "Distrito_Residencial"
	}
	var raizes: Dictionary = {}
	for distrito_id in distritos:
		var nome_no := str(distritos[distrito_id])
		var raiz := cidade.get_node_or_null(nome_no) as Node3D
		if raiz == null:
			raiz = Node3D.new()
			raiz.name = nome_no
			cidade.add_child(raiz)
		raizes[str(distrito_id)] = raiz
	for registro in CATALOGO_ESTABELECIMENTOS.listar_estabelecimentos():
		var id := str(registro.get("id", ""))
		var distrito_id := str(registro.get("distrito", ""))
		if id.is_empty() or not raizes.has(distrito_id):
			push_error("Estabelecimento sem distrito visual válido: " + id)
			continue
		var centro := CATALOGO_ESTABELECIMENTOS.obter_posicao_estabelecimento_3d(id)
		if not is_finite(centro.x) or not is_finite(centro.z):
			push_error("Estabelecimento sem coordenadas 3D: " + id)
			continue
		# Converte as coordenadas do catálogo para o mesmo plano X/Z do mapa
		# regional, respeitando a escala visual da capital e o ponto de porta 2D.
		var centro_2d := CATALOGO_ESTABELECIMENTOS.CENTRO_CIDADE_MUNDO_2D + Vector2(centro.x, centro.z) * CATALOGO_ESTABELECIMENTOS.ESCALA_3D_POR_PIXEL
		var porta_2d := CATALOGO_ESTABELECIMENTOS.obter_posicao_porta_mundo_2d(id)
		var escala_cidade := cidade.scale
		var deslocamento_porta := Vector2(
			(porta_2d.x - centro_2d.x) * ESCALA_X / escala_cidade.x,
			(porta_2d.y - centro_2d.y) * ESCALA_Z / escala_cidade.z
		)
		var distancia_porta := deslocamento_porta.length()
		if distancia_porta <= 0.2:
			push_error("Porta 3D sem afastamento válido do prédio: " + id)
			continue
		var predio := Node3D.new()
		predio.name = id
		predio.position = Vector3(
			(centro_2d.x - CATALOGO_ESTABELECIMENTOS.CENTRO_CIDADE_MUNDO_2D.x) * ESCALA_X / escala_cidade.x,
			0.0,
			(centro_2d.y - CATALOGO_ESTABELECIMENTOS.CENTRO_CIDADE_MUNDO_2D.y) * ESCALA_Z / escala_cidade.z
		)
		predio.rotation.y = atan2(deslocamento_porta.x, deslocamento_porta.y)
		raizes[distrito_id].add_child(predio)
		var largura := 2.35
		var profundidade := (distancia_porta - 0.13) * 2.0
		var altura := 2.05
		var cor_parede := Color("#c8b99a")
		var cor_telhado := Color("#704b3e")
		match id:
			"aurelia_ferraria":
				cor_parede = Color("#81766b")
				cor_telhado = Color("#493d38")
			"aurelia_clinica":
				cor_parede = Color("#d7d5bd")
				cor_telhado = Color("#78958b")
			"aurelia_mercado_armas":
				cor_parede = Color("#b99a77")
				cor_telhado = Color("#76513d")
			"aurelia_mercado_armaduras":
				cor_parede = Color("#b9b6a7")
				cor_telhado = Color("#526a72")
			"aurelia_alquimia":
				cor_parede = Color("#c4b18c")
				cor_telhado = Color("#62754d")
			"aurelia_guilda":
				largura = 2.75
				profundidade = 2.45
				altura = 2.35
				cor_parede = Color("#a88b67")
				cor_telhado = Color("#58453a")
			"aurelia_biblioteca":
				cor_parede = Color("#c6b99f")
				cor_telhado = Color("#66547b")
			"aurelia_estalagem":
				largura = 2.65
				profundidade = 2.4
				altura = 2.2
				cor_parede = Color("#c7a77e")
				cor_telhado = Color("#8a573b")
		_criar_predio_local(predio, Vector3.ZERO, largura, profundidade, altura, 1.05, cor_parede, cor_telhado, false)
		var moldura := MeshInstance3D.new()
		moldura.name = "Moldura_Porta"
		var moldura_mesh := BoxMesh.new()
		moldura_mesh.size = Vector3(0.92, 1.72, 0.18)
		moldura.mesh = moldura_mesh
		moldura.position = Vector3(0.0, 0.88, profundidade * 0.5 + 0.025)
		moldura.material_override = _material_solido(Color("#d9c9a8"))
		predio.add_child(moldura)
		var porta := MeshInstance3D.new()
		porta.name = "Porta_Fechada"
		var porta_mesh := BoxMesh.new()
		porta_mesh.size = Vector3(0.68, 1.48, 0.10)
		porta.mesh = porta_mesh
		porta.position = Vector3(0.0, 0.77, profundidade * 0.5 + 0.13)
		porta.material_override = _material_solido(Color("#493329"), 0.92)
		predio.add_child(porta)
		var puxador := MeshInstance3D.new()
		puxador.name = "Puxador_Porta"
		var puxador_mesh := SphereMesh.new()
		puxador_mesh.radius = 0.055
		puxador_mesh.height = 0.11
		puxador.mesh = puxador_mesh
		puxador.position = Vector3(0.21, 0.78, profundidade * 0.5 + 0.20)
		puxador.material_override = _material_solido(Color("#d5ad55"), 0.28)
		predio.add_child(puxador)
		for lado in [-1.0, 1.0]:
			var janela := MeshInstance3D.new()
			janela.name = "Janela_" + ("Esquerda" if lado < 0.0 else "Direita")
			var vidro := BoxMesh.new()
			vidro.size = Vector3(0.38, 0.52, 0.07)
			janela.mesh = vidro
			janela.position = Vector3(lado * largura * 0.34, 1.25, profundidade * 0.5 + 0.045)
			janela.material_override = _material_solido(Color("#78959a"), 0.22, Color("#527b82"), 0.12)
			predio.add_child(janela)
		var placa := Label3D.new()
		placa.name = "Identificacao_Estabelecimento"
		placa.text = str(registro.get("nome", id))
		placa.font_size = 30
		placa.position = Vector3(0.0, altura + 0.48, profundidade * 0.5 + 0.08)
		placa.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		placa.modulate = Color("#f4e4bd")
		placa.outline_size = 6
		predio.add_child(placa)
		var ponto_entrada := Marker3D.new()
		ponto_entrada.name = "Ponto_Entrada"
		ponto_entrada.position = Vector3(0.0, 0.0, profundidade * 0.5 + 0.13)
		predio.add_child(ponto_entrada)
		predio.set_meta("estabelecimento_id", id)
		predio.set_meta("cena_interior", str(registro.get("cena_interior", "")))


## Praça externa da entrada principal: água, iluminação e detalhes de escala urbana.
## Tudo permanece como geometria 3D real dentro da capital, sem placas ou trilhas artificiais.
func _criar_praca_portao_aurelia(cidade: Node3D) -> void:
	var praca := Node3D.new()
	praca.name = "Praca_Externa_Portao"
	praca.position = Vector3(0.0, 0.0, 6.35)
	cidade.add_child(praca)

	# Pavimentação em placas individuais, com juntas discretas e leitura radial.
	for indice in range(12):
		var angulo := TAU * float(indice) / 12.0
		var placa := MeshInstance3D.new()
		placa.name = "Laje_Pavimento_Praca_%02d" % indice
		var malha_placa := BoxMesh.new()
		malha_placa.size = Vector3(0.72, 0.075, 0.34)
		placa.mesh = malha_placa
		placa.position = Vector3(cos(angulo) * 1.72, 0.055, sin(angulo) * 1.72)
		placa.rotation.y = angulo
		placa.material_override = _material_solido(Color("#b9a889") if posmod(indice, 2) == 0 else Color("#a99778"), 0.92)
		praca.add_child(placa)

	# Quatro canteiros baixos marcam a borda da praça sem bloquear o portão.
	for indice in range(4):
		var angulo := TAU * float(indice) / 4.0 + PI * 0.25
		var canteiro := Node3D.new()
		canteiro.name = "Canteiro_Praca_%02d" % indice
		canteiro.position = Vector3(cos(angulo) * 2.55, 0.0, sin(angulo) * 2.55)
		praca.add_child(canteiro)

		var borda := MeshInstance3D.new()
		var base_canteiro := CylinderMesh.new()
		base_canteiro.top_radius = 0.42
		base_canteiro.bottom_radius = 0.46
		base_canteiro.height = 0.18
		base_canteiro.radial_segments = 16
		borda.mesh = base_canteiro
		borda.position.y = 0.09
		borda.material_override = _material_solido(Color("#8e8067"), 0.95)
		canteiro.add_child(borda)

		var terra := MeshInstance3D.new()
		var disco_terra := CylinderMesh.new()
		disco_terra.top_radius = 0.35
		disco_terra.bottom_radius = 0.35
		disco_terra.height = 0.035
		disco_terra.radial_segments = 16
		terra.mesh = disco_terra
		terra.position.y = 0.19
		terra.material_override = _material_solido(Color("#554b37"), 1.0)
		canteiro.add_child(terra)

		var arbusto := MODELOS_ARBUSTOS[posmod(indice, MODELOS_ARBUSTOS.size())].instantiate() as Node3D
		if arbusto != null:
			arbusto.name = "Arbusto_Canteiro"
			arbusto.position.y = 0.18
			arbusto.scale = Vector3(0.095, 0.095, 0.095)
			canteiro.add_child(arbusto)

	var bacia := MeshInstance3D.new()
	bacia.name = "Bacia_Fonte_Aurelia"
	var base_bacia := CylinderMesh.new()
	base_bacia.top_radius = 1.08
	base_bacia.bottom_radius = 1.16
	base_bacia.height = 0.22
	base_bacia.radial_segments = 32
	bacia.mesh = base_bacia
	bacia.position.y = 0.11
	bacia.material_override = _material_solido(Color("#b7a17d"), 0.72)
	praca.add_child(bacia)

	var agua := MeshInstance3D.new()
	agua.name = "Agua_Fonte_Aurelia"
	var disco_agua := CylinderMesh.new()
	disco_agua.top_radius = 0.91
	disco_agua.bottom_radius = 0.91
	disco_agua.height = 0.035
	disco_agua.radial_segments = 32
	agua.mesh = disco_agua
	agua.position.y = 0.235
	agua.material_override = _material_solido(Color("#4b9ca5"), 0.2, Color("#347f91"), 0.16)
	praca.add_child(agua)

	var coluna := MeshInstance3D.new()
	coluna.name = "Coluna_Fonte_Aurelia"
	var haste := CylinderMesh.new()
	haste.top_radius = 0.16
	haste.bottom_radius = 0.23
	haste.height = 0.78
	haste.radial_segments = 12
	coluna.mesh = haste
	coluna.position.y = 0.61
	coluna.material_override = _material_solido(Color("#d2bd94"), 0.58)
	praca.add_child(coluna)

	var orbe := MeshInstance3D.new()
	orbe.name = "Orbe_Fonte_Aurelia"
	var esfera := SphereMesh.new()
	esfera.radius = 0.22
	esfera.height = 0.44
	esfera.radial_segments = 16
	esfera.rings = 8
	orbe.mesh = esfera
	orbe.position.y = 1.12
	orbe.material_override = _material_solido(Color("#d9bd72"), 0.24, Color("#d9a94b"), 0.42)
	praca.add_child(orbe)

	for indice in range(4):
		var angulo := TAU * float(indice) / 4.0 + PI * 0.25
		var luminaria := Node3D.new()
		luminaria.name = "Luminaria_Praca_%02d" % indice
		luminaria.position = Vector3(cos(angulo) * 1.72, 0.0, sin(angulo) * 1.72)
		praca.add_child(luminaria)

		var poste := MeshInstance3D.new()
		var malha_poste := CylinderMesh.new()
		malha_poste.top_radius = 0.045
		malha_poste.bottom_radius = 0.075
		malha_poste.height = 0.92
		malha_poste.radial_segments = 8
		poste.mesh = malha_poste
		poste.position.y = 0.46
		poste.material_override = _material_solido(Color("#604832"), 0.88)
		luminaria.add_child(poste)

		var lampiao := MeshInstance3D.new()
		var vidro := SphereMesh.new()
		vidro.radius = 0.13
		vidro.height = 0.26
		vidro.radial_segments = 12
		vidro.rings = 6
		lampiao.mesh = vidro
		lampiao.position.y = 0.99
		lampiao.material_override = _material_solido(Color("#f3c875"), 0.28, Color("#f6b84d"), 1.15)
		luminaria.add_child(lampiao)

		var luz := OmniLight3D.new()
		luz.position.y = 1.0
		luz.light_color = Color("#ffd28a")
		luz.light_energy = 0.34
		luz.omni_range = 2.4
		luminaria.add_child(luz)


func _criar_sprite_aurelia(
	pai: Node3D,
	nome: String,
	textura: Texture2D,
	posicao: Vector3,
	pixel_size: float,
	tom: Color = Color.WHITE
) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.name = nome
	sprite.texture = textura
	sprite.pixel_size = pixel_size
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = true
	sprite.modulate = tom
	sprite.position = posicao
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(sprite)
	return sprite


func _criar_predio_local(
	pai: Node3D,
	posicao: Vector3,
	largura: float,
	profundidade: float,
	altura: float,
	altura_telhado: float,
	cor_parede: Color,
	cor_telhado: Color,
	palacio: bool
) -> void:
	var corpo := MeshInstance3D.new()
	var bloco := BoxMesh.new()
	bloco.size = Vector3(largura, altura, profundidade)
	corpo.mesh = bloco
	corpo.position = posicao + Vector3(0.0, altura * 0.5, 0.0)
	corpo.material_override = _material_solido(cor_parede)
	pai.add_child(corpo)

	var telhado := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.035
	cone.bottom_radius = maxf(largura, profundidade) * (0.78 if palacio else 0.7)
	cone.height = altura_telhado
	cone.radial_segments = 4 if palacio else 5
	telhado.mesh = cone
	telhado.position = posicao + Vector3(0.0, altura + altura_telhado * 0.42, 0.0)
	telhado.rotation.y = PI * 0.25
	telhado.material_override = _material_solido(cor_telhado)
	pai.add_child(telhado)




func _criar_vilas_imperiais() -> void:
	_criar_vila_comercial(
		"Vila_do_Lago",
		Vector2(1530, 1260),
		[
			Vector3(-1.25, 0.0, -0.72),
			Vector3(1.05, 0.0, -0.85),
			Vector3(-0.55, 0.0, 1.05),
			Vector3(1.35, 0.0, 0.85)
		]
	)
	_criar_vila_comercial(
		"Vila_dos_Campos",
		Vector2(1035, 1290),
		[
			Vector3(-1.1, 0.0, -0.55),
			Vector3(1.0, 0.0, -0.7),
			Vector3(0.2, 0.0, 1.0)
		]
	)


func _criar_vila_comercial(nome: String, centro: Vector2, casas: Array[Vector3]) -> void:
	var vila := Node3D.new()
	vila.name = nome
	vila.position = _mapear_posicao("imperio", centro, 0.055)
	add_child(vila)

	var praca := MeshInstance3D.new()
	var base_praca := CylinderMesh.new()
	base_praca.top_radius = 0.86
	base_praca.bottom_radius = 0.86
	base_praca.height = 0.06
	base_praca.radial_segments = 24
	praca.mesh = base_praca
	praca.position.y = 0.035
	praca.material_override = _material_solido(Color("#a99470"))
	vila.add_child(praca)

	for indice in range(casas.size()):
		var largura := 0.62 + float(posmod(indice, 3)) * 0.08
		var altura := 0.46 + float(posmod(indice * 3, 3)) * 0.08
		_criar_predio_local(
			vila,
			casas[indice],
			largura,
			largura * 0.88,
			altura,
			0.34 + float(posmod(indice, 2)) * 0.06,
			Color("#d9c8a4"),
			Color("#8c503b") if posmod(indice, 2) == 0 else Color("#a66b48"),
			false
		)

	_criar_barraca_vila(vila, Vector3(0.0, 0.0, 0.1))

	var fonte := MeshInstance3D.new()
	var agua := CylinderMesh.new()
	agua.top_radius = 0.27
	agua.bottom_radius = 0.31
	agua.height = 0.42
	agua.radial_segments = 12
	fonte.mesh = agua
	fonte.position = Vector3(0.0, 0.24, 0.0)
	fonte.material_override = _material_solido(Color("#8f8067"))
	vila.add_child(fonte)


func _criar_barraca_vila(pai: Node3D, posicao: Vector3) -> void:
	var barraca := Node3D.new()
	barraca.name = "Barraca_Mercado_3D"
	barraca.position = posicao + Vector3(0.0, 0.0, 0.95)
	pai.add_child(barraca)

	var bancada := MeshInstance3D.new()
	var tampo := BoxMesh.new()
	tampo.size = Vector3(0.9, 0.16, 0.48)
	bancada.mesh = tampo
	bancada.position.y = 0.62
	bancada.material_override = _material_solido(Color("#795c3f"))
	barraca.add_child(bancada)

	for lado_x in [-0.38, 0.38]:
		for lado_z in [-0.16, 0.16]:
			var suporte := MeshInstance3D.new()
			var haste := CylinderMesh.new()
			haste.top_radius = 0.035
			haste.bottom_radius = 0.045
			haste.height = 1.05
			haste.radial_segments = 6
			suporte.mesh = haste
			suporte.position = Vector3(lado_x, 0.52, lado_z)
			suporte.material_override = _material_solido(Color("#80563b"))
			barraca.add_child(suporte)

	var cobertura := MeshInstance3D.new()
	var toldo := BoxMesh.new()
	toldo.size = Vector3(1.12, 0.14, 0.8)
	cobertura.mesh = toldo
	cobertura.position.y = 1.12
	cobertura.material_override = _material_solido(Color("#a74b39"))
	barraca.add_child(cobertura)

func _criar_rios_regionais() -> void:
	_criar_faixa_agua(
		"Rio_Floresta_Arcana",
		PackedVector2Array([
			Vector2(755, 810), Vector2(830, 885),
			Vector2(850, 970), Vector2(805, 1050),
			Vector2(770, 1135), Vector2(835, 1210)
		]),
		"ocidente",
		15.0,
		Color("#2b899b"),
		0.07
	)
	_criar_faixa_agua(
		"Rio_Imperial",
		PackedVector2Array([
			Vector2(1460, 790), Vector2(1510, 850),
			Vector2(1550, 920), Vector2(1590, 1010),
			Vector2(1610, 1110), Vector2(1595, 1230),
			Vector2(1555, 1350), Vector2(1530, 1450)
		]),
		"imperio",
		14.0,
		Color("#267c91"),
		0.07
	)


func _criar_faixa_agua(
	nome: String,
	pontos: PackedVector2Array,
	regiao: String,
	largura: float,
	cor: Color,
	altura_extra: float = 0.055
) -> void:
	if pontos.size() < 2:
		return
	var faixa := SurfaceTool.new()
	faixa.begin(Mesh.PRIMITIVE_TRIANGLES)
	for indice in range(pontos.size() - 1):
		var inicio := pontos[indice]
		var fim := pontos[indice + 1]
		var direcao := (fim - inicio).normalized()
		var perpendicular := Vector2(-direcao.y, direcao.x) * largura * 0.5
		var a := inicio + perpendicular
		var b := inicio - perpendicular
		var c := fim + perpendicular
		var d := fim - perpendicular
		var pa := _mapear_posicao(regiao, a, altura_extra)
		var pb := _mapear_posicao(regiao, b, altura_extra)
		var pc := _mapear_posicao(regiao, c, altura_extra)
		var pd := _mapear_posicao(regiao, d, altura_extra)
		faixa.set_color(cor)
		faixa.add_vertex(pa)
		faixa.set_color(cor)
		faixa.add_vertex(pc)
		faixa.set_color(cor)
		faixa.add_vertex(pb)
		faixa.set_color(cor)
		faixa.add_vertex(pb)
		faixa.set_color(cor)
		faixa.add_vertex(pc)
		faixa.set_color(cor)
		faixa.add_vertex(pd)
	faixa.generate_normals()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.26 if nome.begins_with("Rio_") else 1.0
	material.metallic = 0.08 if nome.begins_with("Rio_") else 0.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	faixa.set_material(material)
	var faixa_agua := MeshInstance3D.new()
	faixa_agua.name = nome
	faixa_agua.mesh = faixa.commit()
	faixa_agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(faixa_agua)


func _criar_lago_aurelia() -> void:
	var lago := MeshInstance3D.new()
	lago.name = "Lago_Aurelia"
	var disco := CylinderMesh.new()
	disco.top_radius = 2.55
	disco.bottom_radius = 2.55
	disco.height = 0.035
	disco.radial_segments = 48
	lago.mesh = disco
	lago.position = _mapear_posicao("imperio", Vector2(1540, 920), 0.055)
	lago.scale = Vector3(1.32, 1.0, 0.72)
	lago.material_override = _material_solido(Color("#205f6d"), 0.42)
	add_child(lago)


func _criar_clareira_inicial() -> void:
	var clareira := Node3D.new()
	clareira.name = "Clareira_Inicial"
	clareira.position = _mapear_posicao("imperio", Vector2(1190, 1520), 0.035)
	add_child(clareira)

	var prado := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 1.8
	disco.bottom_radius = 1.8
	disco.height = 0.035
	disco.radial_segments = 40
	prado.mesh = disco
	prado.material_override = _material_solido(Color("#91a96a"))
	clareira.add_child(prado)

	var abrigo := MeshInstance3D.new()
	var corpo := BoxMesh.new()
	corpo.size = Vector3(0.65, 0.48, 0.56)
	abrigo.mesh = corpo
	abrigo.position = Vector3(-0.55, 0.28, 0.2)
	abrigo.material_override = _material_solido(Color("#8b6845"))
	clareira.add_child(abrigo)

	var fogueira := MeshInstance3D.new()
	var fogo := SphereMesh.new()
	fogo.radius = 0.13
	fogo.height = 0.26
	fogueira.mesh = fogo
	fogueira.position = Vector3(0.3, 0.16, -0.16)
	fogueira.material_override = _material_solido(Color("#ee8e36"), 0.0, Color("#f17b25"))
	clareira.add_child(fogueira)


func _criar_deserto_ancestral() -> void:
	var formacoes: Array[Dictionary] = [
		{"p": Vector2(330, 1610), "h": 1.4, "r": 0.54},
		{"p": Vector2(450, 1715), "h": 1.8, "r": 0.68},
		{"p": Vector2(590, 1585), "h": 1.25, "r": 0.48},
		{"p": Vector2(710, 1705), "h": 1.6, "r": 0.62},
		{"p": Vector2(820, 1600), "h": 1.2, "r": 0.42},
		{"p": Vector2(620, 1820), "h": 1.35, "r": 0.52}
	]
	for indice in range(formacoes.size()):
		var f: Dictionary = formacoes[indice]
		var pedra := MeshInstance3D.new()
		pedra.name = "Rocha_Deserto_%02d" % indice
		var malha := CylinderMesh.new()
		malha.top_radius = float(f.r) * 0.42
		malha.bottom_radius = float(f.r)
		malha.height = float(f.h)
		malha.radial_segments = 6
		pedra.mesh = malha
		pedra.position = _mapear_posicao("deserto", f.p) + Vector3(0.0, float(f.h) * 0.5, 0.0)
		pedra.rotation.y = float(indice) * 1.17
		pedra.material_override = _material_solido(Color("#a87d4b"))
		add_child(pedra)

	# Dunas baixas e largas quebram a planície e dão escala à região árida.
	var dunas: Array[Vector2] = [
		Vector2(380, 1580), Vector2(520, 1645), Vector2(675, 1565),
		Vector2(760, 1745), Vector2(560, 1780), Vector2(345, 1740),
		Vector2(835, 1655), Vector2(690, 1840)
	]
	for indice in range(dunas.size()):
		var duna := MeshInstance3D.new()
		duna.name = "Duna_Ancestral_%02d" % indice
		var malha_duna := SphereMesh.new()
		malha_duna.radius = 1.0
		malha_duna.height = 0.62
		malha_duna.radial_segments = 16
		malha_duna.rings = 8
		duna.mesh = malha_duna
		duna.position = _mapear_posicao("deserto", dunas[indice], 0.20)
		duna.scale = Vector3(2.15, 0.58, 0.58)
		duna.rotation.y = float(indice) * 0.73
		duna.material_override = _material_solido(Color("#b88d53"), 1.0)
		add_child(duna)

	# Cactos baixos e isolados: a vegetação do deserto permanece esparsa.
	var cactos: Array[Vector2] = [
		Vector2(330, 1580), Vector2(455, 1690),
		Vector2(610, 1600), Vector2(755, 1740), Vector2(570, 1830)
	]
	for indice in range(cactos.size()):
		_criar_cacto_ancestral(cactos[indice], indice)
	_criar_rochas_deserto()
	_criar_ruinas_ancestrais()

	# Vestígios de colunas de uma ruína antiga, parcialmente enterrada.
	for indice in range(5):
		var coluna := MeshInstance3D.new()
		var cilindro := CylinderMesh.new()
		cilindro.top_radius = 0.11
		cilindro.bottom_radius = 0.15
		cilindro.height = 0.76 + float(indice % 2) * 0.24
		cilindro.radial_segments = 7
		coluna.mesh = cilindro
		var p := Vector2(500.0 + float(indice) * 20.0, 1800.0 + sin(float(indice)) * 28.0)
		coluna.position = _mapear_posicao("deserto", p) + Vector3(0.0, cilindro.height * 0.5, 0.0)
		coluna.material_override = _material_solido(Color("#92734f"))
		add_child(coluna)



func _criar_cacto_ancestral(ponto: Vector2, variante: int) -> void:
	var cacto := Node3D.new()
	cacto.name = "Cacto_Ancestral_%02d" % variante
	cacto.position = _mapear_posicao("ocidente", ponto, 0.07)
	add_child(cacto)

	var tronco := MeshInstance3D.new()
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = 0.17
	cilindro.bottom_radius = 0.23
	cilindro.height = 1.12 + float(variante % 3) * 0.18
	cilindro.radial_segments = 8
	tronco.mesh = cilindro
	tronco.position.y = cilindro.height * 0.5
	tronco.material_override = _material_solido(Color("#52724a"), 0.95)
	cacto.add_child(tronco)

	for lado in [-1.0, 1.0]:
		var braco := MeshInstance3D.new()
		var malha_braco := CylinderMesh.new()
		malha_braco.top_radius = 0.075
		malha_braco.bottom_radius = 0.095
		malha_braco.height = 0.48
		malha_braco.radial_segments = 7
		braco.mesh = malha_braco
		braco.position = Vector3(0.23 * lado, cilindro.height * 0.53, 0.0)
		braco.rotation_degrees.z = -lado * 24.0
		braco.material_override = _material_solido(Color("#52724a"), 0.95)
		cacto.add_child(braco)


func _criar_rochas_deserto() -> void:
	var pontos: Array[Vector2] = [
		Vector2(355, 1660), Vector2(475, 1770), Vector2(655, 1605),
		Vector2(760, 1695), Vector2(835, 1805), Vector2(385, 1845),
		Vector2(685, 1860), Vector2(510, 1585)
	]
	for indice in range(pontos.size()):
		var rocha := MODELOS_PEDRAS[posmod(indice, MODELOS_PEDRAS.size())].instantiate() as Node3D
		if rocha == null:
			continue
		var raiz := Node3D.new()
		raiz.name = "Rocha_Natural_Deserto_%02d" % indice
		raiz.position = _mapear_posicao("deserto", pontos[indice], 0.055)
		raiz.rotation.y = float(indice) * 1.31
		var escala := 0.26 + float(posmod(indice * 3, 4)) * 0.045
		rocha.scale = Vector3(escala * 1.12, escala, escala)
		raiz.add_child(rocha)
		add_child(raiz)


func _criar_ruinas_ancestrais() -> void:
	var ruinas := Node3D.new()
	ruinas.name = "Ruinas_Ancestrais"
	ruinas.position = _mapear_posicao("deserto", Vector2(565, 1785), 0.06)
	ruinas.rotation.y = -0.18
	add_child(ruinas)

	var plataforma := MeshInstance3D.new()
	var base := BoxMesh.new()
	base.size = Vector3(3.6, 0.22, 2.8)
	plataforma.mesh = base
	plataforma.position.y = 0.11
	plataforma.material_override = _material_solido(Color("#9b764b"))
	ruinas.add_child(plataforma)

	# Degraus largos levam ao pequeno templo soterrado.
	for indice in range(3):
		var degrau := MeshInstance3D.new()
		var malha_degrau := BoxMesh.new()
		malha_degrau.size = Vector3(2.3 - float(indice) * 0.32, 0.18, 0.46)
		degrau.mesh = malha_degrau
		degrau.position = Vector3(0.0, 0.2 + float(indice) * 0.17, 0.8 - float(indice) * 0.42)
		degrau.material_override = _material_solido(Color("#b28a58"))
		ruinas.add_child(degrau)

	var santuario := MeshInstance3D.new()
	var piramide := CylinderMesh.new()
	piramide.top_radius = 0.22
	piramide.bottom_radius = 1.18
	piramide.height = 1.32
	piramide.radial_segments = 4
	santuario.mesh = piramide
	santuario.position = Vector3(0.0, 0.92, -0.38)
	santuario.rotation.y = PI * 0.25
	santuario.material_override = _material_solido(Color("#aa8150"))
	ruinas.add_child(santuario)

	for lado in [-1.0, 1.0]:
		var coluna := MeshInstance3D.new()
		var haste := CylinderMesh.new()
		haste.top_radius = 0.12
		haste.bottom_radius = 0.18
		haste.height = 1.3
		haste.radial_segments = 7
		coluna.mesh = haste
		coluna.position = Vector3(1.15 * lado, 0.76, -0.58)
		coluna.material_override = _material_solido(Color("#c1a071"))
		ruinas.add_child(coluna)

func _criar_regiao_das_sombras() -> void:
	var espigões: Array[Vector2] = [
		Vector2(1840, 1150), Vector2(1920, 1260), Vector2(2040, 1190),
		Vector2(2110, 1360), Vector2(1980, 1470), Vector2(1880, 1570),
		Vector2(2070, 1620), Vector2(2160, 1510)
	]
	for indice in range(espigões.size()):
		_criar_pico(
			"Espigao_Sombrio_%02d" % indice,
			espigões[indice],
			"sombras",
			0.78 + float(indice % 3) * 0.16,
			2.8 + float(indice % 4) * 0.52,
			Color("#3f3c4c"),
			Color("#76618e")
		)

	var portal := MeshInstance3D.new()
	portal.name = "Fenda_Violeta"
	var aro := TorusMesh.new()
	aro.inner_radius = 0.62
	aro.outer_radius = 0.9
	aro.rings = 32
	aro.ring_segments = 12
	portal.mesh = aro
	portal.position = _mapear_posicao("sombras", Vector2(2040, 1030), 2.1)
	portal.rotation_degrees.x = 90.0
	portal.material_override = _material_solido(Color("#743ac1"), 0.08, Color("#842dff"), 1.3)
	add_child(portal)

	_criar_predio_sombrio(Vector2(1980, 1390))
	_criar_cristais_sombrios()
	_criar_bosque_sombrio()


func _criar_predio_sombrio(ponto: Vector2) -> void:
	var fortaleza := Node3D.new()
	fortaleza.name = "Cidadela_das_Sombras"
	fortaleza.position = _mapear_posicao("sombras", ponto, 0.04)
	add_child(fortaleza)
	var torreao := MeshInstance3D.new()
	var base_fortaleza := BoxMesh.new()
	base_fortaleza.size = Vector3(2.6, 1.7, 1.6)
	torreao.mesh = base_fortaleza
	torreao.position = Vector3(0.0, 0.85, 0.0)
	torreao.material_override = _material_solido(Color("#35303f"))
	fortaleza.add_child(torreao)
	for indice in range(7):
		var torre := MeshInstance3D.new()
		var malha := CylinderMesh.new()
		malha.top_radius = 0.035
		malha.bottom_radius = 0.32 + float(indice % 2) * 0.14
		malha.height = 2.0 + float(indice % 3) * 0.72
		malha.radial_segments = 6
		torre.mesh = malha
		torre.position = Vector3(float(indice - 3) * 0.46, malha.height * 0.5 + 0.45, sin(float(indice)) * 0.48)
		torre.material_override = _material_solido(Color("#30283b"))
		fortaleza.add_child(torre)



func _criar_cristais_sombrios() -> void:
	var nucleos: Array[Vector2] = [
		Vector2(1830, 1115), Vector2(2110, 1165),
		Vector2(1870, 1530), Vector2(2100, 1600),
		Vector2(1960, 1740), Vector2(2150, 1410)
	]
	for indice in range(nucleos.size()):
		var grupo := Node3D.new()
		grupo.name = "Cristais_Sombrios_%02d" % indice
		grupo.position = _mapear_posicao("sombras", nucleos[indice], 0.08)
		add_child(grupo)
		for fragmento in range(3):
			var cristal := MeshInstance3D.new()
			var prisma := CylinderMesh.new()
			prisma.top_radius = 0.015
			prisma.bottom_radius = 0.16 + float(fragmento) * 0.045
			prisma.height = 0.82 + float((indice + fragmento) % 3) * 0.32
			prisma.radial_segments = 5
			cristal.mesh = prisma
			cristal.position = Vector3(
				float(fragmento - 1) * 0.22,
				prisma.height * 0.5,
				float(posmod(fragmento + indice, 2)) * 0.17
			)
			cristal.rotation.z = float(fragmento - 1) * 0.12
			var tom := Color("#8d53c9") if fragmento == 0 else Color("#65359b")
			cristal.material_override = _material_solido(tom, 0.18, Color("#7e32d2"), 1.5)
			grupo.add_child(cristal)



func _criar_bosque_sombrio() -> void:
	var pontos: Array[Vector2] = [
		Vector2(1815, 1205), Vector2(1860, 1350), Vector2(1835, 1510),
		Vector2(1905, 1640), Vector2(2035, 1710), Vector2(2140, 1575),
		Vector2(2165, 1370), Vector2(2110, 1190), Vector2(1950, 1135),
		Vector2(2055, 1480), Vector2(1880, 1450), Vector2(1980, 1645)
	]
	for indice in range(pontos.size()):
		var modelo := MODELOS_ARVORES[posmod(indice + 3, MODELOS_ARVORES.size())]
		var arvore := modelo.instantiate() as Node3D
		if arvore == null:
			continue
		var raiz := Node3D.new()
		raiz.name = "Arvore_Sombria_%02d" % indice
		raiz.position = _mapear_posicao("sombras", pontos[indice], 0.055)
		raiz.rotation.y = float(indice) * 1.17
		var escala := 0.28 + float(posmod(indice * 5, 4)) * 0.035
		arvore.scale = Vector3(escala, escala * 1.12, escala)
		_aplicar_materiais_arvore_sombria(arvore, indice)
		raiz.add_child(arvore)
		add_child(raiz)

func _aplicar_materiais_arvore_sombria(no: Node, variante: int) -> void:
	if no is MeshInstance3D:
		var malha := no as MeshInstance3D
		if malha.mesh != null:
			for superficie in range(malha.mesh.get_surface_count()):
				var original := malha.get_active_material(superficie) as StandardMaterial3D
				var e_casca := superficie == 0
				var material := StandardMaterial3D.new()
				material.roughness = 0.98
				material.metallic = 0.0
				material.cull_mode = BaseMaterial3D.CULL_DISABLED
				material.albedo_color = Color("#302a36") if e_casca else Color("#44354f").lightened(float(posmod(variante, 3)) * 0.035)
				if original != null:
					material.albedo_texture = original.albedo_texture
					material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
					if original.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
						material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
						material.alpha_scissor_threshold = original.alpha_scissor_threshold
				if not e_casca:
					material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					material.alpha_scissor_threshold = 0.22
				malha.set_surface_override_material(superficie, material)
	for filho in no.get_children():
		_aplicar_materiais_arvore_sombria(filho, variante)


func _criar_bosques_regiao_central() -> void:
	var pontos: Array[Vector2] = [
		Vector2(900, 1980), Vector2(985, 2035), Vector2(1070, 1975),
		Vector2(1150, 2075), Vector2(1250, 2130), Vector2(1350, 2165),
		Vector2(1645, 2140), Vector2(1710, 2040), Vector2(1615, 1955),
		Vector2(915, 2070), Vector2(1010, 2140), Vector2(1110, 2185),
		Vector2(1190, 1985), Vector2(1285, 2010), Vector2(1375, 2190),
		Vector2(1480, 2185), Vector2(1655, 2100), Vector2(1715, 1975),
		Vector2(1570, 1925), Vector2(1430, 1935), Vector2(1040, 1935)
	]
	for indice in range(pontos.size()):
		var modelo := MODELOS_ARVORES[posmod(indice + 1, MODELOS_ARVORES.size())]
		var arvore := modelo.instantiate() as Node3D
		if arvore == null:
			continue
		var raiz := Node3D.new()
		raiz.name = "Arvore_Central_%02d" % indice
		raiz.position = _mapear_posicao("regiao_central", pontos[indice], 0.045)
		raiz.rotation.y = float(indice) * 1.43
		var escala := 0.31 + float(posmod(indice * 5, 4)) * 0.035
		arvore.scale = Vector3(escala, escala * 1.05, escala)
		_aplicar_materiais_arvore_mapa(arvore, indice + 39)
		raiz.add_child(arvore)
		add_child(raiz)

func _criar_regiao_central() -> void:
	_criar_bosques_regiao_central()
	# O vulcão é um marco distante; não é uma área adicional nem uma rota de travessia.
	var vulcao := Node3D.new()
	vulcao.name = "Vulcao_Regiao_Central"
	vulcao.position = _mapear_posicao("regiao_central", Vector2(1510, 2040))
	add_child(vulcao)

	var cone := MeshInstance3D.new()
	var montanha := CylinderMesh.new()
	montanha.top_radius = 0.62
	montanha.bottom_radius = 3.45
	montanha.height = 4.6
	montanha.radial_segments = 14
	montanha.rings = 5
	cone.mesh = montanha
	cone.position.y = 2.3
	cone.material_override = _material_solido(Color("#3f3738"))
	vulcao.add_child(cone)

	var borda_cratera := MeshInstance3D.new()
	var aro_cratera := CylinderMesh.new()
	aro_cratera.top_radius = 1.08
	aro_cratera.bottom_radius = 1.22
	aro_cratera.height = 0.26
	aro_cratera.radial_segments = 20
	borda_cratera.mesh = aro_cratera
	borda_cratera.position.y = 4.36
	borda_cratera.material_override = _material_solido(Color("#59413c"))
	vulcao.add_child(borda_cratera)

	var lava := MeshInstance3D.new()
	var lago_lava := CylinderMesh.new()
	lago_lava.top_radius = 0.78
	lago_lava.bottom_radius = 0.78
	lago_lava.height = 0.055
	lago_lava.radial_segments = 28
	lava.mesh = lago_lava
	lava.position.y = 4.51
	lava.material_override = _material_solido(Color("#ff5b20"), 0.05, Color("#ff3b16"), 2.4)
	vulcao.add_child(lava)

	var aro_lava := MeshInstance3D.new()
	var cratera := TorusMesh.new()
	cratera.inner_radius = 0.72
	cratera.outer_radius = 0.91
	cratera.rings = 32
	cratera.ring_segments = 12
	aro_lava.mesh = cratera
	aro_lava.position.y = 4.53
	aro_lava.rotation_degrees.x = 90.0
	aro_lava.material_override = _material_solido(Color("#ff9a3a"), 0.05, Color("#ff6a16"), 1.6)
	vulcao.add_child(aro_lava)

	var luz_lava := OmniLight3D.new()
	luz_lava.position.y = 4.8
	luz_lava.light_color = Color("#ff5b25")
	luz_lava.light_energy = 1.35
	luz_lava.omni_range = 6.0
	vulcao.add_child(luz_lava)

	_criar_filete_lava(vulcao, PackedVector3Array([
		Vector3(0.62, 4.25, 0.62), Vector3(1.16, 3.35, 1.16),
		Vector3(1.70, 2.20, 1.70), Vector3(2.25, 0.38, 2.25)
	]), 0.14)
	_criar_filete_lava(vulcao, PackedVector3Array([
		Vector3(-0.72, 4.25, -0.62), Vector3(-1.18, 3.35, -1.05),
		Vector3(-1.62, 2.20, -1.48), Vector3(-2.30, 0.38, -2.20)
	]), 0.12)
	_criar_filete_lava(vulcao, PackedVector3Array([
		Vector3(-0.95, 4.25, 0.32), Vector3(-1.50, 3.35, 0.55),
		Vector3(-2.10, 2.20, 0.85), Vector3(-3.10, 0.38, 1.0)
	]), 0.10)



func _criar_filete_lava(pai: Node3D, pontos: PackedVector3Array, raio: float) -> void:
	var material := _material_solido(Color("#f35a20"), 0.08, Color("#ff3b12"), 2.1)
	for indice in range(pontos.size() - 1):
		var inicio := pontos[indice]
		var fim := pontos[indice + 1]
		var direcao := fim - inicio
		var trecho := MeshInstance3D.new()
		var tubo := CylinderMesh.new()
		tubo.top_radius = raio * 0.66
		tubo.bottom_radius = raio
		tubo.height = direcao.length()
		tubo.radial_segments = 8
		trecho.mesh = tubo
		trecho.position = (inicio + fim) * 0.5
		trecho.quaternion = Quaternion(Vector3.UP, direcao.normalized())
		trecho.material_override = material
		pai.add_child(trecho)

func _criar_rotulos_regionais() -> void:
	_criar_rotulo("FLORESTA ARCANA", Vector2(560, 1350), 0.9, Color("#e4edc9"))
	_criar_rotulo("AURÉLIA", Vector2(1510, 1420), 1.0, Color("#f5dfae"))
	_criar_rotulo("CLAREIRA INICIAL", Vector2(1080, 1620), 0.58, Color("#f2edc5"))


func _criar_rotulo(texto: String, ponto: Vector2, altura: float, cor: Color) -> void:
	var rotulo := Label3D.new()
	rotulo.text = texto
	rotulo.name = "Rotulo_" + texto.to_snake_case()
	rotulo.font_size = 72
	rotulo.pixel_size = 0.019
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.no_depth_test = true
	rotulo.outline_size = 9
	rotulo.outline_modulate = Color("#17201d")
	rotulo.modulate = cor
	rotulo.position = _mapear_posicao(_regiao_para_rotulo(texto), ponto, altura)
	add_child(rotulo)


func _regiao_para_rotulo(texto: String) -> String:
	if texto.contains("MONTANHAS"):
		return "montanhas_gelidas"
	if texto.contains("FLORESTA"):
		return "ocidente"
	if texto.contains("DESERTO"):
		return "deserto"
	if texto.contains("SOMBRAS"):
		return "sombras"
	if texto.contains("CENTRAL"):
		return "regiao_central"
	return "imperio"


func _material_solido(cor: Color, rugosidade: float = 0.9, emissao: Color = Color.BLACK, energia: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	material.roughness = rugosidade
	material.metallic = 0.0
	if emissao != Color.BLACK:
		material.emission_enabled = true
		material.emission = emissao
		material.emission_energy_multiplier = energia
	return material


func _criar_camera() -> void:
	var camera := Camera3D.new()
	camera.name = "Camera3D"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 60.0
	camera.position = Vector3(0.0, 82.0, 61.0)
	camera.near = 0.1
	camera.far = 220.0
	add_child(camera)
	camera.look_at(Vector3(0.0, 0.0, 0.0), Vector3.UP)
	camera.make_current()
