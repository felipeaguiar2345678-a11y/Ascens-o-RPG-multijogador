extends Node3D
class_name GeografiaPlatoClareira3D

## Geografia decorativa da borda externa norte do horizonte da Clareira.
## O horizonte decorativo estende-se 36 m para fora da área jogável de 80 x 80 m.
## Não cria colisões, navegação nem altera o terreno jogável.
const LADO_NORTE: float = 0.0
const CENTRO_X: float = 40.0
const LARGURA_ROCHA: float = 40.0
const LARGURA_AGUA: float = 32.0
const ALTURA_BASE: float = -27.0
const PROFUNDIDADE_ROCHA: float = -0.9
const PROFUNDIDADE_AGUA: float = 0.15
const SEGMENTOS_X: int = 40
const SEGMENTOS_Y: int = 20

var _altura_terreno: Callable


func construir(altura_terreno: Callable) -> void:
	_altura_terreno = altura_terreno
	if not _altura_terreno.is_valid():
		push_warning("Geografia do platô não criada: callback de altura indisponível.")
		return
	_criar_escarpa_rochosa()
	_criar_cortina_principal()
	_criar_filetes_dagua()
	_criar_cachoeiras_perimetrais()


## A rocha dá contexto e profundidade à queda. É uma malha opaca decorativa,
## posicionada atrás da água e sem qualquer forma de colisão.
func _criar_escarpa_rochosa() -> void:
	var ferramenta := SurfaceTool.new()
	ferramenta.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y_indice in range(SEGMENTOS_Y + 1):
		var v := float(y_indice) / float(SEGMENTOS_Y)
		for x_indice in range(SEGMENTOS_X + 1):
			var u := float(x_indice) / float(SEGMENTOS_X)
			var x := CENTRO_X + (u - 0.5) * LARGURA_ROCHA
			var topo := float(_altura_terreno.call(x, LADO_NORTE))
			var y := lerpf(topo + 0.12, ALTURA_BASE - 1.5, v)
			var irregularidade := sin(u * TAU * 3.0 + 0.4) * 0.24
			irregularidade += sin(u * TAU * 7.0 + 1.7) * 0.10
			var z := PROFUNDIDADE_ROCHA + irregularidade + sin(v * 9.0 + u * 5.0) * 0.08
			var altura_cor := 0.5 + 0.5 * sin(u * 15.0 + v * 8.0)
			var cor := Color(0.17, 0.22, 0.18).lerp(Color(0.34, 0.34, 0.29), altura_cor * 0.55)
			if v < 0.12:
				cor = cor.lerp(Color(0.24, 0.31, 0.20), 0.35)
			ferramenta.set_color(cor)
			ferramenta.set_uv(Vector2(u * 2.0, v * 2.0))
			ferramenta.add_vertex(Vector3(x, y, z))

	for y_indice in range(SEGMENTOS_Y):
		for x_indice in range(SEGMENTOS_X):
			var a := y_indice * (SEGMENTOS_X + 1) + x_indice
			var b := a + 1
			var c := a + SEGMENTOS_X + 1
			var d := c + 1
			for indice in [a, c, b, b, c, d]:
				ferramenta.add_index(indice)

	ferramenta.generate_normals()
	var malha := ferramenta.commit() as ArrayMesh
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	malha.surface_set_material(0, material)

	var rocha := MeshInstance3D.new()
	rocha.name = "EscarpaRochosa_Norte"
	rocha.mesh = malha
	rocha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	rocha.extra_cull_margin = 40.0
	add_child(rocha)


## A cortina é mais larga, possui bordas quebradas e variação de profundidade.
## A cor por vértice cria faixas de água sem depender de uma textura externa.
func _criar_cortina_principal() -> void:
	var ferramenta := SurfaceTool.new()
	ferramenta.begin(Mesh.PRIMITIVE_TRIANGLES)

	for y_indice in range(SEGMENTOS_Y + 1):
		var v := float(y_indice) / float(SEGMENTOS_Y)
		for x_indice in range(SEGMENTOS_X + 1):
			var u := float(x_indice) / float(SEGMENTOS_X)
			var x := CENTRO_X + (u - 0.5) * LARGURA_AGUA
			var topo := float(_altura_terreno.call(x, LADO_NORTE))
			var recorte_borda := sin(u * TAU * 2.6 + 0.7) * 0.65
			var y := lerpf(topo + recorte_borda, ALTURA_BASE, v)
			var ondulacao := sin(u * TAU * 2.2 + v * 7.0) * 0.12
			ondulacao += sin(u * TAU * 5.1 - v * 4.0) * 0.05
			var z := PROFUNDIDADE_AGUA + ondulacao
			var faixa := 0.5 + 0.5 * sin(u * 83.0 + sin(v * 12.0) * 2.2)
			var brilho := 0.5 + 0.5 * sin(u * 31.0 - v * 15.0)
			var cor := Color(0.25, 0.61, 0.72).lerp(Color(0.76, 0.91, 0.94), faixa * 0.48 + brilho * 0.20)
			var alpha := lerpf(0.62, 0.88, faixa * 0.55 + brilho * 0.35)
			if v > 0.92:
				alpha *= 0.72
			ferramenta.set_color(Color(cor.r, cor.g, cor.b, alpha))
			ferramenta.set_uv(Vector2(u * 3.0, v * 3.0))
			ferramenta.add_vertex(Vector3(x, y, z))

	for y_indice in range(SEGMENTOS_Y):
		for x_indice in range(SEGMENTOS_X):
			var a := y_indice * (SEGMENTOS_X + 1) + x_indice
			var b := a + 1
			var c := a + SEGMENTOS_X + 1
			var d := c + 1
			for indice in [a, c, b, b, c, d]:
				ferramenta.add_index(indice)

	ferramenta.generate_normals()
	var malha := ferramenta.commit() as ArrayMesh
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 0.22
	material.metallic = 0.0
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	malha.surface_set_material(0, material)

	var agua := MeshInstance3D.new()
	agua.name = "CortinaAgua_Norte"
	agua.mesh = malha
	agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	agua.extra_cull_margin = 40.0
	add_child(agua)



## Três filetes estreitos quebram a borda inferior e dão variação à queda.
func _criar_filetes_dagua() -> void:
	var definicoes: Array[Dictionary] = [
		{"nome": "FileteEsquerdo", "x": 31.2, "largura": 2.4, "fase": 0.8},
		{"nome": "FileteCentral", "x": 42.5, "largura": 3.1, "fase": 2.4},
		{"nome": "FileteDireito", "x": 49.0, "largura": 1.8, "fase": 4.1}
	]
	for definicao in definicoes:
		var ferramenta := SurfaceTool.new()
		ferramenta.begin(Mesh.PRIMITIVE_TRIANGLES)
		const LINHAS_Y: int = 14
		const LINHAS_X: int = 4
		for y_indice in range(LINHAS_Y + 1):
			var v := float(y_indice) / float(LINHAS_Y)
			for x_indice in range(LINHAS_X + 1):
				var u := float(x_indice) / float(LINHAS_X)
				var x := float(definicao["x"]) + (u - 0.5) * float(definicao["largura"])
				x += sin(v * 8.0 + float(definicao["fase"])) * 0.28
				var topo := float(_altura_terreno.call(x, LADO_NORTE))
				var y := lerpf(topo, ALTURA_BASE + 1.5, v)
				var z := PROFUNDIDADE_AGUA + 0.24 + sin(v * 6.0 + u * 5.0) * 0.08
				var alpha := 0.24 + 0.25 * (1.0 - v)
				ferramenta.set_color(Color(0.72, 0.91, 0.96, alpha))
				ferramenta.set_uv(Vector2(u, v * 2.0))
				ferramenta.add_vertex(Vector3(x, y, z))
		for y_indice in range(LINHAS_Y):
			for x_indice in range(LINHAS_X):
				var a := y_indice * (LINHAS_X + 1) + x_indice
				var b := a + 1
				var c := a + LINHAS_X + 1
				var d := c + 1
				for indice in [a, c, b, b, c, d]:
					ferramenta.add_index(indice)
		ferramenta.generate_normals()
		var malha := ferramenta.commit() as ArrayMesh
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		malha.surface_set_material(0, material)
		var filete := MeshInstance3D.new()
		filete.name = str(definicao["nome"])
		filete.mesh = malha
		filete.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		filete.extra_cull_margin = 40.0
		add_child(filete)



## Quedas secundárias quebram a continuidade das bordas sem repetir a cortina norte.
## Cada lado recebe quedas menores, com larguras e posições diferentes.
func _criar_cachoeiras_perimetrais() -> void:
	var quedas: Array[Dictionary] = [
		{"nome": "Sul_Esquerda", "lado": 0, "centro": 18.0, "largura": 5.0, "fase": 0.7, "fundo": -24.0},
		{"nome": "Sul_Central", "lado": 0, "centro": 43.0, "largura": 3.4, "fase": 2.2, "fundo": -27.0},
		{"nome": "Sul_Direita", "lado": 0, "centro": 66.0, "largura": 5.8, "fase": 4.1, "fundo": -25.0},
		{"nome": "Leste_Norte", "lado": 1, "centro": 21.0, "largura": 4.6, "fase": 1.4, "fundo": -26.0},
		{"nome": "Leste_Sul", "lado": 1, "centro": 56.0, "largura": 3.8, "fase": 3.7, "fundo": -23.0},
		{"nome": "Oeste_Norte", "lado": 2, "centro": 30.0, "largura": 4.2, "fase": 2.6, "fundo": -25.0},
		{"nome": "Oeste_Sul", "lado": 2, "centro": 63.0, "largura": 5.2, "fase": 5.0, "fundo": -27.0}
	]
	for queda in quedas:
		_criar_queda_lateral(
			str(queda["nome"]),
			int(queda["lado"]),
			float(queda["centro"]),
			float(queda["largura"]),
			float(queda["fase"]),
			float(queda["fundo"])
		)


func _criar_queda_lateral(
	nome: String,
	lado: int,
	centro: float,
	largura: float,
	fase: float,
	altura_fundo: float
) -> void:
	const SEGMENTOS_LARGURA: int = 8
	const SEGMENTOS_ALTURA: int = 20
	var ferramenta := SurfaceTool.new()
	ferramenta.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y_indice in range(SEGMENTOS_ALTURA + 1):
		var v := float(y_indice) / float(SEGMENTOS_ALTURA)
		for x_indice in range(SEGMENTOS_LARGURA + 1):
			var u := float(x_indice) / float(SEGMENTOS_LARGURA)
			var progresso := centro + (u - 0.5) * largura
			var x := progresso
			var z := 0.0
			match lado:
				0:
					z = 79.82 + sin(u * TAU * 1.8 + fase) * 0.10
				1:
					x = 79.82 + sin(u * TAU * 1.8 + fase) * 0.10
					z = progresso
				_:
				x = 0.18 + sin(u * TAU * 1.8 + fase) * 0.10
				z = progresso
			var x_borda := progresso if lado == 0 else (80.0 if lado == 1 else 0.0)
			var z_borda := 80.0 if lado == 0 else progresso
			var topo := float(_altura_terreno.call(x_borda, z_borda))
			var recorte := sin(u * TAU * 1.35 + fase) * 0.34
			var y := lerpf(topo + recorte, altura_fundo, v)
			var ondulacao := sin(u * TAU * 2.1 + v * 8.0 + fase) * 0.055
			if lado == 0:
				z += ondulacao
			else:
				x += ondulacao
			var faixa := 0.5 + 0.5 * sin(u * 37.0 + v * 11.0 + fase)
			var brilho := 0.5 + 0.5 * sin(u * 17.0 - v * 13.0 + fase)
			var cor := Color(0.20, 0.49, 0.58).lerp(Color(0.69, 0.86, 0.91), faixa * 0.30 + brilho * 0.18)
			var alpha := lerpf(0.72, 0.90, faixa * 0.55 + brilho * 0.30)
			if v > 0.90:
				alpha *= 0.72
			ferramenta.set_color(Color(cor.r, cor.g, cor.b, alpha))
			ferramenta.set_uv(Vector2(u * 2.0, v * 2.0))
			ferramenta.add_vertex(Vector3(x, y, z))
	for y_indice in range(SEGMENTOS_ALTURA):
		for x_indice in range(SEGMENTOS_LARGURA):
			var a := y_indice * (SEGMENTOS_LARGURA + 1) + x_indice
			var b := a + 1
			var c := a + SEGMENTOS_LARGURA + 1
			var d := c + 1
			for indice in [a, c, b, b, c, d]:
				ferramenta.add_index(indice)
	ferramenta.generate_normals()
	var malha := ferramenta.commit() as ArrayMesh
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	material.roughness = 0.24
	malha.surface_set_material(0, material)
	var agua := MeshInstance3D.new()
	agua.name = "Cachoeira_" + nome
	agua.mesh = malha
	agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	agua.extra_cull_margin = 40.0
	add_child(agua)
