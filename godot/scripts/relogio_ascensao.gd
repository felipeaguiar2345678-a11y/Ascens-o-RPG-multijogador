extends Control
## Relógio diegético de Ascensão: disco celeste, mostrador de madeira e metal rúnico.

var contexto: Dictionary = {
	"periodo": "dia", "faseLunar": "lua_crescente",
	"eventoCeleste": {"id": "nenhum", "nome": ""},
	"minutoNoCiclo": 0, "dia": 1
}
var cor_fenomeno := Color("#dce8f8")
var cor_fundo := Color("#1b2838")
var hora_texto := "06:50"


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func atualizar_contexto(novo_contexto: Dictionary) -> void:
	contexto = novo_contexto.duplicate(true)
	# Converte o ciclo compartilhado em um dia legível: 06h amanhecer,
	# 18h crepúsculo, 20h noite e 04h madrugada.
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
	cor_fenomeno = Color("#dce8f8")
	cor_fundo = Color("#1b2838")
	if "sangue" in id:
		cor_fenomeno = Color("#ff8585")
		cor_fundo = Color("#421e2a")
	elif "azul" in id:
		cor_fenomeno = Color("#8bcaff")
		cor_fundo = Color("#183b60")
	elif "eclipse" in id:
		cor_fenomeno = Color("#c2b4ed")
		cor_fundo = Color("#28233f")
	elif "superlua" in id or "super_lua" in id:
		cor_fenomeno = Color("#ffe6a3")
		cor_fundo = Color("#493b25")
	elif "aurora_arcana" in id:
		cor_fenomeno = Color("#83f0cb")
		cor_fundo = Color("#183d3b")
	queue_redraw()

func _draw() -> void:
	var dia := int(contexto.get("dia", 1))
	var periodo := str(contexto.get("periodo", "dia"))
	var fase := str(contexto.get("faseLunar", "lua_crescente"))
	var evento: Dictionary = contexto.get("eventoCeleste", {})
	var evento_id := str(evento.get("id", "nenhum")).to_lower()
	var nome_evento := str(evento.get("nome", ""))
	var noite := periodo == "noite" or periodo == "madrugada"

	# Placa traseira de madeira escura, aro de latão e rebites.
	_caixa(Rect2(49, 5, 185, 75), Color("#17151a"), Color("#4d3021"), 5)
	_caixa(Rect2(52, 3, 179, 73), Color("#57351f"), Color("#d49a48"), 5)
	_caixa(Rect2(56, 7, 171, 65), Color("#241d1b"), Color("#8c5a2c"), 3)
	_caixa(Rect2(61, 11, 161, 24), cor_fundo, cor_fenomeno.darkened(0.25), 2)

	# Disco do céu: moldura de bronze e cenário do horário.
	draw_circle(Vector2(38, 39), 35, Color("#21191b"))
	draw_circle(Vector2(38, 38), 33, Color("#b8752e"))
	draw_circle(Vector2(38, 38), 29.5, Color("#e5b95f"))
	var ceu := Color("#70b8e8") if not noite else Color("#172846")
	if periodo == "crepusculo":
		ceu = Color("#d77e59")
	draw_circle(Vector2(38, 38), 27.0, ceu)
	if not noite:
		draw_circle(Vector2(25, 24), 7.0, Color("#ffe68b"))
		draw_circle(Vector2(25, 24), 9.0, Color("#ffe68b", 0.16))
	else:
		_desenhar_fase(Vector2(25, 24), 7.0, fase, cor_fenomeno)
		for estrela in [Vector2(48, 17), Vector2(55, 31), Vector2(46, 42)]:
			draw_circle(estrela, 1.0, Color("#e8edff"))
	# Silhueta de colinas e linha de horizonte.
	draw_colored_polygon(PackedVector2Array([Vector2(11, 43), Vector2(23, 31), Vector2(31, 39), Vector2(43, 29), Vector2(65, 45), Vector2(65, 66), Vector2(11, 66)]), Color("#456b59") if not noite else Color("#243e42"))
	draw_colored_polygon(PackedVector2Array([Vector2(11, 51), Vector2(29, 42), Vector2(42, 48), Vector2(56, 40), Vector2(65, 51), Vector2(65, 66), Vector2(11, 66)]), Color("#294b3e") if not noite else Color("#172f36"))
	draw_arc(Vector2(38, 38), 29.5, 0.0, TAU, 64, Color("#f5d18a"), 1.4, true)

	# Indicadores de período e fenômeno, como pequenas janelas de cristal.
	var periodo_cor := Color("#ffdf83") if not noite else Color("#c9d9ff")
	_caixa(Rect2(65, 14, 48, 18), Color("#3c2a1d"), Color("#b77c37"), 2)
	_caixa(Rect2(117, 14, 48, 18), Color("#3c2a1d"), Color("#b77c37"), 2)
	_caixa(Rect2(169, 14, 47, 18), Color("#3c2a1d"), Color("#b77c37"), 2)
	# Ícone do sol/lua e nome curto do período.
	if noite:
		_desenhar_fase(Vector2(75, 23), 5.5, fase, cor_fenomeno)
	else:
		draw_circle(Vector2(75, 23), 5.0, Color("#ffe28b"))
		for i in range(8):
			var a := TAU * float(i) / 8.0
			draw_line(Vector2(75, 23) + Vector2(cos(a), sin(a)) * 7.0, Vector2(75, 23) + Vector2(cos(a), sin(a)) * 9.0, Color("#ffe28b"), 1.2)
	_texto(periodo.to_upper(), Vector2(82, 27), 7, periodo_cor)
	_texto("DIA %02d" % dia, Vector2(122, 27), 7, Color("#f0cb86"))
	var rotulo_evento := "CÉU"
	if evento_id != "nenhum":
		rotulo_evento = "EVENTO"
	_texto(rotulo_evento, Vector2(174, 27), 7, cor_fenomeno)

	# Janela do horário emoldurada, com algarismos de alto contraste.
	_caixa(Rect2(65, 37, 151, 29), Color("#d69a50"), Color("#f0c27a"), 2)
	_caixa(Rect2(68, 40, 145, 23), Color("#f3c987"), Color("#a66a32"), 1)
	_texto(hora_texto, Vector2(108, 58), 17, Color("#492b20"), true)
	# Placa inferior presa por suportes metálicos.
	draw_line(Vector2(78, 75), Vector2(78, 82), Color("#9d6a35"), 3.0)
	draw_line(Vector2(204, 75), Vector2(204, 82), Color("#9d6a35"), 3.0)
	_caixa(Rect2(51, 80, 181, 21), Color("#2b1b16"), Color("#b97832"), 5)
	_caixa(Rect2(55, 82, 173, 16), Color("#6b3b1e"), Color("#e0a34d"), 4)
	var placa := "DIA %02d  ·  AURELIA" % dia
	if evento_id != "nenhum" and nome_evento != "":
		placa = nome_evento.to_upper()
	_texto(placa, Vector2(91, 94), 8, Color("#ffe0a0"))

func _caixa(retangulo: Rect2, fundo: Color, borda: Color, raio: int) -> void:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = fundo
	estilo.border_color = borda
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(raio)
	estilo.draw(get_canvas_item(), retangulo)

func _texto(valor: String, posicao: Vector2, tamanho: int, cor: Color, centralizar: bool = false) -> void:
	var fonte: Font = ThemeDB.fallback_font
	var largura := fonte.get_string_size(valor, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
	var x := posicao.x - largura * 0.5 if centralizar else posicao.x
	draw_string(fonte, Vector2(x, posicao.y), valor, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, cor)

func _desenhar_fase(centro: Vector2, raio: float, fase: String, cor: Color) -> void:
	draw_circle(centro, raio, cor)
	if fase == "lua_nova":
		draw_circle(centro, raio, Color("#59677c"))
	elif fase in ["lua_minguante", "quarto_minguante", "lua_gibosa_minguante"]:
		draw_circle(centro + Vector2(raio * 0.62, 0), raio, Color("#59677c"))
	elif fase in ["lua_crescente", "quarto_crescente", "lua_gibosa_crescente"]:
		draw_circle(centro - Vector2(raio * 0.62, 0), raio, Color("#59677c"))
