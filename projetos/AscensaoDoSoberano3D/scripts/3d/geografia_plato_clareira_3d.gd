extends Node3D
class_name GeografiaPlatoClareira3D

## Protótipo visual da geografia suspensa da Clareira.
## Cenário exclusivamente decorativo: não altera terreno, navegação ou colisões.
const SEMENTE: int = 73421
const LADO_NORTE: float = 0.0
const LARGURA_QUEDA: float = 19.0
const SEGMENTOS_LARGURA: int = 24
const SEGMENTOS_ALTURA: int = 12
const ALTURA_BASE: float = -27.0
const PROFUNDIDADE_FACE: float = -1.15

var _altura_terreno: Callable


func construir(altura_terreno: Callable) -> void:
	_altura_terreno = altura_terreno
	if not _altura_terreno.is_valid():
		push_warning("Geografia do platô não criada: callback de altura indisponível.")
		return
	_criar_queda_prototipo_norte()


## Primeira queda de referência no lado norte. A malha é gerada por código,
## acompanha a altimetria real na borda e fica fora da área caminhável.
func _criar_queda_prototipo_norte() -> void:
	var grupo := Node3D.new()
	grupo.name = "QuedaDaguaPrototipoNorte"
	add_child(grupo)

	var malha := _gerar_malha_cortina()
	if malha == null:
		push_warning("Não foi possível gerar a malha da cachoeira de prova.")
		return

	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color(0.58, 0.82, 0.91, 0.66)
	material.roughness = 0.28
	material.metallic = 0.0
	malha.surface_set_material(0, material)

	var agua := MeshInstance3D.new()
	agua.name = "CortinaAgua_Norte_Prova"
	agua.mesh = malha
	agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	agua.extra_cull_margin = 40.0
	grupo.add_child(agua)

	# Um segundo véu estreito e recuado quebra a aparência de uma única placa.
	var veu := MeshInstance3D.new()
	veu.name = "VeuSecundario_Norte"
	veu.mesh = _gerar_malha_veu()
	veu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	veu.extra_cull_margin = 40.0
	var material_veu := material.duplicate() as StandardMaterial3D
	material_veu.albedo_color = Color(0.76, 0.90, 0.95, 0.34)
	veu.material_override = material_veu
	grupo.add_child(veu)


func _gerar_malha_cortina() -> ArrayMesh:
	var ferramenta := SurfaceTool.new()
	ferramenta.begin(Mesh.PRIMITIVE_TRIANGLES)

	for z_indice in range(SEGMENTOS_ALTURA + 1):
		var v := float(z_indice) / float(SEGMENTOS_ALTURA)
		for x_indice in range(SEGMENTOS_LARGURA + 1):
			var u := float(x_indice) / float(SEGMENTOS_LARGURA)
			var x := 40.0 + (u - 0.5) * LARGURA_QUEDA
			var altura_topo := float(_altura_terreno.call(x, LADO_NORTE))
			var y := lerpf(altura_topo, ALTURA_BASE, v)
			var ondulacao := sin(u * TAU * 2.1 + v * 5.4) * (0.12 + v * 0.22)
			var recorte := sin(u * 17.0 + 0.8) * 0.16
			var z := PROFUNDIDADE_FACE + ondulacao + recorte
			var alpha := 0.48 + 0.18 * (0.5 + 0.5 * sin(u * 19.0 + v * 8.0))
			ferramenta.set_uv(Vector2(u * 2.0, v * 2.8))
			ferramenta.set_color(Color(0.72, 0.90, 0.98, alpha))
			ferramenta.add_vertex(Vector3(x, y, z))

	for y_indice in range(SEGMENTOS_ALTURA):
		for x_indice in range(SEGMENTOS_LARGURA):
			var a := y_indice * (SEGMENTOS_LARGURA + 1) + x_indice
			var b := a + 1
			var c := a + SEGMENTOS_LARGURA + 1
			var d := c + 1
			ferramenta.add_index(a)
			ferramenta.add_index(c)
			ferramenta.add_index(b)
			ferramenta.add_index(b)
			ferramenta.add_index(c)
			ferramenta.add_index(d)

	ferramenta.generate_normals()
	return ferramenta.commit() as ArrayMesh


func _gerar_malha_veu() -> ArrayMesh:
	var ferramenta := SurfaceTool.new()
	ferramenta.begin(Mesh.PRIMITIVE_TRIANGLES)
	const LARGURA_VEU: float = 4.2
	const SEG_X: int = 8
	const SEG_Y: int = 8

	for y_indice in range(SEG_Y + 1):
		var v := float(y_indice) / float(SEG_Y)
		for x_indice in range(SEG_X + 1):
			var u := float(x_indice) / float(SEG_X)
			var x := 40.0 + (u - 0.5) * LARGURA_VEU + sin(v * 5.0 + u * 4.0) * 0.22
			var topo := float(_altura_terreno.call(x, LADO_NORTE))
			var y := lerpf(topo - 0.1, ALTURA_BASE + 2.0, v)
			var z := PROFUNDIDADE_FACE - 0.38 + sin(u * TAU + v * 3.0) * 0.12
			ferramenta.set_uv(Vector2(u, v * 2.0))
			ferramenta.set_color(Color(0.88, 0.96, 1.0, 0.52))
			ferramenta.add_vertex(Vector3(x, y, z))

	for y_indice in range(SEG_Y):
		for x_indice in range(SEG_X):
			var a := y_indice * (SEG_X + 1) + x_indice
			var b := a + 1
			var c := a + SEG_X + 1
			var d := c + 1
			ferramenta.add_index(a)
			ferramenta.add_index(c)
			ferramenta.add_index(b)
			ferramenta.add_index(b)
			ferramenta.add_index(c)
			ferramenta.add_index(d)

	ferramenta.generate_normals()
	return ferramenta.commit() as ArrayMesh
