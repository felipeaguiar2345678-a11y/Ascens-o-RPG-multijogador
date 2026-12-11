extends Node3D
class_name CameraTerceiraPessoa3D

## Câmera de exploração em terceira pessoa. O rig acompanha o ator-pai.
## Entrada móvel à direita; a metade esquerda permanece reservada ao joystick/HUD.

@export var distancia: float = 6.0
@export var distancia_minima: float = 2.5
@export var distancia_maxima: float = 12.0
@export var sensibilidade_toque: float = 0.008
@export var sensibilidade_zoom: float = 0.8
@export var sensibilidade_pinca: float = 0.012
@export_range(-1.2, 0.8, 0.01) var inclinacao_inicial: float = -0.22
@export_flags_3d_physics var mascara_colisao_camera: int = 1
@export var margem_colisao: float = 0.2
@export var suavizacao_camera: float = 14.0

var _yaw: float = 0.0
var _pitch: float = -0.22
var _arrastando_mouse: bool = false
var _toque_primario: int = -1
var _toque_secundario: int = -1
var _posicao_primaria: Vector2 = Vector2.ZERO
var _posicao_secundaria: Vector2 = Vector2.ZERO
var _distancia_pinca_anterior: float = 0.0
var _camera_inicializada: bool = false

@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	_pitch = inclinacao_inicial


func _physics_process(delta: float) -> void:
	# Consultas ao espaço físico devem ocorrer no ciclo de física do Godot.
	_atualizar_camera(false, delta)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_RIGHT:
			_arrastando_mouse = mouse.pressed
		elif mouse.pressed and mouse.button_index == MOUSE_BUTTON_WHEEL_UP:
			_alterar_zoom(-sensibilidade_zoom)
		elif mouse.pressed and mouse.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_alterar_zoom(sensibilidade_zoom)
	elif event is InputEventMouseMotion and _arrastando_mouse:
		_girar_camera((event as InputEventMouseMotion).relative)
	elif event is InputEventScreenTouch:
		_processar_toque(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_processar_arrasto_toque(event as InputEventScreenDrag)


func _processar_toque(toque: InputEventScreenTouch) -> void:
	var limite_camera := get_viewport().get_visible_rect().size.x * 0.48
	if toque.pressed:
		# Não captura toques da metade esquerda: ela pertence ao movimento.
		if toque.position.x < limite_camera:
			return
		if _toque_primario == -1:
			_toque_primario = toque.index
			_posicao_primaria = toque.position
		elif _toque_secundario == -1 and toque.index != _toque_primario:
			_toque_secundario = toque.index
			_posicao_secundaria = toque.position
			_distancia_pinca_anterior = _posicao_primaria.distance_to(_posicao_secundaria)
	elif toque.index == _toque_secundario:
		_toque_secundario = -1
		_distancia_pinca_anterior = 0.0
	elif toque.index == _toque_primario:
		_toque_primario = _toque_secundario
		_posicao_primaria = _posicao_secundaria
		_toque_secundario = -1
		_distancia_pinca_anterior = 0.0


func _processar_arrasto_toque(arrasto: InputEventScreenDrag) -> void:
	if arrasto.index == _toque_primario:
		_posicao_primaria = arrasto.position
		if _toque_secundario != -1:
			_atualizar_zoom_por_pinca()
		else:
			_girar_camera(arrasto.relative)
	elif arrasto.index == _toque_secundario:
		_posicao_secundaria = arrasto.position
		_atualizar_zoom_por_pinca()


func _girar_camera(deslocamento: Vector2) -> void:
	_yaw -= deslocamento.x * sensibilidade_toque
	_pitch = clampf(_pitch - deslocamento.y * sensibilidade_toque, -0.95, 0.25)


func _alterar_zoom(valor: float) -> void:
	distancia = clampf(distancia + valor, distancia_minima, distancia_maxima)


func _atualizar_zoom_por_pinca() -> void:
	if _toque_primario == -1 or _toque_secundario == -1:
		return
	var distancia_atual := _posicao_primaria.distance_to(_posicao_secundaria)
	if _distancia_pinca_anterior > 0.0:
		# Abrir os dedos aproxima a câmera; fechar os dedos afasta.
		_alterar_zoom((_distancia_pinca_anterior - distancia_atual) * sensibilidade_pinca)
	_distancia_pinca_anterior = distancia_atual


func _atualizar_camera(imediato: bool = false, delta: float = 0.016) -> void:
	if not is_instance_valid(camera) or not is_inside_tree():
		return
	distancia = clampf(distancia, distancia_minima, distancia_maxima)
	var alvo := global_position + Vector3.UP
	var horizontal := cos(_pitch) * distancia
	var vertical := -sin(_pitch) * distancia
	var deslocamento := Vector3(sin(_yaw) * horizontal, vertical, cos(_yaw) * horizontal)
	var posicao_desejada := alvo + deslocamento

	# O raio impede a câmera de atravessar paredes/rochas do mundo.
	var consulta := PhysicsRayQueryParameters3D.create(alvo, posicao_desejada)
	consulta.collision_mask = mascara_colisao_camera
	if get_parent() is CollisionObject3D:
		consulta.exclude = [get_parent().get_rid()]
	var colisao := get_world_3d().direct_space_state.intersect_ray(consulta)
	if not colisao.is_empty():
		var ponto: Vector3 = colisao.position
		posicao_desejada = alvo + (ponto - alvo).normalized() * maxf(0.35, alvo.distance_to(ponto) - margem_colisao)

	if imediato or not _camera_inicializada:
		camera.global_position = posicao_desejada
		_camera_inicializada = true
	else:
		var fator := 1.0 - exp(-suavizacao_camera * maxf(delta, 0.0))
		camera.global_position = camera.global_position.lerp(posicao_desejada, fator)
	camera.look_at(alvo, Vector3.UP)


func obter_direcao_horizontal() -> Vector3:
	if not is_instance_valid(camera):
		return Vector3.FORWARD
	var direcao := -camera.global_basis.z
	direcao.y = 0.0
	return direcao.normalized()
