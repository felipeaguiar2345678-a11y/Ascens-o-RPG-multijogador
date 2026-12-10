extends Node3D
## Terreno 3D regional com malha, colisão física e streaming por posição espacial.
## O método 2D permanece apenas como adaptador temporário durante a migração do servidor.

const AMBIENTES = preload("res://scripts/sistema_ambientes_mundo.gd")
const GEOMETRIA = preload("res://scripts/sistema_geometria_mundo.gd")
const SISTEMA_COLETA_RECURSOS = preload("res://scripts/sistema_coleta_recursos.gd")
const RECURSO_INTERAGIVEL_3D = preload("res://scripts/recurso_coletavel_3d.gd")
const COORDENADAS = preload("res://scripts/ponte_coordenadas_25d.gd")
const SHADER_PISO_25D: Shader = preload("res://shaders/piso_floresta_25d.gdshader")
const CIDADE_AURELIA = preload("res://scripts/cidade_aurelia_25d.gd")
const VALIDADOR_POI = preload("res://scripts/sistema_validacao_pontos_interesse.gd")
const CONSTRUTOR_POI = preload("res://scripts/pontos_interesse_25d.gd")
const POSICAO_FOGUEIRA_CLAREIRA_2D := Vector2(1190.0, 1543.0)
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
const MODELOS_COBERTURA: Array[PackedScene] = [
	preload("res://assets/nature/quaternius/megakit/Fern_1.gltf"),
	preload("res://assets/nature/quaternius/megakit/Fern_2.gltf"),
	preload("res://assets/nature/quaternius/megakit/Grass_Common_Short.gltf"),
	preload("res://assets/nature/quaternius/megakit/Grass_Common_Tall.gltf"),
	preload("res://assets/nature/quaternius/megakit/Flower_1_Group.gltf"),
	preload("res://assets/nature/quaternius/megakit/Flower_3_Group.gltf"),
	preload("res://assets/nature/quaternius/megakit/Clover_1.gltf"),
	preload("res://assets/nature/quaternius/megakit/Clover_2.gltf")
]
const MODELOS_PEDRAS: Array[PackedScene] = [
	preload("res://assets/nature/quaternius/megakit/Pebble_Round_1.gltf"),
	preload("res://assets/nature/quaternius/megakit/Pebble_Round_2.gltf"),
	preload("res://assets/nature/quaternius/megakit/Rock_Big_1.gltf"),
	preload("res://assets/nature/quaternius/megakit/Rock_Medium_2.gltf")
]
const MODELOS_COGUMELOS: Array[PackedScene] = [
	preload("res://assets/nature/quaternius/megakit/Mushroom_Common.gltf"),
	preload("res://assets/nature/quaternius/megakit/Mushroom_Oyster.gltf"),
	preload("res://assets/nature/quaternius/megakit/Mushroom_RedCap.gltf")
]


@export_range(8.0, 64.0, 1.0) var tamanho_regiao_3d := 24.0
@export_range(1, 3, 1) var raio_regioes := 1
@export_range(4, 24, 1) var subdivisoes := 24
@export var origem_mundo_2d := Vector2(1190.0, 1400.0)
@export_range(1.0, 100.0, 0.5) var pixels_por_unidade := 10.0
# Fase da grade de chunks independente das coordenadas do mundo: a câmera
# deve ficar dentro da janela 3x3 mesmo quando o jogador nasce sobre uma
# divisória exata do mapa. Valores positivos movem a origem física dos chunks.
@export var deslocamento_grade_regional_3d := Vector2.ZERO

var _regioes_carregadas: Dictionary = {}
var _ultima_regiao_jogador := Vector2i(2147483647, 2147483647)
var _ruido := FastNoiseLite.new()
var _tempo_vento := 0.0
var _vegetacao_vento: Array[Dictionary] = []
var _recursos_por_regiao: Dictionary = {}
var _perfil_jogador_recursos: Dictionary = {}
var _tempo_atualizacao_recursos := 0.0
var _pontos_interesse_candidatos: Array[Dictionary] = []
var _pontos_interesse_validos := false

signal janela_regional_atualizada


func _ready() -> void:
	# O nome é definido pelo sistema que instancia o gerenciador; não o sobrescreva
	# aqui, pois cenas e testes usam o identificador estável do nó.
	_ruido.seed = 25072026
	_ruido.frequency = 0.018
	_ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_ruido.fractal_octaves = 3
	_ruido.fractal_gain = 0.42
	_indexar_recursos_persistentes()
	var validacao_poi: Dictionary = VALIDADOR_POI.validar_todos()
	_pontos_interesse_validos = bool(validacao_poi.get("ok", false))
	if _pontos_interesse_validos:
		for candidato in VALIDADOR_POI.obter_candidatos():
			_pontos_interesse_candidatos.append(candidato.duplicate(true))
	else:
		push_warning("O catálogo de pontos de interesse falhou na validação geométrica: " + str(validacao_poi.get("rejeitados", [])))
	set_process(true)


func _process(delta: float) -> void:
	_tempo_vento += delta
	_atualizar_vento_regional()
	_tempo_atualizacao_recursos += delta
	if _tempo_atualizacao_recursos >= 1.0:
		_tempo_atualizacao_recursos = 0.0
		_atualizar_disponibilidade_recursos_carregados()


func _atualizar_vento_regional() -> void:
	# O vento acompanha o tempo da cena e atua apenas nos detalhes atualmente carregados.
	# Registros de regiões descarregadas são descartados sem manter referências órfãs.
	for indice in range(_vegetacao_vento.size() - 1, -1, -1):
		var registro: Dictionary = _vegetacao_vento[indice]
		# Verifica a referência Variant antes do cast: regiões descarregadas
		# podem liberar o pivô entre dois frames, e converter um objeto liberado
		# para Node3D já gera erro no Godot.
		var pivo_bruto: Variant = registro.get("pivo")
		if not is_instance_valid(pivo_bruto):
			_vegetacao_vento.remove_at(indice)
			continue
		var pivo := pivo_bruto as Node3D
		if pivo == null:
			_vegetacao_vento.remove_at(indice)
			continue
		var x := float(registro.get("x", 0.0))
		var z := float(registro.get("z", 0.0))
		var intensidade := float(registro.get("intensidade", 0.01))
		var fase := float(registro.get("fase", 0.0))
		var rajada := _ruido.get_noise_2d(x * 0.19 + _tempo_vento * 0.12 + fase, z * 0.19 - _tempo_vento * 0.09)
		var ondulacao := _ruido.get_noise_2d(x * 0.31 - _tempo_vento * 0.17, z * 0.31 + _tempo_vento * 0.13 + fase)
		pivo.rotation.x = rajada * intensidade + ondulacao * intensidade * 0.24
		pivo.rotation.z = rajada * intensidade * 0.72 - ondulacao * intensidade * 0.31


## Compatibilidade temporária: converte a posição persistida antiga para o plano X/Z.
func atualizar_regioes(posicao_mundo_2d: Vector2) -> void:
	if not is_finite(posicao_mundo_2d.x) or not is_finite(posicao_mundo_2d.y):
		return
	var local := COORDENADAS.mundo_2d_para_local_3d(posicao_mundo_2d, origem_mundo_2d, pixels_por_unidade)
	atualizar_regioes_3d(local)


## Caminho nativo do mundo 3D: o ator fornece sua posição espacial X/Y/Z.
## A altura Y não altera a célula horizontal; X/Z determinam o streaming.
func atualizar_regioes_3d(posicao_local_3d: Vector3) -> void:
	if not is_finite(posicao_local_3d.x) or not is_finite(posicao_local_3d.y) or not is_finite(posicao_local_3d.z):
		return
	var regiao_jogador := _chave_regiao_local(Vector2(posicao_local_3d.x, posicao_local_3d.z))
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
	janela_regional_atualizada.emit()


## Informa se a célula horizontal da posição já pertence à janela 3x3 carregada.
## A altura Y é ignorada: o streaming regional depende apenas de X/Z.
func posicao_local_esta_em_regiao_carregada(posicao_local_3d: Vector3) -> bool:
	if not is_finite(posicao_local_3d.x) or not is_finite(posicao_local_3d.z):
		return false
	var chave := _chave_regiao_local(Vector2(posicao_local_3d.x, posicao_local_3d.z))
	return _regioes_carregadas.has(chave)


func _chave_regiao_local(posicao_local_xz: Vector2) -> Vector2i:
	return Vector2i(
		floori((posicao_local_xz.x + deslocamento_grade_regional_3d.x) / tamanho_regiao_3d),
		floori((posicao_local_xz.y + deslocamento_grade_regional_3d.y) / tamanho_regiao_3d)
	)


func _origem_local_regiao(chave: Vector2i) -> Vector2:
	return Vector2(
		float(chave.x) * tamanho_regiao_3d - deslocamento_grade_regional_3d.x,
		float(chave.y) * tamanho_regiao_3d - deslocamento_grade_regional_3d.y
	)


func obter_altura_mundo_3d(posicao_local_3d: Vector3) -> float:
	if not is_finite(posicao_local_3d.x) or not is_finite(posicao_local_3d.z):
		return 0.0
	return obter_altura_local_3d(Vector2(posicao_local_3d.x, posicao_local_3d.z))


func _criar_regiao(chave: Vector2i) -> void:
	var no := Node3D.new()
	no.name = "Regiao_%d_%d" % [chave.x, chave.y]
	var origem_regiao := _origem_local_regiao(chave)
	no.position = Vector3(origem_regiao.x, 0.0, origem_regiao.y)
	add_child(no)
	_regioes_carregadas[chave] = no

	var superficie := SurfaceTool.new()
	superficie.begin(Mesh.PRIMITIVE_TRIANGLES)
	var passo := tamanho_regiao_3d / float(subdivisoes)
	# Calcula um halo de uma amostra além das quatro bordas. As alturas
	# externas permitem derivar normais centrais idênticas nos dois lados de
	# cada costura, em vez de gerar normais diferentes por malha isolada.
	var largura_grade := subdivisoes + 1
	var largura_grade_com_halo := largura_grade + 2
	var alturas_com_halo := PackedFloat32Array()
	alturas_com_halo.resize(largura_grade_com_halo * largura_grade_com_halo)
	for z_halo in range(largura_grade_com_halo):
		for x_halo in range(largura_grade_com_halo):
			var x_local_halo := (float(x_halo) - 1.0) * passo
			var z_local_halo := (float(z_halo) - 1.0) * passo
			alturas_com_halo[z_halo * largura_grade_com_halo + x_halo] = _altura(chave, x_local_halo, z_local_halo)

	var alturas := PackedFloat32Array()
	var normais_grade := PackedVector3Array()
	var contextos_grade: Array[Dictionary] = []
	alturas.resize(largura_grade * largura_grade)
	normais_grade.resize(largura_grade * largura_grade)
	contextos_grade.resize(largura_grade * largura_grade)
	for z_grade in range(largura_grade):
		for x_grade in range(largura_grade):
			var x_grade_local := float(x_grade) * passo
			var z_grade_local := float(z_grade) * passo
			var indice_grade := z_grade * largura_grade + x_grade
			var indice_halo := (z_grade + 1) * largura_grade_com_halo + x_grade + 1
			var altura_esquerda := alturas_com_halo[indice_halo - 1]
			var altura_direita := alturas_com_halo[indice_halo + 1]
			var altura_norte := alturas_com_halo[indice_halo - largura_grade_com_halo]
			var altura_sul := alturas_com_halo[indice_halo + largura_grade_com_halo]
			alturas[indice_grade] = alturas_com_halo[indice_halo]
			normais_grade[indice_grade] = Vector3(
				-(altura_direita - altura_esquerda) / (2.0 * passo),
				1.0,
				-(altura_sul - altura_norte) / (2.0 * passo)
			).normalized()
			# A classificação ecológica pertence ao vértice, não ao centro da
			# célula. Isso evita que uma célula inteira herde a cor de um bioma
			# vizinho e reduz os degraus visuais nas transições de habitat.
			contextos_grade[indice_grade] = AMBIENTES.obter_contexto(
				_posicao_mundo(chave, x_grade_local, z_grade_local)
			)
	for z in range(subdivisoes):
		for x in range(subdivisoes):
			var x0 := float(x) * passo
			var x1 := x0 + passo
			var z0 := float(z) * passo
			var z1 := z0 + passo
			var p00 := Vector3(x0, alturas[z * largura_grade + x], z0)
			var p10 := Vector3(x1, alturas[z * largura_grade + x + 1], z0)
			var p01 := Vector3(x0, alturas[(z + 1) * largura_grade + x], z1)
			var p11 := Vector3(x1, alturas[(z + 1) * largura_grade + x + 1], z1)
			# As cores de cada canto usam seu próprio contexto ecológico.
			# A interpolação da malha faz a transição entre habitats atravessar
			# as quadrículas sem blocos inteiros pintados pelo bioma central.
			var cor00 := _cor_bioma(contextos_grade[z * largura_grade + x], _posicao_mundo(chave, x0, z0))
			var cor10 := _cor_bioma(contextos_grade[z * largura_grade + x + 1], _posicao_mundo(chave, x1, z0))
			var cor01 := _cor_bioma(contextos_grade[(z + 1) * largura_grade + x], _posicao_mundo(chave, x0, z1))
			var cor11 := _cor_bioma(contextos_grade[(z + 1) * largura_grade + x + 1], _posicao_mundo(chave, x1, z1))
			var indice00 := z * largura_grade + x
			var indice10 := indice00 + 1
			var indice01 := (z + 1) * largura_grade + x
			var indice11 := indice01 + 1
			_adicionar_triangulo_terreno_colorido(
				superficie, p00, p01, p10, cor00, cor01, cor10,
				normais_grade[indice00], normais_grade[indice01], normais_grade[indice10],
				_uv_solo_regional(chave, p00), _uv_solo_regional(chave, p01), _uv_solo_regional(chave, p10)
			)
			_adicionar_triangulo_terreno_colorido(
				superficie, p10, p01, p11, cor10, cor01, cor11,
				normais_grade[indice10], normais_grade[indice01], normais_grade[indice11],
				_uv_solo_regional(chave, p10), _uv_solo_regional(chave, p01), _uv_solo_regional(chave, p11)
			)
	# O mesmo shader procedural do piloto dá textura ao solo sem substituir
	# as cores ecológicas de cada vértice. UVs globais evitam costuras visuais.
	var material := ShaderMaterial.new()
	material.shader = SHADER_PISO_25D
	superficie.set_material(material)
	var malha := MeshInstance3D.new()
	malha.name = "Superficie"
	malha.mesh = superficie.commit()
	malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(malha)
	_criar_colisao_regiao(no, alturas, passo)
	_criar_superficie_agua_regiao(no, chave)
	_criar_vegetacao_regiao(no, chave)
	_criar_recursos_coletaveis_regiao(no, chave)
	_criar_cidade_aurelia_regiao(no, chave)
	_criar_pontos_interesse_regiao(no, chave)
	_criar_fogueira_clareira_regiao(no, chave)



## A capital usa a mesma coordenada 2D autoritativa do mundo. O conjunto
## visual inteiro fica sob a região que contém o centro da cidade e é liberado
## junto com ela pelo streaming 3x3.
func _indexar_recursos_persistentes() -> void:
	_recursos_por_regiao.clear()
	for registro in SISTEMA_COLETA_RECURSOS.listar_nos():
		if not registro is Dictionary:
			continue
		var mundo := Vector2(float(registro.get("x", 0.0)), float(registro.get("y", 0.0)))
		var local := COORDENADAS.mundo_2d_para_local_3d(mundo, origem_mundo_2d, pixels_por_unidade)
		var chave := _chave_regiao_local(Vector2(local.x, local.z))
		if not _recursos_por_regiao.has(chave):
			_recursos_por_regiao[chave] = []
		_recursos_por_regiao[chave].append(registro.duplicate(true))


func _criar_recursos_coletaveis_regiao(regiao: Node3D, chave: Vector2i) -> void:
	var registros: Array = _recursos_por_regiao.get(chave, [])
	for registro in registros:
		var id := str(registro.get("id", ""))
		if id.is_empty():
			continue
		var mundo := Vector2(float(registro.get("x", 0.0)), float(registro.get("y", 0.0)))
		var local := COORDENADAS.mundo_2d_para_local_3d(mundo, origem_mundo_2d, pixels_por_unidade)
		var origem_regiao := _origem_local_regiao(chave)
		var x_local := local.x - origem_regiao.x
		var z_local := local.z - origem_regiao.y
		var raiz := Node3D.new()
		raiz.name = "Recurso_" + id
		raiz.position = Vector3(x_local, _altura(chave, x_local, z_local), z_local)
		raiz.set_meta("resource_id", id)
		var tipo := str(registro.get("tipo", "erva"))
		var modelo: PackedScene
		var escala := float(registro.get("escalaVisual", 1.0))
		match tipo:
			"madeira":
				modelo = MODELOS_ARVORES[0]
				escala *= 0.72
			"fungo":
				modelo = MODELOS_COGUMELOS[2]
				escala *= 0.62
			_:
				modelo = MODELOS_COBERTURA[4]
				escala *= 0.82
		var visual := modelo.instantiate() as Node3D
		if visual != null:
			visual.scale = Vector3.ONE * escala
			raiz.add_child(visual)
		var area := Area3D.new()
		area.name = "InteracaoColeta"
		area.set_script(RECURSO_INTERAGIVEL_3D)
		area.set("identificador_persistente", id)
		area.set("recurso_id", str(registro.get("itemId", tipo)))
		area.set("quantidade_solicitada", int(registro.get("quantidade", 1)))
		area.set("dados_publicos", {
			"resourceId": str(registro.get("itemId", tipo)),
			"biome": str(registro.get("bioma", "")),
			"ecosystemId": str(registro.get("ecossistemaId", ""))
		})
		raiz.add_child(area)
		regiao.add_child(raiz)
		_aplicar_disponibilidade_recurso(area)


func atualizar_disponibilidade_recursos(perfil: Dictionary) -> void:
	_perfil_jogador_recursos = perfil.duplicate(true)
	_atualizar_disponibilidade_recursos_carregados()


func _atualizar_disponibilidade_recursos_carregados() -> void:
	for entidade in get_tree().get_nodes_in_group("entidades_interagiveis_3d"):
		if not is_instance_valid(entidade) or not entidade is Area3D:
			continue
		if str(entidade.get("tipo_interacao")) == "recurso":
			_aplicar_disponibilidade_recurso(entidade as Area3D)


func _aplicar_disponibilidade_recurso(area: Area3D) -> void:
	if not is_instance_valid(area):
		return
	var id := str(area.get("identificador_persistente"))
	var registro := SISTEMA_COLETA_RECURSOS.obter_no(id)
	if registro.is_empty():
		area.set("interacao_habilitada", false)
		var raiz_invalida := area.get_parent() as Node3D
		if is_instance_valid(raiz_invalida):
			raiz_invalida.visible = false
		return
	var historico: Dictionary = _perfil_jogador_recursos.get("coletaRecursos", {})
	var ultima := int(historico.get(id, 0))
	var respawn := int(registro.get("respawnSegundos", 0))
	var disponivel := ultima <= 0 or int(Time.get_unix_time_from_system()) - ultima >= respawn
	area.set("interacao_habilitada", disponivel)
	var raiz := area.get_parent() as Node3D
	if is_instance_valid(raiz):
		raiz.visible = disponivel


func _criar_cidade_aurelia_regiao(regiao: Node3D, chave: Vector2i) -> void:
	var local_centro := COORDENADAS.mundo_2d_para_local_3d(
		CIDADE_AURELIA.CENTRO_MUNDO_2D,
		origem_mundo_2d,
		pixels_por_unidade
	)
	var chave_cidade := _chave_regiao_local(Vector2(local_centro.x, local_centro.z))
	if chave != chave_cidade:
		return
	var origem_regiao := _origem_local_regiao(chave)
	var x_local := local_centro.x - origem_regiao.x
	var z_local := local_centro.z - origem_regiao.y
	var altura := _altura(chave, x_local, z_local)
	CIDADE_AURELIA.construir(regiao, Vector3(x_local, altura, z_local))



## Instancia somente os pontos de interesse cuja célula regional está carregada.
## A posição vem do catálogo validado em coordenadas 2D autoritativas; o
## construtor recebe a conversão X/Z e a altura determinística do mesmo terreno.
func _criar_fogueira_clareira_regiao(regiao: Node3D, chave: Vector2i) -> void:
	# O descanso inicial já existe no mundo autoritativo 2D. Esta peça 3D
	# espelha a mesma coordenada para que a interação nunca aponte para um
	# acampamento invisível sob a apresentação regional.
	var local := COORDENADAS.mundo_2d_para_local_3d(
		POSICAO_FOGUEIRA_CLAREIRA_2D, origem_mundo_2d, pixels_por_unidade
	)
	var chave_fogueira := _chave_regiao_local(Vector2(local.x, local.z))
	if chave_fogueira != chave:
		return
	var origem_regiao := _origem_local_regiao(chave)
	var x_local := local.x - origem_regiao.x
	var z_local := local.z - origem_regiao.y
	var raiz := Node3D.new()
	raiz.name = "Fogueira_Clareira_Inicial"
	raiz.position = Vector3(x_local, _altura(chave, x_local, z_local), z_local)
	regiao.add_child(raiz)

	var base := MeshInstance3D.new()
	base.name = "Cinzas_e_Pedras"
	var disco := CylinderMesh.new()
	disco.top_radius = 0.82
	disco.bottom_radius = 0.88
	disco.height = 0.09
	disco.radial_segments = 12
	base.mesh = disco
	base.position.y = 0.045
	var material_cinza := StandardMaterial3D.new()
	material_cinza.albedo_color = Color("#655b4b")
	material_cinza.roughness = 1.0
	base.material_override = material_cinza
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(base)

	var material_pedra := StandardMaterial3D.new()
	material_pedra.albedo_color = Color("#8c8270")
	material_pedra.roughness = 0.96
	for indice in range(8):
		var angulo := TAU * float(indice) / 8.0
		var pedra := MeshInstance3D.new()
		pedra.name = "Pedra_Circulo_%02d" % indice
		var malha_pedra := CylinderMesh.new()
		malha_pedra.top_radius = 0.14
		malha_pedra.bottom_radius = 0.18
		malha_pedra.height = 0.2
		malha_pedra.radial_segments = 7
		pedra.mesh = malha_pedra
		pedra.position = Vector3(cos(angulo) * 0.62, 0.12, sin(angulo) * 0.62)
		pedra.material_override = material_pedra
		pedra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(pedra)

	var material_madeira := StandardMaterial3D.new()
	material_madeira.albedo_color = Color("#69452e")
	material_madeira.roughness = 1.0
	for indice in range(2):
		var lenha := MeshInstance3D.new()
		lenha.name = "Lenha_%02d" % indice
		var cilindro_lenha := CylinderMesh.new()
		cilindro_lenha.top_radius = 0.12
		cilindro_lenha.bottom_radius = 0.14
		cilindro_lenha.height = 1.08
		cilindro_lenha.radial_segments = 7
		lenha.mesh = cilindro_lenha
		lenha.position = Vector3(0.0, 0.2, 0.0)
		lenha.rotation = Vector3(PI * 0.5 if indice == 1 else 0.0, 0.0, PI * 0.5 if indice == 0 else 0.0)
		lenha.material_override = material_madeira
		lenha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(lenha)

	var material_chama := StandardMaterial3D.new()
	material_chama.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material_chama.albedo_color = Color("#ed762d")
	material_chama.emission_enabled = true
	material_chama.emission = Color("#ff6420")
	material_chama.emission_energy_multiplier = 1.45
	var chama := MeshInstance3D.new()
	chama.name = "Chama_Externa"
	var cone_chama := CylinderMesh.new()
	cone_chama.top_radius = 0.025
	cone_chama.bottom_radius = 0.29
	cone_chama.height = 0.82
	cone_chama.radial_segments = 6
	chama.mesh = cone_chama
	chama.position = Vector3(0.0, 0.62, 0.0)
	chama.material_override = material_chama
	chama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(chama)

	var material_chama_interna := StandardMaterial3D.new()
	material_chama_interna.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material_chama_interna.albedo_color = Color("#ffd36a")
	material_chama_interna.emission_enabled = true
	material_chama_interna.emission = Color("#ffb94e")
	material_chama_interna.emission_energy_multiplier = 1.2
	var chama_interna := MeshInstance3D.new()
	chama_interna.name = "Chama_Interna"
	var cone_interno := CylinderMesh.new()
	cone_interno.top_radius = 0.015
	cone_interno.bottom_radius = 0.16
	cone_interno.height = 0.55
	cone_interno.radial_segments = 6
	chama_interna.mesh = cone_interno
	chama_interna.position = Vector3(0.0, 0.48, 0.0)
	chama_interna.material_override = material_chama_interna
	chama_interna.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(chama_interna)

	var luz := OmniLight3D.new()
	luz.name = "Luz_Fogueira"
	luz.light_color = Color("#ff9b53")
	luz.light_energy = 0.78
	luz.omni_range = 4.8
	luz.shadow_enabled = false
	luz.position = Vector3(0.0, 1.1, 0.0)
	raiz.add_child(luz)


func _criar_pontos_interesse_regiao(regiao: Node3D, chave: Vector2i) -> void:
	if not _pontos_interesse_validos:
		push_warning("Pontos de interesse não instanciados: conjunto geométrico inválido.")
		return
	for candidato in _pontos_interesse_candidatos:
		var posicao_mundo: Vector2 = candidato.get("posicao", Vector2.ZERO)
		var local := COORDENADAS.mundo_2d_para_local_3d(posicao_mundo, origem_mundo_2d, pixels_por_unidade)
		var chave_poi := _chave_regiao_local(Vector2(local.x, local.z))
		if chave_poi != chave:
			continue
		var origem_regiao := _origem_local_regiao(chave)
		var x_local := local.x - origem_regiao.x
		var z_local := local.z - origem_regiao.y
		var contexto: Dictionary = AMBIENTES.obter_contexto(posicao_mundo)
		if contexto.is_empty() or bool(contexto.get("agua", false)):
			push_warning("Ponto de interesse %s perdeu o contexto terrestre; instância ignorada." % str(candidato.get("id", "")))
			continue
		var posicao_3d := Vector3(x_local, _altura(chave, x_local, z_local), z_local)
		if CONSTRUTOR_POI.construir(regiao, posicao_3d, candidato) == null:
			push_warning("Não foi possível construir o ponto de interesse %s." % str(candidato.get("id", "")))


## Colisão física simplificada, alinhada amostra por amostra à malha visual.
## A camada 2 é reservada ao piso; o controlador 3D pode caminhar sobre o relevo.
func _criar_colisao_regiao(regiao: Node3D, alturas: PackedFloat32Array, passo: float) -> void:
	var largura_mapa := subdivisoes + 1
	if alturas.size() != largura_mapa * largura_mapa or passo <= 0.0:
		push_error("Não foi possível criar a colisão: grade regional de alturas inválida.")
		return
	var dados_colisao := PackedFloat32Array()
	dados_colisao.resize(alturas.size())
	for indice in range(alturas.size()):
		# A escala uniforme do CollisionShape3D converte as alturas para
		# unidades do mundo, tal como no HeightMap do piloto da Clareira.
		dados_colisao[indice] = alturas[indice] / passo
	var forma := HeightMapShape3D.new()
	forma.map_width = largura_mapa
	forma.map_depth = largura_mapa
	forma.map_data = dados_colisao
	var colisao := CollisionShape3D.new()
	colisao.name = "FormaTerrenoRegional"
	colisao.position = Vector3(tamanho_regiao_3d * 0.5, 0.0, tamanho_regiao_3d * 0.5)
	colisao.scale = Vector3.ONE * passo
	colisao.shape = forma
	var corpo := StaticBody3D.new()
	corpo.name = "ColisaoTerreno25D"
	corpo.collision_layer = 2
	corpo.collision_mask = 0
	corpo.add_child(colisao)
	regiao.add_child(corpo)


## A água é construída a partir da mesma classificação ecológica usada pelo
## servidor. A amostragem é ancorada à região, portanto as bordas vizinhas
## compartilham a mesma malha lógica e não dependem da posição da câmera.
## A grade de 5 px por célula preserva rios estreitos (11,5 px no mapa) sem
## depender de um único ponto central por quadrícula.
func contexto_permite_superficie_agua(contexto: Dictionary) -> bool:
	return not contexto.is_empty() and bool(contexto.get("agua", false)) and str(contexto.get("terreno", "")) == "aquatico"


func _criar_superficie_agua_regiao(regiao: Node3D, chave: Vector2i) -> void:
	# Primeiro faz uma triagem barata. Regiões terrestres comuns não precisam
	# executar milhares de consultas ecológicas para descobrir que não têm água.
	var amostras_triagem := 12
	var passo_triagem := tamanho_regiao_3d / float(amostras_triagem)
	var encontrou_agua := false
	for z in range(amostras_triagem):
		for x in range(amostras_triagem):
			var ponto := _posicao_mundo(
				chave,
				(float(x) + 0.5) * passo_triagem,
				(float(z) + 0.5) * passo_triagem
			)
			if contexto_permite_superficie_agua(AMBIENTES.obter_contexto(ponto)):
				encontrou_agua = true
				break
		if encontrou_agua:
			break

	# Rios estreitos podem escapar da triagem; os corredores conhecidos sempre
	# recebem a malha fina mesmo quando nenhum ponto da triagem caiu no rio.
	# Uma faixa de água pode cruzar apenas a borda da região e ficar fora dos
	# centros da grade. Amostrar também o perímetro impede que a malha termine
	# em um corte reto na emenda entre duas regiões vizinhas.
	if not encontrou_agua:
		for indice_borda in range(amostras_triagem + 1):
			var deslocamento := float(indice_borda) * passo_triagem
			var pontos_borda := [
				Vector2(deslocamento, 0.0),
				Vector2(deslocamento, tamanho_regiao_3d),
				Vector2(0.0, deslocamento),
				Vector2(tamanho_regiao_3d, deslocamento)
			]
			for ponto_borda in pontos_borda:
				if contexto_permite_superficie_agua(
					AMBIENTES.obter_contexto(_posicao_mundo(chave, ponto_borda.x, ponto_borda.y))
				):
					encontrou_agua = true
					break
			if encontrou_agua:
				break
	if not encontrou_agua and not _regiao_cruza_corredor_agua(chave):
		return

	const AMOSTRAS_POR_EIXO := 96
	const ALTURA_AGUA := 0.42
	var passo := tamanho_regiao_3d / float(AMOSTRAS_POR_EIXO)
	var largura_grade := AMOSTRAS_POR_EIXO + 1
	var agua_nos_vertices := PackedByteArray()
	var contextos_vertices: Array[Dictionary] = []
	agua_nos_vertices.resize(largura_grade * largura_grade)
	contextos_vertices.resize(largura_grade * largura_grade)

	# Amostrar os vértices, em vez de decidir a célula inteira pelo centro,
	# permite recortar a margem sem aumentar a resolução espacial da malha.
	for z in range(largura_grade):
		for x in range(largura_grade):
			var ponto_mundo := _posicao_mundo(chave, float(x) * passo, float(z) * passo)
			var contexto: Dictionary = AMBIENTES.obter_contexto(ponto_mundo)
			var indice := z * largura_grade + x
			contextos_vertices[indice] = contexto
			agua_nos_vertices[indice] = 1 if contexto_permite_superficie_agua(contexto) else 0

	var agua := SurfaceTool.new()
	agua.begin(Mesh.PRIMITIVE_TRIANGLES)
	var celulas_agua := 0
	for z in range(AMOSTRAS_POR_EIXO):
		for x in range(AMOSTRAS_POR_EIXO):
			var x0 := float(x) * passo
			var x1 := x0 + passo
			var z0 := float(z) * passo
			var z1 := z0 + passo
			var indices := [
				z * largura_grade + x,
				z * largura_grade + x + 1,
				(z + 1) * largura_grade + x + 1,
				(z + 1) * largura_grade + x
			]
			var pontos := [
				Vector3(x0, ALTURA_AGUA, z0),
				Vector3(x1, ALTURA_AGUA, z0),
				Vector3(x1, ALTURA_AGUA, z1),
				Vector3(x0, ALTURA_AGUA, z1)
			]
			var flags := [
				agua_nos_vertices[indices[0]] == 1,
				agua_nos_vertices[indices[1]] == 1,
				agua_nos_vertices[indices[2]] == 1,
				agua_nos_vertices[indices[3]] == 1
			]
			if not flags[0] and not flags[1] and not flags[2] and not flags[3]:
				continue

			var poligono: Array[Vector3] = []
			var cores_poligono: Array[Color] = []
			for canto in range(4):
				var proximo := (canto + 1) % 4
				var atual_tem_agua: bool = flags[canto]
				var proximo_tem_agua: bool = flags[proximo]
				if atual_tem_agua:
					poligono.append(pontos[canto])
					cores_poligono.append(_cor_superficie_agua(contextos_vertices[indices[canto]]))
				if atual_tem_agua != proximo_tem_agua:
					poligono.append(_ponto_fronteira_agua(
						chave, pontos[canto], pontos[proximo], atual_tem_agua
					))
					var indice_canto_molhado: int = int(indices[canto]) if atual_tem_agua else int(indices[proximo])
					cores_poligono.append(_cor_superficie_agua(contextos_vertices[indice_canto_molhado]))
			if poligono.size() < 3:
				continue

			# Casos diagonais alternados são duas manchas independentes. Um
			# leque único conectaria água através da diagonal terrestre e poderia
			# preencher um triângulo de terra. Mantemos cada canto molhado isolado.
			var triangulos_diagonais := _triangulos_manchas_diagonais(poligono, flags)
			if not triangulos_diagonais.is_empty():
				for indice_vertice in range(0, triangulos_diagonais.size(), 3):
					var indice_a := poligono.find(triangulos_diagonais[indice_vertice])
					var indice_b := poligono.find(triangulos_diagonais[indice_vertice + 1])
					var indice_c := poligono.find(triangulos_diagonais[indice_vertice + 2])
					_adicionar_triangulo_colorido(
						agua,
						triangulos_diagonais[indice_vertice],
						triangulos_diagonais[indice_vertice + 1],
						triangulos_diagonais[indice_vertice + 2],
						cores_poligono[indice_a],
						cores_poligono[indice_b],
						cores_poligono[indice_c]
					)
			else:
				for indice_triangulo in range(1, poligono.size() - 1):
					_adicionar_triangulo_colorido(
						agua, poligono[0], poligono[indice_triangulo + 1],
						poligono[indice_triangulo],
						cores_poligono[0], cores_poligono[indice_triangulo + 1],
						cores_poligono[indice_triangulo]
					)
			celulas_agua += 1

	if celulas_agua == 0:
		return
	agua.generate_normals()
	var shader_agua: Shader = preload("res://shaders/agua_regional_25d.gdshader")
	var material_agua := ShaderMaterial.new()
	material_agua.shader = shader_agua
	# A cor ecológica vem dos vértices; a ondulação é sutil para não deformar
	# as margens nem competir com a leitura do terreno no celular.
	material_agua.set_shader_parameter("intensidade_ondas", 0.012)
	material_agua.set_shader_parameter("velocidade_ondas", 0.72)
	material_agua.set_shader_parameter("escala_ondas", 0.58)
	agua.set_material(material_agua)
	var malha_agua := MeshInstance3D.new()
	malha_agua.name = "AguaRegional"
	malha_agua.mesh = agua.commit()
	malha_agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	regiao.add_child(malha_agua)


## Retorna os dois triângulos independentes dos padrões diagonais.
## A ordem dos vértices é sempre anti-horária vista de cima (normal +Y).
## Um array vazio indica que a célula deve usar a triangulação poligonal comum.
func _triangulos_manchas_diagonais(poligono: Array[Vector3], flags: Array) -> Array[Vector3]:
	if poligono.size() != 6 or flags.size() != 4:
		return []
	if flags[0] and flags[2] and not flags[1] and not flags[3]:
		return [
			poligono[0], poligono[5], poligono[1],
			poligono[3], poligono[2], poligono[4]
		]
	if flags[1] and flags[3] and not flags[0] and not flags[2]:
		return [
			poligono[1], poligono[0], poligono[2],
			poligono[4], poligono[3], poligono[5]
		]
	return []


func _cor_superficie_agua(contexto: Dictionary) -> Color:
	match str(contexto.get("habitat", "")):
		"mar_aberto":
			return Color("#245d83")
		"agua_doce":
			return Color("#438fa0")
		"rio":
			return Color("#4c9aaa")
		"agua_pantanosa":
			return Color("#315e5d")
		_:
			return Color("#397f9b")


func _ponto_fronteira_agua(
	chave: Vector2i,
	inicio: Vector3,
	fim: Vector3,
	inicio_tem_agua: bool
) -> Vector3:
	# Refinamento binário somente nas arestas que cruzam a margem. Quatro
	# consultas localizadas dão precisão subpixel sem quadruplicar a grade.
	var baixo := inicio
	var alto := fim
	for iteracao in range(4):
		var meio := (baixo + alto) * 0.5
		var contexto := AMBIENTES.obter_contexto(
			_posicao_mundo(chave, meio.x, meio.z)
		)
		var meio_tem_agua := contexto_permite_superficie_agua(contexto)
		if meio_tem_agua == inicio_tem_agua:
			baixo = meio
		else:
			alto = meio
	return (baixo + alto) * 0.5


func _regiao_cruza_corredor_agua(chave: Vector2i) -> bool:
	# Coordenadas legadas: a ponte do mapa 2.5D aplica deslocamento vertical
	# de +400 px, por isso removemos esse deslocamento antes do teste.
	var origem := _posicao_mundo(chave, 0.0, 0.0) - Vector2(0.0, 400.0)
	var limites := Rect2(origem, Vector2(tamanho_regiao_3d * pixels_por_unidade, tamanho_regiao_3d * pixels_por_unidade))
	var corredores: Array[Rect2] = [
		Rect2(Vector2(1370.0, 260.0), Vector2(320.0, 320.0)), # Lago de Aurélia
		Rect2(Vector2(1090.0, 670.0), Vector2(440.0, 1010.0)), # Rio principal
		Rect2(Vector2(1820.0, 1000.0), Vector2(300.0, 400.0)) # Lagoas do pântano
	]
	for corredor: Rect2 in corredores:
		if limites.intersects(corredor):
			return true
	return false

func _adicionar_triangulo(superficie: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, cor: Color) -> void:
	_adicionar_triangulo_colorido(superficie, a, b, c, cor, cor, cor)


func _adicionar_triangulo_terreno_colorido(
	superficie: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	cor_a: Color,
	cor_b: Color,
	cor_c: Color,
	normal_a: Vector3,
	normal_b: Vector3,
	normal_c: Vector3,
	uv_a: Vector2,
	uv_b: Vector2,
	uv_c: Vector2
) -> void:
	superficie.set_normal(normal_a)
	superficie.set_color(cor_a)
	superficie.set_uv(uv_a)
	superficie.add_vertex(a)
	superficie.set_normal(normal_b)
	superficie.set_color(cor_b)
	superficie.set_uv(uv_b)
	superficie.add_vertex(b)
	superficie.set_normal(normal_c)
	superficie.set_color(cor_c)
	superficie.set_uv(uv_c)
	superficie.add_vertex(c)


func _uv_solo_regional(chave: Vector2i, ponto_local: Vector3) -> Vector2:
	var origem_regiao := _origem_local_regiao(chave)
	return Vector2(
		(origem_regiao.x + ponto_local.x) / 60.0,
		(origem_regiao.y + ponto_local.z) / 60.0
	)


func _adicionar_triangulo_colorido(
	superficie: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	cor_a: Color,
	cor_b: Color,
	cor_c: Color,
	uv_a: Vector2 = Vector2.ZERO,
	uv_b: Vector2 = Vector2.ZERO,
	uv_c: Vector2 = Vector2.ZERO
) -> void:
	superficie.set_color(cor_a)
	superficie.set_uv(uv_a)
	superficie.add_vertex(a)
	superficie.set_color(cor_b)
	superficie.set_uv(uv_b)
	superficie.add_vertex(b)
	superficie.set_color(cor_c)
	superficie.set_uv(uv_c)
	superficie.add_vertex(c)


func _posicao_mundo(chave: Vector2i, x_local: float, z_local: float) -> Vector2:
	var origem_regiao := _origem_local_regiao(chave)
	var local_x := origem_regiao.x + x_local
	var local_z := origem_regiao.y + z_local
	return origem_mundo_2d + Vector2(local_x, local_z) * pixels_por_unidade


func _altura(chave: Vector2i, x_local: float, z_local: float) -> float:
	var mundo := _posicao_mundo(chave, x_local, z_local)
	var contexto := AMBIENTES.obter_contexto(mundo)
	var ruido := _ruido.get_noise_2d(mundo.x, mundo.y)
	return calcular_altura_por_contexto(contexto, ruido, mundo)

## Consulta a altura do terreno usando coordenadas locais do mundo 3D.
## Pode ser chamada pela ponte de atores mesmo em regiões recém-carregadas:
## o relevo é determinístico e não depende de a malha já existir.
func obter_altura_local_3d(posicao_local: Vector2) -> float:
	if not is_finite(posicao_local.x) or not is_finite(posicao_local.y):
		return 0.0
	var chave := _chave_regiao_local(posicao_local)
	var origem_regiao := _origem_local_regiao(chave)
	var local_x := posicao_local.x - origem_regiao.x
	var local_z := posicao_local.y - origem_regiao.y
	return _altura(chave, local_x, local_z)


## Perfil de relevo visual derivado do bioma autoritativo. A água fica abaixo
## do plano superficial; montanhas ganham amplitude, enquanto cidades e
## clareiras permanecem caminháveis e relativamente suaves.
func calcular_altura_por_contexto(contexto: Dictionary, ruido: float, mundo: Vector2 = Vector2.ZERO) -> float:
	if contexto.is_empty():
		return ruido * 0.16
	var ecossistema := str(contexto.get("ecossistemaId", ""))
	var terreno := str(contexto.get("terreno", ""))
	var habitat := str(contexto.get("habitat", ""))
	var e_agua := terreno == "aquatico" or bool(contexto.get("agua", false))
	var peso_lagoa_pantano := AMBIENTES.peso_agua_pantano(mundo) if ecossistema == "sombras" else 0.0
	var altura_perfil: float
	if e_agua:
		altura_perfil = -0.24 + ruido * 0.075
	else:
		match ecossistema:
			"montanhas_gelidas":
				altura_perfil = 0.48 + absf(ruido) * 0.92 + ruido * 0.28
			"deserto_ancestral":
				altura_perfil = 0.10 + ruido * 0.22
			"floresta_arcana":
				altura_perfil = 0.06 + ruido * 0.30
			"sombras":
				altura_perfil = -0.02 + ruido * (0.20 if habitat == "lama" else 0.26)
			"imperio":
				altura_perfil = ruido * 0.09
			"mar_eternal":
				altura_perfil = -0.24 + ruido * 0.075
			"central":
				altura_perfil = ruido * 0.18
			_:
				altura_perfil = ruido * 0.16

	# A borda ecológica da lagoa continua discreta para encontros e navegação,
	# mas o perfil físico mistura lama e água numa faixa contínua de margem.
	if ecossistema == "sombras" and peso_lagoa_pantano > 0.0:
		var altura_lama := -0.02 + ruido * 0.20
		var altura_agua_pantano := -0.24 + ruido * 0.075
		return lerpf(altura_lama, altura_agua_pantano, peso_lagoa_pantano)
	# Lagos, rios e pantanos preservam seus perfis. Somente o oceano aberto
	# e o terreno continental junto ao litoral entram na transicao costeira.
	if e_agua and habitat != "mar_aberto" and ecossistema != "mar_eternal":
		return altura_perfil
	# A costa é medida em pixels do mapa 2D (10 px por unidade 3D).
	# Uma faixa de 80 px em cada lado distribui a mudança por vários vértices
	# da malha, evitando uma quebra de normal na primeira amostra continental.
	var distancia_costa := GEOMETRIA.distancia_assinada_a_costa(mundo)
	if not is_finite(distancia_costa) or absf(distancia_costa) >= 80.0:
		return altura_perfil
	var peso_terra := smoothstep(-80.0, 80.0, distancia_costa)
	var altura_mar := -0.24 + ruido * 0.075
	var altura_terra := ruido * 0.18 if e_agua else altura_perfil
	return lerpf(altura_mar, altura_terra, peso_terra)


func _cor_bioma(contexto: Dictionary, mundo: Vector2) -> Color:
	if contexto.is_empty():
		return Color("#263f49")
	var ecossistema := str(contexto.get("ecossistemaId", ""))
	var habitat := str(contexto.get("habitat", ""))
	var zona_visual := str(contexto.get("zonaVisual", ""))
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
	match zona_visual:
		"campos_costeiros":
			base = Color("#78845a")
		"clareiras_ocidentais":
			base = Color("#687d4c")
		"bosques_altos":
			base = Color("#526c43")
		"colinas_do_istmo":
			base = Color("#7b8050")
		"campos_imperiais":
			base = Color("#89845f")
		"vale_imperial":
			base = Color("#718b60")
		"vale_ribeirinho":
			base = Color("#66836a")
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


## A composição usa a coordenada global da região como semente: atravessar e
## recarregar a mesma área reproduz exatamente a distribuição visual.
func gerar_pontos_candidatos(chave: Vector2i, quantidade: int) -> Array[Vector2]:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(chave.x * 73856093) ^ int(chave.y * 19349663) ^ 25072026
	var pontos: Array[Vector2] = []
	for _i in range(maxi(quantidade, 0)):
		pontos.append(Vector2(
			rng.randf_range(1.2, tamanho_regiao_3d - 1.2),
			rng.randf_range(1.2, tamanho_regiao_3d - 1.2)
		))
	return pontos


func contexto_permite_vegetacao(contexto: Dictionary) -> bool:
	if contexto.is_empty() or bool(contexto.get("agua", false)):
		return false
	var terreno := str(contexto.get("terreno", ""))
	var habitat := str(contexto.get("habitat", ""))
	return terreno == "terrestre" and habitat != "urbano"


## Cobertura verde é uma escolha do bioma, não um preenchimento universal.
## Deserto e montanhas recebem rochas próprias e não devem ganhar samambaias
## ou gramados genéricos só porque sobrou um ponto aleatório.
## Mantém um corredor visual livre ao redor de Aurélia. Árvores altas
## continuam densas nos biomas, mas não devem encobrir praça, portão e fachadas.
func cidade_permite_vegetacao_natural(posicao_mundo: Vector2) -> bool:
	# O raio visual é maior que o limite ecológico urbano: a copa de árvores
	# periféricas não pode invadir a leitura das muralhas e fachadas na câmera elevada.
	return posicao_mundo.distance_to(CIDADE_AURELIA.CENTRO_MUNDO_2D) > 520.0


func contexto_permite_cobertura_verde(contexto: Dictionary) -> bool:
	if not contexto_permite_vegetacao(contexto):
		return false
	var ecossistema := str(contexto.get("ecossistemaId", ""))
	return ecossistema in ["floresta_arcana", "central", "sombras"]

## Orçamento de composição por bioma. A floresta recebe densidade suficiente
## para ler como mata contínua, enquanto a clareira e o entorno urbano mantêm
## áreas abertas para circulação e leitura dos marcos.
func obter_perfil_vegetacao_visual(contexto: Dictionary) -> Dictionary:
	if not contexto_permite_vegetacao(contexto):
		return {"arvores": 0, "arbustos": 0, "cobertura": 0, "cogumelos": 0}
	var ecossistema := str(contexto.get("ecossistemaId", ""))
	var densidade := clampf(float(contexto.get("densidadeVegetacaoVisual", 0.22)), 0.0, 1.0)
	if ecossistema == "floresta_arcana":
		return {
			"arvores": 10 + roundi(densidade * 10.0),
			"arbustos": 7 + roundi(densidade * 8.0),
			"cobertura": 16 + roundi(densidade * 12.0),
			"cogumelos": 4 + roundi(densidade * 3.0)
		}
	if ecossistema == "central":
		return {
			"arvores": 2 + roundi(densidade * 6.0),
			"arbustos": 2 + roundi(densidade * 4.0),
			"cobertura": 6 + roundi(densidade * 8.0),
			"cogumelos": 0
		}
	if ecossistema == "sombras":
		return {"arvores": 3, "arbustos": 4, "cobertura": 8, "cogumelos": 2}
	return {"arvores": 0, "arbustos": 0, "cobertura": 0, "cogumelos": 0}


func _criar_vegetacao_regiao(regiao: Node3D, chave: Vector2i) -> void:
	# Uma região visual pode cruzar fronteiras ecológicas ou ter o centro sobre
	# água. A composição precisa ser decidida ponto a ponto, nunca pelo centro.
	var pontos := gerar_pontos_candidatos(chave, 72)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(chave.x * 83492791) ^ int(chave.y * 297121507) ^ 20261206
	var arvores := 0
	var arbustos := 0
	var cobertura := 0
	var pedras := 0
	var cogumelos := 0
	# Mantém copas e volumes arbustivos separados dentro da região. A
	# distribuição continua irregular e determinística, mas evita que vários
	# modelos grandes disputem o mesmo espaço visual e escondam o relevo.
	var posicoes_arvores: Array[Vector2] = []
	var posicoes_arbustos: Array[Vector2] = []
	# Contextos dos candidatos do halo são amostrados uma vez por região,
	# evitando repetir centenas de consultas ecológicas para cada árvore.
	var candidatos_arvores_vizinhas := _obter_candidatos_arvores_vizinhas(chave)

	for ponto in pontos:
		var mundo := _posicao_mundo(chave, ponto.x, ponto.y)
		var contexto := AMBIENTES.obter_contexto(mundo)
		if not contexto_permite_vegetacao(contexto):
			continue
		var ecossistema := str(contexto.get("ecossistemaId", ""))
		var habitat := str(contexto.get("habitat", ""))
		var perfil_visual := obter_perfil_vegetacao_visual(contexto)
		var limite_arvores := int(perfil_visual.get("arvores", 2))
		if ecossistema.is_empty():
			continue
		# Máscara de manchas: a mata cresce em bolsões irregulares, não em
		# distribuição uniforme. A semente usa coordenadas mundiais para que
		# a composição permaneça idêntica ao descarregar e recarregar regiões.
		var mascara_mata := _ruido.get_noise_2d(mundo.x + 711.0, mundo.y - 391.0)
		if ecossistema == "floresta_arcana" and mascara_mata < -0.42:
			continue
		var sorte := rng.randf()
		# A elegibilidade da árvore usa a mesma prioridade espacial no spawn e
		# no halo vizinho. Assim, uma candidata que não nasceria nunca bloqueia
		# outra região durante a arbitragem de copas.
		var chance_arvore := _chance_arvore_candidata(contexto, mundo)
		var elegivel_arvore := arvore_candidata_elegivel(
			_origem_local_regiao(chave) + ponto,
			chance_arvore
		)
		var modelo: PackedScene
		if ecossistema == "floresta_arcana" and arvores < limite_arvores and elegivel_arvore and respeita_espacamento_visual(ponto, posicoes_arvores, 5.6) and respeita_espacamento_visual_regional(chave, ponto, 5.6, candidatos_arvores_vizinhas):
			modelo = MODELOS_ARVORES[rng.randi_range(0, MODELOS_ARVORES.size() - 1)]
			_instanciar_detalhe(regiao, modelo, ponto, chave, rng.randf_range(0.78, 1.18), rng.randf_range(0.0, TAU), "arvore")
			posicoes_arvores.append(ponto)
			arvores += 1
		elif ecossistema == "central" and arvores < limite_arvores and cidade_permite_vegetacao_natural(mundo) and elegivel_arvore and respeita_espacamento_visual(ponto, posicoes_arvores, 5.0) and respeita_espacamento_visual_regional(chave, ponto, 5.0, candidatos_arvores_vizinhas):
			modelo = MODELOS_ARVORES[rng.randi_range(0, 4)]
			_instanciar_detalhe(regiao, modelo, ponto, chave, rng.randf_range(0.72, 0.96), rng.randf_range(0.0, TAU), "arvore")
			posicoes_arvores.append(ponto)
			arvores += 1
		elif ecossistema == "sombras" and habitat == "lama" and arvores < 3 and cidade_permite_vegetacao_natural(mundo) and elegivel_arvore and respeita_espacamento_visual(ponto, posicoes_arvores, 5.0) and respeita_espacamento_visual_regional(chave, ponto, 5.0, candidatos_arvores_vizinhas):
			modelo = MODELOS_ARVORES[rng.randi_range(0, 4)]
			_instanciar_detalhe(regiao, modelo, ponto, chave, rng.randf_range(0.68, 0.9), rng.randf_range(0.0, TAU), "arvore")
			posicoes_arvores.append(ponto)
			arvores += 1
		elif ecossistema == "floresta_arcana" and arbustos < int(perfil_visual.get("arbustos", 5)) and cidade_permite_vegetacao_natural(mundo) and sorte < 0.60 and respeita_espacamento_visual(ponto, posicoes_arbustos, 3.0):
			modelo = MODELOS_ARBUSTOS[rng.randi_range(0, MODELOS_ARBUSTOS.size() - 1)]
			_instanciar_detalhe(regiao, modelo, ponto, chave, rng.randf_range(0.55, 0.9), rng.randf_range(0.0, TAU), "arbusto")
			posicoes_arbustos.append(ponto)
			arbustos += 1
		elif ecossistema == "deserto_ancestral" and pedras < 8 and sorte < 0.72:
			modelo = MODELOS_PEDRAS[rng.randi_range(0, MODELOS_PEDRAS.size() - 1)]
			_instanciar_detalhe(regiao, modelo, ponto, chave, rng.randf_range(0.45, 1.05), rng.randf_range(0.0, TAU), "pedra")
			pedras += 1
		elif ecossistema == "montanhas_gelidas" and pedras < 7 and sorte < 0.62:
			modelo = MODELOS_PEDRAS[rng.randi_range(1, MODELOS_PEDRAS.size() - 1)]
			_instanciar_detalhe(regiao, modelo, ponto, chave, rng.randf_range(0.55, 1.2), rng.randf_range(0.0, TAU), "pedra")
			pedras += 1
		elif contexto_permite_cobertura_verde(contexto) and cobertura < int(perfil_visual.get("cobertura", 12)) and cidade_permite_vegetacao_natural(mundo) and sorte < (0.92 if ecossistema == "floresta_arcana" else 0.16 + float(contexto.get("densidadeVegetacaoVisual", 0.22)) * 0.42):
			modelo = MODELOS_COBERTURA[rng.randi_range(0, MODELOS_COBERTURA.size() - 1)]
			_instanciar_detalhe(regiao, modelo, ponto, chave, rng.randf_range(0.42, 0.72), rng.randf_range(0.0, TAU), "cobertura_verde")
			cobertura += 1
		elif ecossistema == "floresta_arcana" and cogumelos < int(perfil_visual.get("cogumelos", 3)) and cidade_permite_vegetacao_natural(mundo) and sorte > 0.92:
			modelo = MODELOS_COGUMELOS[rng.randi_range(0, MODELOS_COGUMELOS.size() - 1)]
			_instanciar_detalhe(regiao, modelo, ponto, chave, rng.randf_range(0.38, 0.62), rng.randf_range(0.0, TAU), "fungo")
			cogumelos += 1


## A arbitragem entre regiões usa coordenadas mundiais e prioridade estável.
## Cada candidato consulta o halo das oito regiões vizinhas; assim, o resultado
## não depende da ordem em que o streaming instancia ou libera as regiões.
func _obter_candidatos_arvores_vizinhas(chave: Vector2i) -> Array[Dictionary]:
	var candidatos: Array[Dictionary] = []
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var chave_vizinha := chave + Vector2i(dx, dz)
			for ponto in gerar_pontos_candidatos(chave_vizinha, 72):
				var mundo_local := _origem_local_regiao(chave_vizinha) + ponto
				var mundo_autoritativo := _posicao_mundo(chave_vizinha, ponto.x, ponto.y)
				var contexto := AMBIENTES.obter_contexto(mundo_autoritativo)
				var chance := _chance_arvore_candidata(contexto, mundo_autoritativo)
				if not arvore_candidata_elegivel(mundo_local, chance):
					continue
				candidatos.append({
					"posicao": mundo_local,
					"prioridade": obter_prioridade_arvore_global(mundo_local),
					"chance": chance
				})
	return candidatos


## Usa a prioridade mundial como sorteio determinístico da própria árvore.
## A mesma função é chamada pelo spawn e pelo halo de regiões vizinhas.
func arvore_candidata_elegivel(posicao_mundo_local: Vector2, chance: float) -> bool:
	if chance <= 0.0:
		return false
	return obter_prioridade_arvore_global(posicao_mundo_local) < clampf(chance, 0.0, 1.0)


func respeita_espacamento_visual_regional(chave: Vector2i, ponto: Vector2, distancia_minima: float, candidatos: Array[Dictionary]) -> bool:
	var mundo_local := _origem_local_regiao(chave) + ponto
	var prioridade_propria := obter_prioridade_arvore_global(mundo_local)
	var distancia_quadrada := distancia_minima * distancia_minima
	for candidato in candidatos:
		var posicao: Vector2 = candidato.get("posicao", Vector2.ZERO)
		if mundo_local.distance_squared_to(posicao) >= distancia_quadrada:
			continue
		if mundo_local.distance_squared_to(posicao) < 0.0001:
			continue
		var prioridade := float(candidato.get("prioridade", 1.0))
		var chance := float(candidato.get("chance", 0.0))
		if arvore_candidata_elegivel(posicao, chance) and prioridade < prioridade_propria:
			return false
	return true

func _chance_arvore_candidata(contexto: Dictionary, posicao_mundo: Vector2) -> float:
	if not contexto_permite_vegetacao(contexto) or not cidade_permite_vegetacao_natural(posicao_mundo):
		return 0.0
	var ecossistema := str(contexto.get("ecossistemaId", ""))
	match ecossistema:
		"floresta_arcana":
			if _ruido.get_noise_2d(posicao_mundo.x + 711.0, posicao_mundo.y - 391.0) < -0.42:
				return 0.0
			return 0.40
		"central":
			return 0.06 + float(contexto.get("densidadeVegetacaoVisual", 0.22)) * 0.18
		"sombras":
			return 0.17 if str(contexto.get("habitat", "")) == "lama" else 0.0
	return 0.0


## Hash espacial em centésimos de unidade: independente de RNG compartilhado,
## da ordem de geração e da região que primeiro entrou na janela de streaming.
func obter_prioridade_arvore_global(posicao_mundo_local: Vector2) -> float:
	var chave_estavel := "%d:%d:arvore-25d" % [roundi(posicao_mundo_local.x * 100.0), roundi(posicao_mundo_local.y * 100.0)]
	return float(posmod(hash(chave_estavel), 2147483647)) / 2147483647.0


## Evita sobreposição excessiva de elementos grandes sem impor linhas ou
## padrões artificiais à vegetação. A ordem e os candidatos são determinísticos
## por região, então o resultado não muda ao descarregar e recarregar o terreno.
func respeita_espacamento_visual(ponto: Vector2, existentes: Array[Vector2], distancia_minima: float) -> bool:
	var distancia_minima_quadrada := distancia_minima * distancia_minima
	for existente in existentes:
		if ponto.distance_squared_to(existente) < distancia_minima_quadrada:
			return false
	return true


func _instanciar_detalhe(regiao: Node3D, cena: PackedScene, ponto: Vector2, chave: Vector2i, escala: float, rotacao: float, categoria_visual: String = "detalhe") -> void:
	if cena == null:
		return
	var instancia := cena.instantiate() as Node3D
	if instancia == null:
		return
	var posicao := Vector3(ponto.x, _altura(chave, ponto.x, ponto.y), ponto.y)
	var intensidade_vento := _intensidade_vento_categoria(categoria_visual)
	if intensidade_vento > 0.0:
		# Pivô na base para que a vegetação incline a partir do solo, em vez de
		# orbitar o centro do modelo. A amplitude varia conforme o tipo de planta.
		var raiz := Node3D.new()
		raiz.position = posicao
		raiz.rotation.y = rotacao
		raiz.scale = Vector3.ONE * escala
		var pivo := Node3D.new()
		pivo.name = "Pivo_Vento"
		pivo.add_child(instancia)
		raiz.add_child(pivo)
		_vegetacao_vento.append({
			"pivo": pivo,
			"x": posicao.x + _origem_local_regiao(chave).x,
			"z": posicao.z + _origem_local_regiao(chave).y,
			"intensidade": intensidade_vento,
			"fase": float(posmod(int(posicao.x * 37.0 + posicao.z * 71.0), 997)) * 0.013
		})
		regiao.add_child(raiz)
	else:
		instancia.position = posicao
		instancia.rotation.y = rotacao
		instancia.scale = Vector3.ONE * escala
		regiao.add_child(instancia)
	instancia.add_to_group("vegetacao_25d")
	if categoria_visual == "cobertura_verde":
		instancia.add_to_group("cobertura_verde_25d")
	elif categoria_visual == "pedra":
		instancia.add_to_group("pedra_25d")
	_desativar_sombras(instancia)


func _intensidade_vento_categoria(categoria_visual: String) -> float:
	match categoria_visual:
		"arvore":
			return 0.009
		"arbusto":
			return 0.016
		"cobertura_verde":
			return 0.038
		"fungo", "pedra":
			return 0.0
		_:
			return 0.0


func _desativar_sombras(no: Node) -> void:
	for filho in no.get_children():
		if filho is GeometryInstance3D:
			(filho as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_desativar_sombras(filho)
