extends Node3D
## Carregamento visual de terreno por regiões do mapa autoritativo.
## Não cria colisões nem altera posições, navegação ou persistência do servidor.

const AMBIENTES = preload("res://scripts/sistema_ambientes_mundo.gd")
const COORDENADAS = preload("res://scripts/ponte_coordenadas_25d.gd")

@export_range(8.0, 64.0, 1.0) var tamanho_regiao_3d := 24.0
@export_range(1, 3, 1) var raio_regioes := 1
@export_range(4, 24, 1) var subdivisoes := 12
@export var origem_mundo_2d := Vector2(1190.0, 1400.0)
@export_range(1.0, 100.0, 0.5) var pixels_por_unidade := 20.0

var _regioes_carregadas: Dictionary = {}
var _ultima_regiao_jogador := Vector2i(2147483647, 2147483647)
var _ruido := FastNoiseLite.new()


func _ready() -> void:
	name = "RegioesTerreno25D"
	_ruido.seed = 25072026
	_ruido.frequency = 0.018
	_ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_ruido.fractal_octaves = 3
	_ruido.fractal_gain = 0.42


## Recebe a posição 2D autoritativa; só reconstrói ao cruzar uma região.
func atualizar_regioes(posicao_mundo_2d: Vector2) -> void:
	if not is_finite(posicao_mundo_2d.x) or not is_finite(posicao_mundo_2d.y):
		return
	var local := COORDENADAS.mundo_2d_para_local_3d(posicao_mundo_2d, origem_mundo_2d, pixels_por_unidade)
	var regiao_jogador := Vector2i(floori(local.x / tamanho_regiao_3d), floori(local.z / tamanho_regiao_3d))
	if regiao_jogador == _ultima_regiao_jogador:
		return
	_ultima_regiao_jogador = regiao_jogador
	var desejadas: Dictionary = {}
	for z in range(-raio_regioes, raio_regioes + 1):
		for x in range(-raio_regioes, raio_regioes + 1):
			var chave := regiao_jogador + Vector2i(x, z)
			desejadas[chave] = true
			if not _regioes_carregadas.has(chave):
				_criar_regiao(chave)
	for chave in _regioes_carregadas.keys():
		if not desejadas.has(chave):
			var antiga := _regioes_carregadas[chave] as Node3D
			if is_instance_valid(antiga):
				antiga.queue_free()
			_regioes_carregadas.erase(chave)


func _criar_regiao(chave: Vector2i) -> void:
	var no := Node3D.new()
	no.name = "Regiao_%d_%d" % [chave.x, chave.y]
	no.position = Vector3(chave.x * tamanho_regiao_3d, 0.0, chave.y * tamanho_regiao_3d)
	add_child(no)
	_regioes_carregadas[chave] = no

	var superficie := SurfaceTool.new()
	superficie.begin(Mesh.PRIMITIVE_TRIANGLES)
	var passo := tamanho_regiao_3d / float(subdivisoes)
	for z in range(subdivisoes):
		for x in range(subdivisoes):
			var x0 := float(x) * passo
			var x1 := x0 + passo
			var z0 := float(z) * passo
			var z1 := z0 + passo
			var p00 := Vector3(x0, _altura(chave, x0, z0), z0)
			var p10 := Vector3(x1, _altura(chave, x1, z0), z0)
			var p01 := Vector3(x0, _altura(chave, x0, z1), z1)
			var p11 := Vector3(x1, _altura(chave, x1, z1), z1)
			var mundo_centro := _posicao_mundo(chave, (x0 + x1) * 0.5, (z0 + z1) * 0.5)
			var contexto := AMBIENTES.obter_contexto(mundo_centro)
			var cor := _cor_bioma(contexto, mundo_centro)
			_adicionar_triangulo(superficie, p00, p01, p10, cor)
			_adicionar_triangulo(superficie, p10, p01, p11, cor)
	superficie.generate_normals()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	superficie.set_material(material)
	var malha := MeshInstance3D.new()
	malha.name = "Superficie"
	malha.mesh = superficie.commit()
	malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(malha)


func _adicionar_triangulo(superficie: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, cor: Color) -> void:
	superficie.set_color(cor)
	superficie.add_vertex(a)
	superficie.set_color(cor)
	superficie.add_vertex(b)
	superficie.set_color(cor)
	superficie.add_vertex(c)


func _posicao_mundo(chave: Vector2i, x_local: float, z_local: float) -> Vector2:
	var local_x := float(chave.x) * tamanho_regiao_3d + x_local
	var local_z := float(chave.y) * tamanho_regiao_3d + z_local
	return origem_mundo_2d + Vector2(local_x, local_z) * pixels_por_unidade


func _altura(chave: Vector2i, x_local: float, z_local: float) -> float:
	var mundo := _posicao_mundo(chave, x_local, z_local)
	return _ruido.get_noise_2d(mundo.x, mundo.y) * 0.34


func _cor_bioma(contexto: Dictionary, mundo: Vector2) -> Color:
	if contexto.is_empty():
		return Color("#263f49")
	var ecossistema := str(contexto.get("ecossistemaId", ""))
	var habitat := str(contexto.get("habitat", ""))
	var base := Color("#63734b")
	match ecossistema:
		"floresta_arcana":
			base = Color("#405d3c")
		"deserto_ancestral":
			base = Color("#b99a61")
		"montanhas_gelidas":
			base = Color("#89959a")
		"sombras":
			base = Color("#4d5945") if habitat != "agua_pantanosa" else Color("#394f4b")
		"imperio":
			base = Color("#77765f")
		"mar_eternal":
			base = Color("#294e60")
		"central":
			base = Color("#718052") if habitat != "rio" and habitat != "agua_doce" else Color("#477c83")
	var variacao := _ruido.get_noise_2d(mundo.x * 1.7 + 83.0, mundo.y * 1.7 - 41.0) * 0.075
	return Color(
		clampf(base.r + variacao, 0.0, 1.0),
		clampf(base.g + variacao, 0.0, 1.0),
		clampf(base.b + variacao, 0.0, 1.0),
		1.0
	)


func obter_quantidade_regioes_carregadas() -> int:
	return _regioes_carregadas.size()


func limpar_regioes() -> void:
	for valor in _regioes_carregadas.values():
		var no := valor as Node3D
		if is_instance_valid(no):
			no.queue_free()
	_regioes_carregadas.clear()
	_ultima_regiao_jogador = Vector2i(2147483647, 2147483647)
