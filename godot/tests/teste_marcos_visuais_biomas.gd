extends SceneTree

const Geometria = preload("res://scripts/sistema_geometria_mundo.gd")

func _initialize() -> void:
	var recursos := [
		"res://assets/biomas/monolito_gelido.svg",
		"res://assets/biomas/ruina_ancestral.svg",
		"res://assets/biomas/cristal_umbral.svg"
	]
	for caminho in recursos:
		var textura := load(caminho) as Texture2D
		if textura == null or textura.get_width() < 64 or textura.get_height() < 64:
			_falhar("Marco visual ausente ou com dimensões inválidas: " + caminho)
			return

	var continentes: Dictionary = {}
	for continente in Geometria.obter_continentes():
		continentes[str(continente.get("id", ""))] = continente.get("pontos", PackedVector2Array())
	var pontos_deserto := PackedVector2Array()
	for regiao in Geometria.obter_regioes_bioma():
		if str(regiao.get("id", "")) == "deserto_ancestral":
			pontos_deserto = regiao.get("pontos", PackedVector2Array())

	var marcadores := [
		{"regiao": "montanhas_gelidas", "pontos": [Vector2(1100, 455), Vector2(1325, 585), Vector2(1550, 685)]},
		{"regiao": "deserto_ancestral", "pontos": [Vector2(560, 1640), Vector2(760, 1800)]},
		{"regiao": "sombras", "pontos": [Vector2(1870, 1440), Vector2(2040, 1510), Vector2(1950, 1710)]}
	]
	for grupo in marcadores:
		var id := str(grupo["regiao"])
		var contorno: PackedVector2Array = pontos_deserto if id == "deserto_ancestral" else continentes.get(id, PackedVector2Array())
		if contorno.size() < 3:
			_falhar("Contorno cartográfico ausente para o bioma " + id)
			return
		for ponto in grupo["pontos"]:
			if not Geometry2D.is_point_in_polygon(ponto, contorno):
				_falhar("Marco visual fora do terreno previsto: %s em %s" % [str(ponto), id])
				return

	print("TESTE DE MARCOS VISUAIS: três recursos ilustrados carregam e todos os marcos permanecem no bioma correto.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE DE MARCOS VISUAIS: " + mensagem)
	quit(1)
