extends RefCounted
## Constrói a interface de coleta sem depender dos autoloads do mundo.
## O callback é fornecido pelo mundo, que continua responsável pela autoridade da coleta.

static func criar(parent: Node, callback: Callable) -> Dictionary:
	var camada := CanvasLayer.new()
	camada.name = "InterfaceColetaRecursos"
	camada.layer = 18
	parent.add_child(camada)

	var painel := PanelContainer.new()
	painel.name = "PanelContainer"
	painel.anchor_left = 1.0
	painel.anchor_right = 1.0
	painel.anchor_top = 1.0
	painel.anchor_bottom = 1.0
	painel.offset_left = -136.0
	painel.offset_right = -14.0
	painel.offset_top = -58.0
	painel.offset_bottom = -18.0
	painel.visible = false
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("#18231f", 0.96)
	estilo.border_color = Color("#b99a5b", 0.9)
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(12)
	estilo.content_margin_left = 4
	estilo.content_margin_right = 4
	estilo.content_margin_top = 3
	estilo.content_margin_bottom = 3
	painel.add_theme_stylebox_override("panel", estilo)
	camada.add_child(painel)

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 5)
	painel.add_child(linha)
	var texto := Label.new()
	texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	texto.add_theme_font_size_override("font_size", 8)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	linha.add_child(texto)
	var botao := Button.new()
	botao.text = "Coletar"
	botao.custom_minimum_size = Vector2(42.0, 20.0)
	botao.add_theme_font_size_override("font_size", 8)
	botao.pressed.connect(callback)
	linha.add_child(botao)

	return {"camada": camada, "painel": painel, "texto": texto, "botao": botao}
