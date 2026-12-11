extends Control
class_name ControleToqueMovimento3D

## Joystick virtual independente da lógica física. A interface permanece 2D,
## mas envia somente direção de entrada ao CharacterBody3D do mundo.

@export var proporcao_centro_x: float = 0.18
@export var proporcao_centro_y: float = 0.79
@export var proporcao_raio: float = 0.105

var jogador: JogadorMundo3D
var _toque_ativo: int = -1
var _vetor_joystick: Vector2 = Vector2.ZERO
var _centro: Vector2 = Vector2.ZERO
var _raio: float = 58.0
const ZONA_MORTA := 0.12


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_atualizar_geometria()


func definir_jogador(alvo: JogadorMundo3D) -> void:
	jogador = alvo
	_aplicar_direcao()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_atualizar_geometria()


func _atualizar_geometria() -> void:
	var tamanho := get_viewport_rect().size
	_centro = Vector2(tamanho.x * proporcao_centro_x, tamanho.y * proporcao_centro_y)
	_raio = clampf(minf(tamanho.x, tamanho.y) * proporcao_raio, 42.0, 76.0)
	queue_redraw()


func _draw() -> void:
	# A base fica visível mesmo sem toque para indicar a área de movimento.
	var ativo := _toque_ativo != -1
	var alpha_base := 0.30 if ativo else 0.14
	draw_circle(_centro, _raio, Color(0.035, 0.055, 0.045, alpha_base))
	draw_arc(_centro, _raio, 0.0, TAU, 48, Color(0.78, 0.84, 0.72, 0.72 if ativo else 0.38), 2.0, true)
	var pino := _centro + _vetor_joystick * _raio if ativo else _centro
	var alpha_pino := 0.78 if ativo else 0.22
	draw_circle(pino, _raio * 0.36, Color(0.78, 0.84, 0.72, alpha_pino))
	draw_arc(pino, _raio * 0.36, 0.0, TAU, 32, Color(0.96, 0.97, 0.90, 0.9 if ativo else 0.35), 1.5, true)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var toque := event as InputEventScreenTouch
		if toque.pressed:
			if _toque_ativo == -1 and _pode_iniciar(toque.position):
				_toque_ativo = toque.index
				_atualizar_joystick(toque.position)
		else:
			if toque.index == _toque_ativo:
				_encerrar_toque()
	elif event is InputEventScreenDrag:
		var arrasto := event as InputEventScreenDrag
		if arrasto.index == _toque_ativo:
			_atualizar_joystick(arrasto.position)


func _pode_iniciar(posicao: Vector2) -> bool:
	var tamanho := get_viewport_rect().size
	return posicao.x <= tamanho.x * 0.48 and posicao.y >= tamanho.y * 0.34


func _atualizar_joystick(posicao: Vector2) -> void:
	var deslocamento := posicao - _centro
	var vetor := deslocamento / _raio
	# Evita microdeslocamentos acidentais em telas pequenas.
	_vetor_joystick = Vector2.ZERO if vetor.length() < ZONA_MORTA else vetor.limit_length(1.0)
	_aplicar_direcao()
	queue_redraw()


func _aplicar_direcao() -> void:
	if is_instance_valid(jogador):
		jogador.definir_direcao_virtual(_vetor_joystick)


func _encerrar_toque() -> void:
	_toque_ativo = -1
	_vetor_joystick = Vector2.ZERO
	_aplicar_direcao()
	queue_redraw()


func limpar_controle() -> void:
	_encerrar_toque()
