extends Node3D
## Palco 3D de criaturas para o combate. Só apresenta modelos locais aprovados;
## turnos, vida, dano e alvos continuam sob autoridade do servidor.

const RAIO_ARENA := 5.5
const ALTURA_CAMERA_MINIMA := 3.2
const DISTANCIA_CAMERA_MINIMA := 8.5
const CATALOGO_FAMILIAS = preload("res://scripts/catalogo_familias_criaturas_25d.gd")

var camera: Camera3D
var luz_principal: DirectionalLight3D
var atores: Dictionary = {}
var dados_atores: Dictionary = {}
var alvo_em_foco := ""
var distancia_camera_atual := DISTANCIA_CAMERA_MINIMA
var altura_maxima_atual := 1.8
var quantidade_modelos := 0


func _ready() -> void:
	_criar_arena()
	_criar_camera()


func _criar_arena() -> void:
	var piso := MeshInstance3D.new()
	piso.name = "PisoArena"
	var disco := CylinderMesh.new()
	disco.top_radius = RAIO_ARENA
	disco.bottom_radius = RAIO_ARENA
	disco.height = 0.12
	piso.mesh = disco
	piso.position.y = -0.08
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#202b32")
	material.roughness = 0.94
	piso.material_override = material
	add_child(piso)

	var aro := MeshInstance3D.new()
	aro.name = "AroArena"
	var torus := TorusMesh.new()
	torus.inner_radius = RAIO_ARENA - 0.055
	torus.outer_radius = RAIO_ARENA
	aro.mesh = torus
	aro.position.y = 0.005
	var ouro := StandardMaterial3D.new()
	ouro.albedo_color = Color("#987b4c")
	ouro.metallic = 0.52
	ouro.roughness = 0.48
	aro.material_override = ouro
	add_child(aro)

	var ambiente := WorldEnvironment.new()
	var ambiente_dados := Environment.new()
	ambiente_dados.background_mode = Environment.BG_COLOR
	ambiente_dados.background_color = Color(0.035, 0.055, 0.07, 0.0)
	ambiente_dados.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente_dados.ambient_light_color = Color("#a9bbca")
	ambiente_dados.ambient_light_energy = 0.72
	ambiente.environment = ambiente_dados
	add_child(ambiente)

	luz_principal = DirectionalLight3D.new()
	luz_principal.rotation_degrees = Vector3(-42.0, -28.0, 0.0)
	luz_principal.light_energy = 1.45
	luz_principal.shadow_enabled = true
	add_child(luz_principal)


func _criar_camera() -> void:
	camera = Camera3D.new()
	camera.name = "CameraCombatePerspectiva"
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 42.0
	camera.near = 0.05
	camera.far = 240.0
	add_child(camera)
	camera.current = true
	_atualizar_camera()


## Recebe os mesmos snapshots usados pelo mapa. Recursos remotos nunca são aceitos.
func sincronizar_criaturas(lista: Array, alvo_id: String = "") -> void:
	alvo_em_foco = alvo_id
	var presentes: Dictionary = {}
	var altura_maxima := 1.8
	var indice_modelo := 0
	for bruto in lista:
		if not bruto is Dictionary:
			continue
		var dados: Dictionary = bruto
		var id := str(dados.get("id", "")).strip_edges()
		var caminho := str(dados.get("modelo3D", dados.get("modeloVisual3D", ""))).strip_edges()
		if id.is_empty() or int(dados.get("vida", 1)) <= 0 or not _caminho_modelo_valido(caminho):
			continue
		presentes[id] = true
		var ator := atores.get(id) as Node3D
		if not is_instance_valid(ator) or str(dados_atores.get(id, {}).get("modelo", "")) != caminho:
			if is_instance_valid(ator):
				ator.queue_free()
			ator = _instanciar_modelo(caminho)
			if not is_instance_valid(ator):
				continue
			ator.name = "Criatura3D_" + id.validate_node_name()
			add_child(ator)
			atores[id] = ator
		var porte := str(dados.get("porte", "medio")).to_lower()
		var familia_id := CATALOGO_FAMILIAS.resolver_familia(dados)
		var escala_familia := float(CATALOGO_FAMILIAS.obter_perfil(familia_id).get("escala", 1.0))
		var escala := _escala_porte(porte) * escala_familia
		ator.scale = Vector3.ONE * escala
		var pos_x := (float(indice_modelo) - float(maxi(0, lista.size() - 1)) * 0.5) * 2.15
		ator.position = Vector3(pos_x, 0.0, -0.15 if id == alvo_em_foco else -0.9)
		ator.rotation.y = PI
		ator.visible = str(dados.get("estadoVoo", "solo")) != "fora_da_arena"
		var altura_modelo := _obter_altura_real_modelo(ator) * escala
		var altura := altura_modelo if altura_modelo > 0.1 else _altura_porte(porte) * escala
		altura_maxima = maxf(altura_maxima, altura)
		dados_atores[id] = {"modelo":caminho,"porte":porte,"familia":familia_id,"escala":escala}
		indice_modelo += 1
	for id_bruto in atores.keys():
		var id := str(id_bruto)
		if not presentes.has(id):
			var antigo := atores[id] as Node3D
			if is_instance_valid(antigo):
				antigo.queue_free()
			atores.erase(id)
			dados_atores.erase(id)
	quantidade_modelos = atores.size()
	altura_maxima_atual = altura_maxima
	_atualizar_camera()


## Mede a geometria importada para que criaturas com proporções diferentes
## também alterem o enquadramento, mesmo quando compartilham o mesmo porte.
func _obter_altura_real_modelo(raiz_modelo: Node3D) -> float:
	var malhas := raiz_modelo.find_children("*", "MeshInstance3D", true, false)
	if malhas.is_empty():
		return 0.0
	var inversa_raiz := raiz_modelo.global_transform.affine_inverse()
	var minimo_y := INF
	var maximo_y := -INF
	for bruto in malhas:
		var malha := bruto as MeshInstance3D
		if not is_instance_valid(malha) or malha.mesh == null:
			continue
		var caixa := malha.get_aabb()
		var transformacao := inversa_raiz * malha.global_transform
		for indice in range(8):
			var ponto := transformacao * caixa.get_endpoint(indice)
			minimo_y = minf(minimo_y, ponto.y)
			maximo_y = maxf(maximo_y, ponto.y)
	if not is_finite(minimo_y) or not is_finite(maximo_y):
		return 0.0
	return maxf(0.0, maximo_y - minimo_y)

func _caminho_modelo_valido(caminho: String) -> bool:
	return caminho.begins_with("res://assets/criaturas/") and caminho.get_extension().to_lower() in ["glb", "gltf", "tscn"] and ResourceLoader.exists(caminho)


func _instanciar_modelo(caminho: String) -> Node3D:
	var recurso := load(caminho)
	if recurso is PackedScene:
		var instancia := (recurso as PackedScene).instantiate()
		if instancia is Node3D:
			return instancia
		instancia.queue_free()
	return null


func _escala_porte(porte: String) -> float:
	match porte:
		"minimo", "minúsculo", "minusculo", "micro": return 0.52
		"pequeno", "baixo": return 0.76
		"grande": return 1.38
		"enorme": return 1.9
		"gigante": return 2.65
		"colossal", "titânico", "titanico": return 3.65
		_: return 1.0


func _altura_porte(porte: String) -> float:
	match porte:
		"minimo", "minúsculo", "minusculo", "micro": return 0.65
		"pequeno", "baixo": return 1.0
		"grande": return 2.0
		"enorme": return 3.0
		"gigante": return 5.0
		"colossal", "titânico", "titanico": return 8.0
		_: return 1.5


func _atualizar_camera() -> void:
	if not is_instance_valid(camera):
		return
	var altura := maxf(ALTURA_CAMERA_MINIMA, altura_maxima_atual * 0.62)
	var distancia := maxf(DISTANCIA_CAMERA_MINIMA, altura_maxima_atual * 2.35 + float(maxi(0, quantidade_modelos - 2)) * 1.15)
	altura_camera_atual = altura
	distancia_camera_atual = distancia
	camera.position = Vector3(0.0, altura, distancia)
	camera.look_at(Vector3(0.0, altura_maxima_atual * 0.30, -0.35), Vector3.UP)


var altura_camera_atual := ALTURA_CAMERA_MINIMA
