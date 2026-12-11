extends Node3D
## Galeria técnica isolada para inspeção simultânea dos 18 modelos das referências.
## Não é a cena do mundo e não substitui a validação de escala/interiores em gameplay.

const ASSET_ROOT := "res://assets/FantasyForge/assets"
const COLUNAS := 6
const ESPACAMENTO := 6.0
const EXTENSAO_ALVO := 2.6

const MODELOS: Array[Dictionary] = [
	{"id": "winch_stone_well", "nome": "Poço com guincho"},
	{"id": "tavern_witches_cauldron", "nome": "Caldeirão"},
	{"id": "tavern_silverleaf_harp", "nome": "Harpa"},
	{"id": "tavern_merchants_balance", "nome": "Balança"},
	{"id": "tavern_enchanted_chess", "nome": "Xadrez"},
	{"id": "tavern_court_lute", "nome": "Alaúde"},
	{"id": "tavern_apothecary_cabinet", "nome": "Armário"},
	{"id": "building_riverside_watermill", "nome": "Moinho d'água"},
	{"id": "hamlet_windmill", "nome": "Moinho de vento"},
	{"id": "geared_fortress_gate", "nome": "Portão mecânico"},
	{"id": "fieldcraft_06_tavern_tap_barrel", "nome": "Barril com torneira"},
	{"id": "building_wayfarer_tavern", "nome": "Taverna"},
	{"id": "building_wayfarer_stables", "nome": "Estábulo"},
	{"id": "building_rivergate_stone_bridge", "nome": "Ponte de pedra"},
	{"id": "building_forest_abbey_chapel", "nome": "Capela"},
	{"id": "building_dwarven_mine_gate", "nome": "Entrada da mina"},
	{"id": "building_border_watchtower", "nome": "Torre de vigia"},
	{"id": "arched_oak_door", "nome": "Porta em arco"}
]

var modelos_carregados := 0
var modelos_ausentes: Array[String] = []


func _ready() -> void:
	_criar_ambiente()
	_criar_piso()
	_criar_camera()
	_montar_galeria()
	print("GALERIA 3D: %d/%d modelos carregados." % [modelos_carregados, MODELOS.size()])
	if not modelos_ausentes.is_empty():
		push_warning("Assets ainda não vinculados ao projeto: " + ", ".join(modelos_ausentes))


func _criar_ambiente() -> void:
	var world := WorldEnvironment.new()
	world.name = "AmbienteGaleria"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.105, 0.125, 0.145)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.68, 0.72, 0.78)
	env.ambient_light_energy = 0.8
	world.environment = env
	add_child(world)

	var key := DirectionalLight3D.new()
	key.name = "LuzPrincipal"
	key.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	key.light_energy = 1.35
	key.shadow_enabled = true
	add_child(key)

	var fill := OmniLight3D.new()
	fill.name = "Preenchimento"
	fill.position = Vector3(0.0, 8.0, 10.0)
	fill.light_color = Color(0.68, 0.78, 1.0)
	fill.light_energy = 1.4
	fill.omni_range = 38.0
	add_child(fill)


func _criar_piso() -> void:
	var piso := MeshInstance3D.new()
	piso.name = "PisoDeInspecao"
	var malha := PlaneMesh.new()
	malha.size = Vector2(39.0, 22.0)
	piso.mesh = malha
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.19, 0.22, 0.23)
	material.roughness = 0.92
	piso.material_override = material
	add_child(piso)

	var corpo := StaticBody3D.new()
	corpo.name = "ColisaoPiso"
	var colisao := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(39.0, 0.2, 22.0)
	colisao.shape = forma
	colisao.position.y = -0.1
	corpo.add_child(colisao)
	add_child(corpo)


func _criar_camera() -> void:
	var camera := Camera3D.new()
	camera.name = "CameraGaleria"
	camera.position = Vector3(18.0, 20.0, 30.0)
	camera.fov = 48.0
	camera.current = true
	add_child(camera)
	camera.look_at(Vector3(0.0, 0.5, 0.0), Vector3.UP)


func _montar_galeria() -> void:
	for indice in range(MODELOS.size()):
		var dados: Dictionary = MODELOS[indice]
		var id := str(dados["id"])
		var caminho := "%s/%s/%s.glb" % [ASSET_ROOT, id, id]
		if not ResourceLoader.exists(caminho):
			modelos_ausentes.append(id)
			continue
		var recurso := load(caminho) as PackedScene
		if recurso == null:
			modelos_ausentes.append(id + " (falha de importação)")
			continue

		var coluna := indice % COLUNAS
		var linha := int(indice / COLUNAS)
		var suporte := Node3D.new()
		suporte.name = "Inspecao_" + id
		suporte.position = Vector3(
			(float(coluna) - 2.5) * ESPACAMENTO,
			0.0,
			(float(linha) - 1.0) * ESPACAMENTO
		)
		add_child(suporte)

		var modelo := recurso.instantiate() as Node3D
		if modelo == null:
			modelos_ausentes.append(id + " (raiz não é Node3D)")
			suporte.queue_free()
			continue
		suporte.add_child(modelo)
		var limites := _obter_limites(modelo)
		var maior_eixo := maxf(limites.size.x, maxf(limites.size.y, limites.size.z))
		if maior_eixo > 0.001:
			var fator := EXTENSAO_ALVO / maior_eixo
			modelo.scale = Vector3.ONE * fator
			modelo.position.y = -limites.position.y * fator
		_adicionar_rotulo(suporte, str(dados["nome"]))
		modelos_carregados += 1


func _obter_limites(raiz: Node3D) -> AABB:
	var acumulador := {"tem": false, "limites": AABB()}
	_acumular_limites(raiz, Transform3D.IDENTITY, acumulador)
	return acumulador["limites"]


func _acumular_limites(no: Node, transformacao_pai: Transform3D, acumulador: Dictionary) -> void:
	var transformacao_atual := transformacao_pai
	if no is Node3D:
		transformacao_atual = transformacao_pai * (no as Node3D).transform
	if no is MeshInstance3D and (no as MeshInstance3D).mesh != null:
		var limites_malha := (no as MeshInstance3D).get_aabb() * transformacao_atual
		if not acumulador["tem"]:
			acumulador["limites"] = limites_malha
			acumulador["tem"] = true
		else:
			var limites_atuais: AABB = acumulador["limites"]
			acumulador["limites"] = limites_atuais.merge(limites_malha)
	for filho in no.get_children():
		_acumular_limites(filho, transformacao_atual, acumulador)


func _adicionar_rotulo(alvo: Node3D, texto: String) -> void:
	var rotulo := Label3D.new()
	rotulo.name = "NomeModelo"
	rotulo.text = texto
	rotulo.font_size = 32
	rotulo.pixel_size = 0.004
	rotulo.outline_size = 8
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.position = Vector3(0.0, 0.12, 2.0)
	alvo.add_child(rotulo)
