extends Node3D
## Laboratório isolado de personagem 3D e câmera de terceira pessoa.
## Não altera a cena principal, a rede, os dados persistidos ou os sistemas 2D legados.

const VELOCIDADE := 5.2
const ACELERACAO := 18.0
const GRAVIDADE := 22.0
const DISTANCIA_CAMERA_INICIAL := 6.0
const DISTANCIA_CAMERA_MINIMA := 2.2
const DISTANCIA_CAMERA_MAXIMA := 10.0
const SENSIBILIDADE_ORBITA := 0.006
const SENSIBILIDADE_ZOOM := 0.7
const ALTURA_ALVO_CAMERA := 1.45
const RAIO_JOYSTICK_TOQUE := 82.0
const SENSIBILIDADE_PINCA_ZOOM := 0.012

var jogador: CharacterBody3D
var camera: Camera3D
var distancia_camera := DISTANCIA_CAMERA_INICIAL
var yaw_camera := 0.0
var pitch_camera := deg_to_rad(16.0)
var arrastando_mouse := false
var id_toque_movimento := -1
var id_toque_camera_primario := -1
var id_toque_camera_secundario := -1
var posicao_toque_camera_primario := Vector2.ZERO
var posicao_toque_camera_secundario := Vector2.ZERO
var distancia_pinça_anterior := 0.0
var origem_toque_movimento := Vector2.ZERO
var vetor_toque_movimento := Vector2.ZERO
var camera_inicializada := false


func _ready() -> void:
	_criar_mundo_de_teste()
	_criar_jogador()
	_criar_camera()
	_configurar_teclado()
	_input_help()


func _process(_delta: float) -> void:
	_atualizar_camera()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(jogador):
		return
	var entrada := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if vetor_toque_movimento.length() > entrada.length():
		entrada = vetor_toque_movimento
	var frente_camera := -camera.global_basis.z
	frente_camera.y = 0.0
	frente_camera = frente_camera.normalized()
	var direita_camera := camera.global_basis.x
	direita_camera.y = 0.0
	direita_camera = direita_camera.normalized()
	var direcao := (direita_camera * entrada.x) + (frente_camera * -entrada.y)
	if direcao.length_squared() > 1.0:
		direcao = direcao.normalized()
	var velocidade_horizontal := Vector3(jogador.velocity.x, 0.0, jogador.velocity.z)
	var velocidade_alvo := direcao * VELOCIDADE
	velocidade_horizontal = velocidade_horizontal.move_toward(velocidade_alvo, ACELERACAO * delta)
	jogador.velocity.x = velocidade_horizontal.x
	jogador.velocity.z = velocidade_horizontal.z
	if jogador.is_on_floor():
		if jogador.velocity.y < 0.0:
			jogador.velocity.y = 0.0
	else:
		jogador.velocity.y -= GRAVIDADE * delta
	jogador.move_and_slide()
	if direcao.length_squared() > 0.001:
		var angulo := atan2(direcao.x, direcao.z)
		jogador.rotation.y = lerp_angle(jogador.rotation.y, angulo, 1.0 - exp(-12.0 * delta))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_RIGHT:
			arrastando_mouse = mouse.pressed
		elif mouse.pressed and mouse.button_index == MOUSE_BUTTON_WHEEL_UP:
			_ajustar_zoom(-SENSIBILIDADE_ZOOM)
		elif mouse.pressed and mouse.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_ajustar_zoom(SENSIBILIDADE_ZOOM)
	elif event is InputEventMouseMotion and arrastando_mouse:
		_orbitar_camera((event as InputEventMouseMotion).relative)
	elif event is InputEventScreenTouch:
		var toque := event as InputEventScreenTouch
		if toque.pressed and toque.position.x < get_viewport().get_visible_rect().size.x * 0.48 and id_toque_movimento == -1:
			id_toque_movimento = toque.index
			origem_toque_movimento = toque.position
			vetor_toque_movimento = Vector2.ZERO
		elif toque.pressed and toque.position.x >= get_viewport().get_visible_rect().size.x * 0.48:
			if id_toque_camera_primario == -1:
				id_toque_camera_primario = toque.index
				posicao_toque_camera_primario = toque.position
			elif id_toque_camera_secundario == -1 and toque.index != id_toque_camera_primario:
				id_toque_camera_secundario = toque.index
				posicao_toque_camera_secundario = toque.position
				distancia_pinça_anterior = posicao_toque_camera_primario.distance_to(posicao_toque_camera_secundario)
		elif not toque.pressed and toque.index == id_toque_movimento:
			id_toque_movimento = -1
			vetor_toque_movimento = Vector2.ZERO
		elif not toque.pressed and toque.index == id_toque_camera_secundario:
			id_toque_camera_secundario = -1
			distancia_pinça_anterior = 0.0
		elif not toque.pressed and toque.index == id_toque_camera_primario:
			id_toque_camera_primario = id_toque_camera_secundario
			posicao_toque_camera_primario = posicao_toque_camera_secundario
			id_toque_camera_secundario = -1
			distancia_pinça_anterior = 0.0
	elif event is InputEventScreenDrag:
		var arrasto := event as InputEventScreenDrag
		if arrasto.index == id_toque_movimento:
			var deslocamento := (arrasto.position - origem_toque_movimento) / RAIO_JOYSTICK_TOQUE
			# Arrastar o dedo para cima deve produzir avanço, como W / eixo Y negativo.
			vetor_toque_movimento = Vector2(clampf(deslocamento.x, -1.0, 1.0), clampf(-deslocamento.y, -1.0, 1.0))
			if vetor_toque_movimento.length() > 1.0:
				vetor_toque_movimento = vetor_toque_movimento.normalized()
		elif arrasto.index == id_toque_camera_primario:
			posicao_toque_camera_primario = arrasto.position
			if id_toque_camera_secundario != -1:
				_atualizar_zoom_por_pinca()
			else:
				_orbitar_camera(arrasto.relative)
		elif arrasto.index == id_toque_camera_secundario:
			posicao_toque_camera_secundario = arrasto.position
			_atualizar_zoom_por_pinca()


func _orbitar_camera(deslocamento: Vector2) -> void:
	yaw_camera -= deslocamento.x * SENSIBILIDADE_ORBITA
	pitch_camera = clampf(pitch_camera - deslocamento.y * SENSIBILIDADE_ORBITA, deg_to_rad(-5.0), deg_to_rad(55.0))


func _ajustar_zoom(delta_distancia: float) -> void:
	distancia_camera = clampf(distancia_camera + delta_distancia, DISTANCIA_CAMERA_MINIMA, DISTANCIA_CAMERA_MAXIMA)


func _atualizar_zoom_por_pinca() -> void:
	if id_toque_camera_primario == -1 or id_toque_camera_secundario == -1:
		return
	var distancia_atual := posicao_toque_camera_primario.distance_to(posicao_toque_camera_secundario)
	if distancia_pinça_anterior > 0.0:
		# Abrir os dedos aproxima a câmera; fechar os dedos afasta.
		_ajustar_zoom((distancia_pinça_anterior - distancia_atual) * SENSIBILIDADE_PINCA_ZOOM)
	distancia_pinça_anterior = distancia_atual


func _atualizar_camera() -> void:
	if not is_instance_valid(jogador) or not is_instance_valid(camera):
		return
	var alvo := jogador.global_position + Vector3.UP * ALTURA_ALVO_CAMERA
	var rotacao := Basis(Vector3.UP, yaw_camera) * Basis(Vector3.RIGHT, deg_to_rad(-pitch_camera))
	var deslocamento := rotacao * Vector3(0.0, 0.0, distancia_camera)
	var posicao_desejada := alvo + deslocamento
	var consulta := PhysicsRayQueryParameters3D.create(alvo, posicao_desejada)
	consulta.exclude = [jogador.get_rid()]
	consulta.collision_mask = 1
	var colisao := get_world_3d().direct_space_state.intersect_ray(consulta)
	if not colisao.is_empty():
		var ponto_colisao: Vector3 = colisao.position
		posicao_desejada = alvo + (ponto_colisao - alvo).normalized() * maxf(0.35, alvo.distance_to(ponto_colisao) - 0.18)
	if not camera_inicializada:
		camera.global_position = posicao_desejada
		camera_inicializada = true
	else:
		var suavizacao := 1.0 - exp(-14.0 * get_process_delta_time())
		camera.global_position = camera.global_position.lerp(posicao_desejada, suavizacao)
	camera.look_at(alvo, Vector3.UP)


func _criar_mundo_de_teste() -> void:
	var ambiente := WorldEnvironment.new()
	var ambiente_dados := Environment.new()
	ambiente_dados.background_mode = Environment.BG_COLOR
	ambiente_dados.background_color = Color("#91a9b6")
	ambiente_dados.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente_dados.ambient_light_color = Color("#d7dfd2")
	ambiente_dados.ambient_light_energy = 0.8
	ambiente.environment = ambiente_dados
	add_child(ambiente)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sol.light_energy = 1.15
	add_child(sol)
	_criar_bloco_colisao("Chao", Vector3(0.0, -0.5, 0.0), Vector3(80.0, 1.0, 80.0), Color("#52734a"))
	_criar_bloco_colisao("Obstaculo_Esquerdo", Vector3(-4.0, 1.0, -3.0), Vector3(1.4, 2.0, 1.4), Color("#77634c"))
	_criar_bloco_colisao("Obstaculo_Direito", Vector3(4.0, 0.75, -6.0), Vector3(2.0, 1.5, 2.0), Color("#786b59"))
	_criar_bloco_colisao("Rampa_Teste", Vector3(-7.0, 0.65, -7.0), Vector3(5.0, 0.35, 8.0), Color("#7d795f"), Vector3(deg_to_rad(12.0), 0.0, 0.0))
	_criar_bloco_colisao("Patamar_Elevado", Vector3(-7.0, 1.55, -11.0), Vector3(5.0, 0.45, 3.0), Color("#6c8053"))
	_criar_bloco_colisao("Degrau_Baixo", Vector3(7.0, 0.18, -10.0), Vector3(2.5, 0.36, 2.5), Color("#777b62"))
	_criar_bloco_colisao("Degrau_Alto", Vector3(7.0, 0.58, -13.0), Vector3(2.5, 0.8, 2.5), Color("#777b62"))
	var texto := Label3D.new()
	texto.text = "LABORATORIO 3D  |  MOVIMENTO + CAMERA"
	texto.position = Vector3(0.0, 3.0, -13.0)
	texto.font_size = 32
	texto.modulate = Color("#263b32")
	texto.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(texto)


func _criar_bloco_colisao(nome: String, posicao: Vector3, tamanho: Vector3, cor: Color, rotacao: Vector3 = Vector3.ZERO) -> void:
	var corpo := StaticBody3D.new()
	corpo.name = nome
	corpo.position = posicao
	corpo.rotation = rotacao
	corpo.collision_layer = 1
	corpo.collision_mask = 1
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = tamanho
	forma.shape = caixa
	corpo.add_child(forma)
	var visual := MeshInstance3D.new()
	var malha := BoxMesh.new()
	malha.size = tamanho
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	material.roughness = 0.92
	malha.material = material
	visual.mesh = malha
	corpo.add_child(visual)
	add_child(corpo)


func _criar_jogador() -> void:
	jogador = CharacterBody3D.new()
	jogador.name = "Jogador3D"
	jogador.position = Vector3(0.0, 0.15, 3.0)
	jogador.collision_layer = 2
	jogador.collision_mask = 1
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.38
	capsula.height = 1.75
	forma.shape = capsula
	forma.position.y = 0.88
	jogador.add_child(forma)
	var corpo_visual := MeshInstance3D.new()
	var capsula_visual := CapsuleMesh.new()
	capsula_visual.radius = 0.38
	capsula_visual.height = 1.75
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#d8b17a")
	material.roughness = 0.78
	capsula_visual.material = material
	corpo_visual.mesh = capsula_visual
	corpo_visual.position.y = 0.88
	jogador.add_child(corpo_visual)
	var marcador_frente := MeshInstance3D.new()
	var marcador_malha := BoxMesh.new()
	marcador_malha.size = Vector3(0.22, 0.22, 0.12)
	var marcador_material := StandardMaterial3D.new()
	marcador_material.albedo_color = Color("#4a2930")
	marcador_malha.material = marcador_material
	marcador_frente.mesh = marcador_malha
	marcador_frente.position = Vector3(0.0, 1.18, 0.36)
	jogador.add_child(marcador_frente)
	add_child(jogador)


func _criar_camera() -> void:
	camera = Camera3D.new()
	camera.name = "CameraPerspectiva"
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 70.0
	camera.near = 0.08
	camera.far = 180.0
	camera.current = true
	add_child(camera)


func _configurar_teclado() -> void:
	_adicionar_acao_tecla("move_forward", KEY_W)
	_adicionar_acao_tecla("move_back", KEY_S)
	_adicionar_acao_tecla("move_left", KEY_A)
	_adicionar_acao_tecla("move_right", KEY_D)
	_adicionar_acao_tecla("move_forward", KEY_UP)
	_adicionar_acao_tecla("move_back", KEY_DOWN)
	_adicionar_acao_tecla("move_left", KEY_LEFT)
	_adicionar_acao_tecla("move_right", KEY_RIGHT)


func _adicionar_acao_tecla(acao: String, tecla: int) -> void:
	if not InputMap.has_action(acao):
		InputMap.add_action(acao)
	var evento := InputEventKey.new()
	evento.physical_keycode = tecla
	InputMap.action_add_event(acao, evento)


func _input_help() -> void:
	var ajuda := Label3D.new()
	ajuda.text = "WASD / SETAS: mover   |   BOTAO DIREITO + ARRASTAR: orbitar   |   RODA: zoom\nCELULAR: lado esquerdo move, lado direito gira a camera"
	ajuda.position = Vector3(0.0, 0.08, 6.0)
	ajuda.rotation_degrees.x = -90.0
	ajuda.font_size = 22
	ajuda.modulate = Color("#f3ead6")
	ajuda.no_depth_test = true
	add_child(ajuda)
