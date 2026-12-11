extends Node3D
## Bancada visual isolada para a primeira fatia de cenário.
## Usa GLBs originais vinculados localmente; não altera a cena principal.

const RAIZ_ASSETS := "res://assets/FantasyForge/assets"

const AMOSTRAS: Array[Dictionary] = [
	{"id": "building_wayfarer_tavern", "nome": "Taverna Wayfarer", "pos": Vector3(0.0, 0.0, 0.0), "animacao": "SignWind"},
	{"id": "ancient_oak", "nome": "Carvalho antigo", "pos": Vector3(-11.0, 0.0, -5.0), "animacao": "Wind"},
	{"id": "relic_moonwell_portal", "nome": "Portal Moonwell", "pos": Vector3(11.0, 0.0, -7.0), "animacao": "PortalIdle"},
	{"id": "ashen_direwolf", "nome": "Lobo das cinzas", "pos": Vector3(8.0, 0.0, 7.0), "animacao": "Idle"}
]

var modelos_carregados := 0
var modelos_ausentes: Array[String] = []


func _ready() -> void:
	_criar_ambiente()
	_criar_terreno()
	_criar_camera()
	_montar_amostras()
	print("FATIA VISUAL 3D: %d/%d modelos reais carregados." % [modelos_carregados, AMOSTRAS.size()])
	if not modelos_ausentes.is_empty():
		push_warning("Vincule os GLBs originais para visualizar todas as amostras: " + ", ".join(modelos_ausentes))


func _criar_ambiente() -> void:
	var mundo := WorldEnvironment.new()
	mundo.name = "AmbienteFatia"
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_SKY
	var ceu := Sky.new()
	var material_ceu := ProceduralSkyMaterial.new()
	material_ceu.sky_top_color = Color(0.075, 0.16, 0.27)
	material_ceu.sky_horizon_color = Color(0.58, 0.66, 0.69)
	material_ceu.ground_bottom_color = Color(0.09, 0.12, 0.09)
	material_ceu.ground_horizon_color = Color(0.32, 0.39, 0.31)
	ceu.sky_material = material_ceu
	ambiente.sky = ceu
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color(0.68, 0.72, 0.78)
	ambiente.ambient_light_energy = 0.75
	mundo.environment = ambiente
	add_child(mundo)

	var sol := DirectionalLight3D.new()
	sol.name = "LuzSolar"
	sol.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sol.light_energy = 1.25
	sol.shadow_enabled = true
	add_child(sol)

	var preenchimento := DirectionalLight3D.new()
	preenchimento.name = "LuzPreenchimento"
	preenchimento.rotation_degrees = Vector3(-24.0, 145.0, 0.0)
	preenchimento.light_energy = 0.35
	preenchimento.shadow_enabled = false
	add_child(preenchimento)


func _criar_terreno() -> void:
	var terreno := MeshInstance3D.new()
	terreno.name = "TerrenoDaAmostra"
	var malha := PlaneMesh.new()
	malha.size = Vector2(42.0, 34.0)
	terreno.mesh = malha
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.19, 0.27, 0.17)
	material.roughness = 1.0
	terreno.material_override = material
	add_child(terreno)

	var corpo := StaticBody3D.new()
	corpo.name = "ColisaoTerreno"
	var colisao := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(42.0, 0.2, 34.0)
	colisao.shape = caixa
	colisao.position.y = -0.1
	corpo.add_child(colisao)
	add_child(corpo)


func _criar_camera() -> void:
	var camera := Camera3D.new()
	camera.name = "CameraFatia"
	camera.fov = 55.0
	camera.look_at_from_position(Vector3(24.0, 23.0, 31.0), Vector3(0.0, 2.0, 0.0), Vector3.UP)
	camera.current = true
	add_child(camera)


func _montar_amostras() -> void:
	for dados in AMOSTRAS:
		var id := str(dados["id"])
		var caminho := "%s/%s/%s.glb" % [RAIZ_ASSETS, id, id]
		if not ResourceLoader.exists(caminho):
			var arquivo_existe := FileAccess.file_exists(caminho)
			var pasta_existe := DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("%s/%s" % [RAIZ_ASSETS, id]))
			push_warning("Asset %s: ResourceLoader.exists=false | arquivo=%s | pasta=%s | caminho=%s" % [id, str(arquivo_existe), str(pasta_existe), caminho])
			modelos_ausentes.append(id)
			continue
		var recurso := load(caminho) as PackedScene
		if recurso == null:
			modelos_ausentes.append(id + " (importação inválida)")
			continue
		var modelo := recurso.instantiate() as Node3D
		if modelo == null:
			modelos_ausentes.append(id + " (raiz incompatível)")
			continue

		var suporte := Node3D.new()
		suporte.name = "Amostra_" + id
		suporte.position = dados["pos"]
		add_child(suporte)
		suporte.add_child(modelo)
		var altura_modelo := _obter_limites(modelo).size.y
		_ajustar_base_no_chao(modelo)
		_tocar_animacao(modelo, str(dados["animacao"]))
		_adicionar_rotulo(suporte, str(dados["nome"]), altura_modelo)
		modelos_carregados += 1


func _ajustar_base_no_chao(modelo: Node3D) -> void:
	var limites := _obter_limites(modelo)
	if limites.size.length() > 0.001:
		modelo.position.y -= limites.position.y


func _obter_limites(raiz: Node3D) -> AABB:
	var acumulador := {"tem": false, "limites": AABB()}
	_acumular_limites(raiz, Transform3D.IDENTITY, acumulador)
	return acumulador["limites"]


func _acumular_limites(no: Node, transformacao_pai: Transform3D, acumulador: Dictionary) -> void:
	var atual := transformacao_pai
	if no is Node3D:
		atual = transformacao_pai * (no as Node3D).transform
	if no is MeshInstance3D and (no as MeshInstance3D).mesh != null:
		var caixa := (no as MeshInstance3D).get_aabb() * atual
		if not acumulador["tem"]:
			acumulador["limites"] = caixa
			acumulador["tem"] = true
		else:
			var anterior: AABB = acumulador["limites"]
			acumulador["limites"] = anterior.merge(caixa)
	for filho in no.get_children():
		_acumular_limites(filho, atual, acumulador)


func _tocar_animacao(raiz: Node, nome: String) -> void:
	var animador := _encontrar_animador(raiz)
	if animador == null:
		return
	if animador.has_animation(nome):
		animador.play(nome)
	elif animador.get_animation_list().size() > 0:
		animador.play(animador.get_animation_list()[0])


func _encontrar_animador(no: Node) -> AnimationPlayer:
	if no is AnimationPlayer:
		return no as AnimationPlayer
	for filho in no.get_children():
		var encontrado := _encontrar_animador(filho)
		if encontrado != null:
			return encontrado
	return null


func _adicionar_rotulo(alvo: Node3D, texto: String, altura_modelo: float) -> void:
	var rotulo := Label3D.new()
	rotulo.name = "Identificacao"
	rotulo.text = texto
	rotulo.font_size = 38
	rotulo.pixel_size = 0.004
	rotulo.outline_size = 8
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.position = Vector3(0.0, altura_modelo + 0.55, 0.0)
	alvo.add_child(rotulo)
