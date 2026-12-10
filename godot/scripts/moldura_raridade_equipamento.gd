extends PanelContainer
## Moldura de raridade para miniaturas. Mundial recebe uma distorção luminosa animada;
## a textura do item permanece intacta e acima do fundo da moldura.

var _raridade := "comum"
var _fase := 0.0
var _estilo: StyleBoxFlat
var _glitch_ativo := false

static func raridade_tem_glitch(raridade: String) -> bool:
	return raridade.strip_edges().to_lower() == "mundial"

static func cor_base(raridade: String) -> Color:
	match raridade.strip_edges().to_lower():
		"incomum":
			return Color("#45a86b")
		"rara":
			return Color("#3988dc")
		"epica", "épica":
			return Color("#a45bd4")
		"lendaria", "lendária":
			return Color("#d5a33c")
		"mitica", "mítica":
			return Color("#d9414b")
		"mundial":
			return Color("#e7e2c8")
		_:
			return Color("#9a9a9a")

func configurar(raridade: String, tamanho: Vector2) -> void:
	_raridade = raridade.strip_edges().to_lower()
	_glitch_ativo = raridade_tem_glitch(_raridade)
	custom_minimum_size = tamanho + Vector2(8, 8)
	_estilo = StyleBoxFlat.new()
	_estilo.bg_color = Color("#171b22")
	_estilo.border_color = cor_base(_raridade)
	_estilo.set_border_width_all(2 if not _glitch_ativo else 3)
	_estilo.set_corner_radius_all(5)
	_estilo.content_margin_left = 2
	_estilo.content_margin_right = 2
	_estilo.content_margin_top = 2
	_estilo.content_margin_bottom = 2
	add_theme_stylebox_override("panel", _estilo)
	tooltip_text = "Raridade: " + _raridade.capitalize()
	set_process(_glitch_ativo)

func _process(delta: float) -> void:
	if not _glitch_ativo or not is_instance_valid(_estilo):
		return
	_fase = fposmod(_fase + delta * 2.7, TAU)
	var pulso := 0.72 + 0.28 * (0.5 + 0.5 * sin(_fase))
	_estilo.border_color = Color(0.91, 0.89, 0.78, pulso)
	var largura := 2 if sin(_fase * 1.7) > 0.15 else 3
	_estilo.set_border_width_all(largura)
	queue_redraw()

func _draw() -> void:
	if not _glitch_ativo:
		return
	var w := size.x
	var h := size.y
	var pulso := 0.55 + 0.45 * (0.5 + 0.5 * sin(_fase * 1.9))
	# Fragmentos curtos e descontínuos simulam falhas de realidade sem cobrir a arte.
	var deslocamento := sin(_fase * 5.3) * 2.0
	draw_rect(Rect2(2.0 + deslocamento, 1.0, maxf(5.0, w * 0.22), 1.0), Color(0.22, 0.91, 1.0, pulso))
	draw_rect(Rect2(w * 0.61 - deslocamento, 1.0, maxf(4.0, w * 0.16), 1.0), Color(1.0, 0.28, 0.78, pulso))
	draw_rect(Rect2(1.0, h * 0.68, 1.0, maxf(4.0, h * 0.17)), Color(0.22, 0.91, 1.0, pulso))
	draw_rect(Rect2(w - 2.0, h * 0.19, 1.0, maxf(4.0, h * 0.2)), Color(1.0, 0.28, 0.78, pulso))
	if sin(_fase * 3.1) > 0.72:
		draw_rect(Rect2(w * 0.35, h - 2.0, w * 0.31, 1.0), Color(0.88, 0.96, 1.0, pulso))
