extends SceneTree

const Gerenciador = preload("res://scripts/gerenciador_regioes_terreno_25d.gd")

func _initialize() -> void:
	var gerenciador := Gerenciador.new()
	var deserto := {"ecossistemaId":"deserto_ancestral","terreno":"terrestre","habitat":"dunas","agua":false}
	var montanha := {"ecossistemaId":"montanhas_gelidas","terreno":"terrestre","habitat":"encosta","agua":false}
	var floresta := {"ecossistemaId":"floresta_arcana","terreno":"terrestre","habitat":"mata","agua":false}
	var cidade := {"ecossistemaId":"central","terreno":"terrestre","habitat":"urbano","agua":false}
	var rio := {"ecossistemaId":"central","terreno":"aquatico","habitat":"rio","agua":true}

	if not gerenciador.contexto_permite_vegetacao(deserto):
		_falhar("O deserto deve aceitar detalhes de solo, como pedras.")
		return
	if gerenciador.contexto_permite_cobertura_verde(deserto):
		_falhar("O deserto não pode receber cobertura verde genérica.")
		return
	if gerenciador.contexto_permite_cobertura_verde(montanha):
		_falhar("As montanhas geladas não podem receber gramados e samambaias genéricos.")
		return
	if not gerenciador.contexto_permite_cobertura_verde(floresta):
		_falhar("A floresta arcana deve manter cobertura verde.")
		return
	if gerenciador.contexto_permite_cobertura_verde(cidade):
		_falhar("Áreas urbanas não podem receber cobertura vegetal genérica.")
		return
	if gerenciador.contexto_permite_cobertura_verde(rio):
		_falhar("Áreas aquáticas não podem receber cobertura vegetal.")
		return

	print("TESTE DE COMPOSIÇÃO VEGETAL POR BIOMA: aprovado.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE COMPOSIÇÃO VEGETAL POR BIOMA: " + mensagem)
	quit(1)
