extends Node3D
class_name IdentidadeClareira3D

## Composição ambiental original da Clareira Inicial.
## Inspira-se em paisagens de floresta temperada: água rasa, rocha exposta,
## margens irregulares e pequenos marcos naturais. Não importa mapas ou modelos
## de Monster Hunter; toda a composição é construída com recursos do projeto
## e malhas procedurais do Godot.

const SEMENTE: int = 481927
const INICIO_CORREGO: float = 7.0
const FIM_CORREGO: float = 74.0
const PASSOS_CORREGO: int = 84

var _altura_terreno: Callable
var _malha_rocha: Mesh


func construir(altura_terreno: Callable, malha_rocha: Mesh = null) -> void:
	_altura_terreno = altura_terreno
	_malha_rocha = malha_rocha
	_criar_corrego_da_fenda()
	_criar_afloramentos()
	_criar_troncos_caidos()


func _centro_corrego(z: float) -> float:
	return 14.8 + sin(z * 0.105 + 0.7) * 2.15 + sin(z * 0.247) * 0.82


func _criar_corrego_da_fenda() -> void:
	var agua := MeshInstance3D.new()
	agua.name = "CorregoDaFenda"
	agua.mesh = _gerar_malha_corrego()
	var material_agua := StandardMaterial3D.new()
	material_agua.albedo_color = Color(0.22, 0.43, 0.43, 0.76)
	material_agua.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material_agua.roughness = 0.24
	material_agua.metallic = 0.04
	material_agua.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_agua.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	agua.material_override = material_agua
	agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(agua)


func _gerar_malha_corrego() -> ArrayMesh:
	var ferramenta := SurfaceTool.new()
	ferramenta.begin(Mesh.PRIMITIVE_TRIANGLES)
	for indice in range(PASSOS_CORREGO):
		var z0 := lerpf(INICIO_CORREGO, FIM_CORREGO, float(indice) / float(PASSOS_CORREGO))
		var z1 := lerpf(INICIO_CORREGO, FIM_CORREGO, float(indice + 1) / float(PASSOS_CORREGO))
		var largura0 := 1.25 + sin(z0 * 0.19) * 0.18
		var largura1 := 1.25 + sin(z1 * 0.19) * 0.18
		var x0 := _centro_corrego(z0)
		var x1 := _centro_corrego(z1)
		var y0 := float(_altura_terreno.call(x0, z0)) + 0.045
		var y1 := float(_altura_terreno.call(x1, z1)) + 0.045
		var a := Vector3(x0 - largura0, y0, z0)
		var b := Vector3(x0 + largura0, y0, z0)
		var c := Vector3(x1 - largura1, y1, z1)
		var d := Vector3(x1 + largura1, y1, z1)
		_adicionar_triangulo(ferramenta, a, c, b, Vector2(0.0, float(indice) / PASSOS_CORREGO), Vector2(0.0, float(indice + 1) / PASSOS_CORREGO), Vector2(1.0, float(indice) / PASSOS_CORREGO))
		_adicionar_triangulo(ferramenta, b, c, d, Vector2(1.0, float(indice) / PASSOS_CORREGO), Vector2(0.0, float(indice + 1) / PASSOS_CORREGO), Vector2(1.0, float(indice + 1) / PASSOS_CORREGO))
	ferramenta.generate_normals()
	return ferramenta.commit() as ArrayMesh


func _adicionar_triangulo(
	ferramenta: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	uv_a: Vector2,
	uv_b: Vector2,
	uv_c: Vector2
) -> void:
	ferramenta.set_uv(uv_a)
	ferramenta.add_vertex(a)
	ferramenta.set_uv(uv_b)
	ferramenta.add_vertex(b)
	ferramenta.set_uv(uv_c)
	ferramenta.add_vertex(c)


func _criar_afloramentos() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEMENTE
	# Reutiliza a rocha natural do pacote Quaternius já carregado pelo mundo.
	# A esfera de baixa resolução fica apenas como fallback se o asset falhar.
	var pedra_fallback := SphereMesh.new()
	pedra_fallback.radius = 1.0
	pedra_fallback.height = 1.7
	pedra_fallback.radial_segments = 8
	pedra_fallback.rings = 5
	var material_rocha := StandardMaterial3D.new()
	material_rocha.albedo_color = Color(0.34, 0.36, 0.31)
	material_rocha.roughness = 1.0
	var material_rocha_clara := StandardMaterial3D.new()
	material_rocha_clara.albedo_color = Color(0.43, 0.42, 0.36)
	material_rocha_clara.roughness = 1.0

	for grupo in range(13):
		var z_centro := rng.randf_range(10.0, 71.0)
		var lado := -1.0 if grupo % 2 == 0 else 1.0
		var x_centro := _centro_corrego(z_centro) + lado * rng.randf_range(1.8, 3.8)
		var quantidade := rng.randi_range(2, 5)
		for indice in range(quantidade):
			var x := x_centro + rng.randf_range(-1.35, 1.35)
			var z := z_centro + rng.randf_range(-1.8, 1.8)
			var rocha := MeshInstance3D.new()
			rocha.name = "RochaMargem_%02d_%02d" % [grupo, indice]
			rocha.mesh = _malha_rocha if _malha_rocha != null else pedra_fallback
			if _malha_rocha == null:
				rocha.material_override = material_rocha if rng.randf() < 0.72 else material_rocha_clara
			# Enterra parcialmente a base para integrar a rocha ao barranco e à margem.
			rocha.position = Vector3(x, float(_altura_terreno.call(x, z)) + rng.randf_range(-0.08, 0.16), z)
			rocha.scale = Vector3(rng.randf_range(0.45, 1.05), rng.randf_range(0.28, 0.72), rng.randf_range(0.48, 1.12))
			rocha.rotation = Vector3(rng.randf_range(-0.18, 0.18), rng.randf_range(0.0, TAU), rng.randf_range(-0.16, 0.16))
			rocha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			add_child(rocha)


func _criar_troncos_caidos() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEMENTE + 91
	var tronco := CylinderMesh.new()
	tronco.top_radius = 0.20
	tronco.bottom_radius = 0.27
	tronco.height = 2.8
	tronco.radial_segments = 8
	var material_casca := StandardMaterial3D.new()
	material_casca.albedo_color = Color(0.25, 0.19, 0.13)
	material_casca.roughness = 1.0
	for indice in range(4):
		var z := 17.0 + float(indice) * 15.0 + rng.randf_range(-2.0, 2.0)
		var lado := -1.0 if indice % 2 == 0 else 1.0
		var x := _centro_corrego(z) + lado * rng.randf_range(3.0, 5.0)
		var visual := MeshInstance3D.new()
		visual.name = "TroncoCaido_%02d" % indice
		visual.mesh = tronco
		visual.material_override = material_casca
		visual.position = Vector3(x, float(_altura_terreno.call(x, z)) + 0.20, z)
		visual.rotation = Vector3(0.0, rng.randf_range(-0.65, 0.65), PI * 0.5 + rng.randf_range(-0.08, 0.08))
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(visual)
