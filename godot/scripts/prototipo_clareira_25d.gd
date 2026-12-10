extends Node3D
## Camada de mundo 2.5D usada pela cena principal para terreno, ambiente e atores.
## A simulação 2D permanece autoritativa durante a migração visual, sem duplicar movimento ou rede.

const TAMANHO_TERRENO := 120.0
const PONTE_ATORES_25D = preload("res://scripts/ponte_atores_25d.gd")
const ORIGEM_MUNDO_2D_25D := Vector2(1190.0, 1400.0)
const CATALOGO_CIDADE_AURELIA = preload("res://scripts/sistema_estabelecimentos_aurelia.gd")
const RAIO_ENTRADA_CAMERA_CIDADE_MUNDO_2D := 168.0
const RAIO_SAIDA_CAMERA_CIDADE_MUNDO_2D := 190.0
const TAMANHO_CAMERA_EXPLORACAO := 32.0
const TAMANHO_CAMERA_CIDADE := 25.0
const PIXELS_POR_UNIDADE_25D := 10.0
const SUBDIVISOES := 120
const RAIO_CLAREIRA := 5.4
const PONTOS_RIACHO_UMIDADE := [
	Vector2(-16.0, -15.5), Vector2(-13.0, -12.4),
	Vector2(-10.8, -8.7), Vector2(-10.2, -4.8),
	Vector2(-8.4, -1.0), Vector2(-7.5, 3.0),
	Vector2(-8.6, 6.8), Vector2(-11.0, 10.4),
	Vector2(-13.8, 15.5)
]
const TEXTURA_PRADO: Texture2D = preload("res://assets/biomas/clareira_solo.svg")
const SHADER_SOLO: Shader = preload("res://shaders/piso_floresta_25d.gdshader")
const SHADER_AGUA: Shader = preload("res://shaders/agua_riacho_25d.gdshader")
const MODELOS_ARVORES_QUATERNIUS: Array[PackedScene] = [
	preload("res://assets/nature/quaternius/megakit/CommonTree_1.gltf"),
	preload("res://assets/nature/quaternius/megakit/CommonTree_2.gltf"),
	preload("res://assets/nature/quaternius/megakit/CommonTree_3.gltf"),
	preload("res://assets/nature/quaternius/megakit/CommonTree_4.gltf"),
	preload("res://assets/nature/quaternius/megakit/CommonTree_5.gltf"),
	preload("res://assets/nature/quaternius/megakit/Pine_1.gltf"),
	preload("res://assets/nature/quaternius/megakit/GiantPine_1.gltf"),
	preload("res://assets/nature/quaternius/megakit/TallThick_1.gltf")
]
const MODELOS_ARBUSTOS_QUATERNIUS: Array[PackedScene] = [
	preload("res://assets/nature/quaternius/megakit/Bush_Large.gltf"),
	preload("res://assets/nature/quaternius/megakit/Bush_Long_1.gltf"),
	preload("res://assets/nature/quaternius/megakit/Bush_Long_2.gltf")
]
const MODELOS_SAMAMBAIAS: Array[PackedScene] = [
	preload("res://assets/nature/quaternius/megakit/Fern_1.gltf"),
	preload("res://assets/nature/quaternius/megakit/Fern_2.gltf")
]
const MODELOS_GRAMINEAS: Array[PackedScene] = [
	preload("res://assets/nature/quaternius/megakit/Grass_Common_Short.gltf"),
	preload("res://assets/nature/quaternius/megakit/Grass_Common_Tall.gltf")
]
const MODELOS_FLORES: Array[PackedScene] = [
	preload("res://assets/nature/quaternius/megakit/Flower_1_Group.gltf"),
	preload("res://assets/nature/quaternius/megakit/Flower_3_Group.gltf")
]
const MODELOS_TREVOS: Array[PackedScene] = [
	preload("res://assets/nature/quaternius/megakit/Clover_1.gltf"),
	preload("res://assets/nature/quaternius/megakit/Clover_2.gltf")
]
const MODELOS_SEIXOS: Array[PackedScene] = [
	preload("res://assets/nature/quaternius/megakit/Pebble_Round_1.gltf"),
	preload("res://assets/nature/quaternius/megakit/Pebble_Round_2.gltf")
]
const MODELOS_COGUMELOS: Array[PackedScene] = [
	preload("res://assets/nature/quaternius/megakit/Mushroom_Common.gltf"),
	preload("res://assets/nature/quaternius/megakit/Mushroom_Oyster.gltf"),
	preload("res://assets/nature/quaternius/megakit/Mushroom_RedCap.gltf")
]
const MODELOS_PEDRAS: Array[PackedScene] = [
	preload("res://assets/nature/quaternius/megakit/Rock_Big_1.gltf"),
	preload("res://assets/nature/quaternius/megakit/Rock_Medium_2.gltf")
]

var _ruido := FastNoiseLite.new()
var _ruido_solo := FastNoiseLite.new()
var _material_folhas: Array[StandardMaterial3D] = []
var _material_pedras: Array[StandardMaterial3D] = []
var _arvores_vento: Array[Dictionary] = []
var _tempo_vento := 0.0
var contexto_ciclo_visual: Dictionary = {
	"periodo": "dia",
	"faseLunar": "lua_cheia",
	"eventoCeleste": {"id": "nenhum", "nome": "Céu comum"}
}
var _ambiente_visual: Environment
var _luz_principal_visual: DirectionalLight3D
var _camera_25d: Camera3D
var _peso_camera_cidade := 0.0
var _camera_dentro_cidade := false
var particulas_ambiente: CPUParticles3D
var _avatar_personagem_25d: Node2D
var _viewport_avatar_personagem_25d: SubViewport
var _personagem_visual_25d: Node3D
var _ponte_atores_25d
var _origem_jogador_2d_25d: Node2D
var _ator_jogador_2d_externo: Node2D
var _jogadores_remotos_25d: Dictionary = {}
var _criaturas_persistentes_25d: Dictionary = {}
var _npcs_25d: Dictionary = {}
var _acumulador_sync_criaturas_25d := 0.0
const INTERVALO_SYNC_CRIATURAS_25D := 0.10
var _gerenciador_regioes_25d: Node3D
# Guarda os elementos estáticos do cenário-piloto para que não sejam
# renderizados em duplicidade quando o streaming regional assumir a paisagem.
var _elementos_paisagem_piloto: Array[Node] = []
var _alvo_cor_fundo := Color("#344b39")
var _alvo_cor_ambiente := Color("#d4dfc8")
var _alvo_cor_nevoa := Color("#a7b79a")
var _alvo_energia_ambiente := 0.56
var _alvo_cor_luz := Color("#fff0d5")
var _alvo_energia_luz := 0.78
var _alvo_opacidade_sombra := 0.62
var _alvo_brilho_color_grade := 0.97
var _alvo_contraste_color_grade := 1.08
var _alvo_saturacao_color_grade := 1.06
var _alvo_rotacao_luz := Vector3(-54.0, -32.0, 0.0)


func _ready() -> void:
	_ruido.seed = 25072026
	_ruido.frequency = 0.055
	_ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_ruido_solo.seed = 3182026
	_ruido_solo.frequency = 0.05
	_ruido_solo.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_ruido_solo.fractal_octaves = 3
	_ruido_solo.fractal_gain = 0.38
	set_process(true)
	# Modelos Quaternius de cinco silhuetas reais, com materiais suavemente variados.
	_preparar_materiais()
	_criar_ambiente()
	_criar_particulas_ambiente()
	_criar_terreno()
	_criar_prado_visual()
	_criar_curso_dagua()
	_criar_avatar_personagem_25d()
	_criar_arvores()
	_criar_manchas_transicao_interior()
	_criar_mata_distante()
	_criar_subbosque_distante()
	_criar_cobertura_mata_distante()
	_criar_arbustos()
	_criar_vegetacao_rasteira()
	_criar_grama()
	_criar_flores()
	_criar_cogumelos()
	_criar_pedras()
	_criar_marco_rochoso_oculto()
	_criar_trevos()
	_criar_seixos()
	_criar_seixos_riacho()
	_criar_manchas_musgo_serapilheira()
	_criar_galhos_caidos()
	_criar_manchas_lodo_margem()
	_criar_touceiras_juncos_riacho()
	_registrar_paisagem_piloto_isolada()


## Registra apenas os elementos 3D estáticos criados pelo piloto.
## Câmera, ponte de atores, avatar, luz e partículas permanecem ativos no mapa regional.
func _registrar_paisagem_piloto_isolada() -> void:
	_elementos_paisagem_piloto.clear()
	var manter: Array[String] = [
		"LuzPrincipal",
		"Camera3D",
		"Particulas_Ambiente",
		"PonteAtores25D",
		"Personagem_2_5D"
	]
	for filho in get_children():
		if filho is Node3D and not manter.has(filho.name):
			_elementos_paisagem_piloto.append(filho)


func _definir_paisagem_piloto_visivel(visivel: bool) -> void:
	for raiz in _elementos_paisagem_piloto:
		if is_instance_valid(raiz):
			_definir_visibilidade_visual_recursiva(raiz, visivel)


func _definir_visibilidade_visual_recursiva(no: Node, visivel: bool) -> void:
	if no is VisualInstance3D:
		(no as VisualInstance3D).visible = visivel
	for filho in no.get_children():
		_definir_visibilidade_visual_recursiva(filho, visivel)


func obter_quantidade_visuais_paisagem_piloto_visiveis() -> int:
	var total := 0
	for raiz in _elementos_paisagem_piloto:
		if is_instance_valid(raiz):
			total += _contar_visuais_visiveis_recursivo(raiz)
	return total


func _contar_visuais_visiveis_recursivo(no: Node) -> int:
	var total := 1 if no is VisualInstance3D and (no as VisualInstance3D).visible else 0
	for filho in no.get_children():
		total += _contar_visuais_visiveis_recursivo(filho)
	return total



func definir_simulacao_visual_ativa(ativa: bool) -> void:
	# A apresentação pode ficar oculta por longos períodos no mundo 2D.
	# Pausar a árvore 3D e todos os SubViewports evita renderização fora da tela.
	process_mode = Node.PROCESS_MODE_INHERIT if ativa else Node.PROCESS_MODE_DISABLED
	var modo_atualizacao := SubViewport.UPDATE_ALWAYS if ativa else SubViewport.UPDATE_DISABLED
	if is_instance_valid(_viewport_avatar_personagem_25d):
		_viewport_avatar_personagem_25d.render_target_update_mode = modo_atualizacao
	for registro in _jogadores_remotos_25d.values():
		var viewport := registro.get("viewport") as SubViewport
		if is_instance_valid(viewport):
			# A atualização individual é decidida pela visibilidade na câmera.
			# O avatar local mantém o ciclo completo de animação.
			viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for registro in _criaturas_persistentes_25d.values():
		var viewport := registro.get("viewport") as SubViewport
		if is_instance_valid(viewport):
			# Criaturas também usam atualização seletiva pela câmera.
			viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _preparar_materiais() -> void:
	for cor in [
		Color("#24432b"), Color("#2d5030"), Color("#375a35"),
		Color("#42623a"), Color("#4b6a40")
	]:
		var material := StandardMaterial3D.new()
		material.albedo_color = cor
		material.roughness = 0.98
		material.metallic = 0.0
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_material_folhas.append(material)
	for cor in [Color("#53594c"), Color("#626352"), Color("#746d59")]:
		var material := StandardMaterial3D.new()
		material.albedo_color = cor
		material.roughness = 1.0
		_material_pedras.append(material)


func _criar_ambiente() -> void:
	_ambiente_visual = Environment.new()
	_ambiente_visual.background_mode = Environment.BG_COLOR
	_ambiente_visual.background_color = _alvo_cor_fundo
	_ambiente_visual.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_ambiente_visual.ambient_light_color = _alvo_cor_ambiente
	_ambiente_visual.ambient_light_energy = _alvo_energia_ambiente
	# Color grading sutil preserva os verdes sem estourar a luz do prado.
	# O ajuste atua no Environment, sem pós-processamento pesado por objeto.
	_ambiente_visual.adjustment_enabled = true
	_ambiente_visual.adjustment_brightness = 0.97
	_ambiente_visual.adjustment_contrast = 1.08
	_ambiente_visual.adjustment_saturation = 1.06
	# Névoa de profundidade suave separa a mata distante sem lavar o núcleo explorável.
	_ambiente_visual.fog_enabled = true
	_ambiente_visual.fog_light_color = _alvo_cor_nevoa
	_ambiente_visual.fog_density = 0.0035
	_ambiente_visual.fog_sun_scatter = 0.08
	_ambiente_visual.fog_depth_begin = 34.0
	_ambiente_visual.fog_depth_end = 100.0
	_ambiente_visual.fog_depth_curve = 1.35
	var mundo_ambiente := WorldEnvironment.new()
	mundo_ambiente.name = "Ambiente"
	mundo_ambiente.environment = _ambiente_visual
	add_child(mundo_ambiente)

	_luz_principal_visual = DirectionalLight3D.new()
	_luz_principal_visual.name = "LuzPrincipal"
	_luz_principal_visual.rotation_degrees = _alvo_rotacao_luz
	_luz_principal_visual.light_color = _alvo_cor_luz
	_luz_principal_visual.light_energy = _alvo_energia_luz
	_luz_principal_visual.light_specular = 0.35
	# Mantém o custo previsível no renderer Compatibility: sombras menos opacas
	# e ambiente preenchido, sem depender de PCSS (indisponível nesse renderer).
	_luz_principal_visual.shadow_enabled = true
	_luz_principal_visual.shadow_opacity = 0.62
	_luz_principal_visual.shadow_blur = 1.2
	add_child(_luz_principal_visual)

	_camera_25d = Camera3D.new()
	var camera := _camera_25d
	camera.name = "Camera3D"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 32.0
	camera.position = Vector3(0.0, 23.0, 24.0)
	camera.near = 0.1
	camera.far = 100.0
	add_child(camera)
	# Node3D.look_at exige que a câmera já esteja dentro do SceneTree.
	camera.look_at(Vector3(0.0, 0.0, 0.0), Vector3.UP)
	camera.make_current()


func _criar_particulas_ambiente() -> void:
	# Poeiralen e pólen suspensos dão escala e profundidade ao ar da clareira.
	# O efeito é leve, sem luz volumétrica ou custo de pós-processamento.
	particulas_ambiente = CPUParticles3D.new()
	particulas_ambiente.name = "Particulas_Ambiente"
	particulas_ambiente.amount = 42
	particulas_ambiente.lifetime = 9.0
	particulas_ambiente.preprocess = 9.0
	particulas_ambiente.emitting = true
	particulas_ambiente.local_coords = false
	particulas_ambiente.visibility_aabb = AABB(Vector3(-38.0, -8.0, -38.0), Vector3(76.0, 32.0, 76.0))
	particulas_ambiente.direction = Vector3(0.12, 0.32, 0.0)
	particulas_ambiente.spread = 180.0
	particulas_ambiente.gravity = Vector3(0.0, 0.025, 0.0)
	particulas_ambiente.initial_velocity_min = 0.025
	particulas_ambiente.initial_velocity_max = 0.11
	particulas_ambiente.angular_velocity_min = -12.0
	particulas_ambiente.angular_velocity_max = 12.0
	particulas_ambiente.scale_amount_min = 0.035
	particulas_ambiente.scale_amount_max = 0.075
	particulas_ambiente.color = Color(0.96, 0.88, 0.62, 0.32)
	particulas_ambiente.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particulas_ambiente.emission_box_extents = Vector3(17.0, 4.0, 17.0)
	var brilho := QuadMesh.new()
	brilho.size = Vector2(0.11, 0.11)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_color = Color(1.0, 0.91, 0.68, 0.52)
	brilho.material = material
	particulas_ambiente.mesh = brilho
	particulas_ambiente.position = Vector3(0.0, 2.2, 0.0)
	add_child(particulas_ambiente)


func _process(delta: float) -> void:
	_tempo_vento += delta
	_atualizar_vento_arvores()
	# Se a origem de um jogador remoto desaparecer sem evento explícito de saída,
	# descarte também o avatar e o SubViewport para não acumular recursos.
	for id_remoto in _jogadores_remotos_25d.keys():
		var registro_remoto: Dictionary = _jogadores_remotos_25d[id_remoto]
		var origem_remota: Variant = registro_remoto.get("origem")
		if not is_instance_valid(origem_remota):
			remover_jogador_remoto_2d(str(id_remoto))
	# Mantém o visual 3D acompanhando o ator autoritativo mesmo quando a
	# movimentação ocorre em outro subsistema (rede, knockback ou teleporte).
	if is_instance_valid(_ator_jogador_2d_externo) and is_instance_valid(_ponte_atores_25d):
		_ponte_atores_25d.sincronizar_ator("jogador_local", maxf(delta, 1.0 / 120.0))
	_atualizar_camera_25d(delta)
	_atualizar_renderizacao_avatares_remotos()
	# Estados de anatomia, ataques e locomoção são copiados em frequência
	# controlada; a simulação continua no ator autoritativo e não é duplicada.
	_acumulador_sync_criaturas_25d += delta
	if _acumulador_sync_criaturas_25d >= INTERVALO_SYNC_CRIATURAS_25D:
		_acumulador_sync_criaturas_25d = fmod(_acumulador_sync_criaturas_25d, INTERVALO_SYNC_CRIATURAS_25D)
		for id_criatura in _criaturas_persistentes_25d.keys():
			atualizar_criatura_persistente_2d(str(id_criatura))
	if is_instance_valid(_gerenciador_regioes_25d) and is_instance_valid(_ator_jogador_2d_externo):
		_gerenciador_regioes_25d.call("atualizar_regioes", _ator_jogador_2d_externo.global_position)
	if _ambiente_visual == null or _luz_principal_visual == null:
		return
	# A mesma duração de transição atmosférica do céu 2D evita mudanças bruscas.
	var peso := 1.0 - exp(-delta / 7.0)
	_ambiente_visual.background_color = _ambiente_visual.background_color.lerp(_alvo_cor_fundo, peso)
	_ambiente_visual.ambient_light_color = _ambiente_visual.ambient_light_color.lerp(_alvo_cor_ambiente, peso)
	_ambiente_visual.fog_light_color = _ambiente_visual.fog_light_color.lerp(_alvo_cor_nevoa, peso)
	_ambiente_visual.adjustment_brightness = lerpf(_ambiente_visual.adjustment_brightness, _alvo_brilho_color_grade, peso)
	_ambiente_visual.adjustment_contrast = lerpf(_ambiente_visual.adjustment_contrast, _alvo_contraste_color_grade, peso)
	_ambiente_visual.adjustment_saturation = lerpf(_ambiente_visual.adjustment_saturation, _alvo_saturacao_color_grade, peso)
	_ambiente_visual.ambient_light_energy = lerpf(_ambiente_visual.ambient_light_energy, _alvo_energia_ambiente, peso)
	_luz_principal_visual.light_color = _luz_principal_visual.light_color.lerp(_alvo_cor_luz, peso)
	_luz_principal_visual.light_energy = lerpf(_luz_principal_visual.light_energy, _alvo_energia_luz, peso)
	_luz_principal_visual.shadow_opacity = lerpf(_luz_principal_visual.shadow_opacity, _alvo_opacidade_sombra, peso)
	_luz_principal_visual.rotation_degrees = _luz_principal_visual.rotation_degrees.lerp(_alvo_rotacao_luz, peso)


func _atualizar_renderizacao_avatares_remotos() -> void:
	# Cada peer e criatura possui um SubViewport animado. Renderizar entidades
	# fora da câmera desperdiça GPU; a simulação autoritativa continua ativa.
	if not is_instance_valid(_camera_25d):
		return
	var retangulo_base := get_viewport().get_visible_rect()
	for registro in _jogadores_remotos_25d.values():
		_atualizar_viewport_por_visibilidade(registro, retangulo_base)
	for registro in _criaturas_persistentes_25d.values():
		_atualizar_viewport_por_visibilidade(registro, retangulo_base)


func _atualizar_viewport_por_visibilidade(registro: Dictionary, retangulo_base: Rect2) -> void:
	var visual_ref: Variant = registro.get("visual")
	var viewport_ref: Variant = registro.get("viewport")
	if not is_instance_valid(visual_ref) or not is_instance_valid(viewport_ref):
		return
	var visual := visual_ref as Node3D
	var viewport := viewport_ref as SubViewport
	var atras_camera := _camera_25d.is_position_behind(visual.global_position)
	var ponto_tela := Vector2.ZERO
	if not atras_camera:
		ponto_tela = _camera_25d.unproject_position(visual.global_position)
	var atualmente_ativo := viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS
	var visivel := _deve_atualizar_viewport_por_visibilidade(
		ponto_tela, atras_camera, atualmente_ativo, retangulo_base
	)
	var modo := SubViewport.UPDATE_ALWAYS if visivel else SubViewport.UPDATE_DISABLED
	if viewport.render_target_update_mode != modo:
		viewport.render_target_update_mode = modo


func _deve_atualizar_viewport_por_visibilidade(
	ponto_tela: Vector2,
	atras_camera: bool,
	atualmente_ativo: bool,
	retangulo_base: Rect2
) -> bool:
	# Histerese evita alternância de renderização quando a entidade oscila
	# junto à borda: desligar exige sair de 144 px; reativar exige entrar em 96 px.
	if atras_camera:
		return false
	var margem := 144.0 if atualmente_ativo else 96.0
	return retangulo_base.grow(margem).has_point(ponto_tela)


func _atualizar_vento_arvores() -> void:
	# Quando o mapa regional assume a paisagem, somente a vegetação regional
	# recebe vento. Os modelos estáticos do piloto ficam ocultos até a reversão.
	if is_instance_valid(_gerenciador_regioes_25d):
		return
	# Rajadas lentas e localizadas: copas e vegetação baixa respondem em
	# fases diferentes, sem balançar como um conjunto mecânico sincronizado.
	for registro in _arvores_vento:
		var pivo := registro.get("pivo") as Node3D
		if not is_instance_valid(pivo):
			continue
		var x := float(registro.get("x", 0.0))
		var z := float(registro.get("z", 0.0))
		var rajada := _ruido.get_noise_2d(x * 0.23 + _tempo_vento * 0.19, z * 0.23 - _tempo_vento * 0.13)
		var ondulacao := _ruido_solo.get_noise_2d(x * 0.11 - _tempo_vento * 0.08, z * 0.11 + _tempo_vento * 0.10)
		pivo.rotation.x = rajada * 0.018 + ondulacao * 0.006
		pivo.rotation.z = rajada * 0.014 - ondulacao * 0.005


func atualizar_contexto_visual(novo_contexto: Dictionary) -> void:
	# Recebe o mesmo dicionário do relógio autoritativo, sem criar um relógio local.
	contexto_ciclo_visual = novo_contexto.duplicate(true)
	var periodo := str(contexto_ciclo_visual.get("periodo", "dia"))
	match periodo:
		"crepusculo":
			_alvo_cor_fundo = Color("#6f321d")
			_alvo_cor_ambiente = Color("#d2a184")
			_alvo_cor_nevoa = Color("#c77d61")
			_alvo_brilho_color_grade = 0.94
			_alvo_contraste_color_grade = 1.09
			_alvo_saturacao_color_grade = 0.96
			_alvo_energia_ambiente = 0.46
			_alvo_cor_luz = Color("#f0a16e")
			_alvo_energia_luz = 0.58
			_alvo_opacidade_sombra = 0.52
			_alvo_rotacao_luz = Vector3(-18.0, -58.0, 0.0)
		"noite":
			_alvo_cor_fundo = Color("#202d50")
			_alvo_cor_ambiente = Color("#a9b8d1")
			_alvo_cor_nevoa = Color("#7184aa")
			_alvo_brilho_color_grade = 0.95
			_alvo_contraste_color_grade = 1.10
			_alvo_saturacao_color_grade = 0.88
			_alvo_energia_ambiente = 0.54
			_alvo_cor_luz = Color("#bdcbee")
			_alvo_energia_luz = 0.44
			_alvo_opacidade_sombra = 0.22
			_alvo_rotacao_luz = Vector3(-32.0, 142.0, 0.0)
		"madrugada":
			_alvo_cor_fundo = Color("#3b527e")
			_alvo_cor_ambiente = Color("#afc0dd")
			_alvo_cor_nevoa = Color("#8fa5c8")
			_alvo_brilho_color_grade = 0.96
			_alvo_contraste_color_grade = 1.08
			_alvo_saturacao_color_grade = 0.93
			_alvo_energia_ambiente = 0.43
			_alvo_cor_luz = Color("#b6c6e5")
			_alvo_energia_luz = 0.40
			_alvo_opacidade_sombra = 0.30
			_alvo_rotacao_luz = Vector3(-28.0, 75.0, 0.0)
		_:
			_alvo_cor_fundo = Color("#344b39")
			_alvo_cor_ambiente = Color("#d4dfc8")
			_alvo_cor_nevoa = Color("#a7b79a")
			_alvo_brilho_color_grade = 0.97
			_alvo_contraste_color_grade = 1.08
			_alvo_saturacao_color_grade = 1.06
			_alvo_energia_ambiente = 0.56
			_alvo_cor_luz = Color("#fff0d5")
			_alvo_energia_luz = 0.78
			_alvo_opacidade_sombra = 0.62
			_alvo_rotacao_luz = Vector3(-54.0, -32.0, 0.0)


func _altura_terreno(x: float, z: float) -> float:
	# Quando o mapa regional está ativo, personagens locais e remotos usam
	# exatamente o relevo da região que está sendo exibida. O mundo 2D continua
	# autoritativo; esta consulta só altera a altura da representação visual.
	if is_instance_valid(_gerenciador_regioes_25d):
		return float(_gerenciador_regioes_25d.call("obter_altura_local_3d", Vector2(x, z)))
	# No piloto isolado, preserva o perfil orgânico próprio da Clareira Inicial.
	# A borda da clareira é irregular e levemente alongada, como um espaço
	# aberto pela própria floresta, não um círculo perfeito desenhado no chão.
	# Toda a deformação vem de ruído contínuo: evitamos ondas senoidais que
	# poderiam deixar marcas periódicas no contorno ou no relevo.
	var distorcao := _ruido.get_noise_2d(x * 0.075 + 17.0, z * 0.075 - 9.0) * 3.1
	distorcao += _ruido.get_noise_2d(x * 0.19 - 41.0, z * 0.19 + 27.0) * 1.25
	distorcao += _ruido_solo.get_noise_2d(x * 0.19 - 23.0, z * 0.19 + 11.0) * 1.05
	# Deforma o próprio domínio antes de medir a borda. Isso quebra a
	# leitura de elipse concêntrica e cria reentrâncias e saliências distintas.
	var dobra_x := _ruido_solo.get_noise_2d(x * 0.105 + 43.0, z * 0.105 - 17.0) * 2.6
	var dobra_z := _ruido.get_noise_2d(x * 0.092 - 29.0, z * 0.092 + 37.0) * 2.2
	var irregularidade := _ruido_solo.get_noise_2d(x * 0.13 + 59.0, z * 0.13 - 31.0) * 1.05
	irregularidade += _ruido.get_noise_2d(x * 0.16 - 73.0, z * 0.16 + 47.0) * 0.62
	# A borda não usa setores angulares nem lóbulos repetidos: campos de ruído
	# contínuos em escalas diferentes criam reentrâncias assimétricas e locais.
	var recorte_organico := _ruido_solo.get_noise_2d(x * 0.14 + 61.0, z * 0.14 - 37.0) * 2.15
	recorte_organico += _ruido.get_noise_2d(x * 0.23 - 47.0, z * 0.23 + 53.0) * 1.25
	recorte_organico += _ruido_solo.get_noise_2d(x * 0.31 + 19.0, z * 0.31 - 71.0) * 0.65
	var distancia := Vector2((x + dobra_x) * 0.90, (z + dobra_z) * 1.10).length()
	distancia += distorcao + irregularidade - recorte_organico
	# Reentrâncias de múltiplas escalas dissolvem a borda entre prado e mata.
	distancia += _ruido_solo.get_noise_2d(x * 0.34 + 83.0, z * 0.34 - 52.0) * 1.05
	distancia += _ruido.get_noise_2d(x * 0.62 - 14.0, z * 0.62 + 29.0) * 0.38
	var transicao := clampf((distancia - RAIO_CLAREIRA) / 13.5, 0.0, 1.0)
	var mistura := transicao * transicao * (3.0 - 2.0 * transicao)
	# O bosque ganha lombas mais legíveis e suaves; o núcleo do acampamento
	# permanece estável para circulação e construção.
	var ondulacao := _ruido.get_noise_2d(x * 0.22 + 8.0, z * 0.22 - 13.0) * 2.15
	ondulacao += _ruido_solo.get_noise_2d(x * 0.105 - 29.0, z * 0.105 + 37.0) * 1.05
	ondulacao += _ruido.get_noise_2d(x * 0.58 + 5.0, z * 0.58 - 7.0) * 0.38
	ondulacao += _ruido_solo.get_noise_2d(x * 0.91 + 67.0, z * 0.91 - 23.0) * 0.16
	return -0.14 + ondulacao * mistura


func _material_solo() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SHADER_SOLO
	return material


func _criar_terreno() -> void:
	var superficie := SurfaceTool.new()
	superficie.begin(Mesh.PRIMITIVE_TRIANGLES)
	var passo := TAMANHO_TERRENO / float(SUBDIVISOES)
	var inicio := -TAMANHO_TERRENO * 0.5
	for z in range(SUBDIVISOES):
		for x in range(SUBDIVISOES):
			var x0 := inicio + float(x) * passo
			var x1 := x0 + passo
			var z0 := inicio + float(z) * passo
			var z1 := z0 + passo
			var p00 := Vector3(x0, _altura_terreno(x0, z0), z0)
			var p10 := Vector3(x1, _altura_terreno(x1, z0), z0)
			var p01 := Vector3(x0, _altura_terreno(x0, z1), z1)
			var p11 := Vector3(x1, _altura_terreno(x1, z1), z1)
			var uv00 := Vector2(float(x) / float(SUBDIVISOES) * 2.0, float(z) / float(SUBDIVISOES) * 2.0)
			var uv10 := Vector2(float(x + 1) / float(SUBDIVISOES) * 2.0, float(z) / float(SUBDIVISOES) * 2.0)
			var uv01 := Vector2(float(x) / float(SUBDIVISOES) * 2.0, float(z + 1) / float(SUBDIVISOES) * 2.0)
			var uv11 := Vector2(float(x + 1) / float(SUBDIVISOES) * 2.0, float(z + 1) / float(SUBDIVISOES) * 2.0)
			_adicionar_vertice_com_cor(superficie, p00, uv00)
			_adicionar_vertice_com_cor(superficie, p01, uv01)
			_adicionar_vertice_com_cor(superficie, p10, uv10)
			_adicionar_vertice_com_cor(superficie, p10, uv10)
			_adicionar_vertice_com_cor(superficie, p01, uv01)
			_adicionar_vertice_com_cor(superficie, p11, uv11)
	superficie.generate_normals()
	superficie.set_material(_material_solo())
	var malha := superficie.commit()

	var terreno := MeshInstance3D.new()
	terreno.name = "Terreno"
	terreno.mesh = malha
	terreno.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(terreno)

	var corpo := StaticBody3D.new()
	corpo.name = "ColisaoTerreno"
	# Camada física exclusiva do piso: consultas de navegação não podem ser
	# interceptadas por colisores de árvores, pedras ou vegetação decorativa.
	corpo.collision_layer = 2
	var colisao := CollisionShape3D.new()
	colisao.name = "CollisionShape3D"
	# O piso é uma superfície de altura única por coordenada X/Z. HeightMap
	# representa esse relevo diretamente, evita faces triangulares unilaterais
	# inconsistentes no backend físico e custa menos que 86 mil triângulos.
	var largura_mapa := SUBDIVISOES + 1
	var alturas := PackedFloat32Array()
	alturas.resize(largura_mapa * largura_mapa)
	for z_mapa in range(largura_mapa):
		for x_mapa in range(largura_mapa):
			var x_mundo := inicio + float(x_mapa) * passo
			var z_mundo := inicio + float(z_mapa) * passo
			# O heightmap recebe altura compensada pela escala uniforme do nó.
			alturas[z_mapa * largura_mapa + x_mapa] = _altura_terreno(x_mundo, z_mundo) / passo
	var forma_terreno := HeightMapShape3D.new()
	forma_terreno.map_width = largura_mapa
	forma_terreno.map_depth = largura_mapa
	forma_terreno.map_data = alturas
	colisao.scale = Vector3.ONE * passo
	colisao.shape = forma_terreno
	corpo.add_child(colisao)
	add_child(corpo)


func _adicionar_vertice_com_cor(superficie: SurfaceTool, ponto: Vector3, uv: Vector2) -> void:
	superficie.set_color(_cor_solo(ponto.x, ponto.z))
	_adicionar_vertice(superficie, ponto, uv)


func _cor_solo(x: float, z: float) -> Color:
	var macro := _ruido_solo.get_noise_2d(x * 0.72, z * 0.72)
	var manchas := _ruido_solo.get_noise_2d(x * 3.0 + 31.0, z * 3.0 - 17.0)
	var detalhe := _ruido_solo.get_noise_2d(x * 7.0 - 11.0, z * 7.0 + 23.0)
	var base := Color("#45563a")
	var luz := Color("#687b50")
	var cor := base.lerp(luz, clampf(0.48 + macro * 0.36 + manchas * 0.18, 0.0, 1.0))
	# A umidade se espalha pelo solo perto do riacho, mas quebra em manchas
	# para não formar uma faixa contínua que pareça uma trilha.
	var umidade := _influencia_umidade_riacho(x, z)
	var variacao_umida := 0.82 + detalhe * 0.045
	cor = cor.lerp(Color("#354936") * variacao_umida, umidade * 0.48)
	return cor * (0.96 + detalhe * 0.065)


func _influencia_umidade_riacho(x: float, z: float) -> float:
	var ponto := Vector2(x, z)
	var menor_distancia := INF
	for indice in range(PONTOS_RIACHO_UMIDADE.size() - 1):
		var inicio: Vector2 = PONTOS_RIACHO_UMIDADE[indice]
		var fim: Vector2 = PONTOS_RIACHO_UMIDADE[indice + 1]
		var segmento := fim - inicio
		var comprimento_quadrado := segmento.length_squared()
		var proporcao := 0.0
		if comprimento_quadrado > 0.0001:
			proporcao = clampf((ponto - inicio).dot(segmento) / comprimento_quadrado, 0.0, 1.0)
		var mais_proximo := inicio + segmento * proporcao
		menor_distancia = minf(menor_distancia, ponto.distance_to(mais_proximo))
	var alcance := clampf((4.8 - menor_distancia) / 4.8, 0.0, 1.0)
	alcance = alcance * alcance * (3.0 - 2.0 * alcance)
	var manchas := 0.82 + _ruido_solo.get_noise_2d(x * 0.48 + 17.0, z * 0.48 - 9.0) * 0.18
	return alcance * manchas


func _adicionar_vertice(superficie: SurfaceTool, ponto: Vector3, uv: Vector2) -> void:
	superficie.set_uv(uv)
	superficie.add_vertex(ponto)


func _criar_prado_visual() -> void:
	# Reutiliza a mesma arte vetorial da Clareira Inicial 2D. A malha acompanha
	# o relevo para que a mancha orgânica do prado não pareça um cartão flutuante.
	var superficie := SurfaceTool.new()
	superficie.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segmentos := 32
	var largura := 35.0
	var profundidade := 26.25
	for z in range(segmentos):
		for x in range(segmentos):
			var u0 := float(x) / float(segmentos)
			var u1 := float(x + 1) / float(segmentos)
			var v0 := float(z) / float(segmentos)
			var v1 := float(z + 1) / float(segmentos)
			var x0 := (u0 - 0.5) * largura
			var x1 := (u1 - 0.5) * largura
			var z0 := (v0 - 0.5) * profundidade
			var z1 := (v1 - 0.5) * profundidade
			var p00 := Vector3(x0, _altura_terreno(x0, z0) + 0.045, z0)
			var p10 := Vector3(x1, _altura_terreno(x1, z0) + 0.045, z0)
			var p01 := Vector3(x0, _altura_terreno(x0, z1) + 0.045, z1)
			var p11 := Vector3(x1, _altura_terreno(x1, z1) + 0.045, z1)
			_adicionar_vertice(superficie, p00, Vector2(u0, v0))
			_adicionar_vertice(superficie, p01, Vector2(u0, v1))
			_adicionar_vertice(superficie, p10, Vector2(u1, v0))
			_adicionar_vertice(superficie, p10, Vector2(u1, v0))
			_adicionar_vertice(superficie, p01, Vector2(u0, v1))
			_adicionar_vertice(superficie, p11, Vector2(u1, v1))
	var material := StandardMaterial3D.new()
	material.albedo_texture = TEXTURA_PRADO
	material.albedo_color = Color(0.92, 0.98, 0.84, 0.22)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 1.0
	material.metallic = 0.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	superficie.generate_normals()
	superficie.set_material(material)
	var prado := MeshInstance3D.new()
	prado.name = "Prado_Visual"
	prado.mesh = superficie.commit()
	prado.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(prado)


func _criar_curso_dagua() -> void:
	# Riacho mais largo e sinuoso, com curvas desiguais e margens naturais.
	# A água cruza a borda da clareira, mas não aponta para o acampamento como
	# uma estrada: o curso muda de direção e permanece fora do núcleo aberto.
	var pontos := PackedVector2Array([
		Vector2(-16.0, -15.5), Vector2(-13.0, -12.4),
		Vector2(-10.8, -8.7), Vector2(-10.2, -4.8),
		Vector2(-8.4, -1.0), Vector2(-7.5, 3.0),
		Vector2(-8.6, 6.8), Vector2(-11.0, 10.4),
		Vector2(-13.8, 15.5)
	])
	# Mais amostras deixam as curvas largas e contínuas, sem cotovelos que
	# lembrem canal artificial ou caminho pavimentado.
	pontos = _suavizar_curva_agua(pontos, 18)
	# Uma faixa larga de solo úmido faz a transição entre água e floresta.
	# Evitamos a faixa contínua de cascalho claro: ela parecia uma trilha vista
	# de cima. Pedras e vegetação pontual definem as margens sem desenhar estrada.
	var material_leito := StandardMaterial3D.new()
	material_leito.albedo_color = Color("#343c2d")
	material_leito.roughness = 1.0
	material_leito.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_leito.metallic = 0.0
	_criar_faixa("Leito_Umido_Rio", pontos, 4.05, material_leito, 0.012)
	_criar_faixa("Rio", pontos, 1.92, _material_agua(), 0.075)


func _suavizar_curva_agua(pontos: PackedVector2Array, subdivisoes: int = 6) -> PackedVector2Array:
	if pontos.size() < 3:
		return pontos
	var resultado := PackedVector2Array()
	for indice in range(pontos.size() - 1):
		var p0: Vector2 = pontos[maxi(indice - 1, 0)]
		var p1: Vector2 = pontos[indice]
		var p2: Vector2 = pontos[indice + 1]
		var p3: Vector2 = pontos[mini(indice + 2, pontos.size() - 1)]
		for etapa in range(subdivisoes):
			var t := float(etapa) / float(subdivisoes)
			var t2 := t * t
			var t3 := t2 * t
			var ponto := (
				(2.0 * p1)
				+ (-p0 + p2) * t
				+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
				+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
			) * 0.5
			resultado.append(ponto)
	resultado.append(pontos[pontos.size() - 1])
	return resultado


func _material_agua() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SHADER_AGUA
	return material


func _criar_faixa(nome: String, pontos: PackedVector2Array, largura: float, material: Material, altura_extra: float) -> void:
	if pontos.size() < 2:
		return

	var metades := PackedVector2Array()
	var distancia_acumulada := PackedFloat32Array()
	var distancia_total := 0.0
	distancia_acumulada.append(0.0)

	# Miter joins partilham exatamente a mesma borda entre segmentos:
	# isso remove os buracos triangulares que apareciam nas curvas do rio.
	for indice in range(pontos.size()):
		var direcao_anterior: Vector2
		var direcao_seguinte: Vector2
		if indice == 0:
			direcao_seguinte = (pontos[1] - pontos[0]).normalized()
			direcao_anterior = direcao_seguinte
		elif indice == pontos.size() - 1:
			direcao_anterior = (pontos[indice] - pontos[indice - 1]).normalized()
			direcao_seguinte = direcao_anterior
		else:
			direcao_anterior = (pontos[indice] - pontos[indice - 1]).normalized()
			direcao_seguinte = (pontos[indice + 1] - pontos[indice]).normalized()

		var normal_anterior := Vector2(-direcao_anterior.y, direcao_anterior.x)
		var normal_seguinte := Vector2(-direcao_seguinte.y, direcao_seguinte.x)
		var miter := (normal_anterior + normal_seguinte).normalized()
		if miter.length_squared() < 0.001:
			miter = normal_seguinte
		var divisor := maxf(absf(miter.dot(normal_seguinte)), 0.38)
		# O leito varia suavemente de largura ao longo do curso, como um riacho
		# natural; a oscilação é baixa para não produzir margens serrilhadas.
		# A largura muda por campos contínuos de ruído, nunca por uma onda
		# periódica que repetiria alargamentos em intervalos previsíveis.
		var variacao_largura := _ruido_solo.get_noise_2d(pontos[indice].x * 0.24 + 19.0, pontos[indice].y * 0.24 - 8.0) * 0.065
		variacao_largura += _ruido.get_noise_2d(pontos[indice].x * 0.51 - 37.0, pontos[indice].y * 0.51 + 23.0) * 0.035
		var largura_local := largura * clampf(1.0 + variacao_largura, 0.82, 1.18)
		var comprimento_miter := minf((largura_local * 0.5) / divisor, largura_local * 1.30)
		metades.append(miter * comprimento_miter)

		if indice > 0:
			distancia_total += pontos[indice].distance_to(pontos[indice - 1])
			distancia_acumulada.append(distancia_total)

	var superficie := SurfaceTool.new()
	superficie.begin(Mesh.PRIMITIVE_TRIANGLES)
	for indice in range(pontos.size() - 1):
		var esquerda_a := pontos[indice] + metades[indice]
		var direita_a := pontos[indice] - metades[indice]
		var esquerda_b := pontos[indice + 1] + metades[indice + 1]
		var direita_b := pontos[indice + 1] - metades[indice + 1]
		var va := Vector3(esquerda_a.x, _altura_terreno(esquerda_a.x, esquerda_a.y) + altura_extra, esquerda_a.y)
		var vb := Vector3(direita_a.x, _altura_terreno(direita_a.x, direita_a.y) + altura_extra, direita_a.y)
		var vc := Vector3(esquerda_b.x, _altura_terreno(esquerda_b.x, esquerda_b.y) + altura_extra, esquerda_b.y)
		var vd := Vector3(direita_b.x, _altura_terreno(direita_b.x, direita_b.y) + altura_extra, direita_b.y)
		var uv_a := distancia_acumulada[indice] * 0.7
		var uv_b := distancia_acumulada[indice + 1] * 0.7
		# Triângulos orientados para cima, com UV contínuo ao longo do trajeto.
		_adicionar_vertice(superficie, va, Vector2(0.0, uv_a))
		_adicionar_vertice(superficie, vc, Vector2(0.0, uv_b))
		_adicionar_vertice(superficie, vb, Vector2(1.0, uv_a))
		_adicionar_vertice(superficie, vc, Vector2(0.0, uv_b))
		_adicionar_vertice(superficie, vd, Vector2(1.0, uv_b))
		_adicionar_vertice(superficie, vb, Vector2(1.0, uv_a))

	superficie.generate_normals()
	superficie.set_material(material)
	var faixa := MeshInstance3D.new()
	faixa.name = nome
	faixa.mesh = superficie.commit()
	faixa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(faixa)


func _criar_avatar_personagem_25d() -> void:
	# Reaproveita o avatar 2D oficial em uma textura transparente renderizada
	# pelo SubViewport. Assim raça, anatomia, roupa, armadura e arma equipada
	# continuam vindo do mesmo perfil usado pelo personagem no mundo real.
	var ponte = PONTE_ATORES_25D.new()
	ponte.name = "PonteAtores25D"
	ponte.origem_mundo_2d = ORIGEM_MUNDO_2D_25D
	ponte.pixels_por_unidade = PIXELS_POR_UNIDADE_25D
	add_child(ponte)
	_ponte_atores_25d = ponte

	var origem_jogador := Node2D.new()
	origem_jogador.name = "OrigemJogador2D_Autoritativa"
	origem_jogador.position = ORIGEM_MUNDO_2D_25D
	add_child(origem_jogador)
	_origem_jogador_2d_25d = origem_jogador

	var personagem := Node3D.new()
	personagem.name = "Personagem_2_5D"
	add_child(personagem)
	_personagem_visual_25d = personagem
	sincronizar_posicao_jogador_2d(ORIGEM_MUNDO_2D_25D)

	var viewport_avatar := SubViewport.new()
	viewport_avatar.name = "ViewportAvatarEquipado"
	viewport_avatar.size = Vector2i(96, 96)
	viewport_avatar.transparent_bg = true
	viewport_avatar.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport_avatar.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(viewport_avatar)

	var raiz_avatar := Node2D.new()
	raiz_avatar.name = "CanvasAvatar"
	raiz_avatar.position = Vector2(48.0, 68.0)
	viewport_avatar.add_child(raiz_avatar)

	var avatar_script = preload("res://scripts/avatar_personagem.gd")
	var avatar := avatar_script.new() as Node2D
	avatar.name = "AvatarPersonagem"
	raiz_avatar.add_child(avatar)

	# O piloto também funciona isolado nos testes headless, sem exigir o autoload.
	var rede_multiplayer := get_node_or_null("/root/RedeMultiplayer")
	var perfil: Dictionary = {}
	if is_instance_valid(rede_multiplayer):
		var perfil_recebido: Variant = rede_multiplayer.get("perfil_personagem_atual")
		if perfil_recebido is Dictionary:
			perfil = perfil_recebido.duplicate(true)
	if perfil.is_empty():
		perfil = {
			"racaId": "humano",
			"sexo": "masculino",
			"aparenciaId": "",
			"anatomiaRacial": {"altura": 1.0, "porte": "medio", "orelhas": "humanas"},
			"equipamentos": {}
		}
	avatar.configurar(perfil)

	var sprite := Sprite3D.new()
	sprite.name = "AvatarPixelado_3D"
	sprite.texture = viewport_avatar.get_texture()
	sprite.pixel_size = 0.10
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = true
	sprite.position = Vector3(0.0, 1.62, 0.0)
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	personagem.add_child(sprite)

	# Mudanças de equipamento/perfil recebido do servidor atualizam a mesma
	# representação visual, sem criar um segundo sistema de aparência.
	if is_instance_valid(rede_multiplayer) and rede_multiplayer.has_signal("perfil_personagem_recebido"):
		var sinal_perfil: Signal = rede_multiplayer.get("perfil_personagem_recebido")
		if not sinal_perfil.is_connected(_atualizar_avatar_personagem_25d):
			sinal_perfil.connect(_atualizar_avatar_personagem_25d)
	_avatar_personagem_25d = avatar
	_viewport_avatar_personagem_25d = viewport_avatar
	_ponte_atores_25d.registrar_ator(
		"jogador_local",
		_origem_jogador_2d_25d,
		_personagem_visual_25d,
		_avatar_personagem_25d,
		Callable(self, "_altura_terreno")
	)



## NPCs mantêm sua origem/interação 2D, mas recebem avatar renderizado em 3D.
## A cópia visual vive num SubViewport; nenhuma lógica de diálogo é duplicada.
func registrar_npc_2d(id_npc: String, origem: Node2D, avatar_origem: Node2D, titulo: String = "") -> bool:
	var id := id_npc.strip_edges()
	if id.is_empty() or not is_instance_valid(origem) or not is_instance_valid(avatar_origem) or not is_instance_valid(_ponte_atores_25d):
		return false
	remover_npc_2d(id)
	var viewport_avatar := SubViewport.new()
	viewport_avatar.name = "ViewportNPC25D_" + str(abs(id.hash()))
	viewport_avatar.size = Vector2i(112, 112)
	viewport_avatar.transparent_bg = true
	viewport_avatar.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport_avatar.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(viewport_avatar)
	var raiz := Node2D.new()
	raiz.position = Vector2(56.0, 78.0)
	viewport_avatar.add_child(raiz)
	var avatar_visual := avatar_origem.duplicate(true) as Node2D
	if avatar_visual == null:
		viewport_avatar.queue_free()
		return false
	avatar_visual.name = "AvatarNPC25D"
	raiz.add_child(avatar_visual)
	var visual := Node3D.new()
	visual.name = "NPC25D_" + str(abs(id.hash()))
	var sprite := Sprite3D.new()
	sprite.texture = viewport_avatar.get_texture()
	sprite.pixel_size = 0.10
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = true
	sprite.position = Vector3(0.0, 1.45, 0.0)
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.add_child(sprite)
	if not titulo.strip_edges().is_empty():
		var placa := Label3D.new()
		placa.text = titulo
		placa.font_size = 28
		placa.pixel_size = 0.004
		placa.position = Vector3(0.0, 2.05, 0.0)
		placa.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		visual.add_child(placa)
	add_child(visual)
	if not _ponte_atores_25d.registrar_ator("npc:" + id, origem, visual, avatar_visual, Callable(self, "_altura_terreno")):
		visual.queue_free()
		viewport_avatar.queue_free()
		return false
	_npcs_25d[id] = {"visual": visual, "viewport": viewport_avatar}
	return true


func remover_npc_2d(id_npc: String) -> void:
	var id := id_npc.strip_edges()
	if not _npcs_25d.has(id):
		return
	_ponte_atores_25d.remover_ator("npc:" + id, false)
	var registro: Dictionary = _npcs_25d[id]
	_npcs_25d.erase(id)
	for chave in ["visual", "viewport"]:
		var no := registro.get(chave) as Node
		if is_instance_valid(no):
			no.queue_free()


func registrar_jogador_remoto_2d(id_jogador: String, ator: Node2D, perfil: Dictionary = {}) -> bool:
	var id := id_jogador.strip_edges()
	if id.is_empty() or not is_instance_valid(ator) or not is_instance_valid(_ponte_atores_25d):
		return false
	if _jogadores_remotos_25d.has(id):
		var registro_existente: Dictionary = _jogadores_remotos_25d[id]
		var origem_existente := registro_existente.get("origem") as Node2D
		if is_instance_valid(origem_existente) and origem_existente == ator:
			return atualizar_perfil_jogador_remoto_2d(id, perfil)
		# Mesmo ID pode voltar após reconexão. Não reutilize um avatar ligado
		# ao Node2D antigo: remova a representação anterior e crie uma nova.
		remover_jogador_remoto_2d(id)
	var viewport_avatar := SubViewport.new()
	viewport_avatar.name = "ViewportAvatarRemoto_%s" % id
	viewport_avatar.size = Vector2i(96, 96)
	viewport_avatar.transparent_bg = true
	viewport_avatar.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport_avatar.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(viewport_avatar)
	var raiz_avatar := Node2D.new()
	raiz_avatar.position = Vector2(48.0, 68.0)
	viewport_avatar.add_child(raiz_avatar)
	var avatar_script = preload("res://scripts/avatar_personagem.gd")
	var avatar := avatar_script.new() as Node2D
	avatar.name = "AvatarPersonagemRemoto"
	raiz_avatar.add_child(avatar)
	avatar.configurar(perfil)
	var visual := Node3D.new()
	visual.name = "JogadorRemoto25D_%s" % id
	add_child(visual)
	var sprite := Sprite3D.new()
	sprite.name = "AvatarPixeladoRemoto3D"
	sprite.texture = viewport_avatar.get_texture()
	sprite.pixel_size = 0.10
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = true
	sprite.position = Vector3(0.0, 1.62, 0.0)
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.add_child(sprite)
	if not _ponte_atores_25d.registrar_ator("jogador_remoto:" + id, ator, visual, avatar, Callable(self, "_altura_terreno")):
		visual.queue_free()
		viewport_avatar.queue_free()
		return false
	_jogadores_remotos_25d[id] = {"origem": ator, "visual": visual, "avatar": avatar, "viewport": viewport_avatar}
	return true


func atualizar_perfil_jogador_remoto_2d(id_jogador: String, perfil: Dictionary) -> bool:
	var id := id_jogador.strip_edges()
	if id.is_empty() or not _jogadores_remotos_25d.has(id):
		return false
	var registro: Dictionary = _jogadores_remotos_25d[id]
	var avatar := registro.get("avatar") as Node2D
	if not is_instance_valid(avatar):
		return false
	avatar.configurar(perfil)
	return true


func remover_jogador_remoto_2d(id_jogador: String) -> void:
	var id := id_jogador.strip_edges()
	if id.is_empty() or not _jogadores_remotos_25d.has(id):
		return
	_ponte_atores_25d.remover_ator("jogador_remoto:" + id)
	var registro: Dictionary = _jogadores_remotos_25d[id]
	_jogadores_remotos_25d.erase(id)
	for chave in ["visual", "viewport"]:
		var no: Node = registro.get(chave) as Node
		if is_instance_valid(no):
			no.queue_free()


func obter_quantidade_jogadores_remotos_25d() -> int:
	return _jogadores_remotos_25d.size()



func registrar_criatura_persistente_2d(id_criatura: String, origem: Node2D) -> bool:
	var id := id_criatura.strip_edges()
	if id.is_empty() or not is_instance_valid(origem) or not is_instance_valid(_ponte_atores_25d):
		return false
	if _criaturas_persistentes_25d.has(id):
		var registro_existente: Dictionary = _criaturas_persistentes_25d[id]
		var origem_existente := registro_existente.get("origem") as Node2D
		if is_instance_valid(origem_existente) and origem_existente == origem:
			return atualizar_criatura_persistente_2d(id)
		# Uma criatura persistente pode reaparecer com o mesmo ID após
		# reconstrução/reconexão. O proxy antigo não pode continuar ligado
		# à origem anterior: substitua a representação e a ponte de ator.
		remover_criatura_persistente_2d(id)
	var viewport_criatura := SubViewport.new()
	viewport_criatura.name = "ViewportCriatura25D_" + str(abs(id.hash()))
	viewport_criatura.size = Vector2i(128, 128)
	viewport_criatura.transparent_bg = true
	viewport_criatura.render_target_update_mode = SubViewport.UPDATE_DISABLED
	viewport_criatura.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(viewport_criatura)
	var raiz := Node2D.new()
	raiz.position = Vector2(64.0, 64.0)
	viewport_criatura.add_child(raiz)
	# Reaproveita o desenho ecológico original, incluindo espécie, mutações,
	# aura de líder e animação, sem criar uma segunda entidade de jogo.
	var sprite := Sprite3D.new()
	sprite.name = "CriaturaPersistente3D"
	sprite.texture = viewport_criatura.get_texture()
	sprite.pixel_size = 0.025
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = true
	sprite.position = Vector3(0.0, 0.72, 0.0)
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var visual := Node3D.new()
	visual.name = "VisualCriatura25D_" + str(abs(id.hash()))
	visual.add_child(sprite)
	add_child(visual)
	# A textura é atualizada por um proxy que desenha a criatura original.
	var proxy_script := load("res://scripts/criatura_errante_visual.gd")
	var proxy := proxy_script.new() as Node2D
	proxy.name = "ProxyCriatura25D"
	# A origem é a única responsável por avançar timers, inércia e pegadas.
	if proxy.has_method("definir_controle_visual_externo"):
		proxy.call("definir_controle_visual_externo", true)
	raiz.add_child(proxy)
	var propriedades_visuais := _obter_propriedades_visuais_compativeis(origem, proxy)
	_sincronizar_dados_visuais_criatura(origem, proxy, propriedades_visuais)
	# O viewport nasce desativado para evitar renderização contínua. Solicita
	# um quadro inicial após receber a identidade e o estado visual da origem.
	viewport_criatura.render_target_update_mode = SubViewport.UPDATE_ONCE
	if not _ponte_atores_25d.registrar_ator("criatura:" + id, origem, visual, proxy, Callable(self, "_altura_terreno")):
		visual.queue_free()
		viewport_criatura.queue_free()
		return false
	_criaturas_persistentes_25d[id] = {
		"origem": origem,
		"visual": visual,
		"viewport": viewport_criatura,
		"proxy": proxy,
		"propriedades_visuais": propriedades_visuais
	}
	return true


func atualizar_criatura_persistente_2d(id_criatura: String) -> bool:
	if not _criaturas_persistentes_25d.has(id_criatura):
		return false
	var registro: Dictionary = _criaturas_persistentes_25d[id_criatura]
	var origem := registro.get("origem") as Node2D
	var proxy := registro.get("proxy") as Node2D
	if not is_instance_valid(origem) or not is_instance_valid(proxy):
		return false
	var propriedades_visuais: Array = registro.get("propriedades_visuais", [])
	# Uma lista vazia também é um resultado válido: atores sem propriedades
	# visuais próprias não devem reconstruir property_list a cada ciclo de 100 ms.
	if not registro.has("propriedades_visuais"):
		propriedades_visuais = _obter_propriedades_visuais_compativeis(origem, proxy)
		registro["propriedades_visuais"] = propriedades_visuais
	_sincronizar_dados_visuais_criatura(origem, proxy, propriedades_visuais)
	# A política de visibilidade é a única responsável pelo modo de
	# renderização. Forçar UPDATE_ONCE aqui reativava quadros de criaturas
	# fora da câmera e interrompia a animação contínua das que estavam visíveis.
	return true


func _obter_propriedades_visuais_compativeis(origem: Node2D, proxy: Node2D) -> Array[String]:
	# A lista é validada uma vez por registro, não em cada ciclo de 100 ms.
	var propriedades_visuais: Array[String] = [
		"nome_criatura", "eh_chefe", "eh_lider", "esta_morta", "mutacoes",
		"comportamento", "identidade_visual", "aura_lider", "titulo_lider",
		"especie_id", "habitat", "bioma", "tipo_corpo", "porte_visual",
		"ecossistema_id", "estado_anatomico_partes", "_estado_voo_visual",
		"_altitude_voo_visual", "_ataque_aereo_visual", "_perfil_voo_visual",
		"_estilo_queda_visual", "_queda_impacto_cenario", "_queda_onda_impacto",
		"_eventos_quebra_visual", "_tempo_quebra_visual", "_duracao_quebra_visual", "_direcao_quebra_visual",
		"_tempo_reacao_anatomica", "_duracao_reacao_anatomica", "_tipo_reacao_anatomica",
		"_intensidade_reacao_anatomica", "_direcao_reacao_anatomica",
		"_tempo_ataque_autonomo", "_duracao_ataque_autonomo", "_tipo_ataque_autonomo",
		"_perfil_ataque_autonomo", "_parte_preparacao_ataque", "_evento_preparacao_ataque",
		"_direcao_ataque_autonomo", "_eventos_ataque_autonomo",
		"_tempo_impacto_especial", "_duracao_impacto_especial", "_parte_impacto_especial",
		"_animacao_impacto_especial", "_direcao_impacto_especial", "_eventos_impacto_especial",
		"_alvo_posicao_visual", "_tem_alvo_posicao_visual", "_velocidade_visual",
		"_tempo_sem_alvo_visual", "_direcao_visual", "_impulso_arranque_visual",
		"_forca_frenagem_visual", "_inclinacao_curva_visual", "_deslizamento_visual",
		"_impacto_solo_visual", "_marcas_pisadas_visuais", "_distancia_passo_visual",
		"_indice_pata_passo_visual"
	]
	var nomes_origem: Dictionary = {}
	var nomes_destino: Dictionary = {}
	for item in origem.get_property_list():
		nomes_origem[str(item.get("name", ""))] = true
	for item in proxy.get_property_list():
		nomes_destino[str(item.get("name", ""))] = true
	var compativeis: Array[String] = []
	for propriedade in propriedades_visuais:
		if nomes_origem.has(propriedade) and nomes_destino.has(propriedade):
			compativeis.append(propriedade)
	return compativeis


func _sincronizar_dados_visuais_criatura(origem: Node2D, proxy: Node2D, propriedades_visuais: Array) -> void:
	# A lista de propriedades já foi validada no registro da criatura. Assim,
	# o ciclo periódico não reconstrói property_list nem mapas de nomes.
	for propriedade in propriedades_visuais:
		var valor: Variant = origem.get(propriedade)
		# Arrays e dicionários do ator autoritativo nunca são compartilhados com
		# o proxy: o desenho atualiza pegadas e históricos temporários localmente.
		if valor is Dictionary or valor is Array:
			valor = valor.duplicate(true)
		proxy.set(propriedade, valor)
	proxy.queue_redraw()

func remover_criatura_persistente_2d(id_criatura: String) -> void:
	if not _criaturas_persistentes_25d.has(id_criatura):
		return
	_ponte_atores_25d.remover_ator("criatura:" + id_criatura)
	var registro: Dictionary = _criaturas_persistentes_25d[id_criatura]
	_criaturas_persistentes_25d.erase(id_criatura)
	for chave in ["visual", "viewport"]:
		var no := registro.get(chave) as Node
		if is_instance_valid(no):
			no.queue_free()


func obter_quantidade_criaturas_persistentes_25d() -> int:
	return _criaturas_persistentes_25d.size()


func _atualizar_avatar_personagem_25d(perfil: Dictionary) -> void:
	if is_instance_valid(_avatar_personagem_25d):
		_avatar_personagem_25d.configurar(perfil)


func conectar_ator_jogador_2d(ator_autoritativo: Node2D) -> bool:
	# Vincula a representação ao Node2D real, sem copiar sua posição para
	# um ator fictício nem alterar a autoridade de movimento/rede.
	if not is_instance_valid(ator_autoritativo):
		return false
	if not is_instance_valid(_ponte_atores_25d) or not is_instance_valid(_personagem_visual_25d):
		return false
	if _ator_jogador_2d_externo == ator_autoritativo:
		return true
	_ponte_atores_25d.remover_ator("jogador_local", false)
	_ator_jogador_2d_externo = ator_autoritativo
	var registrado: bool = _ponte_atores_25d.registrar_ator(
		"jogador_local",
		ator_autoritativo,
		_personagem_visual_25d,
		_avatar_personagem_25d,
		Callable(self, "_altura_terreno")
	)
	if not registrado:
		_ator_jogador_2d_externo = null
		if is_instance_valid(_origem_jogador_2d_25d):
			_ponte_atores_25d.registrar_ator(
				"jogador_local",
				_origem_jogador_2d_25d,
				_personagem_visual_25d,
				_avatar_personagem_25d,
				Callable(self, "_altura_terreno")
			)
	return registrado


func desconectar_ator_jogador_2d() -> void:
	if not is_instance_valid(_ponte_atores_25d):
		return
	_ponte_atores_25d.remover_ator("jogador_local", false)
	_ator_jogador_2d_externo = null
	if is_instance_valid(_origem_jogador_2d_25d):
		_ponte_atores_25d.registrar_ator(
			"jogador_local",
			_origem_jogador_2d_25d,
			_personagem_visual_25d,
			_avatar_personagem_25d,
			Callable(self, "_altura_terreno")
		)


func sincronizar_posicao_jogador_2d(
	posicao_mundo: Vector2,
	_intensidade_movimento: float = 0.0,
	_direcao: Vector2 = Vector2.ZERO
) -> void:
	if not is_instance_valid(_ponte_atores_25d):
		return
	# A API antiga atualiza o ator interno; no modo conectado, a posição
	# vem diretamente do nó autoritativo e este argumento não o sobrescreve.
	if not is_instance_valid(_ator_jogador_2d_externo):
		if not is_instance_valid(_origem_jogador_2d_25d):
			return
		_origem_jogador_2d_25d.global_position = posicao_mundo
	_ponte_atores_25d.sincronizar_ator("jogador_local", 1.0 / 60.0)
	_atualizar_camera_25d()


func deve_usar_camera_cidade(posicao_mundo_2d: Vector2, ja_dentro: bool = false) -> bool:
	if not is_finite(posicao_mundo_2d.x) or not is_finite(posicao_mundo_2d.y):
		return false
	var limite := RAIO_SAIDA_CAMERA_CIDADE_MUNDO_2D if ja_dentro else RAIO_ENTRADA_CAMERA_CIDADE_MUNDO_2D
	return posicao_mundo_2d.distance_to(CATALOGO_CIDADE_AURELIA.CENTRO_CIDADE_MUNDO_2D) <= limite


func _atualizar_camera_25d(delta: float = 1.0 / 60.0) -> void:
	if not is_instance_valid(_camera_25d) or not is_instance_valid(_personagem_visual_25d):
		return
	# A passagem pelo portão altera o enquadramento gradualmente. A câmera
	# continua acompanhando o personagem e não restringe sua movimentação.
	var posicao_mundo_2d := obter_posicao_mundo_2d_do_avatar()
	_camera_dentro_cidade = deve_usar_camera_cidade(posicao_mundo_2d, _camera_dentro_cidade)
	var alvo_peso := 1.0 if _camera_dentro_cidade else 0.0
	var suavizacao := 1.0 - exp(-maxf(delta, 1.0 / 120.0) / 0.58)
	_peso_camera_cidade = lerpf(_peso_camera_cidade, alvo_peso, suavizacao)
	var alvo_camera := _personagem_visual_25d.global_position
	var deslocamento_exploracao := Vector3(0.0, 23.0, 24.0)
	var deslocamento_cidade := Vector3(0.0, 18.0, 19.0)
	var deslocamento := deslocamento_exploracao.lerp(deslocamento_cidade, _peso_camera_cidade)
	_camera_25d.size = lerpf(TAMANHO_CAMERA_EXPLORACAO, TAMANHO_CAMERA_CIDADE, _peso_camera_cidade)
	_camera_25d.global_position = alvo_camera + deslocamento
	_camera_25d.look_at(alvo_camera + Vector3(0.0, 0.8, 0.0), Vector3.UP)




## Ativa o terreno regional 2.5D usado pela cena principal.
## O streaming segue a posição autoritativa do jogador e mantém a simulação/rede existente.
func ativar_mapa_regional_25d(ativo: bool) -> bool:
	if ativo:
		if not is_instance_valid(_gerenciador_regioes_25d):
			var script_regioes = load("res://scripts/gerenciador_regioes_terreno_25d.gd")
			if script_regioes == null:
				push_error("O gerenciador de regiões 2.5D não pôde ser carregado.")
				return false
			_gerenciador_regioes_25d = Node3D.new()
			_gerenciador_regioes_25d.set_script(script_regioes)
			_gerenciador_regioes_25d.name = "GerenciadorRegioesTerreno25D"
			# 2.400 px do mapa autoritativo representam 240 unidades 3D.
			_gerenciador_regioes_25d.set("origem_mundo_2d", ORIGEM_MUNDO_2D_25D)
			_gerenciador_regioes_25d.set("pixels_por_unidade", PIXELS_POR_UNIDADE_25D)
			# O spawn X coincide com a fronteira da grade sem fase. Deslocar a
			# origem física dos chunks em meia região centra o jogador na célula
			# e mantém a frustum ortográfica inteira coberta pela janela 3x3.
			_gerenciador_regioes_25d.set("deslocamento_grade_regional_3d", Vector2(12.0, 0.0))
			add_child(_gerenciador_regioes_25d)
		var terreno_antigo := get_node_or_null("Terreno") as MeshInstance3D
		if is_instance_valid(terreno_antigo):
			terreno_antigo.visible = false
		# O piloto isolado possui seu próprio HeightMap. Mantê-lo ativo junto
		# das nove colisões regionais cria superfícies físicas sobrepostas e pode
		# fazer consultas atingirem a altura do cenário antigo.
		var colisao_antiga := get_node_or_null("ColisaoTerreno/CollisionShape3D") as CollisionShape3D
		if is_instance_valid(colisao_antiga):
			colisao_antiga.set_deferred("disabled", true)
		var posicao_atual := _ator_jogador_2d_externo.global_position if is_instance_valid(_ator_jogador_2d_externo) else ORIGEM_MUNDO_2D_25D
		_gerenciador_regioes_25d.call("atualizar_regioes", posicao_atual)
		# A malha regional já foi gerada para a posição autoritativa. Esconde
		# os meshes do estudo isolado para evitar árvores, pedras e água duplicadas.
		_definir_paisagem_piloto_visivel(false)
		return true
	if is_instance_valid(_gerenciador_regioes_25d):
		_gerenciador_regioes_25d.call("limpar_regioes")
		_gerenciador_regioes_25d.queue_free()
		_gerenciador_regioes_25d = null
	_definir_paisagem_piloto_visivel(true)
	var terreno_restaurado := get_node_or_null("Terreno") as MeshInstance3D
	if is_instance_valid(terreno_restaurado):
		terreno_restaurado.visible = true
	var colisao_restaurada := get_node_or_null("ColisaoTerreno/CollisionShape3D") as CollisionShape3D
	if is_instance_valid(colisao_restaurada):
		colisao_restaurada.set_deferred("disabled", false)
	return true


func obter_posicao_mundo_2d_do_avatar() -> Vector2:
	if not is_instance_valid(_ponte_atores_25d):
		return ORIGEM_MUNDO_2D_25D
	return _ponte_atores_25d.obter_posicao_mundo_2d("jogador_local")


func _criar_arvores() -> void:
	# Maciços de mata com densidades diferentes, clareiras secundárias e
	# corredores naturais. As posições evitam o acampamento e o riacho, preservando aberturas naturais.
	var posicoes: Array[Vector2] = [
		# Bosque ocidental: duas pequenas manchas conectadas por árvores jovens.
		Vector2(-24.0, -18.0), Vector2(-20.8, -18.8), Vector2(-17.2, -16.4),
		Vector2(-25.2, -13.0), Vector2(-21.0, -11.8), Vector2(-17.8, -9.8),
		Vector2(-24.0, -5.0), Vector2(-20.0, -3.8), Vector2(-17.0, -1.8),
		Vector2(-23.5, 3.8),
		# Mata do norte com uma abertura irregular que pode ser descoberta explorando.
		Vector2(-13.0, -24.0), Vector2(-8.8, -20.8), Vector2(-4.0, -24.5),
		Vector2(4.4, -23.0), Vector2(9.2, -24.0), Vector2(13.2, -20.0),
		Vector2(17.0, -17.2),
		# Bosque oriental em grupos interrompidos por uma passagem de exploração.
		Vector2(20.0, -14.0), Vector2(24.0, -15.6), Vector2(18.2, -10.0),
		Vector2(22.4, -8.0), Vector2(26.0, -2.0), Vector2(21.0, 2.8),
		Vector2(25.0, 7.2), Vector2(19.0, 10.8),
		# Mata sul menos densa, com intervalos naturais entre os grupos.
		Vector2(13.0, 18.0), Vector2(8.6, 21.8), Vector2(4.2, 18.8),
		Vector2(-0.8, 24.2), Vector2(-5.4, 21.5), Vector2(-10.6, 24.0),
		Vector2(-15.6, 19.6), Vector2(-20.2, 15.5), Vector2(-17.4, 10.5),
		Vector2(-12.8, 15.0),
		# Silhuetas distantes fecham a continuidade da mata sem alinhar a borda.
		Vector2(-29.0, 8.8), Vector2(28.2, 14.6), Vector2(-3.0, -28.0),
		# Novos grupos de transição: copas em profundidades diferentes fecham
		# os vazios da borda sem invadir o espaço aberto do acampamento.
		Vector2(-28.0, -20.0), Vector2(-26.0, -7.8), Vector2(-25.8, 4.0),
		Vector2(-22.8, 11.0), Vector2(-18.8, 17.8), Vector2(-11.8, 27.0),
		Vector2(-6.0, 27.8), Vector2(5.6, 27.0), Vector2(11.8, 25.2),
		Vector2(17.8, 20.8), Vector2(25.8, 18.2), Vector2(28.0, 5.0),
		Vector2(27.8, -8.2), Vector2(15.6, -24.0), Vector2(-18.2, -23.0)
	]
	for indice in range(posicoes.size()):
		_criar_arvore(posicoes[indice], indice)


func _criar_manchas_transicao_interior() -> void:
	# A transição é amostrada em espaço contínuo, sem centros alinhados em grade.
	# O miolo do acampamento permanece livre; maciços irregulares avançam pelo
	# prado em densidades diferentes, sem fechar a clareira ou sugerir trilhas.
	var ruido_manchas := FastNoiseLite.new()
	ruido_manchas.seed = 6122026
	ruido_manchas.frequency = 0.19
	ruido_manchas.noise_type = FastNoiseLite.TYPE_SIMPLEX
	var gerador := RandomNumberGenerator.new()
	gerador.seed = 6122027
	var posicoes_copas: Array[Vector2] = []
	var indice := 300
	for tentativa in range(190):
		var centro := Vector2(
			gerador.randf_range(-27.0, 27.0),
			gerador.randf_range(-27.0, 27.0)
		)
		var distancia := centro.length()
		if distancia < 13.0 or distancia > 27.5:
			continue
		var densidade := ruido_manchas.get_noise_2d(centro.x + 23.0, centro.y - 47.0)
		if densidade < -0.04:
			continue
		var deslocamento := Vector2(
			ruido_manchas.get_noise_2d(centro.x + 71.0, centro.y - 9.0) * 2.4,
			ruido_manchas.get_noise_2d(centro.x - 37.0, centro.y + 53.0) * 2.4
		)
		var primeira := centro + deslocamento
		if primeira.length() < 12.8:
			continue
		var espacamento := 2.9 + clampf((densidade + 0.1) * 1.5, 0.0, 1.1)
		var sobreposicao := false
		for existente in posicoes_copas:
			if primeira.distance_squared_to(existente) < espacamento * espacamento:
				sobreposicao = true
				break
		if sobreposicao:
			continue
		posicoes_copas.append(primeira)
		_criar_arvore(primeira, indice)
		# Arbustos surgem apenas em parte das manchas, acompanhando o relevo.
		if densidade > 0.16 and gerador.randf() > 0.35:
			var angulo_subbosque := gerador.randf_range(0.0, TAU)
			var arbusto_pos := primeira + Vector2(cos(angulo_subbosque), sin(angulo_subbosque)) * gerador.randf_range(2.0, 4.0)
			if arbusto_pos.length() > 12.5:
				_criar_arbusto(arbusto_pos, indice + 300)
		indice += 1
		# Algumas manchas ganham uma segunda copa, sem formar pares repetitivos.
		if densidade > 0.28 and gerador.randf() > 0.42:
			var angulo := gerador.randf_range(0.0, TAU)
			var segunda := primeira + Vector2(cos(angulo), sin(angulo)) * gerador.randf_range(2.8, 5.0)
			if segunda.length() > 11.8:
				_criar_arvore(segunda, indice)
				indice += 1


func _criar_mata_distante() -> void:
	# Amostragem determinística de pontos em espaço contínuo: evita que a
	# distribuição das copas revele a grade usada anteriormente como suporte.
	# O ruído controla densidade e espaçamento, formando bolsões e clareiras
	# pequenas sem desenhar estradas, trilhas ou corredores artificiais.
	var ruido_mata := FastNoiseLite.new()
	ruido_mata.seed = 9021026
	ruido_mata.frequency = 0.115
	ruido_mata.noise_type = FastNoiseLite.TYPE_SIMPLEX
	ruido_mata.fractal_octaves = 3
	var gerador := RandomNumberGenerator.new()
	gerador.seed = 9021026
	var posicoes: Array[Vector2] = []
	var indice := 100
	for tentativa in range(720):
		var candidata := Vector2(
			gerador.randf_range(-61.0, 61.0),
			gerador.randf_range(-61.0, 61.0)
		)
		var dobra_x := ruido_mata.get_noise_2d(candidata.x + 17.0, candidata.y - 31.0) * 3.4
		var dobra_y := ruido_mata.get_noise_2d(candidata.x - 53.0, candidata.y + 47.0) * 2.9
		var posicao := candidata + Vector2(dobra_x, dobra_y)
		var variacao := ruido_mata.get_noise_2d(posicao.x + 17.0, posicao.y - 31.0)
		# Máscaras internas e externas irregulares deixam a floresta entrar
		# em reentrâncias, sem formar um anel geométrico em volta do acampamento.
		var distancia_nucleo := Vector2(posicao.x * 0.94, posicao.y * 1.06).length()
		var limite_interno := 20.0 + ruido_mata.get_noise_2d(posicao.x * 0.13 + 29.0, posicao.y * 0.13 - 37.0) * 5.2
		var distancia_borda := Vector2(posicao.x * 0.91, posicao.y * 1.09).length()
		var limite_externo := 59.0 + ruido_mata.get_noise_2d(posicao.x * 0.09 - 41.0, posicao.y * 0.09 + 23.0) * 5.0
		if distancia_nucleo < limite_interno or distancia_borda > limite_externo or variacao < -0.30:
			continue
		var espaco_minimo := lerpf(2.7, 4.8, clampf((variacao + 0.45) / 1.2, 0.0, 1.0))
		var sobreposicao := false
		for existente in posicoes:
			if posicao.distance_squared_to(existente) < espaco_minimo * espaco_minimo:
				sobreposicao = true
				break
		if sobreposicao:
			continue
		posicoes.append(posicao)
		_criar_arvore(posicao, indice)
		indice += 1


func _criar_subbosque_distante() -> void:
	# Arbustos e samambaias usam amostragem contínua independente das copas.
	# A densidade do ruído cria bolsões de sub-bosque e pequenas áreas abertas,
	# sem repetir a malha de pontos usada pelo terreno ou pelas árvores.
	var ruido_subbosque := FastNoiseLite.new()
	ruido_subbosque.seed = 7319026
	ruido_subbosque.frequency = 0.16
	ruido_subbosque.noise_type = FastNoiseLite.TYPE_SIMPLEX
	ruido_subbosque.fractal_octaves = 2
	var gerador := RandomNumberGenerator.new()
	gerador.seed = 7319027
	var posicoes: Array[Vector2] = []
	var indice_arbusto := 100
	var indice_samambaia := 0
	for tentativa in range(420):
		var centro := Vector2(
			gerador.randf_range(-57.0, 57.0),
			gerador.randf_range(-57.0, 57.0)
		)
		var densidade := ruido_subbosque.get_noise_2d(centro.x - 13.0, centro.y + 29.0)
		var variacao := Vector2(
			ruido_subbosque.get_noise_2d(centro.x - 67.0, centro.y + 21.0) * 2.5,
			ruido_subbosque.get_noise_2d(centro.x + 39.0, centro.y - 57.0) * 2.3
		)
		var posicao := centro + variacao
		var distancia_nucleo := Vector2(posicao.x * 0.95, posicao.y * 1.05).length()
		var limite_interno := 22.5 + ruido_subbosque.get_noise_2d(posicao.x * 0.14 + 23.0, posicao.y * 0.14 - 41.0) * 4.8
		var distancia_borda := Vector2(posicao.x * 0.92, posicao.y * 1.08).length()
		var limite_externo := 55.0 + ruido_subbosque.get_noise_2d(posicao.x * 0.10 - 37.0, posicao.y * 0.10 + 19.0) * 4.2
		var dentro_da_mata := distancia_nucleo > limite_interno and distancia_borda < limite_externo
		if densidade > 0.08 and dentro_da_mata:
			var distancia_minima := 2.4 + clampf((densidade + 0.2) * 1.2, 0.0, 0.9)
			var muito_perto := false
			for existente in posicoes:
				if posicao.distance_squared_to(existente) < distancia_minima * distancia_minima:
					muito_perto = true
					break
			if not muito_perto:
				posicoes.append(posicao)
				_criar_arbusto(posicao, indice_arbusto)
				indice_arbusto += 1
		if dentro_da_mata and densidade > -0.28 and gerador.randf() > 0.24:
			var samambaia := Node3D.new()
			samambaia.name = "Samambaia_Mata_%03d" % indice_samambaia
			samambaia.position = Vector3(
				posicao.x,
				_altura_terreno(posicao.x, posicao.y) + 0.015,
				posicao.y
			)
			samambaia.rotation.y = gerador.randf_range(0.0, TAU)
			_alinhar_ao_relevo(samambaia, posicao.x, posicao.y, 0.34)
			var modelo_indice := posmod(indice_samambaia, MODELOS_SAMAMBAIAS.size())
			var modelo := MODELOS_SAMAMBAIAS[modelo_indice].instantiate() as Node3D
			modelo.name = "ModeloVegetacao"
			modelo.scale = Vector3.ONE * (0.24 if modelo_indice == 0 else 0.32)
			_anexar_pivo_vento_vegetacao(samambaia, modelo, posicao.x, posicao.y)
			add_child(samambaia)
			indice_samambaia += 1


func _criar_cobertura_mata_distante() -> void:
	# Touceiras baixas ocupam os intervalos entre árvores e arbustos.
	# A amostragem cartesiana com máscaras de ruído evita um anel de densidade
	# constante: a cobertura entra em reentrâncias e deixa clareiras orgânicas.
	var ruido_cobertura := FastNoiseLite.new()
	ruido_cobertura.seed = 19062026
	ruido_cobertura.frequency = 0.21
	ruido_cobertura.noise_type = FastNoiseLite.TYPE_SIMPLEX
	var gerador := RandomNumberGenerator.new()
	gerador.seed = 19062027
	var centros: Array[Vector2] = []
	var indice := 0
	for tentativa in range(520):
		var candidata := Vector2(
			gerador.randf_range(-57.0, 57.0),
			gerador.randf_range(-57.0, 57.0)
		)
		var dobra_x := ruido_cobertura.get_noise_2d(candidata.x + 41.0, candidata.y - 19.0) * 3.2
		var dobra_y := ruido_cobertura.get_noise_2d(candidata.x - 83.0, candidata.y + 15.0) * 2.8
		var posicao := candidata + Vector2(dobra_x, dobra_y)
		var distancia_nucleo := Vector2(posicao.x * 0.96, posicao.y * 1.04).length()
		var limite_interno := 20.5 + ruido_cobertura.get_noise_2d(posicao.x * 0.13 + 17.0, posicao.y * 0.13 - 31.0) * 5.0
		var distancia_borda := Vector2(posicao.x * 0.92, posicao.y * 1.08).length()
		var limite_externo := 57.0 + ruido_cobertura.get_noise_2d(posicao.x * 0.09 - 43.0, posicao.y * 0.09 + 27.0) * 4.5
		if distancia_nucleo < limite_interno or distancia_borda > limite_externo:
			continue
		var densidade := ruido_cobertura.get_noise_2d(posicao.x + 41.0, posicao.y - 19.0)
		if densidade < -0.16:
			continue
		var sobreposicao := false
		for existente in centros:
			if posicao.distance_squared_to(existente) < 12.25:
				sobreposicao = true
				break
		if sobreposicao:
			continue
		centros.append(posicao)
		var touceira := Node3D.new()
		touceira.name = "Cobertura_Mata_%03d" % indice
		touceira.position = Vector3(
			posicao.x,
			_altura_terreno(posicao.x, posicao.y) + 0.012,
			posicao.y
		)
		touceira.rotation.y = gerador.randf_range(0.0, TAU)
		var quantidade := gerador.randi_range(2, 4)
		for parte in range(quantidade):
			var modelo_indice := posmod(indice + parte, MODELOS_GRAMINEAS.size())
			var modelo := MODELOS_GRAMINEAS[modelo_indice].instantiate() as Node3D
			modelo.name = "Graminea_%02d" % parte
			var angulo_parte := gerador.randf_range(0.0, TAU)
			var raio := gerador.randf_range(0.12, 0.48)
			modelo.position = Vector3(cos(angulo_parte) * raio, 0.0, sin(angulo_parte) * raio)
			var escala_base: float = 0.42 if modelo_indice == 0 else 0.36
			modelo.scale = Vector3.ONE * (escala_base + gerador.randf_range(0.0, 0.12))
			_anexar_pivo_vento_vegetacao(touceira, modelo, posicao.x + modelo.position.x, posicao.y + modelo.position.z)
		add_child(touceira)
		indice += 1

func _criar_arvore(posicao: Vector2, variante: int) -> void:
	# Os modelos CC0 reais ocupam apenas o segundo plano da floresta.
	# As árvores procedurais próximas permanecem para comparação visual direta.
	if MODELOS_ARVORES_QUATERNIUS.size() == 8:
		var indice_modelo := posmod(variante, MODELOS_ARVORES_QUATERNIUS.size())
		var modelo := MODELOS_ARVORES_QUATERNIUS[indice_modelo]
		if modelo != null:
			var arvore := Node3D.new()
			arvore.name = "Arvore_%02d" % variante
			arvore.position = Vector3(posicao.x, _altura_terreno(posicao.x, posicao.y), posicao.y)
			# Troncos acompanham discretamente a inclinação real do chão; a copa
			# não fica perfeitamente vertical em encostas nem parece plantada sobre um plano.
			_alinhar_ao_relevo(arvore, posicao.x, posicao.y, 0.16)
			var variacao_vento := _ruido.get_noise_2d(posicao.x + 113.0, posicao.y - 79.0)
			arvore.rotation.y = float(variante) * 2.399963 + variacao_vento * 0.12
			var instancia := modelo.instantiate() as Node3D
			if instancia != null:
				instancia.name = "ModeloQuaternius_%d" % indice_modelo
				var escalas_especie: Array[float] = [1.0, 1.0, 0.98, 1.0, 1.0, 0.86, 0.52, 0.70]
				var escala: float = (0.96 + float(posmod(variante * 5, 5)) * 0.075) * escalas_especie[indice_modelo]
				instancia.scale = Vector3(
					escala * (0.94 + float(posmod(variante, 3)) * 0.045),
					escala * (0.96 + float(posmod(variante * 2, 4)) * 0.04),
					escala * (0.92 + float(posmod(variante * 7, 4)) * 0.045)
				)
				_criar_raizes_arvore(arvore, variante, escala)
				_aplicar_materiais_arvore(instancia, variante)
				# A raiz visual mantém escala/orientação do asset. Casca e folhas
				# são separadas por superfície para o vento atuar somente na copa.
				var modelo_arvore := Node3D.new()
				modelo_arvore.name = "ModeloQuaternius_%d" % indice_modelo
				modelo_arvore.transform = instancia.transform
				instancia.transform = Transform3D.IDENTITY
				var malha_casca := Node3D.new()
				malha_casca.name = "Malha_Casca"
				var pivo_vento := Node3D.new()
				pivo_vento.name = "Pivo_Folhagem"
				var resultado_separacao := {"casca": 0, "folhas": 0}
				_coletar_superficies_arvore(instancia, Transform3D.IDENTITY, malha_casca, pivo_vento, resultado_separacao)
				if int(resultado_separacao["casca"]) == 0 or int(resultado_separacao["folhas"]) == 0:
					push_warning("Modelo Quaternius sem superfícies separáveis de casca e folhas: %s" % modelo.name)
					# A instância GLTF ainda não pertence à árvore da cena; libere-a
					# antes de construir a alternativa procedural para evitar órfãos.
					instancia.free()
					_criar_arvore_procedural(posicao, variante)
					return
				instancia.free()
				modelo_arvore.add_child(malha_casca)
				modelo_arvore.add_child(pivo_vento)
				arvore.add_child(modelo_arvore)
				_arvores_vento.append({"pivo": pivo_vento, "x": posicao.x, "z": posicao.y})
				add_child(arvore)
				return

	# As árvores centrais mantêm três silhuetas procedurais como referência visual.
	_criar_arvore_procedural(posicao, variante)


func _coletar_superficies_arvore(no: Node, transformacao_pai: Transform3D, casca: Node3D, pivo_folhagem: Node3D, contagem: Dictionary) -> void:
	# Preserva a hierarquia espacial do GLTF, mas converte cada primitiva em
	# uma malha independente. Materiais ativos incluem os overrides já tratados.
	var transformacao_atual := transformacao_pai
	if no is Node3D:
		transformacao_atual = transformacao_pai * (no as Node3D).transform
	if no is MeshInstance3D:
		var origem := no as MeshInstance3D
		if origem.mesh is ArrayMesh:
			var malha_origem := origem.mesh as ArrayMesh
			for indice_superficie in range(malha_origem.get_surface_count()):
				var material_origem := origem.get_active_material(indice_superficie)
				var nome_material := material_origem.resource_name.to_lower() if material_origem != null else ""
				var e_casca := nome_material.contains("bark") or nome_material.contains("trunk") or indice_superficie == 0
				var malha_separada := ArrayMesh.new()
				malha_separada.add_surface_from_arrays(
					malha_origem.surface_get_primitive_type(indice_superficie),
					malha_origem.surface_get_arrays(indice_superficie)
				)
				if material_origem != null:
					malha_separada.surface_set_material(0, material_origem)
				var instancia_separada := MeshInstance3D.new()
				instancia_separada.name = "Superficie_%02d" % indice_superficie
				instancia_separada.mesh = malha_separada
				instancia_separada.transform = transformacao_atual
				instancia_separada.cast_shadow = origem.cast_shadow
				instancia_separada.layers = origem.layers
				instancia_separada.visibility_range_end = 88.0
				instancia_separada.material_overlay = origem.material_overlay
				instancia_separada.material_override = origem.material_override
				if e_casca:
					casca.add_child(instancia_separada)
					contagem["casca"] = int(contagem["casca"]) + 1
				else:
					pivo_folhagem.add_child(instancia_separada)
					contagem["folhas"] = int(contagem["folhas"]) + 1
	for filho in no.get_children():
		_coletar_superficies_arvore(filho, transformacao_atual, casca, pivo_folhagem, contagem)


func _criar_raizes_arvore(arvore: Node3D, variante: int, escala: float) -> void:
	# Raízes superficiais em cunha quebram a transição tronco/solo e assentam
	# a árvore no relevo. A geometria é determinística e não altera colisões.
	var superficie := SurfaceTool.new()
	superficie.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material := StandardMaterial3D.new()
	var tons_madeira: Array[Color] = [Color("#765337"), Color("#805b3b"), Color("#6e4d32"), Color("#79563a")]
	material.albedo_color = tons_madeira[posmod(variante, tons_madeira.size())]
	material.roughness = 1.0
	material.metallic = 0.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var quantidade := 5 + posmod(variante, 3)
	var rotacao_base := float(variante) * 2.399963
	for indice in range(quantidade):
		var angulo := rotacao_base + TAU * float(indice) / float(quantidade)
		var direcao := Vector2(cos(angulo), sin(angulo))
		var lateral := Vector2(-direcao.y, direcao.x)
		var comprimento := escala * (0.48 + float(posmod(variante + indice * 3, 5)) * 0.075)
		var largura := escala * (0.095 + float(posmod(variante * 2 + indice, 4)) * 0.018)
		var centro_interno := direcao * (escala * 0.16)
		var centro_externo := direcao * comprimento
		var altura_interna := escala * 0.29
		var altura_externa := escala * 0.025
		var a := Vector3(centro_interno.x - lateral.x * largura, altura_interna, centro_interno.y - lateral.y * largura)
		var b := Vector3(centro_interno.x + lateral.x * largura, altura_interna, centro_interno.y + lateral.y * largura)
		var c := Vector3(centro_externo.x - lateral.x * largura * 0.42, altura_externa, centro_externo.y - lateral.y * largura * 0.42)
		var d := Vector3(centro_externo.x + lateral.x * largura * 0.42, altura_externa, centro_externo.y + lateral.y * largura * 0.42)
		# Face superior e duas faces laterais dão volume sem criar um cone liso.
		_adicionar_triangulo_raiz(superficie, arvore, a, c, b)
		_adicionar_triangulo_raiz(superficie, arvore, b, c, d)
		_adicionar_triangulo_raiz(superficie, arvore, Vector3(a.x, 0.0, a.z), a, c)
		_adicionar_triangulo_raiz(superficie, arvore, Vector3(b.x, 0.0, b.z), d, b)
		_adicionar_triangulo_raiz(superficie, arvore, c, Vector3(c.x, 0.0, c.z), d)
	superficie.generate_normals()
	superficie.set_material(material)
	var malha := MeshInstance3D.new()
	malha.name = "Malha_Raizes"
	malha.mesh = superficie.commit()
	malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var raizes := Node3D.new()
	raizes.name = "Raizes_Arvore_%02d" % variante
	raizes.position.y = 0.008
	raizes.add_child(malha)
	arvore.add_child(raizes)


func _adicionar_triangulo_raiz(superficie: SurfaceTool, arvore: Node3D, a: Vector3, b: Vector3, c: Vector3) -> void:
	# Cada vértice acompanha a altura real do terreno sob a raiz; isso evita
	# que as pontas fiquem suspensas ou enterradas em encostas inclinadas.
	_adicionar_triangulo(
		superficie,
		_ponto_raiz_ajustado(arvore, a),
		_ponto_raiz_ajustado(arvore, b),
		_ponto_raiz_ajustado(arvore, c)
	)


func _ponto_raiz_ajustado(arvore: Node3D, ponto: Vector3) -> Vector3:
	var altura_local := _altura_terreno(arvore.position.x + ponto.x, arvore.position.z + ponto.z) - arvore.position.y
	return Vector3(ponto.x, ponto.y + altura_local + 0.008, ponto.z)


func _adicionar_triangulo(superficie: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	superficie.add_vertex(a)
	superficie.add_vertex(b)
	superficie.add_vertex(c)


func _aplicar_materiais_arvore(no: Node, variante: int) -> void:
	# Cinco tons discretos evitam que todas as copas tenham exatamente o mesmo verde.
	var paleta_folhas: Array[Color] = [
		Color("#cbd6a9"), Color("#c2d0a0"), Color("#d0d8b1"),
		Color("#b9c994"), Color("#c7d1a3")
	]
	var cor_folha := paleta_folhas[posmod(variante, paleta_folhas.size())]
	# Mantém as texturas e mapas normais originais do GLB, alterando somente
	# o acabamento para combinar com a luz quente e o renderizador do projeto.
	if no is MeshInstance3D:
		var instancia := no as MeshInstance3D
		# Árvores fora do raio de exploração deixam de ser enviadas ao renderer.
		# O corte é por distância da câmera, não pela posição inicial do jogador,
		# então acompanha a exploração e reduz trabalho em aparelhos móveis.
		instancia.visibility_range_end = 88.0
		if instancia.mesh != null:
			for superficie in range(instancia.mesh.get_surface_count()):
				var original := instancia.get_active_material(superficie)
				var original_padrao := original as StandardMaterial3D
				var nome_material := ""
				if original != null:
					nome_material = original.resource_name.to_lower()
				var e_casca := nome_material.contains("bark") or nome_material.contains("trunk") or superficie == 0
				var material := StandardMaterial3D.new()
				material.roughness = 0.96
				material.metallic = 0.0
				material.cull_mode = BaseMaterial3D.CULL_DISABLED
				material.vertex_color_use_as_albedo = not e_casca
				material.albedo_color = Color("#765337") if e_casca else cor_folha
				if original_padrao != null:
					material.albedo_texture = original_padrao.albedo_texture
					material.normal_enabled = original_padrao.normal_enabled
					material.normal_texture = original_padrao.normal_texture
					material.normal_scale = original_padrao.normal_scale
					material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
					if original_padrao.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
						material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
						material.alpha_scissor_threshold = original_padrao.alpha_scissor_threshold
				if not e_casca:
					material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					material.alpha_scissor_threshold = 0.2
				instancia.set_surface_override_material(superficie, material)
	for filho in no.get_children():
		_aplicar_materiais_arvore(filho, variante)


func _criar_arvore_procedural(posicao: Vector2, variante: int) -> void:
	var altura := 3.15 + float(posmod(variante * 7, 5)) * 0.25
	var escala := 1.05 + float(posmod(variante * 3, 5)) * 0.075
	var arvore := Node3D.new()
	arvore.name = "Arvore_%02d" % variante
	arvore.position = Vector3(posicao.x, _altura_terreno(posicao.x, posicao.y), posicao.y)
	# Variação separada de largura, altura e profundidade evita uma floresta clonada.
	arvore.scale = Vector3(
		1.02 + float(posmod(variante * 3, 4)) * 0.075,
		1.04 + float(posmod(variante * 7, 5)) * 0.065,
		0.96 + float(posmod(variante * 11, 4)) * 0.08
	)
	add_child(arvore)
	_criar_raizes_arvore(arvore, variante, escala)

	var tronco_malha := CylinderMesh.new()
	tronco_malha.top_radius = 0.17 * escala
	tronco_malha.bottom_radius = 0.31 * escala
	tronco_malha.height = altura
	var tronco_material := StandardMaterial3D.new()
	tronco_material.albedo_color = Color("#60462f")
	tronco_material.roughness = 1.0
	var tronco := MeshInstance3D.new()
	tronco.name = "Tronco"
	tronco.mesh = tronco_malha
	tronco.material_override = tronco_material
	tronco.position.y = altura * 0.5
	arvore.add_child(tronco)
	_criar_raizes(arvore, escala, variante)

	# Galhos mais grossos e com aberturas irregulares aparecem sob a copa.
	for galho in range(5):
		var ramo_malha := CylinderMesh.new()
		ramo_malha.top_radius = 0.052 * escala
		ramo_malha.bottom_radius = 0.105 * escala
		ramo_malha.height = 1.48 * escala
		var ramo := MeshInstance3D.new()
		ramo.mesh = ramo_malha
		ramo.material_override = tronco_material
		var angulo := float(galho) * TAU / 5.0 + float(variante) * 0.53
		ramo.position = Vector3(cos(angulo) * 0.38, altura * (0.55 + float(galho % 2) * 0.075), sin(angulo) * 0.38)
		ramo.rotation.z = cos(angulo) * 0.94
		ramo.rotation.x = sin(angulo) * 0.94
		arvore.add_child(ramo)

	match posmod(variante, 3):
		0:
			_criar_copa_larga(arvore, altura, escala, variante)
		1:
			_criar_copa_conifera(arvore, altura, escala, variante)
		_:
			_criar_copa_salgueiro(arvore, altura, escala, variante)



func _criar_raizes(arvore: Node3D, escala: float, variante: int) -> void:
	var material_raiz := StandardMaterial3D.new()
	material_raiz.albedo_color = Color("#55402d")
	material_raiz.roughness = 1.0
	for indice in range(5):
		var angulo := float(indice) * TAU / 5.0 + float(variante) * 0.47
		var raiz_malha := CylinderMesh.new()
		raiz_malha.top_radius = 0.035 * escala
		raiz_malha.bottom_radius = 0.16 * escala
		raiz_malha.height = 0.72 * escala
		raiz_malha.radial_segments = 6
		var raiz := MeshInstance3D.new()
		raiz.name = "Raiz_%02d" % indice
		raiz.mesh = raiz_malha
		raiz.material_override = material_raiz
		raiz.position = Vector3(cos(angulo) * 0.24 * escala, 0.17 * escala, sin(angulo) * 0.24 * escala)
		raiz.rotation.z = -cos(angulo) * 0.72
		raiz.rotation.x = sin(angulo) * 0.72
		arvore.add_child(raiz)


func _criar_copa_larga(arvore: Node3D, altura: float, escala: float, variante: int) -> void:
	# Uma malha orgânica principal substitui a antiga coleção de sete esferas iguais.
	var copa := MeshInstance3D.new()
	copa.name = "CopaOrganica"
	copa.mesh = _montar_malha_copa(1.82 * escala, 2.08 * escala, variante)
	copa.material_override = _material_folhas[posmod(variante, _material_folhas.size())]
	copa.position.y = altura * 0.76
	arvore.add_child(copa)

	# Uma única superfície contínua evita o efeito de várias bolas encaixadas.


func _criar_copa_conifera(arvore: Node3D, altura: float, escala: float, variante: int) -> void:
	# Uma malha contínua afunilada evita os degraus separados das antigas camadas.
	var copa := MeshInstance3D.new()
	copa.name = "CopaConifera"
	copa.mesh = _montar_malha_pinheiro(1.58 * escala, 2.85 * escala, variante)
	copa.material_override = _material_folhas[posmod(variante, _material_folhas.size())]
	copa.position.y = altura * 0.40 + 0.28 * escala
	copa.rotation.y = float(variante) * 0.31
	arvore.add_child(copa)


func _montar_malha_pinheiro(raio: float, altura_copa: float, variante: int) -> ArrayMesh:
	var superficie := SurfaceTool.new()
	superficie.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segmentos := 28
	var aneis := 12
	for anel in range(aneis):
		var t0 := float(anel) / float(aneis)
		var t1 := float(anel + 1) / float(aneis)
		for segmento in range(segmentos):
			var a0 := float(segmento) / float(segmentos) * TAU
			var a1 := float(segmento + 1) / float(segmentos) * TAU
			var p00 := _ponto_pinheiro(raio, altura_copa, variante, t0, a0)
			var p10 := _ponto_pinheiro(raio, altura_copa, variante, t1, a0)
			var p01 := _ponto_pinheiro(raio, altura_copa, variante, t0, a1)
			var p11 := _ponto_pinheiro(raio, altura_copa, variante, t1, a1)
			_adicionar_vertice(superficie, p00, Vector2(float(segmento) / segmentos, t0))
			_adicionar_vertice(superficie, p10, Vector2(float(segmento) / segmentos, t1))
			_adicionar_vertice(superficie, p01, Vector2(float(segmento + 1) / segmentos, t0))
			_adicionar_vertice(superficie, p10, Vector2(float(segmento) / segmentos, t1))
			_adicionar_vertice(superficie, p11, Vector2(float(segmento + 1) / segmentos, t1))
			_adicionar_vertice(superficie, p01, Vector2(float(segmento + 1) / segmentos, t0))
	superficie.index()
	superficie.generate_normals()
	return superficie.commit()


func _ponto_pinheiro(raio: float, altura_copa: float, variante: int, t: float, angulo: float) -> Vector3:
	var taper := 0.035 + 0.965 * pow(1.0 - t, 0.78)
	var abertura_base := 0.88 + 0.12 * sin(PI * minf(t * 1.65, 1.0))
	var ruido := _ruido.get_noise_3d(cos(angulo) * 4.2 + float(variante), t * 3.4, sin(angulo) * 4.2)
	var irregularidade := 1.0 + ruido * 0.075 + 0.025 * sin(angulo * 5.0 + float(variante))
	var raio_local := raio * taper * abertura_base * irregularidade
	return Vector3(cos(angulo) * raio_local, t * altura_copa, sin(angulo) * raio_local)


func _criar_copa_salgueiro(arvore: Node3D, altura: float, escala: float, variante: int) -> void:
	var copa := MeshInstance3D.new()
	copa.name = "CopaPendente"
	copa.mesh = _montar_malha_copa(1.58 * escala, 2.12 * escala, variante + 5)
	copa.material_override = _material_folhas[posmod(variante + 2, _material_folhas.size())]
	copa.position.y = altura * 0.78
	copa.scale = Vector3(1.0, 1.04, 1.0)
	arvore.add_child(copa)

	# Frondes estreitas cruzadas descem da copa e criam a silhueta pendente do salgueiro.
	for ramo in range(8):
		var angulo := float(ramo) * TAU / 8.0 + float(variante) * 0.23
		var pendente := MeshInstance3D.new()
		pendente.name = "RamoPendente_%02d" % ramo
		pendente.mesh = _montar_malha_folhagem_pendente(0.19 * escala, 1.42 * escala, variante * 7 + ramo)
		pendente.material_override = _material_folhas[posmod(variante + 2, _material_folhas.size())]
		pendente.position = Vector3(cos(angulo) * 1.08 * escala, altura * 0.77, sin(angulo) * 1.08 * escala)
		pendente.rotation.y = angulo
		arvore.add_child(pendente)


func _montar_malha_folhagem_pendente(largura: float, comprimento: float, variante: int) -> ArrayMesh:
	var superficie := SurfaceTool.new()
	superficie.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segmentos := 7
	for plano in range(2):
		var angulo := float(plano) * PI * 0.5 + float(variante) * 0.17
		var lateral := Vector3(cos(angulo), 0.0, sin(angulo))
		for segmento in range(segmentos):
			var t0 := float(segmento) / float(segmentos)
			var t1 := float(segmento + 1) / float(segmentos)
			var curva0 := Vector3(sin(t0 * 2.2 + float(variante) * 0.31) * 0.11, -t0 * comprimento, cos(t0 * 1.8 + float(variante)) * 0.035)
			var curva1 := Vector3(sin(t1 * 2.2 + float(variante) * 0.31) * 0.11, -t1 * comprimento, cos(t1 * 1.8 + float(variante)) * 0.035)
			var largura0 := largura * (0.08 + 0.92 * sin(PI * pow(t0, 0.72)))
			var largura1 := largura * (0.08 + 0.92 * sin(PI * pow(t1, 0.72)))
			var a := curva0 - lateral * largura0
			var b := curva0 + lateral * largura0
			var d := curva1 - lateral * largura1
			var e := curva1 + lateral * largura1
			_adicionar_vertice(superficie, a, Vector2(0.0, t0))
			_adicionar_vertice(superficie, d, Vector2(0.0, t1))
			_adicionar_vertice(superficie, b, Vector2(1.0, t0))
			_adicionar_vertice(superficie, b, Vector2(1.0, t0))
			_adicionar_vertice(superficie, d, Vector2(0.0, t1))
			_adicionar_vertice(superficie, e, Vector2(1.0, t1))
	superficie.index()
	superficie.generate_normals()
	return superficie.commit()


func _montar_malha_copa(raio: float, altura_copa: float, variante: int) -> ArrayMesh:
	# Superfície radial irregular, com três escalas de ondulação para evitar aparência de esfera lisa.
	var superficie := SurfaceTool.new()
	superficie.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segmentos := 32
	var aneis := 16
	for anel in range(aneis):
		var t0 := float(anel) / float(aneis)
		var t1 := float(anel + 1) / float(aneis)
		for segmento in range(segmentos):
			var a0 := float(segmento) / float(segmentos) * TAU
			var a1 := float(segmento + 1) / float(segmentos) * TAU
			var p00 := _ponto_copa(raio, altura_copa, variante, t0, a0)
			var p10 := _ponto_copa(raio, altura_copa, variante, t1, a0)
			var p01 := _ponto_copa(raio, altura_copa, variante, t0, a1)
			var p11 := _ponto_copa(raio, altura_copa, variante, t1, a1)
			_adicionar_vertice(superficie, p00, Vector2(float(segmento) / segmentos, t0))
			_adicionar_vertice(superficie, p10, Vector2(float(segmento) / segmentos, t1))
			_adicionar_vertice(superficie, p01, Vector2(float(segmento + 1) / segmentos, t0))
			_adicionar_vertice(superficie, p10, Vector2(float(segmento) / segmentos, t1))
			_adicionar_vertice(superficie, p11, Vector2(float(segmento + 1) / segmentos, t1))
			_adicionar_vertice(superficie, p01, Vector2(float(segmento + 1) / segmentos, t0))
	superficie.index()
	superficie.generate_normals()
	return superficie.commit()


func _ponto_copa(raio: float, altura_copa: float, variante: int, t: float, angulo: float) -> Vector3:
	var perfil := 0.025 + 0.975 * pow(maxf(sin(PI * t), 0.0), 0.52)
	var lobos := 1.0 + 0.135 * sin(angulo * 3.0 + float(variante) * 0.71)
	lobos += 0.065 * sin(angulo * 5.0 - float(variante) * 0.53)
	lobos += 0.04 * sin(angulo * 7.0 + t * 5.0)
	var irregularidade := _ruido.get_noise_3d(cos(angulo) * 5.2 + float(variante), t * 5.0, sin(angulo) * 5.2)
	irregularidade += _ruido.get_noise_3d(cos(angulo) * 11.0, t * 10.0 + float(variante), sin(angulo) * 11.0) * 0.32
	lobos *= 1.0 + irregularidade * 0.12
	var variacao_altura := 0.065 * sin(angulo * 3.0 + float(variante)) * sin(PI * t)
	variacao_altura += _ruido.get_noise_3d(cos(angulo) * 4.0, t * 3.0, sin(angulo) * 4.0) * 0.035
	var raio_local := raio * perfil * lobos
	return Vector3(cos(angulo) * raio_local, t * altura_copa + variacao_altura * altura_copa, sin(angulo) * raio_local)


func _criar_arbustos() -> void:
	# Touceiras em pequenos conjuntos deslocados: algumas acompanham o riacho,
	# outras surgem sob as árvores e perto da água, sem formar um anel.
	var posicoes: Array[Vector2] = [
		Vector2(-14.0, -10.2), Vector2(-11.6, -12.8), Vector2(-8.1, -13.6),
		Vector2(-5.0, -9.7), Vector2(-1.9, -12.4),
		Vector2(4.1, -13.4), Vector2(7.4, -12.6), Vector2(10.6, -9.0),
		Vector2(13.4, -5.6), Vector2(14.1, -1.2),
		Vector2(12.2, 3.6), Vector2(10.4, 8.4), Vector2(7.2, 12.6),
		Vector2(3.4, 14.0), Vector2(-1.8, 13.3),
		Vector2(-6.8, 11.7), Vector2(-10.8, 8.4), Vector2(-13.8, 3.4),
		Vector2(-14.2, -2.8), Vector2(-9.4, -4.5),
		# Grupos menores em meia-lua, deixando intervalos de passagem entre eles.
		Vector2(-18.2, -15.0), Vector2(-16.4, -7.0), Vector2(-17.6, 6.8),
		Vector2(-12.0, 17.2), Vector2(-4.0, 18.4), Vector2(5.0, 18.0),
		Vector2(15.8, 13.2), Vector2(17.2, 5.0), Vector2(16.8, -5.8),
		Vector2(11.2, -16.4), Vector2(2.0, -18.0), Vector2(-8.4, -17.4)
	]
	for indice in range(posicoes.size()):
		_criar_arbusto(posicoes[indice], indice)


func _criar_arbusto(posicao: Vector2, variante: int) -> void:
	# Alterna arbustos largos e alongados do MegaKit para evitar as massas
	# esféricas; metade recebe uma planta companheira de escala menor.
	var arbusto := Node3D.new()
	arbusto.name = "Arbusto_%02d" % variante
	arbusto.position = Vector3(posicao.x, _altura_terreno(posicao.x, posicao.y), posicao.y)
	arbusto.rotation.y = float(variante) * 1.618
	add_child(arbusto)

	var indice_modelo := posmod(variante, MODELOS_ARBUSTOS_QUATERNIUS.size())
	var modelo := MODELOS_ARBUSTOS_QUATERNIUS[indice_modelo].instantiate() as Node3D
	modelo.name = "ModeloArbusto"
	modelo.set_meta("variante_modelo", indice_modelo)
	var escala_base: float = [0.84, 1.27, 1.18][indice_modelo]
	escala_base *= 0.94 + float(posmod(variante * 3, 4)) * 0.04
	modelo.scale = Vector3(
		escala_base * (0.92 + float(posmod(variante, 3)) * 0.06),
		escala_base * (0.94 + float(posmod(variante * 2, 3)) * 0.045),
		escala_base * (0.90 + float(posmod(variante * 5, 4)) * 0.055)
	)
	_aplicar_material_arbusto(modelo)
	arbusto.add_child(modelo)

	if posmod(variante, 2) == 0:
		var indice_companheiro := posmod(indice_modelo + 1, MODELOS_ARBUSTOS_QUATERNIUS.size())
		var companheiro := MODELOS_ARBUSTOS_QUATERNIUS[indice_companheiro].instantiate() as Node3D
		companheiro.name = "CompanheiroArbusto"
		var angulo := float(variante) * 2.399963 + 0.8
		companheiro.position = Vector3(cos(angulo) * 0.72, 0.0, sin(angulo) * 0.72)
		companheiro.rotation.y = -angulo * 0.65
		var escala_companheiro: float = 0.44 if indice_companheiro == 0 else 0.70
		companheiro.scale = Vector3.ONE * escala_companheiro
		_aplicar_material_arbusto(companheiro)
		arbusto.add_child(companheiro)


func _aplicar_material_arbusto(no: Node) -> void:
	if no is MeshInstance3D:
		var instancia := no as MeshInstance3D
		# Arbustos próximos mantêm volume e textura, mas não projetam centenas de
		# sombras recortadas sobrepostas; as árvores maiores preservam esse papel.
		instancia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if instancia.mesh != null:
			for superficie in range(instancia.mesh.get_surface_count()):
				var original := instancia.get_active_material(superficie) as StandardMaterial3D
				var material := StandardMaterial3D.new()
				material.albedo_color = Color("#c0cba5")
				material.roughness = 0.98
				material.metallic = 0.0
				material.cull_mode = BaseMaterial3D.CULL_DISABLED
				# Usa a textura original verde, sem multiplicar o vertex color.
				material.vertex_color_use_as_albedo = false
				material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				material.alpha_scissor_threshold = 0.25
				if original != null:
					material.albedo_texture = original.albedo_texture
					material.normal_enabled = original.normal_enabled
					material.normal_texture = original.normal_texture
					material.normal_scale = original.normal_scale
					material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				instancia.set_surface_override_material(superficie, material)
	for filho in no.get_children():
		_aplicar_material_arbusto(filho)


func _criar_vegetacao_rasteira() -> void:
	# Distribuição contínua e determinística: samambaias surgem em manchas
	# irregulares no sub-bosque, preservando o núcleo livre do acampamento.
	var ruido := FastNoiseLite.new()
	ruido.seed = 28062026
	ruido.frequency = 0.17
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX
	var gerador := RandomNumberGenerator.new()
	gerador.seed = 28062027
	var posicoes: Array[Vector2] = []
	for tentativa in range(260):
		# Amostra o prado em coordenadas cartesianas; máscaras deformadas por
		# ruído criam bordas irregulares sem formar um anel concêntrico.
		var posicao := Vector2(
			gerador.randf_range(-23.0, 23.0),
			gerador.randf_range(-23.0, 23.0)
		)
		var distancia_nucleo := Vector2(posicao.x * 0.92, posicao.y * 1.06).length()
		var limite_nucleo := 7.0 + ruido.get_noise_2d(posicao.x * 0.16 + 13.0, posicao.y * 0.16 - 27.0) * 3.0
		var distancia_borda := Vector2(posicao.x * 0.90, posicao.y * 1.08).length()
		var limite_mata := 23.0 + ruido.get_noise_2d(posicao.x * 0.13 - 39.0, posicao.y * 0.13 + 19.0) * 4.2
		if distancia_nucleo < limite_nucleo or distancia_borda > limite_mata:
			continue
		if ruido.get_noise_2d(posicao.x - 31.0, posicao.y + 17.0) < -0.10:
			continue
		var muito_perto := false
		for existente in posicoes:
			if posicao.distance_squared_to(existente) < 2.56:
				muito_perto = true
				break
		if muito_perto:
			continue
		posicoes.append(posicao)
	for indice in range(posicoes.size()):
		var samambaia := Node3D.new()
		samambaia.name = "Samambaia_%02d" % indice
		samambaia.position = Vector3(
			posicoes[indice].x,
			_altura_terreno(posicoes[indice].x, posicoes[indice].y) + 0.015,
			posicoes[indice].y
		)
		samambaia.rotation.y = gerador.randf_range(0.0, TAU)
		_alinhar_ao_relevo(samambaia, posicoes[indice].x, posicoes[indice].y, 0.34)
		var modelo_indice := posmod(indice, MODELOS_SAMAMBAIAS.size())
		var modelo := MODELOS_SAMAMBAIAS[modelo_indice].instantiate() as Node3D
		modelo.name = "ModeloVegetacao"
		var escala := 0.23 if modelo_indice == 0 else 0.34
		escala += gerador.randf_range(-0.035, 0.055)
		modelo.scale = Vector3.ONE * escala
		_anexar_pivo_vento_vegetacao(samambaia, modelo, posicoes[indice].x, posicoes[indice].y)
		add_child(samambaia)


func _anexar_pivo_vento_vegetacao(raiz: Node3D, modelo: Node3D, x: float, z: float) -> void:
	# O pivô move apenas as folhas; a base da planta continua ancorada no relevo.
	# Folhagem baixa usa iluminação ambiente e sombras recebidas, sem custo de
	# shadow caster por folha/tufo em dispositivos móveis.
	_desativar_sombras_recursivo(modelo)
	var pivo := Node3D.new()
	var nome_pivo := "Pivo_Vegetacao"
	if raiz.has_node(nome_pivo):
		# Uma touceira pode conter várias gramíneas; irmãos precisam de nomes únicos.
		nome_pivo = "Pivo_Vegetacao_%03d" % _arvores_vento.size()
	pivo.name = nome_pivo
	raiz.add_child(pivo)
	pivo.add_child(modelo)
	_arvores_vento.append({"pivo": pivo, "x": x, "z": z})

func _desativar_sombras_recursivo(no: Node) -> void:
	if no is GeometryInstance3D:
		(no as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for filho in no.get_children():
		_desativar_sombras_recursivo(filho)


func _alinhar_ao_relevo(no: Node3D, x: float, z: float, intensidade: float = 0.68) -> void:
	# Pequenas plantas acompanham a inclinação local sem alterar sua posição
	# de apoio; a intensidade parcial evita que folhas tombem em encostas fortes.
	var intervalo := 0.35
	var inclinacao_x := (
		_altura_terreno(x + intervalo, z) - _altura_terreno(x - intervalo, z)
	) / (intervalo * 2.0)
	var inclinacao_z := (
		_altura_terreno(x, z + intervalo) - _altura_terreno(x, z - intervalo)
	) / (intervalo * 2.0)
	no.rotation.x += atan(inclinacao_z) * intensidade
	no.rotation.z -= atan(inclinacao_x) * intensidade


func _criar_grama() -> void:
	# Touceiras brotam em manchas assimétricas; nenhum alinhamento sugere
	# estrada ou corredor, e o centro do acampamento continua desimpedido.
	var ruido := FastNoiseLite.new()
	ruido.seed = 29062026
	ruido.frequency = 0.21
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX
	var gerador := RandomNumberGenerator.new()
	gerador.seed = 29062027
	var posicoes: Array[Vector2] = []
	for tentativa in range(240):
		# A cobertura cresce em manchas assimétricas, com clareiras irregulares.
		var posicao := Vector2(
			gerador.randf_range(-22.0, 22.0),
			gerador.randf_range(-22.0, 22.0)
		)
		var distancia_nucleo := Vector2(posicao.x * 1.04, posicao.y * 0.93).length()
		var limite_nucleo := 7.8 + ruido.get_noise_2d(posicao.x * 0.15 - 17.0, posicao.y * 0.15 + 31.0) * 3.1
		var distancia_borda := Vector2(posicao.x * 0.94, posicao.y * 1.05).length()
		var limite_prado := 22.0 + ruido.get_noise_2d(posicao.x * 0.12 + 37.0, posicao.y * 0.12 - 23.0) * 4.0
		if distancia_nucleo < limite_nucleo or distancia_borda > limite_prado:
			continue
		if ruido.get_noise_2d(posicao.x + 43.0, posicao.y - 29.0) < -0.12:
			continue
		var muito_perto := false
		for existente in posicoes:
			if posicao.distance_squared_to(existente) < 4.0:
				muito_perto = true
				break
		if muito_perto:
			continue
		posicoes.append(posicao)
	for indice in range(posicoes.size()):
		var tufo := Node3D.new()
		tufo.name = "Grama_%02d" % indice
		tufo.position = Vector3(
			posicoes[indice].x,
			_altura_terreno(posicoes[indice].x, posicoes[indice].y) + 0.015,
			posicoes[indice].y
		)
		tufo.rotation.y = gerador.randf_range(0.0, TAU)
		_alinhar_ao_relevo(tufo, posicoes[indice].x, posicoes[indice].y)
		var modelo_indice := posmod(indice, MODELOS_GRAMINEAS.size())
		var modelo := MODELOS_GRAMINEAS[modelo_indice].instantiate() as Node3D
		modelo.name = "ModeloVegetacao"
		var escala := 0.72 if modelo_indice == 0 else 0.58
		modelo.scale = Vector3.ONE * (escala + gerador.randf_range(-0.04, 0.11))
		_anexar_pivo_vento_vegetacao(tufo, modelo, posicoes[indice].x, posicoes[indice].y)
		add_child(tufo)

func _criar_flores() -> void:
	# Ilhas floridas surgem por amostragem contínua, sem posições manuais em anel.
	# A densidade acompanha o ruído do solo e mantém o núcleo do acampamento livre.
	var ruido := FastNoiseLite.new()
	ruido.seed = 30062026
	ruido.frequency = 0.24
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX
	var gerador := RandomNumberGenerator.new()
	gerador.seed = 30062027
	var posicoes: Array[Vector2] = []
	for tentativa in range(220):
		# Amostra o prado em coordenadas cartesianas, não em anel ao redor
		# do acampamento. O ruído forma bolsões floridos descontínuos.
		var posicao := Vector2(
			gerador.randf_range(-23.0, 23.0),
			gerador.randf_range(-23.0, 23.0)
		)
		# Núcleo aberto e limite do prado são máscaras deformadas por ruído,
		# não círculos concêntricos: as flores entram e saem em reentrâncias naturais.
		var distancia_nucleo := Vector2(posicao.x * 0.94, posicao.y * 1.08).length()
		var borda_nucleo := 7.2 + ruido.get_noise_2d(posicao.x * 0.17 + 11.0, posicao.y * 0.17 - 29.0) * 3.2
		var distancia_borda := Vector2(posicao.x * 0.91, posicao.y * 1.07).length()
		var limite_prado := 22.8 + ruido.get_noise_2d(posicao.x * 0.13 - 43.0, posicao.y * 0.13 + 17.0) * 4.6
		if distancia_nucleo < borda_nucleo or distancia_borda > limite_prado:
			continue
		if ruido.get_noise_2d(posicao.x + 59.0, posicao.y - 37.0) < 0.02:
			continue
		var muito_perto := false
		for existente in posicoes:
			if posicao.distance_squared_to(existente) < 7.84:
				muito_perto = true
				break
		if muito_perto:
			continue
		posicoes.append(posicao)
	for indice in range(posicoes.size()):
		var canteiro := Node3D.new()
		canteiro.name = "Flores_%02d" % indice
		canteiro.position = Vector3(
			posicoes[indice].x,
			_altura_terreno(posicoes[indice].x, posicoes[indice].y) + 0.02,
			posicoes[indice].y
		)
		canteiro.rotation.y = gerador.randf_range(0.0, TAU)
		_alinhar_ao_relevo(canteiro, posicoes[indice].x, posicoes[indice].y, 0.52)
		var modelo_indice := posmod(indice, MODELOS_FLORES.size())
		var modelo := MODELOS_FLORES[modelo_indice].instantiate() as Node3D
		modelo.name = "ModeloFlores"
		_desativar_sombras_recursivo(modelo)
		modelo.scale = Vector3.ONE * (0.54 + gerador.randf_range(0.0, 0.16))
		canteiro.add_child(modelo)
		add_child(canteiro)


func _criar_cogumelos() -> void:
	# Cogumelos ocupam manchas de umidade irregulares, definidas por ruído
	# contínuo em duas escalas; não formam coroas nem faixas circulares.
	var ruido := FastNoiseLite.new()
	ruido.seed = 4122026
	ruido.frequency = 0.19
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX
	var gerador := RandomNumberGenerator.new()
	gerador.seed = 4122027
	var posicoes: Array[Vector2] = []
	for tentativa in range(420):
		var candidata := Vector2(
			gerador.randf_range(-25.0, 25.0),
			gerador.randf_range(-25.0, 25.0)
		)
		var distancia_nucleo := Vector2(candidata.x * 0.96, candidata.y * 1.04).length()
		var limite_nucleo := 6.8 + ruido.get_noise_2d(candidata.x + 17.0, candidata.y - 31.0) * 3.2
		var distancia_borda := Vector2(candidata.x * 0.91, candidata.y * 1.07).length()
		var limite_prado := 24.0 + ruido.get_noise_2d(candidata.x - 47.0, candidata.y + 23.0) * 4.0
		if distancia_nucleo < limite_nucleo or distancia_borda > limite_prado:
			continue
		if ruido.get_noise_2d(candidata.x + 71.0, candidata.y - 43.0) < -0.12:
			continue
		var muito_perto := false
		for existente in posicoes:
			if candidata.distance_squared_to(existente) < 9.0:
				muito_perto = true
				break
		if muito_perto:
			continue
		posicoes.append(candidata)
	var deslocamentos: Array[Vector3] = [
		Vector3(-0.28, 0.0, 0.08), Vector3(0.22, 0.0, -0.12),
		Vector3(0.03, 0.0, 0.31)
	]
	for indice in range(posicoes.size()):
		var grupo := Node3D.new()
		grupo.name = "Cogumelos_%02d" % indice
		grupo.position = Vector3(
			posicoes[indice].x,
			_altura_terreno(posicoes[indice].x, posicoes[indice].y) + 0.02,
			posicoes[indice].y
		)
		grupo.rotation.y = gerador.randf_range(0.0, TAU)
		_alinhar_ao_relevo(grupo, posicoes[indice].x, posicoes[indice].y, 0.38)
		for cogumelo_indice in range(MODELOS_COGUMELOS.size()):
			var modelo := MODELOS_COGUMELOS[cogumelo_indice].instantiate() as Node3D
			modelo.name = "Cogumelo_%02d" % cogumelo_indice
			_desativar_sombras_recursivo(modelo)
			modelo.position = deslocamentos[cogumelo_indice]
			var escala: float = [1.0, 0.34, 0.48][cogumelo_indice]
			modelo.scale = Vector3.ONE * escala * (0.92 + gerador.randf_range(0.0, 0.16))
			grupo.add_child(modelo)
		add_child(grupo)


func _criar_marco_rochoso_oculto() -> void:
	# Formação natural escondida entre as copas: não é ruína sinalizada,
	# nem ponto luminoso que entregue sua posição à distância.
	var raiz := Node3D.new()
	raiz.name = "Formacao_Rochosa_Oculta"
	raiz.position = Vector3(-20.8, _altura_terreno(-20.8, -22.6), -22.6)
	add_child(raiz)

	var distribuicao: Array[Vector3] = [
		Vector3(-1.35, 0.0, -0.55),
		Vector3(-0.42, 0.0, -1.18),
		Vector3(0.82, 0.0, -0.92),
		Vector3(1.42, 0.0, 0.34),
		Vector3(0.18, 0.0, 1.28)
	]
	for indice in range(distribuicao.size()):
		var pedra := MODELOS_PEDRAS[posmod(indice, MODELOS_PEDRAS.size())].instantiate() as Node3D
		pedra.name = "Rocha_Antiga_%02d" % indice
		pedra.position = distribuicao[indice]
		pedra.rotation.y = float(indice) * 1.37
		var escala: float = float([1.12, 0.78, 1.34, 0.92, 0.68][indice])
		pedra.scale = Vector3(escala, escala * [1.0, 0.78, 1.08, 0.86, 0.72][indice], escala)
		raiz.add_child(pedra)

	var cobertura := MODELOS_SAMAMBAIAS[1].instantiate() as Node3D
	cobertura.name = "Samambaia_Sobre_Rocha"
	cobertura.position = Vector3(-0.72, 0.0, 0.62)
	cobertura.scale = Vector3.ONE * 0.42
	raiz.add_child(cobertura)

	# Pequenos bolsões de vegetação quebram a silhueta das pedras e escondem
	# parcialmente a formação quando vista de longe, sem bloquear a passagem.
	var posicoes_samambaias: Array[Vector3] = [
		Vector3(1.12, 0.0, -0.72),
		Vector3(-1.48, 0.0, 0.88),
		Vector3(0.62, 0.0, 1.42)
	]
	for indice in range(posicoes_samambaias.size()):
		var samambaia := MODELOS_SAMAMBAIAS[posmod(indice, MODELOS_SAMAMBAIAS.size())].instantiate() as Node3D
		samambaia.name = "Samambaia_Base_%02d" % indice
		samambaia.position = posicoes_samambaias[indice]
		samambaia.rotation.y = float(indice) * 1.91
		samambaia.scale = Vector3.ONE * [0.34, 0.40, 0.31][indice]
		raiz.add_child(samambaia)

	var arbusto := MODELOS_ARBUSTOS_QUATERNIUS[1].instantiate() as Node3D
	arbusto.name = "Arbusto_Encobrindo_Rocha"
	arbusto.position = Vector3(1.72, 0.0, -0.42)
	arbusto.rotation.y = 0.73
	arbusto.scale = Vector3.ONE * 0.48
	raiz.add_child(arbusto)


func _aplicar_material_folhas_verdes(no: Node) -> void:
	if no is MeshInstance3D:
		var instancia := no as MeshInstance3D
		if instancia.mesh != null:
			for superficie in range(instancia.mesh.get_surface_count()):
				var original := instancia.get_active_material(superficie) as StandardMaterial3D
				var material := StandardMaterial3D.new()
				material.albedo_color = Color("#c0cba5")
				material.roughness = 0.98
				material.metallic = 0.0
				material.cull_mode = BaseMaterial3D.CULL_DISABLED
				material.vertex_color_use_as_albedo = false
				material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				material.alpha_scissor_threshold = 0.25
				if original != null:
					material.albedo_texture = original.albedo_texture
					material.normal_enabled = original.normal_enabled
					material.normal_texture = original.normal_texture
					material.normal_scale = original.normal_scale
					material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				instancia.set_surface_override_material(superficie, material)
	for filho in no.get_children():
		_aplicar_material_folhas_verdes(filho)



func _criar_manchas_musgo_serapilheira() -> void:
	# Tapetes baixos de musgo e folhas velhas quebram a uniformidade do solo.
	# A malha é única e acompanha o relevo vértice a vértice: detalhe orgânico,
	# sem decalques planos flutuando nem faixas que possam parecer caminhos.
	var gerador := RandomNumberGenerator.new()
	gerador.seed = 8042026
	var superficie := SurfaceTool.new()
	superficie.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quantidade := 0
	var paleta: Array[Color] = [
		Color("#344a2d"), Color("#405437"), Color("#526044"),
		Color("#665b3e"), Color("#756447"), Color("#4b5135")
	]
	for tentativa in range(520):
		var centro := Vector2(
			gerador.randf_range(-27.0, 27.0),
			gerador.randf_range(-27.0, 27.0)
		)
		var distancia_nucleo := Vector2(centro.x * 0.94, centro.y * 1.06).length()
		if distancia_nucleo < 7.8:
			continue
		if _ruido.get_noise_2d(centro.x + 107.0, centro.y - 83.0) < -0.42:
			continue
		# Mantém o leito do riacho legível; as manchas não viram uma margem
		# contínua nem escondem a água e as pedras isoladas.
		var perto_agua := false
		for ponto_rio in PONTOS_RIACHO_UMIDADE:
			if centro.distance_to(ponto_rio) < 2.7:
				perto_agua = true
				break
		if perto_agua:
			continue
		var raio_x := gerador.randf_range(0.24, 0.82)
		var raio_z := raio_x * gerador.randf_range(0.48, 1.28)
		var lados := gerador.randi_range(5, 8)
		var cor_base: Color = paleta[gerador.randi_range(0, paleta.size() - 1)]
		var ponto_centro := Vector3(
			centro.x,
			_altura_terreno(centro.x, centro.y) + 0.018,
			centro.y
		)
		for lado in range(lados):
			var angulo_a := TAU * float(lado) / float(lados) + gerador.randf_range(-0.18, 0.18)
			var angulo_b := TAU * float(lado + 1) / float(lados) + gerador.randf_range(-0.18, 0.18)
			var raio_a := gerador.randf_range(0.76, 1.18)
			var raio_b := gerador.randf_range(0.76, 1.18)
			var ponto_a := centro + Vector2(cos(angulo_a) * raio_x * raio_a, sin(angulo_a) * raio_z * raio_a)
			var ponto_b := centro + Vector2(cos(angulo_b) * raio_x * raio_b, sin(angulo_b) * raio_z * raio_b)
			var vertice_a := Vector3(ponto_a.x, _altura_terreno(ponto_a.x, ponto_a.y) + 0.019, ponto_a.y)
			var vertice_b := Vector3(ponto_b.x, _altura_terreno(ponto_b.x, ponto_b.y) + 0.019, ponto_b.y)
			var variacao_cor := gerador.randf_range(0.88, 1.12)
			superficie.set_color(Color(
				clampf(cor_base.r * variacao_cor, 0.0, 1.0),
				clampf(cor_base.g * variacao_cor, 0.0, 1.0),
				clampf(cor_base.b * variacao_cor, 0.0, 1.0),
				1.0
			))
			superficie.add_vertex(ponto_centro)
			superficie.add_vertex(vertice_b)
			superficie.add_vertex(vertice_a)
			quantidade += 1
	if quantidade == 0:
		return
	superficie.generate_normals()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	material.metallic = 0.0
	material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	superficie.set_material(material)
	var malha := MeshInstance3D.new()
	malha.name = "Musgo_e_Serapilheira"
	malha.mesh = superficie.commit()
	malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(malha)


func _criar_trevos() -> void:
	# Trevos ocupam manchas descontínuas amostradas em coordenadas cartesianas.
	# Máscaras deformadas por ruído preservam o acampamento sem desenhar anéis.
	var ruido := FastNoiseLite.new()
	ruido.seed = 50262026
	ruido.frequency = 0.22
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX
	var gerador := RandomNumberGenerator.new()
	gerador.seed = 50262027
	var posicoes: Array[Vector2] = []
	for tentativa in range(420):
		var candidata := Vector2(
			gerador.randf_range(-23.0, 23.0),
			gerador.randf_range(-23.0, 23.0)
		)
		var distancia_nucleo := Vector2(candidata.x * 0.94, candidata.y * 1.06).length()
		var limite_nucleo := 8.2 + ruido.get_noise_2d(candidata.x - 37.0, candidata.y + 61.0) * 3.1
		var distancia_borda := Vector2(candidata.x * 0.91, candidata.y * 1.08).length()
		var limite_externo := 22.5 + ruido.get_noise_2d(candidata.x + 53.0, candidata.y - 29.0) * 4.0
		if distancia_nucleo < limite_nucleo or distancia_borda > limite_externo:
			continue
		if ruido.get_noise_2d(candidata.x - 19.0, candidata.y + 43.0) < -0.32:
			continue
		var muito_perto := false
		for existente in posicoes:
			if candidata.distance_squared_to(existente) < 3.24:
				muito_perto = true
				break
		if muito_perto:
			continue
		posicoes.append(candidata)
	for indice in range(posicoes.size()):
		var mancha := Node3D.new()
		mancha.name = "Trevos_%02d" % indice
		mancha.position = Vector3(
			posicoes[indice].x,
			_altura_terreno(posicoes[indice].x, posicoes[indice].y) + 0.015,
			posicoes[indice].y
		)
		mancha.rotation.y = gerador.randf_range(0.0, TAU)
		_alinhar_ao_relevo(mancha, posicoes[indice].x, posicoes[indice].y, 0.52)
		for folha_indice in range(2):
			var modelo_indice := posmod(indice + folha_indice, MODELOS_TREVOS.size())
			var modelo := MODELOS_TREVOS[modelo_indice].instantiate() as Node3D
			modelo.name = "ModeloTrevo_%02d" % folha_indice
			modelo.position = Vector3(
				-0.24 if folha_indice == 0 else 0.27,
				0.0,
				0.16 if folha_indice == 0 else -0.18
			)
			modelo.rotation.y = float(folha_indice) * 1.9 + gerador.randf_range(-0.35, 0.35)
			var escala := 0.64 + gerador.randf_range(0.0, 0.225)
			modelo.scale = Vector3.ONE * escala
			_aplicar_material_folhas_verdes(modelo)
			mancha.add_child(modelo)
		add_child(mancha)

func _criar_seixos() -> void:
	# Pedrinhas surgem em bolsões de solo exposto, sem distribuição em coroa.
	var ruido := FastNoiseLite.new()
	ruido.seed = 60262026
	ruido.frequency = 0.20
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX
	var gerador := RandomNumberGenerator.new()
	gerador.seed = 60262027
	var posicoes: Array[Vector2] = []
	for tentativa in range(460):
		var candidata := Vector2(
			gerador.randf_range(-23.0, 23.0),
			gerador.randf_range(-23.0, 23.0)
		)
		var distancia_nucleo := Vector2(candidata.x * 0.95, candidata.y * 1.05).length()
		var limite_nucleo := 8.8 + ruido.get_noise_2d(candidata.x + 73.0, candidata.y - 29.0) * 3.0
		var distancia_borda := Vector2(candidata.x * 0.90, candidata.y * 1.08).length()
		var limite_externo := 23.0 + ruido.get_noise_2d(candidata.x - 41.0, candidata.y + 67.0) * 4.2
		if distancia_nucleo < limite_nucleo or distancia_borda > limite_externo:
			continue
		if ruido.get_noise_2d(candidata.x + 73.0, candidata.y - 29.0) < -0.24:
			continue
		var muito_perto := false
		for existente in posicoes:
			if candidata.distance_squared_to(existente) < 5.06:
				muito_perto = true
				break
		if muito_perto:
			continue
		posicoes.append(candidata)
	var deslocamentos: Array[Vector3] = [
		Vector3(-0.23, 0.0, 0.06),
		Vector3(0.20, 0.0, -0.13),
		Vector3(0.02, 0.0, 0.25)
	]
	for indice in range(posicoes.size()):
		var grupo := Node3D.new()
		grupo.name = "Seixos_%02d" % indice
		grupo.position = Vector3(
			posicoes[indice].x,
			_altura_terreno(posicoes[indice].x, posicoes[indice].y) + 0.02,
			posicoes[indice].y
		)
		grupo.rotation.y = gerador.randf_range(0.0, TAU)
		_alinhar_ao_relevo(grupo, posicoes[indice].x, posicoes[indice].y, 0.18)
		for seixo_indice in range(3):
			var modelo_indice := posmod(indice + seixo_indice, MODELOS_SEIXOS.size())
			var modelo := MODELOS_SEIXOS[modelo_indice].instantiate() as Node3D
			modelo.name = "ModeloSeixo_%02d" % seixo_indice
			modelo.position = deslocamentos[seixo_indice]
			modelo.rotation.y = gerador.randf_range(0.0, TAU)
			var escala := 1.15 + gerador.randf_range(0.0, 0.66)
			modelo.scale = Vector3.ONE * escala
			grupo.add_child(modelo)
		add_child(grupo)

func _criar_seixos_riacho() -> void:
	# Cascalho irregular nas margens integra o riacho ao terreno, sem formar
	# uma faixa contínua que possa ser confundida com estrada ou trilha.
	var pontos := PackedVector2Array([
		Vector2(-16.0, -15.5), Vector2(-13.0, -12.4),
		Vector2(-10.8, -8.7), Vector2(-10.2, -4.8),
		Vector2(-8.4, -1.0), Vector2(-7.5, 3.0),
		Vector2(-8.6, 6.8), Vector2(-11.0, 10.4),
		Vector2(-13.8, 15.5)
	])
	pontos = _suavizar_curva_agua(pontos, 18)
	var gerador := RandomNumberGenerator.new()
	gerador.seed = 7122026
	var criados := 0
	# Intervalos sorteados evitam que as pedras formem pares em cadência fixa.
	var indice := gerador.randi_range(2, 5)
	while indice < pontos.size() - 2:
		var anterior: Vector2 = pontos[indice - 1]
		var seguinte: Vector2 = pontos[indice + 1]
		var tangente := (seguinte - anterior).normalized()
		var normal := Vector2(-tangente.y, tangente.x)
		for lado in [-1.0, 1.0]:
			if gerador.randf() < 0.24:
				continue
			var centro: Vector2 = pontos[indice] + normal * lado * gerador.randf_range(2.05, 3.65)
			var grupo := Node3D.new()
			grupo.name = "Seixos_Riacho_%02d" % criados
			grupo.position = Vector3(
				centro.x,
				_altura_terreno(centro.x, centro.y) + 0.035,
				centro.y
			)
			grupo.rotation.y = gerador.randf_range(0.0, TAU)
			_alinhar_ao_relevo(grupo, centro.x, centro.y, 0.16)
			var quantidade := gerador.randi_range(2, 3)
			for pedra_indice in range(quantidade):
				var modelo_indice := gerador.randi_range(0, MODELOS_SEIXOS.size() - 1)
				var modelo := MODELOS_SEIXOS[modelo_indice].instantiate() as Node3D
				modelo.name = "SeixoMargem_%02d" % pedra_indice
				modelo.position = Vector3(
					gerador.randf_range(-0.34, 0.34),
					0.0,
					gerador.randf_range(-0.28, 0.28)
				)
				modelo.rotation.y = gerador.randf_range(0.0, TAU)
				var escala := gerador.randf_range(0.62, 1.12)
				modelo.scale = Vector3.ONE * escala
				grupo.add_child(modelo)
			add_child(grupo)
			criados += 1
		indice += gerador.randi_range(4, 9)



func _criar_galhos_caidos() -> void:
	# Galhos finos quebram a repetição dos tapetes de solo sem criar trilhas.
	# Cada peça é assentada no relevo e reunida numa única superfície.
	var gerador := RandomNumberGenerator.new()
	gerador.seed = 9142026
	var superficie := SurfaceTool.new()
	superficie.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quantidade := 0
	for tentativa in range(180):
		var centro := Vector2(gerador.randf_range(-27.0, 27.0), gerador.randf_range(-27.0, 27.0))
		var distancia_nucleo := Vector2(centro.x * 0.94, centro.y * 1.06).length()
		if distancia_nucleo < 8.6:
			continue
		if _ruido_solo.get_noise_2d(centro.x + 137.0, centro.y - 91.0) < -0.24:
			continue
		var perto_agua := false
		for ponto_rio in PONTOS_RIACHO_UMIDADE:
			if centro.distance_to(ponto_rio) < 2.9:
				perto_agua = true
				break
		if perto_agua:
			continue
		var comprimento := gerador.randf_range(0.48, 1.35)
		var largura := gerador.randf_range(0.018, 0.038)
		var direcao := Vector2.RIGHT.rotated(gerador.randf_range(0.0, TAU))
		var curvatura := gerador.randf_range(-0.16, 0.16)
		var cor := Color("#493a29").lerp(Color("#756044"), gerador.randf_range(0.0, 0.42))
		for segmento in range(4):
			var t0 := float(segmento) / 4.0
			var t1 := float(segmento + 1) / 4.0
			var lateral0 := direcao.orthogonal() * (curvatura * t0 * t0)
			var lateral1 := direcao.orthogonal() * (curvatura * t1 * t1)
			var centro_a := centro + direcao * (comprimento * (t0 - 0.5)) + lateral0
			var centro_b := centro + direcao * (comprimento * (t1 - 0.5)) + lateral1
			var raio_a := largura * lerpf(1.0, 0.24, t0)
			var raio_b := largura * lerpf(1.0, 0.24, t1)
			var a_l := centro_a + direcao.orthogonal() * raio_a
			var a_r := centro_a - direcao.orthogonal() * raio_a
			var b_l := centro_b + direcao.orthogonal() * raio_b
			var b_r := centro_b - direcao.orthogonal() * raio_b
			var a_y := _altura_terreno(centro_a.x, centro_a.y) + 0.035
			var b_y := _altura_terreno(centro_b.x, centro_b.y) + 0.035
			superficie.set_color(cor)
			superficie.add_vertex(Vector3(a_l.x, a_y, a_l.y))
			superficie.add_vertex(Vector3(a_r.x, a_y, a_r.y))
			superficie.add_vertex(Vector3(b_l.x, b_y, b_l.y))
			superficie.add_vertex(Vector3(a_r.x, a_y, a_r.y))
			superficie.add_vertex(Vector3(b_r.x, b_y, b_r.y))
			superficie.add_vertex(Vector3(b_l.x, b_y, b_l.y))
		quantidade += 1
	if quantidade == 0:
		return
	superficie.generate_normals()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	material.metallic = 0.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var galhos := MeshInstance3D.new()
	galhos.name = "Galhos_Caidos"
	galhos.mesh = superficie.commit()
	galhos.material_override = material
	galhos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(galhos)




func _criar_touceiras_juncos_riacho() -> void:
	# Juncos e gramíneas altas surgem em pequenas ilhas nas zonas úmidas.
	# A amostragem é cartesiana e condicionada pela umidade: nada de fileiras
	# seguindo o riacho, cercas vegetais ou corredores artificiais.
	var ruido := FastNoiseLite.new()
	ruido.seed = 41212026
	ruido.frequency = 0.31
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX
	var gerador := RandomNumberGenerator.new()
	gerador.seed = 41212027
	var posicoes: Array[Vector2] = []
	for tentativa in range(360):
		var centro := Vector2(
			gerador.randf_range(-21.0, 21.0),
			gerador.randf_range(-21.0, 21.0)
		)
		if centro.length() < 8.8:
			continue
		var umidade := _influencia_umidade_riacho(centro.x, centro.y)
		if umidade < 0.30 or umidade > 0.93:
			continue
		if ruido.get_noise_2d(centro.x + 71.0, centro.y - 43.0) < -0.16:
			continue
		var repetida := false
		for existente in posicoes:
			if centro.distance_squared_to(existente) < 2.25:
				repetida = true
				break
		if repetida:
			continue
		posicoes.append(centro)
	for indice in range(posicoes.size()):
		var centro: Vector2 = posicoes[indice]
		var touceira := Node3D.new()
		touceira.name = "Junco_Riacho_%02d" % indice
		touceira.position = Vector3(
			centro.x,
			_altura_terreno(centro.x, centro.y) + 0.018,
			centro.y
		)
		touceira.rotation.y = gerador.randf_range(0.0, TAU)
		_alinhar_ao_relevo(touceira, centro.x, centro.y, 0.42)
		var quantidade := gerador.randi_range(2, 4)
		for broto in range(quantidade):
			var modelo_indice := 1 if gerador.randf() < 0.72 else 0
			var modelo := MODELOS_GRAMINEAS[modelo_indice].instantiate() as Node3D
			modelo.name = "Broto_%02d" % broto
			modelo.position = Vector3(
				gerador.randf_range(-0.24, 0.24),
				0.0,
				gerador.randf_range(-0.22, 0.22)
			)
			modelo.rotation.y = gerador.randf_range(0.0, TAU)
			var escala := gerador.randf_range(0.62, 0.94) if modelo_indice == 1 else gerador.randf_range(0.48, 0.72)
			modelo.scale = Vector3(escala * 0.82, escala, escala * 0.82)
			touceira.add_child(modelo)
		add_child(touceira)


func _criar_manchas_lodo_margem() -> void:
	# Pequenas ilhas de terra escura aparecem onde a umidade do riacho alcança
	# o prado. São manchas separadas, nunca uma faixa contínua ou caminho.
	var gerador := RandomNumberGenerator.new()
	gerador.seed = 12042026
	var superficie := SurfaceTool.new()
	superficie.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quantidade := 0
	var paleta: Array[Color] = [
		Color("#354333"), Color("#3d4935"), Color("#484b36"),
		Color("#514b37"), Color("#3b4637")
	]
	for tentativa in range(260):
		var centro := Vector2(
			gerador.randf_range(-24.0, 24.0),
			gerador.randf_range(-24.0, 24.0)
		)
		if centro.length() < 8.4:
			continue
		var umidade := _influencia_umidade_riacho(centro.x, centro.y)
		if umidade < 0.10 or umidade > 0.78:
			continue
		if _ruido_solo.get_noise_2d(centro.x + 83.0, centro.y - 121.0) < -0.18:
			continue
		var raio_x := gerador.randf_range(0.22, 0.72)
		var raio_z := raio_x * gerador.randf_range(0.52, 1.42)
		var lados := gerador.randi_range(5, 9)
		var cor_base: Color = paleta[gerador.randi_range(0, paleta.size() - 1)]
		var centro_y := _altura_terreno(centro.x, centro.y) + 0.023
		var ponto_centro := Vector3(centro.x, centro_y, centro.y)
		for lado in range(lados):
			var angulo_a := TAU * float(lado) / float(lados) + gerador.randf_range(-0.22, 0.22)
			var angulo_b := TAU * float(lado + 1) / float(lados) + gerador.randf_range(-0.22, 0.22)
			var escala_a := gerador.randf_range(0.72, 1.20)
			var escala_b := gerador.randf_range(0.72, 1.20)
			var ponto_a := centro + Vector2(cos(angulo_a) * raio_x * escala_a, sin(angulo_a) * raio_z * escala_a)
			var ponto_b := centro + Vector2(cos(angulo_b) * raio_x * escala_b, sin(angulo_b) * raio_z * escala_b)
			var va := Vector3(ponto_a.x, _altura_terreno(ponto_a.x, ponto_a.y) + 0.024, ponto_a.y)
			var vb := Vector3(ponto_b.x, _altura_terreno(ponto_b.x, ponto_b.y) + 0.024, ponto_b.y)
			var variacao := gerador.randf_range(0.90, 1.08)
			superficie.set_color(Color(
				clampf(cor_base.r * variacao, 0.0, 1.0),
				clampf(cor_base.g * variacao, 0.0, 1.0),
				clampf(cor_base.b * variacao, 0.0, 1.0),
				1.0
			))
			superficie.add_vertex(ponto_centro)
			superficie.add_vertex(vb)
			superficie.add_vertex(va)
			quantidade += 1
	if quantidade == 0:
		return
	superficie.generate_normals()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	material.metallic = 0.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var manchas := MeshInstance3D.new()
	manchas.name = "Manchas_Terra_Umida"
	manchas.mesh = superficie.commit()
	manchas.material_override = material
	manchas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(manchas)


func _criar_pedras() -> void:
	# Rochas facetadas do MegaKit substituem os antigos elipsoides genéricos.
	var posicoes: Array[Vector2] = [
		Vector2(-11.7, -7.5), Vector2(-13.0, 0.0), Vector2(-11.8, 7.2),
		Vector2(-7.9, 12.4), Vector2(7.7, -12.0), Vector2(12.0, -9.0),
		Vector2(13.0, 4.0), Vector2(10.2, 11.2), Vector2(-2.8, 12.0)
	]
	for indice in range(posicoes.size()):
		var pedra := Node3D.new()
		pedra.name = "Pedra_%02d" % indice
		pedra.position = Vector3(
			posicoes[indice].x,
			_altura_terreno(posicoes[indice].x, posicoes[indice].y) + 0.025,
			posicoes[indice].y
		)
		pedra.rotation.y = float(indice) * 1.73
		_alinhar_ao_relevo(pedra, posicoes[indice].x, posicoes[indice].y, 0.14)
		var modelo_indice := posmod(indice, MODELOS_PEDRAS.size())
		var modelo := MODELOS_PEDRAS[modelo_indice].instantiate() as Node3D
		modelo.name = "ModeloPedra"
		var escala: float = 0.27 if modelo_indice == 0 else 0.43
		modelo.scale = Vector3.ONE * (escala + float(indice % 3) * 0.025)
		pedra.add_child(modelo)
		add_child(pedra)
