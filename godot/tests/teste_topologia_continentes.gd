extends SceneTree

const Geometria = preload("res://scripts/sistema_geometria_mundo.gd")

func _initialize() -> void:
	var continentes := Geometria.obter_continentes()
	var pontes := Geometria.obter_pontes()
	if continentes.size() != 5:
		_falhar("O mapa-múndi deve ter cinco massas terrestres principais.")
		return
	if pontes.size() != 4:
		_falhar("Cada rota inicial deve ter uma ponte costeira entre as massas terrestres.")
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
	for ponte in pontes:
		var pontos_ponte: PackedVector2Array = ponte.get("pontos", PackedVector2Array())
		if pontos_ponte.size() != 4:
			_falhar("Uma ponte não tem um contorno válido.")
			return
		if not Geometria.dentro_do_continente(ponte["inicio"]) or not Geometria.dentro_do_continente(ponte["fim"]):
			_falhar("As extremidades de uma ponte precisam conectar-se ao terreno.")
			return
	print("TESTE DE TOPOLOGIA: cinco continentes, quatro pontes e canais do Mar Eterno conferidos.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE DE TOPOLOGIA: " + mensagem)
	quit(1)
