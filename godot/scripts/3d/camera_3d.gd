extends Node3D
class_name CameraTerceiraPessoa3D

@export var distancia: float = 6.0
@export var distancia_minima: float = 2.5
@export var distancia_maxima: float = 12.0
@export var sensibilidade_toque: float = 0.008
@export var sensibilidade_zoom: float = 0.8

var _yaw: float = 0.0
var _pitch: float = -0.22
var _arrastando: bool = false
var _toque_anterior: Vector2 = Vector2.ZERO

@onready var camera: Camera3D = $Camera3D

func _ready() -> void:
	_atualizar_camera()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_arrastando = event.pressed
		if event.pressed:
			_toque_anterior = event.position
	elif event is InputEventScreenDrag and _arrastando:
		var deslocamento: Vector2 = event.position - _toque_anterior
		_toque_anterior = event.position
		_girar_camera(deslocamento)
	elif event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_alterar_zoom(-sensibilidade_zoom)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_alterar_zoom(sensibilidade_zoom)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_girar_camera(event.relative)

func _girar_camera(deslocamento: Vector2) -> void:
	_yaw -= deslocamento.x * sensibilidade_toque
	_pitch = clampf(_pitch - deslocamento.y * sensibilidade_toque, -0.95, 0.25)
	_atualizar_camera()

func _alterar_zoom(valor: float) -> void:
	distancia = clampf(distancia + valor, distancia_minima, distancia_maxima)
	_atualizar_camera()

func _atualizar_camera() -> void:
	if not is_instance_valid(camera):
		return
	var horizontal := cos(_pitch) * distancia
	var vertical := -sin(_pitch) * distancia
	camera.position = Vector3(
		sin(_yaw) * horizontal,
		vertical + 1.0,
		cos(_yaw) * horizontal
	)
	camera.look_at(global_position + Vector3(0.0, 1.0, 0.0), Vector3.UP)

func obter_direcao_horizontal() -> Vector3:
	var direcao := -camera.global_basis.z
	direcao.y = 0.0
	return direcao.normalized()
