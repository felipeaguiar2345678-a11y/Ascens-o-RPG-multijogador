extends SceneTree

const MAPA_PATH := "res://maps/clareira_inicial.tmj"
const Geometria = preload("res://scripts/sistema_geometria_mundo.gd")
const MapaTiled = preload("res://scripts/mapa_tiled_runtime.gd")
const CLAREIRA_CENTRO := Vector2(1190.0, 1520.0)
const RAIO_LIVRE_MINIMO := 300.0

func _initialize() -> void:
	var arquivo := FileAccess.open(MAPA_PATH, FileAccess.READ)
	if arquivo == null:
		_falhar("O mapa autoral da Clareira Inicial não existe.")
		return
	var dados: Variant = JSON.parse_string(arquivo.get_as_text())
	if not dados is Dictionary or str(dados.get("type", "")) != "map":
		_falhar("O mapa não é um JSON Tiled válido.")
		return
	if int(dados.get("width", 0)) != 75 or int(dados.get("height", 0)) != 75:
		_falhar("O mapa deve preservar o limite de mundo 2400x2400.")
		return

	var nomes_camadas: Array[String] = []
	var quantidade_arvores := 0
	var quantidade_arvores_clareira := 0
	var total_objetos := 0
	var objetos_runtime_esperados := 0
	var quantidade_celulas_mapa := 0
	var tem_camada_terreno := false
	for camada in dados.get("layers", []):
		if not camada is Dictionary:
			continue
		nomes_camadas.append(str(camada.get("name", "")))
		if str(camada.get("type", "")) == "tilelayer" and str(camada.get("name", "")) == "Detalhes_do_terreno":
			tem_camada_terreno = true
			var dados_terreno: Variant = camada.get("data", [])
			if not dados_terreno is Array or dados_terreno.size() != 75 * 75:
				_falhar("A camada de detalhes do terreno precisa preencher a grade 75x75.")
				return
			for gid_terreno in dados_terreno:
				if int(gid_terreno) > 0:
					quantidade_celulas_mapa += 1
			continue
		if str(camada.get("type", "")) != "objectgroup":
			continue
		var nome_camada := str(camada.get("name", ""))
		for objeto in camada.get("objects", []):
			if not objeto is Dictionary:
				continue
			var gid := int(objeto.get("gid", 0))
			if gid <= 0:
				continue
			total_objetos += 1
			var largura := float(objeto.get("width", 0.0))
			var altura := float(objeto.get("height", 0.0))
			var centro_objeto := Vector2(float(objeto.get("x", 0.0)) + largura * 0.5, float(objeto.get("y", 0.0)) - altura * 0.5)
			if not Geometria.dentro_do_continente(centro_objeto):
				_falhar("Um objeto ambiental foi colocado no Mar Eterno: " + str(objeto.get("name", "")))
				return
			# Para árvores e objetos altos, a posição de circulação é a base
			# do tronco; o centro visual do sprite pode avançar sobre o vão.
			var ponto_base := Vector2(float(objeto.get("x", 0.0)) + largura * 0.5, float(objeto.get("y", 0.0)))
			if ponto_base.distance_to(CLAREIRA_CENTRO) < RAIO_LIVRE_MINIMO:
				_falhar("A base de um objeto ambiental invadiu o corredor central da Clareira Inicial: " + str(objeto.get("name", "")))
				return
			if nome_camada == "Floresta_Arcana/Arvores":
				quantidade_arvores += 1
				if largura > 120.0 or altura > 130.0:
					_falhar("Uma árvore ainda está grande demais em relação ao personagem.")
					return
			if nome_camada.begins_with("Clareira_Inicial/"):
				if not MapaTiled.posicao_pertence_a_clareira_inicial(ponto_base):
					_falhar("Um objeto da clareira foi colocado fora do perímetro imperial autorizado: " + str(objeto.get("name", "")))
					return
				if nome_camada == "Clareira_Inicial/Arvores":
					quantidade_arvores_clareira += 1
			if not nome_camada.begins_with("Floresta_Arcana/") or MapaTiled.posicao_pertence_a_floresta_arcana(ponto_base):
				objetos_runtime_esperados += 1

	if not nomes_camadas.has("Floresta_Arcana/Arvores") or not nomes_camadas.has("Floresta_Arcana/Subbosque") or not nomes_camadas.has("Floresta_Arcana/Troncos_e_rochas"):
		_falhar("As camadas editoriais da Floresta Arcana estão incompletas.")
		return
	if not nomes_camadas.has("Clareira_Inicial/Arvores") or not nomes_camadas.has("Clareira_Inicial/Subbosque") or not nomes_camadas.has("Clareira_Inicial/Troncos_e_rochas") or not nomes_camadas.has("Clareira_Inicial/Flores_e_fungos"):
		_falhar("As camadas decorativas do perímetro da Clareira Inicial estão incompletas.")
		return
	if quantidade_arvores_clareira < 7:
		_falhar("A Clareira Inicial precisa de pelo menos sete árvores autorais no perímetro, sem ocupar o centro.")
		return
	if not tem_camada_terreno or quantidade_celulas_mapa < 180:
		_falhar("O terreno precisa de uma camada Tiled pintável com detalhes distribuídos pelos biomas.")
		return
	if quantidade_arvores < 60:
		_falhar("O mapa precisa ter uma massa arbórea legível, sem depender de dispersão em runtime.")
		return
	if total_objetos < 50:
		_falhar("O mapa autoral está incompleto: faltam objetos de ambiente.")
		return

	var script_mapa := load("res://scripts/mapa_tiled_runtime.gd") as Script
	if script_mapa == null:
		_falhar("O importador Tiled não compilou.")
		return
	var instancia := script_mapa.new() as Node2D
	# Chama o importador explicitamente: SceneTree._initialize pode ocorrer antes de _ready.
	if not bool(instancia.call("carregar_mapa", MAPA_PATH)):
		_falhar("O importador não conseguiu carregar as camadas Tiled: " + str(instancia.get("erro_carregamento")))
		return
	if not bool(instancia.get("esta_carregado")):
		_falhar("O importador não confirmou que o mapa foi carregado.")
		return
	if int(instancia.get("quantidade_objetos")) != objetos_runtime_esperados:
		_falhar("O runtime importou uma quantidade diferente de objetos após filtrar os biomas.")
		return
	if int(instancia.get("quantidade_celulas_terreno")) != quantidade_celulas_mapa:
		_falhar("O runtime não importou todas as células da camada de terreno.")
		return
	var camada_runtime := instancia.get_node_or_null("Detalhes_do_terreno") as TileMapLayer
	if camada_runtime == null or camada_runtime.get_used_cells().size() != quantidade_celulas_mapa:
		_falhar("A camada Tiled não foi convertida em TileMapLayer nativa.")
		return

	print("TESTE TILED: %d árvores da Floresta Arcana, %d árvores no perímetro da Clareira, %d objetos ativos de %d registrados e %d células de terreno." % [quantidade_arvores, quantidade_arvores_clareira, objetos_runtime_esperados, total_objetos, quantidade_celulas_mapa])
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE MAPA TILED: " + mensagem)
	quit(1)
