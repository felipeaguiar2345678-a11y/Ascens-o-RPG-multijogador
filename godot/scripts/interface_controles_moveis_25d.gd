extends CanvasLayer
## Interface tátil da exploração 2.5D.
## A camada só traduz toques para o controlador compartilhado; não implementa física.

signal esquiva_solicitada

const SCRIPT_JOYSTICK = preload("res://scripts/controle_joystick.gd")

@export var exibir_em_desktop := false
var controlador: CharacterBody3D
var raiz_interface: Control
var joystick: Control
var botao_interacao: Button
var botao_esquiva: Button
var _controles_habilitados := true


func _ready() -> void:
	if not exibir_em_desktop and not OS.has_feature("mobile"):
		visible = false
	_criar_interface()


func _criar_interface() -> void:
	raiz_interface = Control.new()
	raiz_interface.name = "PainelControlesMoveis"
	raiz_interface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz_interface.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(raiz_interface)

	joystick = Control.new()
	joystick.name = "JoystickMovimento"
	joystick.set_script(SCRIPT_JOYSTICK)
	joystick.anchor_left = 0.0
	joystick.anchor_top = 1.0
	joystick.anchor_right = 0.0
	joystick.anchor_bottom = 1.0
	joystick.offset_left = 28.0
	joystick.offset_top = -202.0
	joystick.offset_right = 190.0
	joystick.offset_bottom = -40.0
	joystick.z_index = 5
	raiz_interface.add_child(joystick)

	botao_interacao = _criar_botao("Interagir", "INTERAGIR", 92.0)
	botao_interacao.anchor_left = 1.0
	botao_interacao.anchor_top = 1.0
	botao_interacao.anchor_right = 1.0
	botao_interacao.anchor_bottom = 1.0
	botao_interacao.offset_left = -194.0
	botao_interacao.offset_top = -116.0
	botao_interacao.offset_right = -102.0
	botao_interacao.offset_bottom = -24.0
	raiz_interface.add_child(botao_interacao)

	botao_esquiva = _criar_botao("Esquiva", "ESQUIVA", 76.0)
	botao_esquiva.anchor_left = 1.0
	botao_esquiva.anchor_top = 1.0
	botao_esquiva.anchor_right = 1.0
	botao_esquiva.anchor_bottom = 1.0
	botao_esquiva.offset_left = -112.0
	botao_esquiva.offset_top = -210.0
	botao_esquiva.offset_right = -36.0
	botao_esquiva.offset_bottom = -134.0
	raiz_interface.add_child(botao_esquiva)
	botao_esquiva.pressed.connect(_emitir_esquiva)


func _criar_botao(nome: String, legenda: String, diametro: float) -> Button:
	var botao := Button.new()
	botao.name = nome
	botao.text = legenda
	botao.custom_minimum_size = Vector2(diametro, diametro)
	botao.focus_mode = Control.FOCUS_NONE
	botao.mouse_filter = Control.MOUSE_FILTER_STOP
	botao.add_theme_font_size_override("font_size", 12)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.10, 0.13, 0.12, 0.76)
	normal.border_color = Color(0.83, 0.76, 0.57, 0.88)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(int(diametro * 0.5))
	normal.content_margin_left = 5.0
	normal.content_margin_right = 5.0
	var pressionado := normal.duplicate() as StyleBoxFlat
	pressionado.bg_color = Color(0.36, 0.29, 0.17, 0.94)
	botao.add_theme_stylebox_override("normal", normal)
	botao.add_theme_stylebox_override("hover", normal)
	botao.add_theme_stylebox_override("pressed", pressionado)
	botao.add_theme_color_override("font_color", Color("#f4edda"))
	botao.add_theme_color_override("font_pressed_color", Color("#ffffff"))
	return botao


func conectar_controlador(novo_controlador: CharacterBody3D, camera_movimento: Camera3D = null) -> bool:
	if not is_instance_valid(novo_controlador):
		return false
	if not novo_controlador.has_method("conectar_joystick_virtual") or not novo_controlador.has_method("conectar_botao_interacao") or not novo_controlador.has_method("solicitar_esquiva"):
		return false
	desconectar_controlador()
	controlador = novo_controlador
	if is_instance_valid(camera_movimento) and controlador.has_method("definir_camera_movimento"):
		controlador.definir_camera_movimento(camera_movimento)
	if not bool(controlador.call("conectar_joystick_virtual", joystick)):
		controlador = null
		return false
	if not bool(controlador.call("conectar_botao_interacao", botao_interacao)):
		desconectar_controlador()
		return false
	controlador.call("definir_controle_ativo", _controles_habilitados)
	return true


func desconectar_controlador() -> void:
	if is_instance_valid(controlador):
		if controlador.has_method("desconectar_joystick_virtual"):
			controlador.call("desconectar_joystick_virtual")
		if controlador.has_method("definir_controle_ativo"):
			controlador.call("definir_controle_ativo", false)
	controlador = null


func definir_controles_habilitados(habilitados: bool) -> void:
	_controles_habilitados = habilitados
	if is_instance_valid(controlador):
		controlador.call("definir_controle_ativo", habilitados)
	if is_instance_valid(joystick):
		joystick.mouse_filter = Control.MOUSE_FILTER_STOP if habilitados else Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(botao_interacao):
		botao_interacao.disabled = not habilitados
	if is_instance_valid(botao_esquiva):
		botao_esquiva.disabled = not habilitados


func _emitir_esquiva() -> void:
	if not _controles_habilitados:
		return
	esquiva_solicitada.emit()
	if is_instance_valid(controlador) and controlador.has_method("solicitar_esquiva"):
		controlador.call("solicitar_esquiva")


func _exit_tree() -> void:
	desconectar_controlador()
