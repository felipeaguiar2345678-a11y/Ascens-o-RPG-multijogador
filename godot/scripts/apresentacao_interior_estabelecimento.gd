extends CanvasLayer

signal interacao_servico_solicitada(estabelecimento_id: String)
## Renderiza o interior 3D compartilhado sem substituir o personagem 2D autoritativo.
## O avatar 2D é projetado sobre o cenário 3D; a posição enviada ao servidor continua local.

const AVATAR = preload("res://scripts/avatar_personagem.gd")
const CATALOGO = preload("res://scripts/sistema_estabelecimentos_aurelia.gd")
const TAMANHO_INTERIOR := Vector2(240.0, 200.0)
const TAMANHO_VIEWPORT := Vector2i(1280, 720)

var viewport_interior: SubViewport
var container_interior: SubViewportContainer
var interior_cena: Node3D
var camera_interior: Camera3D
var camada_atores: Node2D
var ator_jogador: CharacterBody2D
var avatar_local: Node2D
var avatares_remotos: Dictionary = {}
var etiquetas_remotas: Dictionary = {}
var posicoes_remotas: Dictionary = {}
var camada_controles: CanvasLayer
var estabelecimento_id := ""
var avatar_npc: Node2D
var etiqueta_npc: Label
var botao_interagir_npc: Button
var alvo_camera := Vector3.ZERO
var posicao_local_atual := Vector2(120.0, 160.0)
var suavizacao_camera := 8.0
var posicao_npc_local := Vector2(120.0, 112.0)


func configurar(id: String, jogador: CharacterBody2D) -> bool:
	if not CATALOGO.ESTABELECIMENTOS.has(id) or not is_instance_valid(jogador):
		return false
	estabelecimento_id = id
	ator_jogador = jogador
	layer = 100
	container_interior = SubViewportContainer.new()
	container_interior.name = "ViewportInterior"
	container_interior.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	container_interior.stretch = true
	add_child(container_interior)

	viewport_interior = SubViewport.new()
	viewport_interior.name = "RenderInterior3D"
	viewport_interior.size = TAMANHO_VIEWPORT
	viewport_interior.transparent_bg = false
	viewport_interior.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container_interior.add_child(viewport_interior)

	var cena_path := str(CATALOGO.obter_estabelecimento(id).get("cena_interior", ""))
	var recurso := load(cena_path) as PackedScene
	if recurso == null:
		push_error("Não foi possível carregar o interior 3D: " + cena_path)
		return false
	var interior := recurso.instantiate() as Node3D
	if interior == null:
		return false
	interior_cena = interior
	viewport_interior.add_child(interior)

	var ambiente := WorldEnvironment.new()
	var ambiente_dados := Environment.new()
	ambiente_dados.background_mode = Environment.BG_COLOR
	ambiente_dados.background_color = Color("#18231f")
	ambiente_dados.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente_dados.ambient_light_color = Color("#d9c9a9")
	ambiente_dados.ambient_light_energy = 0.50
	ambiente.environment = ambiente_dados
	viewport_interior.add_child(ambiente)

	var luz := DirectionalLight3D.new()
	luz.name = "LuzInterior"
	luz.rotation_degrees = Vector3(-48.0, -24.0, 0.0)
	luz.light_energy = 0.85
	luz.shadow_enabled = true
	viewport_interior.add_child(luz)

	camera_interior = Camera3D.new()
	camera_interior.name = "CameraInterior"
	camera_interior.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera_interior.size = 9.6
	camera_interior.position = Vector3(0.0, 14.0, 11.0)
	camera_interior.current = true
	viewport_interior.add_child(camera_interior)
	camera_interior.look_at(Vector3(0.0, 0.0, 0.0), Vector3.UP)
	alvo_camera = Vector3.ZERO

	camada_atores = Node2D.new()
	camada_atores.name = "AtoresProjetados"
	add_child(camada_atores)
	_criar_npc_estabelecimento()
	camada_controles = get_parent().get_node_or_null("InterfaceMovimento") as CanvasLayer
	if is_instance_valid(camada_controles):
		camada_controles.layer = 110

	avatar_local = jogador.get_node_or_null("AvatarPersonagem") as Node2D
	if is_instance_valid(avatar_local):
		jogador.remove_child(avatar_local)
		camada_atores.add_child(avatar_local)
		avatar_local.z_index = 20
		_atualizar_posicao_local(jogador.global_position)
		# A primeira composição é aplicada imediatamente. Sem isso, a captura e os
		# primeiros instantes de entrada mostram atores projetados pela câmera
		# ainda apontada para a origem do salão, antes da suavização terminar.
		alvo_camera = _coordenada_mundo_interior(posicao_local_atual) + Vector3(0.0, 0.0, -1.0)
		camera_interior.position = alvo_camera + Vector3(0.0, 14.0, 11.0)
		camera_interior.look_at(alvo_camera, Vector3.UP)
	var camera_2d := jogador.get_node_or_null("Camera2D") as Camera2D
	if is_instance_valid(camera_2d):
		camera_2d.enabled = false
	jogador.visible = false
	return true



static func obter_perfil_visual_npc(id: String) -> Dictionary:
	# Identidades visuais próprias: sexo, raça, cabelo e anatomia diferenciam
	# os oito moradores sem alterar atributos ou progressão de personagens.
	# Os tipos de orelha usam os aliases aceitos pelo renderizador de avatar.
	var perfis := {
		"aurelia_ferraria": {
			"racaId": "anao", "sexo": "masculino", "aparenciaId": "cabelo_curto",
			"anatomiaRacial": {"altura": 0.88, "porte": "robusto", "orelhas": "humanas"}
		},
		"aurelia_clinica": {
			"racaId": "humano", "sexo": "feminino", "aparenciaId": "cabelo_longo_prateado",
			"anatomiaRacial": {"altura": 1.02, "porte": "esguio", "orelhas": "humanas"}
		},
		"aurelia_mercado_armas": {
			"racaId": "humano", "sexo": "masculino", "aparenciaId": "cicatriz",
			"anatomiaRacial": {"altura": 1.08, "porte": "muito_forte", "orelhas": "humanas"}
		},
		"aurelia_mercado_armaduras": {
			"racaId": "anao", "sexo": "feminino", "aparenciaId": "trancas_ruivo",
			"anatomiaRacial": {"altura": 0.9, "porte": "baixo_robusto", "orelhas": "humanas"}
		},
		"aurelia_alquimia": {
			"racaId": "elfo", "sexo": "feminino", "aparenciaId": "cabelo_ondulado_ruivo",
			"anatomiaRacial": {"altura": 1.12, "porte": "esguio", "orelhas": "elficas_pontudas"}
		},
		"aurelia_guilda": {
			"racaId": "orc", "sexo": "masculino", "aparenciaId": "cabelo_curto",
			"anatomiaRacial": {"altura": 1.14, "porte": "muito_forte", "orelhas": "orc"}
		},
		"aurelia_biblioteca": {
			"racaId": "elfo", "sexo": "feminino", "aparenciaId": "cabelo_longo_prateado",
			"anatomiaRacial": {"altura": 1.08, "porte": "leve", "orelhas": "alongadas"}
		},
		"aurelia_estalagem": {
			"racaId": "silvestre", "sexo": "feminino", "aparenciaId": "rabo_cavalo",
			"anatomiaRacial": {"altura": 0.98, "porte": "medio", "orelhas": "pontudas_sutis"}
		}
	}
	if not perfis.has(id):
		return {}
	var perfil: Dictionary = perfis[id].duplicate(true)
	var vestimentas := {
		"aurelia_ferraria": {"torso": "peitoral_casca", "pernas": "calcas_couro", "pes": "botas_raiz", "maos": "luvas_couro", "cinto": "cinto_viajante"},
		"aurelia_clinica": {"torso": "peitoral_malha", "pernas": "calcas_fibra", "pes": "botas_caminhante", "costas": "manto_folhas"},
		"aurelia_mercado_armas": {"torso": "peitoral_placas", "pernas": "calcas_couro", "pes": "botas_placas", "maos": "manoplas_placas"},
		"aurelia_mercado_armaduras": {"torso": "peitoral_casca", "pernas": "calcas_fibra", "pes": "botas_raiz", "maos": "luvas_cipo"},
		"aurelia_alquimia": {"torso": "peitoral_malha", "pernas": "calcas_fibra", "pes": "botas_raiz", "costas": "manto_arcano"},
		"aurelia_guilda": {"torso": "peitoral_placas", "pernas": "calcas_couro", "pes": "botas_placas", "maos": "manoplas_placas", "costas": "manto_folhas"},
		"aurelia_biblioteca": {"torso": "peitoral_malha", "pernas": "calcas_fibra", "pes": "botas_caminhante", "costas": "manto_arcano"},
		"aurelia_estalagem": {"torso": "peitoral_couro", "pernas": "calcas_fibra", "pes": "botas_raiz", "costas": "manto_folhas"}
	}
	perfil["equipamentos"] = vestimentas[id].duplicate(true)
	return perfil


func _criar_npc_estabelecimento() -> void:
	var aparencia := obter_perfil_visual_npc(estabelecimento_id)
	avatar_npc = AVATAR.new() as Node2D
	avatar_npc.name = "NPC_" + estabelecimento_id
	avatar_npc.configurar(aparencia)
	avatar_npc.position = _projetar_posicao(posicao_npc_local)
	avatar_npc.z_index = 18
	camada_atores.add_child(avatar_npc)
	etiqueta_npc = Label.new()
	etiqueta_npc.name = "NomeNPC"
	etiqueta_npc.text = _obter_nome_npc()
	etiqueta_npc.add_theme_font_size_override("font_size", 9)
	etiqueta_npc.add_theme_color_override("font_color", Color("#f4dfb2"))
	etiqueta_npc.add_theme_color_override("font_shadow_color", Color("#241d18"))
	etiqueta_npc.add_theme_constant_override("shadow_offset_x", 1)
	etiqueta_npc.add_theme_constant_override("shadow_offset_y", 1)
	camada_atores.add_child(etiqueta_npc)
	_atualizar_etiqueta_npc()

	botao_interagir_npc = Button.new()
	botao_interagir_npc.name = "FalarComNPC"
	botao_interagir_npc.text = "Falar"
	botao_interagir_npc.anchor_left = 1.0
	botao_interagir_npc.anchor_right = 1.0
	botao_interagir_npc.anchor_top = 1.0
	botao_interagir_npc.anchor_bottom = 1.0
	botao_interagir_npc.offset_left = -126.0
	botao_interagir_npc.offset_right = -18.0
	botao_interagir_npc.offset_top = -134.0
	botao_interagir_npc.offset_bottom = -86.0
	botao_interagir_npc.custom_minimum_size = Vector2(108.0, 48.0)
	botao_interagir_npc.visible = false
	botao_interagir_npc.add_theme_font_size_override("font_size", 12)
	botao_interagir_npc.pressed.connect(func() -> void: interacao_servico_solicitada.emit(estabelecimento_id))
	add_child(botao_interagir_npc)


func _obter_nome_npc() -> String:
	match estabelecimento_id:
		"aurelia_ferraria":
			return "Bram • Ferreiro"
		"aurelia_clinica":
			return "Maelis • Curandeira"
		"aurelia_mercado_armas":
			return "Darian • Armeiro"
		"aurelia_mercado_armaduras":
			return "Helga • Armeira"
		"aurelia_alquimia":
			return "Elyra • Alquimista"
		"aurelia_guilda":
			return "Orven • Guilda"
		"aurelia_biblioteca":
			return "Selen • Bibliotecária"
		"aurelia_estalagem":
			return "Mira • Estalajadeira"
	return "Morador de Aurélia"


func atualizar_posicao_local(posicao: Vector2) -> void:
	_atualizar_posicao_local(posicao)


func atualizar_snapshot(jogadores: Array) -> void:
	var presentes: Dictionary = {}
	for registro in jogadores:
		if not (registro is Dictionary):
			continue
		var peer_id := int(registro.get("peer_id", 0))
		if peer_id <= 0 or peer_id == multiplayer.get_unique_id():
			continue
		presentes[peer_id] = true
		var avatar: Node2D
		if avatares_remotos.has(peer_id):
			avatar = avatares_remotos[peer_id] as Node2D
		else:
			avatar = AVATAR.new() as Node2D
			avatar.name = "AvatarInterior_%d" % peer_id
			camada_atores.add_child(avatar)
			avatar.z_index = 19
			avatares_remotos[peer_id] = avatar
			var etiqueta := Label.new()
			etiqueta.name = "NomeInterior_%d" % peer_id
			etiqueta.add_theme_font_size_override("font_size", 9)
			etiqueta.add_theme_color_override("font_color", Color("#f4dfb2"))
			etiqueta.add_theme_color_override("font_shadow_color", Color("#241d18"))
			etiqueta.add_theme_constant_override("shadow_offset_x", 1)
			etiqueta.add_theme_constant_override("shadow_offset_y", 1)
			camada_atores.add_child(etiqueta)
			etiquetas_remotas[peer_id] = etiqueta
		avatar.configurar(registro.get("perfil_visual", {}))
		var posicao: Vector2 = registro.get("posicao_local", Vector2(120.0, 160.0))
		posicoes_remotas[peer_id] = posicao
		avatar.position = _projetar_posicao(posicao)
		var nome := str(registro.get("perfil_visual", {}).get("nome", "Aventureiro"))
		var etiqueta_atual: Label = etiquetas_remotas[peer_id]
		etiqueta_atual.text = nome
		etiqueta_atual.position = avatar.position + Vector2(-36.0, -28.0)
	for peer_var in avatares_remotos.keys():
		var peer_id := int(peer_var)
		if presentes.has(peer_id):
			continue
		var avatar_antigo: Node = avatares_remotos[peer_id]
		var etiqueta_antiga: Node = etiquetas_remotas.get(peer_id)
		avatares_remotos.erase(peer_id)
		etiquetas_remotas.erase(peer_id)
		posicoes_remotas.erase(peer_id)
		if is_instance_valid(avatar_antigo):
			avatar_antigo.queue_free()
		if is_instance_valid(etiqueta_antiga):
			etiqueta_antiga.queue_free()


func esta_na_area_de_saida(posicao: Vector2) -> bool:
	return posicao.y >= 172.0 and absf(posicao.x - 120.0) <= 22.0


func desmontar() -> void:
	if is_instance_valid(avatar_local) and is_instance_valid(ator_jogador):
		if is_instance_valid(avatar_local.get_parent()):
			avatar_local.get_parent().remove_child(avatar_local)
		ator_jogador.add_child(avatar_local)
		avatar_local.position = Vector2.ZERO
		avatar_local.z_index = 0
	if is_instance_valid(ator_jogador):
		ator_jogador.visible = true
		var camera_2d := ator_jogador.get_node_or_null("Camera2D") as Camera2D
		if is_instance_valid(camera_2d):
			camera_2d.enabled = true
	if is_instance_valid(camada_controles):
		camada_controles.layer = 1


func _process(delta: float) -> void:
	if not is_instance_valid(camera_interior) or not is_instance_valid(ator_jogador):
		return
	var alvo := _coordenada_mundo_interior(posicao_local_atual)
	# Mantém o personagem no terço inferior da composição, deixando espaço
	# visível à frente para NPCs, balcões e interações sem cortar os avatares.
	var alvo_enquadramento := alvo + Vector3(0.0, 0.0, -1.0)
	var deslocamento_camera := Vector3(0.0, 14.0, 11.0)
	camera_interior.position = camera_interior.position.lerp(alvo_enquadramento + deslocamento_camera, 1.0 - exp(-suavizacao_camera * delta))
	camera_interior.look_at(alvo_enquadramento, Vector3.UP)
	if is_instance_valid(avatar_local):
		avatar_local.position = _projetar_posicao(posicao_local_atual)
	if is_instance_valid(avatar_npc):
		avatar_npc.position = _projetar_posicao(posicao_npc_local)
	_atualizar_etiqueta_npc()
	for peer_var in avatares_remotos.keys():
		var peer_id := int(peer_var)
		var avatar := avatares_remotos[peer_id] as Node2D
		var etiqueta := etiquetas_remotas.get(peer_id) as Label
		var posicao: Vector2 = posicoes_remotas.get(peer_id, Vector2(120.0, 160.0))
		if is_instance_valid(avatar):
			avatar.position = _projetar_posicao(posicao)
		if is_instance_valid(etiqueta) and is_instance_valid(avatar):
			etiqueta.position = avatar.position + Vector2(-36.0, -33.0)


func _atualizar_etiqueta_npc() -> void:
	if is_instance_valid(etiqueta_npc) and is_instance_valid(avatar_npc):
		etiqueta_npc.position = avatar_npc.position + Vector2(-42.0, -34.0)


func _coordenada_mundo_interior(posicao: Vector2) -> Vector3:
	var x := (posicao.x / TAMANHO_INTERIOR.x) * 12.0 - 6.0
	var z := (posicao.y / TAMANHO_INTERIOR.y) * 10.0 - 5.0
	return Vector3(x, 0.0, z)


func _atualizar_posicao_local(posicao: Vector2) -> void:
	posicao_local_atual = posicao
	alvo_camera = _coordenada_mundo_interior(posicao)
	if is_instance_valid(botao_interagir_npc):
		botao_interagir_npc.visible = posicao.distance_to(posicao_npc_local) <= 52.0
	if is_instance_valid(interior_cena) and interior_cena.has_method("definir_porta_aberta"):
		var aproximando_da_saida := posicao.y >= 132.0 and absf(posicao.x - 120.0) <= 42.0
		interior_cena.call("definir_porta_aberta", aproximando_da_saida)


func _projetar_posicao(posicao: Vector2) -> Vector2:
	if not is_instance_valid(camera_interior):
		return Vector2.ZERO
	var x := (posicao.x / TAMANHO_INTERIOR.x) * 12.0 - 6.0
	var z := (posicao.y / TAMANHO_INTERIOR.y) * 10.0 - 5.0
	var projetada := camera_interior.unproject_position(Vector3(x, 0.025, z))
	# A câmera projeta em pixels do SubViewport (1280x720), enquanto a camada
	# de atores ocupa o viewport principal. Converte para a resolução real da
	# tela, sem reduzir arbitrariamente as posições à metade.
	# O SubViewport pode ocupar uma área diferente do viewport principal
	# (redimensionamento, letterbox ou interface em resoluções móveis). A
	# projeção precisa respeitar exatamente o retângulo onde o cenário 3D é
	# desenhado, não apenas a resolução global da janela.
	if is_instance_valid(container_interior):
		var retangulo := container_interior.get_global_rect()
		var escala_viewport := retangulo.size / Vector2(TAMANHO_VIEWPORT)
		return retangulo.position + projetada * escala_viewport
	return projetada
