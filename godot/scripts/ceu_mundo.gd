extends Control
## Camada atmosférica compartilhada: acompanha o relógio autoritativo do mundo.

var contexto: Dictionary = {
	"periodo":"dia",
	"faseLunar":"lua_crescente",
	"eventoCeleste":{"id":"nenhum","nome":"Céu comum"}
}
var _tempo := 0.0
var _cor_ceu_atual := Color("#75b8e8", 0.035)
var _periodo_visual := "dia"
var intensidade_noturna_visual := 0.0
var _gradiente_ceu := Gradient.new()
var _textura_gradiente_ceu := GradientTexture2D.new()

func _ready() -> void:
	set_process(true)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_textura_gradiente_ceu.gradient = _gradiente_ceu
	_textura_gradiente_ceu.fill = GradientTexture2D.FILL_LINEAR
	_textura_gradiente_ceu.width = 1
	_textura_gradiente_ceu.height = 512
	_textura_gradiente_ceu.fill_from = Vector2.ZERO
	_textura_gradiente_ceu.fill_to = Vector2(0.0, 1.0)

func atualizar_contexto(novo_contexto: Dictionary) -> void:
	contexto = novo_contexto.duplicate(true)
	queue_redraw()

func _process(delta: float) -> void:
	_tempo += delta
	var periodo_alvo := str(contexto.get("periodo", "dia"))
	var cor_alvo := Color("#75b8e8", 0.035)
	var noite_alvo := 0.0
	match periodo_alvo:
		"crepusculo":
			cor_alvo = Color("#f08a59", 0.12)
			noite_alvo = 0.38
		"noite":
			cor_alvo = Color("#101b45", 0.24)
			noite_alvo = 1.0
		"madrugada":
			cor_alvo = Color("#344a79", 0.18)
			noite_alvo = 0.64
	# Céu, estrelas e sol atravessam o mesmo fade, sem corte na virada do relógio.
	var peso_transicao := 1.0 - exp(-delta / 7.0)
	_cor_ceu_atual = _cor_ceu_atual.lerp(cor_alvo, peso_transicao)
	var noite_anterior := intensidade_noturna_visual
	intensidade_noturna_visual = lerpf(intensidade_noturna_visual, noite_alvo, peso_transicao)
	if periodo_alvo != _periodo_visual:
		_periodo_visual = periodo_alvo
	if absf(_cor_ceu_atual.a - cor_alvo.a) > 0.001 or absf(intensidade_noturna_visual - noite_anterior) > 0.001:
		queue_redraw()

func _draw() -> void:
	var area := Rect2(Vector2.ZERO, size)
	var periodo := str(contexto.get("periodo", "dia"))
	var evento: Dictionary = contexto.get("eventoCeleste", {})
	var evento_id := str(evento.get("id", "nenhum"))
	var cor_ceu := _cor_ceu_atual
	# Gradiente contínuo por textura para evitar faixas horizontais no céu.
	_gradiente_ceu.set_color(0, Color(cor_ceu.r, cor_ceu.g, cor_ceu.b, cor_ceu.a * 0.72))
	_gradiente_ceu.set_color(1, Color(cor_ceu.r, cor_ceu.g, cor_ceu.b, 0.0))
	draw_texture_rect(_textura_gradiente_ceu, area, false)
	# Sol e estrelas aparecem/desaparecem gradualmente ao longo da transição.
	if intensidade_noturna_visual < 0.995:
		_desenhar_sol(area, 1.0 - intensidade_noturna_visual)
	if intensidade_noturna_visual > 0.005:
		_desenhar_estrelas(area, intensidade_noturna_visual)
	if intensidade_noturna_visual > 0.28:
		_desenhar_lua(area, intensidade_noturna_visual)
	if "aurora_arcana" in evento_id:
		_desenhar_aurora(area)
	if "chuva_de_estrelas" in evento_id:
		_desenhar_chuva_de_estrelas(area)

func _desenhar_sol(area: Rect2, opacidade: float) -> void:
	var sol := Vector2(area.size.x * 0.78, area.size.y * 0.16)
	draw_circle(sol, 31.0, Color("#ffe7a1", 0.035 * opacidade))
	draw_circle(sol, 20.0, Color("#ffe7a1", 0.07 * opacidade))
	draw_circle(sol, 11.0, Color("#fff0b5", 0.18 * opacidade))

func _desenhar_estrelas(area: Rect2, opacidade: float) -> void:
	for i in range(85):
		var x := fposmod(float(i * 97 + 31), maxf(area.size.x, 1.0))
		var y := fposmod(float(i * 53 + 17), maxf(area.size.y * 0.72, 1.0))
		var brilho := 0.35 + 0.45 * absf(sin(_tempo * 1.5 + float(i)))
		draw_circle(Vector2(x, y), 0.7 + float(i % 3) * 0.35, Color("#e7efff", brilho * opacidade))

func _desenhar_aurora(area: Rect2) -> void:
	for i in range(5):
		var y := area.size.y * (0.08 + float(i) * 0.035) + sin(_tempo * 0.55 + float(i)) * 7.0
		var raio := area.size.x * (0.28 + float(i) * 0.045)
		draw_arc(Vector2(area.size.x * 0.48, y), raio, 0.05, PI - 0.05, 48, Color("#65e0bd", 0.22 - float(i) * 0.025), 5.0)

func _desenhar_chuva_de_estrelas(area: Rect2) -> void:
	for i in range(9):
		var x := fposmod(float(i * 113) + _tempo * (25.0 + float(i % 3) * 8.0), maxf(area.size.x, 1.0))
		var y := fposmod(float(i * 47 + 12), maxf(area.size.y * 0.55, 1.0))
		draw_line(Vector2(x, y), Vector2(x - 13, y + 8), Color("#fff0c4", 0.72), 1.4)

## Lua desenhada diretamente no céu, sem halo ou brilho externo.
func _desenhar_lua(area: Rect2, opacidade: float) -> void:
	# Lua ocupa o lado oposto ao sol para que ambos não se sobreponham no crepúsculo.
	var centro := Vector2(area.size.x * 0.36, area.size.y * 0.13)
	var fase := str(contexto.get("faseLunar", "lua_crescente"))
	var evento: Dictionary = contexto.get("eventoCeleste", {})
	var evento_id := str(evento.get("id", "nenhum")).to_lower()
	var cor := Color("#dce5ef")
	if "sangue" in evento_id:
		cor = Color("#d77b72")
	elif "azul" in evento_id:
		cor = Color("#91b9d8")
	elif "superlua" in evento_id or "super_lua" in evento_id:
		cor = Color("#e8d49d")
	elif "eclipse" in evento_id:
		cor = Color("#a9a3bd")
	elif "aurora_arcana" in evento_id:
		cor = Color("#a6d9c7")
	elif "lua_negra" in evento_id:
		cor = Color("#657080")
	var raio := 11.0
	if "superlua" in evento_id or "super_lua" in evento_id:
		raio = 13.0
	var alpha := clampf(opacidade, 0.0, 1.0)
	if fase == "lua_nova" or "lua_negra" in evento_id:
		draw_arc(centro, raio, 0.0, TAU, 32, Color(cor, 0.62 * alpha), 1.2, true)
		return
	draw_circle(centro, raio, Color(cor, 0.92 * alpha))
	var sombra := Color("#182238", 0.96 * alpha)
	match fase:
		"lua_crescente", "quarto_crescente":
			draw_circle(centro - Vector2(raio * 0.78, 0.0), raio * 0.88, sombra)
		"lua_gibosa_crescente":
			draw_circle(centro - Vector2(raio * 1.18, 0.0), raio * 0.72, sombra)
		"lua_minguante", "quarto_minguante":
			draw_circle(centro + Vector2(raio * 0.78, 0.0), raio * 0.88, sombra)
		"lua_gibosa_minguante":
			draw_circle(centro + Vector2(raio * 1.18, 0.0), raio * 0.72, sombra)
		"fase_intermediaria":
			draw_circle(centro - Vector2(raio * 1.12, 0.0), raio * 0.66, sombra)
	if "eclipse" in evento_id:
		draw_circle(centro + Vector2(raio * 0.56, 0.0), raio * 0.82, Color("#111827", 0.9 * alpha))
	# Pequenos relevos discretos mantêm a leitura da superfície sem criar aura.
	draw_circle(centro + Vector2(-3.2, -2.4), 1.0, Color("#7f8993", 0.22 * alpha))
	draw_circle(centro + Vector2(3.4, 3.1), 0.8, Color("#7f8993", 0.18 * alpha))
