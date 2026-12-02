extends Control
## Relógio compacto de Ascensão: metal envelhecido, madeira escura e detalhes rúnicos.

var contexto: Dictionary = {
	"periodo": "dia", "faseLunar": "lua_crescente",
	"eventoCeleste": {"id": "nenhum", "nome": ""},
	"minutoNoCiclo": 0, "dia": 1
}
var cor_fenomeno := Color("#d9c18b")
var hora_texto := "06:00"


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(162.0, 58.0)
	queue_redraw()


func atualizar_contexto(novo_contexto: Dictionary) -> void:
	contexto = novo_contexto.duplicate(true)
	var segundo_ciclo := int(contexto.get("segundoNoCiclo", int(contexto.get("minutoNoCiclo", 0)) * 60))
	var hora_visual := 6
	var minuto_visual := 0
	if segundo_ciclo < 7200:
		var minutos_periodo := int(floor(float(segundo_ciclo) / 7200.0 * 720.0))
		hora_visual = 6 + int(minutos_periodo / 60)
		minuto_visual = minutos_periodo % 60
	elif segundo_ciclo < 8400:
		var tempo := segundo_ciclo - 7200
		var minutos_periodo := int(floor(float(tempo) / 1200.0 * 120.0))
		hora_visual = 18 + int(minutos_periodo / 60)
		minuto_visual = minutos_periodo % 60
	elif segundo_ciclo < 10800:
		var tempo := segundo_ciclo - 8400
		var minutos_periodo := int(floor(float(tempo) / 2400.0 * 480.0))
		hora_visual = (20 + int(minutos_periodo / 60)) % 24
		minuto_visual = minutos_periodo % 60
	else:
		var tempo := segundo_ciclo - 10800
		var minutos_periodo := int(floor(float(tempo) / 1800.0 * 120.0))
		hora_visual = 4 + int(minutos_periodo / 60)
		minuto_visual = minutos_periodo % 60
	hora_texto = "%02d:%02d" % [hora_visual, minuto_visual]
	var evento: Dictionary = contexto.get("eventoCeleste", {})
	var id := str(evento.get("id", "nenhum")).to_lower()
	cor_fenomeno = Color("#d9c18b")
	if "sangue" in id:
		cor_fenomeno = Color("#d77b72")
	elif "azul" in id or "eclipse" in id:
		cor_fenomeno = Color("#91b9d8")
	elif "superlua" in id or "super_lua" in id:
		cor_fenomeno = Color("#e8d49d")
	elif "aurora_arcana" in id:
		cor_fenomeno = Color("#8bc9ad")
	queue_redraw()


func _draw() -> void:
	var dia := int(contexto.get("dia", 1))
	var periodo := str(contexto.get("periodo", "dia"))
	var fase := str(contexto.get("faseLunar", "lua_crescente"))
	var evento: Dictionary = contexto.get("eventoCeleste", {})
	var evento_id := str(evento.get("id", "nenhum")).to_lower()
	var nome_evento := str(evento.get("nome", ""))
	var noite := periodo == "noite" or periodo == "madrugada"
	var periodo_texto := "AMANHECER" if periodo == "dia" else periodo.to_upper()
	if periodo == "crepusculo":
		periodo_texto = "CREPÚSCULO"
	elif periodo == "madrugada":
		periodo_texto = "MADRUGADA"
	elif periodo == "noite":
		periodo_texto = "NOITE"

	# Uma única peça de HUD: sem mostradores empilhados ou brilho decorativo.
	var fundo := Color("#171b19", 0.94)
	var borda := Color("#a88a55", 0.94)
	var sombra := Color("#050807", 0.45)
	_caixa(Rect2(2, 4, 158, 52), sombra, Color("#080b09", 0.0), 10, 0)
	_caixa(Rect2(0, 1, 158, 52), fundo, borda, 10, 1)
	_caixa(Rect2(4, 5, 150, 44), Color("#24251f", 0.92), Color("#66583b", 0.85), 7, 1)

	# Hora em destaque e dia/período em tipografia discreta.
	_texto(hora_texto, Vector2(13, 29), 19, Color("#f0dfb8"), true)
	_texto("DIA %02d" % dia, Vector2(91, 19), 8, Color("#d7bd88"))
	_texto(periodo_texto, Vector2(91, 34), 8, Color("#c4c0a9"))
	draw_line(Vector2(84, 10), Vector2(84, 42), Color("#8b754c", 0.7), 1.0)

	# A lua só aparece à noite, sem aura ou halo.
	if noite:
		_desenhar_fase(Vector2(16, 42), 4.2, fase, cor_fenomeno)
		var rotulo_lua := _nome_fase(fase)
		_texto(rotulo_lua, Vector2(25, 45), 7, Color("#d5d1c1"))
	else:
		draw_circle(Vector2(16, 42), 3.0, Color("#d8b76e"))
		_texto("CICLO CELESTE", Vector2(25, 45), 7, Color("#bcb49b"))

	# Eventos usam apenas um pequeno acento de cor, sem alterar o relógio.
	if evento_id != "nenhum" and nome_evento != "":
		draw_circle(Vector2(146, 12), 2.5, cor_fenomeno)
		_texto(nome_evento.to_upper(), Vector2(91, 45), 6, cor_fenomeno)


func _caixa(retangulo: Rect2, fundo: Color, borda: Color, raio: int, largura: int) -> void:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = fundo
	estilo.border_color = borda
	estilo.set_border_width_all(largura)
	estilo.set_corner_radius_all(raio)
	estilo.draw(get_canvas_item(), retangulo)


func _texto(valor: String, posicao: Vector2, tamanho: int, cor: Color, centralizar: bool = false) -> void:
	var fonte: Font = ThemeDB.fallback_font
	var largura := fonte.get_string_size(valor, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
	var x := posicao.x - largura * 0.5 if centralizar else posicao.x
	draw_string(fonte, Vector2(x, posicao.y), valor, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, cor)


func _nome_fase(fase: String) -> String:
	match fase:
		"lua_nova":
			return "LUA NOVA"
		"lua_cheia":
			return "LUA CHEIA"
		"lua_minguante", "quarto_minguante", "lua_gibosa_minguante":
			return "MINGUANTE"
		"lua_crescente", "quarto_crescente", "lua_gibosa_crescente":
			return "CRESCENTE"
		_:
			return "LUA"


func _desenhar_fase(centro: Vector2, raio: float, fase: String, cor: Color) -> void:
	draw_circle(centro, raio, cor)
	if fase == "lua_nova":
		draw_circle(centro, raio, Color("#59616a"))
	elif fase in ["lua_minguante", "quarto_minguante", "lua_gibosa_minguante"]:
		draw_circle(centro + Vector2(raio * 0.62, 0), raio, Color("#59616a"))
	elif fase in ["lua_crescente", "quarto_crescente", "lua_gibosa_crescente"]:
		draw_circle(centro - Vector2(raio * 0.62, 0), raio, Color("#59616a"))
