extends Control

var periodo_atual: String = "dia"
var fase_lunar_atual: String = "lua_crescente"
var cor_fenomeno := Color("#e8e3d2")

func atualizar(periodo: String, fase_lunar: String, cor_lunar: Color = Color("#e8e3d2")) -> void:
	periodo_atual = periodo
	fase_lunar_atual = fase_lunar
	cor_fenomeno = cor_lunar
	queue_redraw()

func _draw() -> void:
	var centro := Vector2(24.0, 24.0)
	draw_circle(centro, 22.0, Color("#1a1715"))
	draw_circle(centro, 20.0, Color("#c28a3e"))
	draw_circle(centro, 17.5, Color("#31536a") if periodo_atual == "dia" else Color("#17243b"))
	draw_arc(centro, 17.5, 0.0, TAU, 48, Color("#f1c77c"), 1.2, true)
	if periodo_atual == "dia" or periodo_atual == "crepusculo":
		draw_rect(Rect2(7.0, 25.0, 34.0, 15.0), Color("#83b8c7"))
		draw_rect(Rect2(7.0, 31.0, 34.0, 9.0), Color("#477e77"))
		draw_circle(Vector2(16.0, 17.0), 5.0, Color("#ffe69a"))
		draw_circle(Vector2(31.0, 24.0), 2.0, Color("#f5e5c0"))
		draw_line(Vector2(7.0, 25.0), Vector2(41.0, 25.0), Color("#e6d5a7"), 1.0)
	else:
		draw_rect(Rect2(7.0, 25.0, 34.0, 15.0), Color("#253d59"))
		draw_rect(Rect2(7.0, 31.0, 34.0, 9.0), Color("#182a40"))
		_desenhar_lua(Vector2(17.0, 16.0), 6.0, fase_lunar_atual, cor_fenomeno)
		for estrela in [Vector2(31, 13), Vector2(35, 21), Vector2(27, 29)]:
			draw_circle(estrela, 0.8, Color("#dce5f1"))
		draw_line(Vector2(7.0, 25.0), Vector2(41.0, 25.0), Color("#8194ad"), 1.0)

func _desenhar_lua(centro: Vector2, raio: float, fase: String, cor: Color) -> void:
	draw_circle(centro, raio, cor)
	if fase == "lua_nova":
		draw_circle(centro, raio, Color("#59677c"))
	elif fase in ["lua_minguante", "quarto_minguante"]:
		draw_circle(centro + Vector2(raio * 0.65, 0.0), raio, Color("#59677c"))
	elif fase in ["lua_crescente", "quarto_crescente"]:
		draw_circle(centro - Vector2(raio * 0.65, 0.0), raio, Color("#59677c"))
	elif fase in ["lua_gibosa_minguante"]:
		draw_circle(centro + Vector2(raio * 0.35, 0.0), raio, Color("#59677c"))
	elif fase in ["lua_gibosa_crescente"]:
		draw_circle(centro - Vector2(raio * 0.35, 0.0), raio, Color("#59677c"))
