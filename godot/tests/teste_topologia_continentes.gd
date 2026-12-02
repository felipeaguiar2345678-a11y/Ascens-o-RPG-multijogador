extends SceneTree

const Geometria = preload("res://scripts/sistema_geometria_mundo.gd")

func _initialize() -> void:
	var continentes := Geometria.obter_continentes()
	if continentes.size() != 5:
		_falhar("O mapa-múndi deve ter cinco massas terrestres principais.")
		return
	var ids: Array[String] = []
	for continente in continentes:
		var id := str(continente.get("id", ""))
		if id.is_empty() or ids.has(id):
			_falhar("Os identificadores dos continentes precisam ser únicos.")
			return
		ids.append(id)
		var pontos: PackedVector2Array = continente.get("pontos", PackedVector2Array())
		if pontos.size() < 10:
			_falhar("Uma costa ficou simplificada demais: " + id)
			return
		for ponto in pontos:
			if ponto.distance_to(Geometria.CENTRO_MUNDO) > Geometria.RAIO_TERRA:
				_falhar("Uma costa ultrapassou a borda cartográfica do mundo: " + id)
				return

	# Os antigos pontos de conexão precisam permanecer no Mar Eterno:
	# nenhum atalho terrestre pode unir os cinco continentes.
	var canais := [
		{"id":"ocidental", "ponto":Vector2(967, 1300)},
		{"id":"gelido", "ponto":Vector2(1400, 755)},
		{"id":"sombras", "ponto":Vector2(1732, 1350)},
		{"id":"austral", "ponto":Vector2(1340, 1872)}
	]
	for canal in canais:
		if Geometria.dentro_do_continente(canal["ponto"]):
			_falhar("O canal %s foi fechado por uma passagem terrestre." % canal["id"])
			return

	print("TESTE DE TOPOLOGIA: cinco continentes separados por canais navegáveis; nenhuma ponte terrestre.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE DE TOPOLOGIA: " + mensagem)
	quit(1)
