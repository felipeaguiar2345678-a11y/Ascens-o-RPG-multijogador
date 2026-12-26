extends Node3D
class_name HorizonteClareira3D

const GeografiaPlatoScript = preload("res://scripts/3d/geografia_plato_clareira_3d.gd")

## Cenário decorativo além da região jogável.
## Não amplia os 80 x 80 m do terreno: cria apenas floresta, colinas e montanhas
## sem navegação, para que o horizonte pareça continuar muito além da Clareira.

const SEMENTE_HORIZONTE: int = 73421
const EXTENSAO_TERRENO_EXTERIOR: float = 36.0
const PASSO_TERRENO_EXTERIOR: float = 4.0
const ALTURA_TRANSICAO_BASE_MONTANHA: float = 5.0
const FUNDO_MALHA_MONTANHA: float = -18.0
const FUNDO_PAREDE_MONTANHA: float = -30.0
const CATEGORIAS_ARVORES: Array[String] = [
	"comum",
	"arvores_variadas",
	"arvores_copa_larga",
	"arvores_copa_esguia",
	"pinheiro"
]

var _malhas_vegetacao: Dictionary = {}
var _altura_terreno: Callable
var _cor_terreno: Callable
var _material_terreno: StandardMaterial3D


func construir(
	malhas_vegetacao: Dictionary,
	altura_terreno: Callable,
	cor_terreno: Callable,
	material_terreno: StandardMaterial3D
) -> void:
	_malhas_vegetacao = malhas_vegetacao.duplicate()
	_altura_terreno = altura_terreno
	_cor_terreno = cor_terreno
	_material_terreno = material_terreno
	_criar_terreno_transicao_exterior()
	_criar_floresta_transicao()
	_criar_camada_montanhas(
		"ColinasDeTransicao",
		[0.10, 0.88, 1.64, 2.43, 3.22, 4.02, 4.82, 5.61],
		114.0, 54.0, 48.0, 60.0, 8.0, 13.0, false, 5
	)
	_criar_camada_montanhas(
		"CordilheiraProxima",
		[0.42, 1.18, 1.96, 2.72, 3.48, 4.25, 5.02, 5.78],
		136.0, 70.0, 54.0, 68.0, 19.0, 29.0, false, 6
	)
	# A distribuição cobre o horizonte em intervalos sobrepostos e reserva
	# um maciço frontal para a vista inicial da câmera voltada ao norte.
	_criar_camada_montanhas(
		"MontanhasDistantes",
		[0.02, 0.55, 1.08, 1.61, 2.14, 2.67, 3.20, 3.73, 4.26, 4.79, 5.32, 5.85],
		192.0, 108.0, 112.0, 148.0, 34.0, 49.0, true, 8
	)
	_criar_camada_montanhas(
		"EspigoesDoVale",
		[0.36, 1.22, 2.08, 2.82, 3.71, 4.62, 5.46],
		166.0, 82.0, 42.0, 61.0, 15.0, 27.0, false, 9
	)
	_criar_limites_naturais()
	_criar_geografia_plato_prototipo()


func _criar_geografia_plato_prototipo() -> void:
	var geografia = GeografiaPlatoScript.new()
	geografia.name = "GeografiaPlatoPrototipo"
	add_child(geografia)
	geografia.construir(_altura_terreno)


## Continua visualmente o mesmo relevo para além do limite jogável.
## A malha não recebe colisão, navegação nem amplia a região de 80 x 80 m.
func _criar_terreno_transicao_exterior() -> void:
	if not _altura_terreno.is_valid() or _material_terreno == null:
		push_warning("Terreno decorativo externo não foi criado: callbacks ou material indisponíveis.")
		return

	var extensao_total := 80.0 + EXTENSAO_TERRENO_EXTERIOR * 2.0
	var segmentos := int(round(extensao_total / PASSO_TERRENO_EXTERIOR))
	var largura_vertices := segmentos + 1
	var vertices := PackedVector3Array()
	var cores := PackedColorArray()

	for z_indice in range(largura_vertices):
		var z := -EXTENSAO_TERRENO_EXTERIOR + float(z_indice) * PASSO_TERRENO_EXTERIOR
		for x_indice in range(largura_vertices):
			var x := -EXTENSAO_TERRENO_EXTERIOR + float(x_indice) * PASSO_TERRENO_EXTERIOR
			var altura := float(_altura_terreno.call(x, z))
			vertices.append(Vector3(x, altura, z))
			var cor := Color.WHITE
			if _cor_terreno.is_valid():
				var cor_calculada: Color = _cor_terreno.call(x, z)
				cor = cor_calculada
			cores.append(cor)

	var ferramenta := SurfaceTool.new()
	ferramenta.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quadros_criados := 0
	for z_indice in range(segmentos):
		for x_indice in range(segmentos):
			var x_centro := -EXTENSAO_TERRENO_EXTERIOR + (float(x_indice) + 0.5) * PASSO_TERRENO_EXTERIOR
			var z_centro := -EXTENSAO_TERRENO_EXTERIOR + (float(z_indice) + 0.5) * PASSO_TERRENO_EXTERIOR
			# O miolo 80 x 80 pertence exclusivamente ao terreno jogável.
			if x_centro >= 0.0 and x_centro <= 80.0 and z_centro >= 0.0 and z_centro <= 80.0:
				continue
			# Abre um corredor alinhado à grade de 4 m para a queda norte.
			# As células removidas cobrem x=20..60 e z=-36..0.
			if z_centro < 0.0 and x_centro >= 20.0 and x_centro <= 60.0:
				continue
			# Canais externos reservados às quedas menores do sul, leste e oeste.
			if z_centro > 80.0 and ((x_centro >= 14.0 and x_centro <= 22.0) or (x_centro >= 40.0 and x_centro <= 46.0) or (x_centro >= 62.0 and x_centro <= 70.0)):
				continue
			if x_centro > 80.0 and ((z_centro >= 18.0 and z_centro <= 24.0) or (z_centro >= 52.0 and z_centro <= 60.0)):
				continue
			if x_centro < 0.0 and ((z_centro >= 27.0 and z_centro <= 33.0) or (z_centro >= 60.0 and z_centro <= 66.0)):
				continue

			var a := z_indice * largura_vertices + x_indice
			var b := a + 1
			var c := a + largura_vertices
			var d := c + 1
			for indice_vertice in [a, c, b, b, c, d]:
				var vertice: Vector3 = vertices[indice_vertice]
				ferramenta.set_uv(Vector2(vertice.x, vertice.z))
				ferramenta.set_uv2(Vector2(vertice.x * 0.24, vertice.z * 0.24))
				ferramenta.set_color(cores[indice_vertice])
				ferramenta.add_vertex(vertice)
			quadros_criados += 1

	if quadros_criados == 0:
		push_warning("Terreno decorativo externo ficou sem faces.")
		return

	ferramenta.generate_normals()
	var malha := ferramenta.commit() as ArrayMesh
	malha.surface_set_material(0, _material_terreno)

	var visual := MeshInstance3D.new()
	visual.name = "TerrenoTransicaoExterior"
	visual.mesh = malha
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.extra_cull_margin = 80.0
	add_child(visual)


func _criar_floresta_transicao() -> void:
	var floresta := Node3D.new()
	floresta.name = "FlorestaDeTransicao"
	add_child(floresta)

	var rng := RandomNumberGenerator.new()
	rng.seed = SEMENTE_HORIZONTE + 4409
	var pontos_por_categoria: Dictionary = {}
	for categoria in CATEGORIAS_ARVORES:
		pontos_por_categoria[categoria] = []
	var pontos_usados: Array[Vector3] = []

	# Árvores decorativas continuam a mata para além dos limites do terreno.
	# A faixa é irregular e assimétrica; não cria uma muralha circular repetitiva.
	var tentativas := 0
	while pontos_usados.size() < 112 and tentativas < 900:
		tentativas += 1
		var lado := rng.randi_range(0, 3)
		var progresso := rng.randf_range(-14.0, 94.0)
		var profundidade := rng.randf_range(3.0, 27.0)
		var posicao := Vector3.ZERO
		match lado:
			0:
				posicao = Vector3(progresso, 0.0, -profundidade)
			1:
				posicao = Vector3(80.0 + profundidade, 0.0, progresso)
			2:
				posicao = Vector3(progresso, 0.0, 80.0 + profundidade)
			_:
				posicao = Vector3(-profundidade, 0.0, progresso)
		# Não posiciona árvores dentro do corredor visual da cachoeira norte.
		if lado == 0 and posicao.x >= 18.0 and posicao.x <= 62.0:
			continue
		# Mantém livres os canais das quedas secundárias para não criar árvores suspensas.
		if lado == 2 and ((posicao.x >= 14.0 and posicao.x <= 22.0) or (posicao.x >= 40.0 and posicao.x <= 46.0) or (posicao.x >= 62.0 and posicao.x <= 70.0)):
			continue
		if lado == 1 and ((posicao.z >= 18.0 and posicao.z <= 24.0) or (posicao.z >= 52.0 and posicao.z <= 60.0)):
			continue
		if lado == 3 and ((posicao.z >= 27.0 and posicao.z <= 33.0) or (posicao.z >= 60.0 and posicao.z <= 66.0)):
			continue
		if _perto_de_ponto(pontos_usados, posicao, 4.0):
			continue
		# A malha exterior usa triângulos de 4 m, não a altura contínua exata.
		# Amostrar o mesmo triângulo evita raízes suspensas ou enterradas.
		posicao.y = _altura_malha_exterior(posicao.x, posicao.z)
		pontos_usados.append(posicao)
		var categoria: String = CATEGORIAS_ARVORES[rng.randi_range(0, CATEGORIAS_ARVORES.size() - 1)]
		pontos_por_categoria[categoria].append(posicao)

	for categoria in CATEGORIAS_ARVORES:
		var malha := _malhas_vegetacao.get(categoria) as Mesh
		var pontos: Array = pontos_por_categoria[categoria]
		if malha == null or pontos.is_empty():
			continue
		_criar_multimesh_fundo(floresta, "ArvoresFundo_" + categoria, malha, pontos, rng)


func _altura_malha_exterior(x: float, z: float) -> float:
	if not _altura_terreno.is_valid():
		return 0.0
	var segmentos := int(round((80.0 + EXTENSAO_TERRENO_EXTERIOR * 2.0) / PASSO_TERRENO_EXTERIOR))
	var maximo_indice := segmentos - 1
	var x_limitado := clampf(x, -EXTENSAO_TERRENO_EXTERIOR, 80.0 + EXTENSAO_TERRENO_EXTERIOR)
	var z_limitado := clampf(z, -EXTENSAO_TERRENO_EXTERIOR, 80.0 + EXTENSAO_TERRENO_EXTERIOR)
	var x_indice := clampi(int(floor((x_limitado + EXTENSAO_TERRENO_EXTERIOR) / PASSO_TERRENO_EXTERIOR)), 0, maximo_indice)
	var z_indice := clampi(int(floor((z_limitado + EXTENSAO_TERRENO_EXTERIOR) / PASSO_TERRENO_EXTERIOR)), 0, maximo_indice)
	var x0 := -EXTENSAO_TERRENO_EXTERIOR + float(x_indice) * PASSO_TERRENO_EXTERIOR
	var z0 := -EXTENSAO_TERRENO_EXTERIOR + float(z_indice) * PASSO_TERRENO_EXTERIOR
	var u := clampf((x_limitado - x0) / PASSO_TERRENO_EXTERIOR, 0.0, 1.0)
	var v := clampf((z_limitado - z0) / PASSO_TERRENO_EXTERIOR, 0.0, 1.0)
	var altura_a := float(_altura_terreno.call(x0, z0))
	var altura_b := float(_altura_terreno.call(x0 + PASSO_TERRENO_EXTERIOR, z0))
	var altura_c := float(_altura_terreno.call(x0, z0 + PASSO_TERRENO_EXTERIOR))
	var altura_d := float(_altura_terreno.call(x0 + PASSO_TERRENO_EXTERIOR, z0 + PASSO_TERRENO_EXTERIOR))
	# A superfície foi triangulada como [a,c,b] e [b,c,d].
	if u + v <= 1.0:
		return altura_a + u * (altura_b - altura_a) + v * (altura_c - altura_a)
	return altura_b * (1.0 - v) + altura_c * (1.0 - u) + altura_d * (u + v - 1.0)


func _criar_multimesh_fundo(
	agrupador: Node3D,
	nome: String,
	malha: Mesh,
	pontos: Array,
	rng: RandomNumberGenerator
) -> void:
	var visual := MultiMeshInstance3D.new()
	visual.name = nome
	agrupador.add_child(visual)
	visual.multimesh = MultiMesh.new()
	var multi := visual.multimesh as MultiMesh
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = malha
	multi.custom_aabb = AABB(Vector3(-150.0, -8.0, -150.0), Vector3(300.0, 90.0, 300.0))
	multi.instance_count = pontos.size()
	multi.visible_instance_count = pontos.size()

	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.extra_cull_margin = 150.0

	# Guarda as origens usadas na montagem para auditoria estrutural.
	# Em --headless, getters do RenderingServer devolvem valores fictícios;
	# por isso a validação do terreno não deve consultar get_instance_transform().
	var raizes_geradas := PackedVector3Array()
	for indice in range(pontos.size()):
		var escala := rng.randf_range(0.66, 1.05)
		if nome.ends_with("pinheiro"):
			escala = rng.randf_range(0.78, 1.22)
		var rotacao := rng.randf_range(0.0, TAU)
		var base := Basis(Vector3.UP, rotacao).scaled(Vector3.ONE * escala)
		var posicao := pontos[indice] as Vector3
		var transformacao := Transform3D(base, posicao)
		multi.set_instance_transform(indice, transformacao)
		raizes_geradas.append(posicao)

	visual.set_meta("raizes_geradas", raizes_geradas)


func _criar_camada_montanhas(
	nome: String,
	angulos: Array[float],
	raio_centro: float,
	profundidade: float,
	largura_minima: float,
	largura_maxima: float,
	altura_minima: float,
	altura_maxima: float,
	distante: bool,
	quantidade_picos: int
) -> void:
	var camada := Node3D.new()
	camada.name = nome
	add_child(camada)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEMENTE_HORIZONTE + nome.hash()

	for indice in range(angulos.size()):
		var variacao_angular := 0.13 if not distante else 0.045
		var angulo := angulos[indice] + rng.randf_range(-variacao_angular, variacao_angular)
		var raio := raio_centro + rng.randf_range(-8.0, 8.0)
		var largura := rng.randf_range(largura_minima, largura_maxima)
		var profundidade_local := profundidade + rng.randf_range(-8.0, 10.0)
		var altura := rng.randf_range(altura_minima, altura_maxima)
		var malha := _gerar_malha_relevo(
			SEMENTE_HORIZONTE + indice * 193 + nome.hash(),
			largura,
			profundidade_local,
			altura,
			distante,
			quantidade_picos
		)
		var montanha := MeshInstance3D.new()
		montanha.name = "%s_%02d" % [nome, indice + 1]
		montanha.mesh = malha
		montanha.position = Vector3(40.0 + sin(angulo) * raio, 0.0, 40.0 + cos(angulo) * raio)
		montanha.rotation.y = angulo
		montanha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		montanha.extra_cull_margin = 100.0
		camada.add_child(montanha)


func _gerar_malha_relevo(
	semente: int,
	largura: float,
	profundidade: float,
	altura_maxima: float,
	distante: bool,
	quantidade_picos: int
) -> ArrayMesh:
	var ruido := FastNoiseLite.new()
	ruido.seed = semente
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX
	ruido.frequency = 0.075 if not distante else 0.045
	ruido.fractal_octaves = 3
	ruido.fractal_lacunarity = 2.0
	ruido.fractal_gain = 0.44

	var rng := RandomNumberGenerator.new()
	rng.seed = semente + 71
	var picos: Array[Dictionary] = []
	for indice in range(quantidade_picos):
		var fator_altura := rng.randf_range(0.54, 1.0)
		if indice == 0:
			fator_altura = rng.randf_range(0.88, 1.0)
		picos.append({
			"x": rng.randf_range(-largura * 0.43, largura * 0.43),
			"z": rng.randf_range(-profundidade * 0.20, profundidade * 0.22),
			"altura": altura_maxima * fator_altura,
			"largura_x": rng.randf_range(largura * 0.085, largura * 0.19),
			"largura_z": rng.randf_range(profundidade * 0.15, profundidade * 0.28)
		})

	const SEGMENTOS_X: int = 30
	const SEGMENTOS_Z: int = 22
	var vertices := PackedVector3Array()
	var cores := PackedColorArray()
	for z_indice in range(SEGMENTOS_Z + 1):
		var z := lerpf(-profundidade * 0.5, profundidade * 0.5, float(z_indice) / float(SEGMENTOS_Z))
		for x_indice in range(SEGMENTOS_X + 1):
			var x := lerpf(-largura * 0.5, largura * 0.5, float(x_indice) / float(SEGMENTOS_X))
			var envelope := 0.0
			for pico in picos:
				var dx := (x - float(pico["x"])) / float(pico["largura_x"])
				var dz := (z - float(pico["z"])) / float(pico["largura_z"])
				var distancia_pico := sqrt(dx * dx + dz * dz)
				# Perfis mais angulosos criam cristas e ombros rochosos,
				# evitando a sequência de morros arredondados idênticos.
				var contribuicao := float(pico["altura"]) * exp(-0.5 * pow(distancia_pico, 1.72))
				envelope = maxf(envelope, contribuicao)
			var rugosidade := ruido.get_noise_2d(x + float(semente) * 0.013, z - float(semente) * 0.019)
			var detalhe_rocha := ruido.get_noise_2d(x * 0.21 + float(semente), z * 0.17) * minf(2.8, envelope * 0.16)
			var altura_bruta := maxf(0.0, envelope + rugosidade * minf(1.8, envelope * 0.10) + detalhe_rocha)
			# O antigo valor zero criava uma grande placa horizontal na base das montanhas.
			# A transição negativa enterra as bordas abaixo do horizonte e preserva os picos.
			var altura_malha := altura_bruta
			if altura_bruta < ALTURA_TRANSICAO_BASE_MONTANHA:
				var progresso_base := smoothstep(0.0, ALTURA_TRANSICAO_BASE_MONTANHA, altura_bruta)
				altura_malha = lerpf(FUNDO_MALHA_MONTANHA, ALTURA_TRANSICAO_BASE_MONTANHA, progresso_base)
			vertices.append(Vector3(x, altura_malha, z))
			cores.append(_cor_da_montanha(altura_bruta, altura_maxima, rugosidade, distante))

	var ferramenta := SurfaceTool.new()
	ferramenta.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z_indice in range(SEGMENTOS_Z):
		for x_indice in range(SEGMENTOS_X):
			var a := z_indice * (SEGMENTOS_X + 1) + x_indice
			var b := a + 1
			var c := a + SEGMENTOS_X + 1
			var d := c + 1
			# A ordem mantém as faces voltadas para cima, visíveis da região jogável.
			for indice_vertice in [a, c, b, b, c, d]:
				var vertice: Vector3 = vertices[indice_vertice]
				_adicionar_vertice_montanha(ferramenta, vertice, cores[indice_vertice], largura, profundidade)

	# Fecha as bordas inferiores com paredes rochosas enterradas, evitando faces
	# finas e recortadas quando a câmera observa o horizonte em ângulo baixo.
	var contorno: Array[int] = []
	for x_indice in range(SEGMENTOS_X + 1):
		contorno.append(x_indice)
	for z_indice in range(1, SEGMENTOS_Z + 1):
		contorno.append(z_indice * (SEGMENTOS_X + 1) + SEGMENTOS_X)
	for x_indice in range(SEGMENTOS_X - 1, -1, -1):
		contorno.append(SEGMENTOS_Z * (SEGMENTOS_X + 1) + x_indice)
	for z_indice in range(SEGMENTOS_Z - 1, 0, -1):
		contorno.append(z_indice * (SEGMENTOS_X + 1))

	var cor_parede := Color(0.20, 0.25, 0.21, 1.0)
	for indice_borda in range(contorno.size()):
		var indice_a: int = contorno[indice_borda]
		var indice_b: int = contorno[(indice_borda + 1) % contorno.size()]
		var topo_a: Vector3 = vertices[indice_a]
		var topo_b: Vector3 = vertices[indice_b]
		var base_a := Vector3(topo_a.x, FUNDO_PAREDE_MONTANHA, topo_a.z)
		var base_b := Vector3(topo_b.x, FUNDO_PAREDE_MONTANHA, topo_b.z)
		_adicionar_vertice_montanha(ferramenta, topo_a, cores[indice_a], largura, profundidade)
		_adicionar_vertice_montanha(ferramenta, base_a, cor_parede, largura, profundidade)
		_adicionar_vertice_montanha(ferramenta, topo_b, cores[indice_b], largura, profundidade)
		_adicionar_vertice_montanha(ferramenta, topo_b, cores[indice_b], largura, profundidade)
		_adicionar_vertice_montanha(ferramenta, base_a, cor_parede, largura, profundidade)
		_adicionar_vertice_montanha(ferramenta, base_b, cor_parede, largura, profundidade)

	ferramenta.generate_normals()
	var malha := ferramenta.commit() as ArrayMesh

	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color.WHITE
	material.roughness = 1.0
	material.metallic = 0.0
	# O horizonte é observado em ângulo baixo; as duas faces evitam sumir
	# com encostas quando a câmera olha de dentro do vale.
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	malha.surface_set_material(0, material)
	return malha


func _adicionar_vertice_montanha(
	ferramenta: SurfaceTool,
	vertice: Vector3,
	cor: Color,
	largura: float,
	profundidade: float
) -> void:
	ferramenta.set_uv(Vector2(vertice.x / largura + 0.5, vertice.z / profundidade + 0.5))
	ferramenta.set_color(cor)
	ferramenta.add_vertex(vertice)


func _cor_da_montanha(altura: float, altura_maxima: float, ruido: float, distante: bool) -> Color:
	var proporcao := clampf(altura / maxf(altura_maxima, 0.001), 0.0, 1.0)
	# A base mistura musgo, terra fria e rocha exposta; os picos ficam mais
	# claros sem transformar toda a cordilheira numa faixa cinza uniforme.
	var baixa := Color(0.16, 0.25, 0.17)
	var media := Color(0.31, 0.36, 0.28)
	var rocha := Color(0.48, 0.46, 0.39)
	if distante:
		# Tons frios mais claros preservam a leitura das montanhas sob a luz
		# ambiente suave e criam separação atmosférica em relação à mata.
		baixa = Color(0.32, 0.40, 0.42)
		media = Color(0.44, 0.51, 0.54)
		rocha = Color(0.62, 0.66, 0.68)
	var cor := baixa.lerp(media, smoothstep(0.015, 0.43, proporcao))
	cor = cor.lerp(rocha, smoothstep(0.42, 0.88, proporcao) * 0.88)
	# Variações de musgo e estratos minerais dão leitura de escala às encostas.
	var variacao := ruido * 0.061
	var estrato := sin(proporcao * 23.0 + ruido * 4.0) * 0.016
	var faixa_mineral := smoothstep(0.55, 0.82, proporcao) * maxf(ruido, 0.0) * 0.025
	var distancia_atmosferica := 0.045 if distante else 0.0
	return Color(
		clampf(cor.r + variacao + estrato + faixa_mineral + distancia_atmosferica, 0.0, 1.0),
		clampf(cor.g + variacao + estrato + faixa_mineral + distancia_atmosferica, 0.0, 1.0),
		clampf(cor.b + variacao + estrato + faixa_mineral + distancia_atmosferica, 0.0, 1.0),
		1.0
	)


func _criar_limites_naturais() -> void:
	var limites := Node3D.new()
	limites.name = "LimitesNaturais"
	add_child(limites)

	# As laterais, o sul e os flancos continuam protegidos por colisões discretas.
	# O corredor norte central (x=20..60) fica intencionalmente aberto para a queda.
	var definicoes: Array[Dictionary] = [
		# Estes dois segmentos preservam os cantos norte sem fechar a passagem central.
		{"nome": "NorteOeste", "posicao": Vector3(10.0, 1.5, 0.0), "tamanho": Vector3(20.0, 8.0, 1.2)},
		{"nome": "NorteLeste", "posicao": Vector3(70.0, 1.5, 0.0), "tamanho": Vector3(20.0, 8.0, 1.2)},
		{"nome": "Sul", "posicao": Vector3(40.0, 1.5, 78.8), "tamanho": Vector3(78.0, 8.0, 1.2)},
		{"nome": "Oeste", "posicao": Vector3(1.2, 1.5, 40.0), "tamanho": Vector3(1.2, 8.0, 78.0)},
		{"nome": "Leste", "posicao": Vector3(78.8, 1.5, 40.0), "tamanho": Vector3(1.2, 8.0, 78.0)}
	]
	for definicao in definicoes:
		var corpo := StaticBody3D.new()
		corpo.name = "Bloqueio" + str(definicao["nome"])
		corpo.collision_layer = 1
		corpo.collision_mask = 0
		corpo.position = definicao["posicao"]
		var colisao := CollisionShape3D.new()
		var caixa := BoxShape3D.new()
		caixa.size = definicao["tamanho"]
		colisao.shape = caixa
		corpo.add_child(colisao)
		limites.add_child(corpo)


func _perto_de_ponto(pontos: Array[Vector3], posicao: Vector3, distancia: float) -> bool:
	for ponto in pontos:
		if Vector2(ponto.x, ponto.z).distance_to(Vector2(posicao.x, posicao.z)) < distancia:
			return true
	return false
