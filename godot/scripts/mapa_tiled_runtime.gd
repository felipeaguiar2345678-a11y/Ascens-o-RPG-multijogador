extends Node2D
## Importador compacto de camadas de objetos do formato JSON do Tiled.
## O arquivo .tmj permanece editável no Tiled; a cena de jogo só lê seus objetos.

const MAPA_PADRAO: String = "res://maps/clareira_inicial.tmj"
const GEOMETRIA_MUNDO = preload("res://scripts/sistema_geometria_mundo.gd")

var quantidade_objetos: int = 0
var quantidade_celulas_terreno: int = 0
var esta_carregado: bool = false
var erro_carregamento: String = ""

func _ready() -> void:
	carregar_mapa(MAPA_PADRAO)


func carregar_mapa(caminho_mapa: String = MAPA_PADRAO) -> bool:
	_limpar_objetos()
	var arquivo := FileAccess.open(caminho_mapa, FileAccess.READ)
	if arquivo == null:
		return _falhar("Não foi possível abrir o mapa Tiled: " + caminho_mapa)

	var dados: Variant = JSON.parse_string(arquivo.get_as_text())
	if not dados is Dictionary:
		return _falhar("O arquivo Tiled não contém um objeto JSON válido.")
	if str(dados.get("type", "")) != "map":
		return _falhar("O arquivo informado não é um mapa Tiled.")
	if int(dados.get("width", 0)) <= 0 or int(dados.get("height", 0)) <= 0:
		return _falhar("As dimensões do mapa Tiled são inválidas.")

	var indice_tiles: Dictionary = _indexar_tiles(dados.get("tilesets", []), caminho_mapa)
	var atlas := _preparar_atlas_tilesets(dados.get("tilesets", []), caminho_mapa, Vector2i(int(dados.get("tilewidth", 32)), int(dados.get("tileheight", 32))))
	if not str(atlas.get("erro", "")).is_empty():
		return _falhar(str(atlas.get("erro")))
	var camadas: Array = dados.get("layers", [])
	for camada in camadas:
		if not camada is Dictionary or not bool(camada.get("visible", true)):
			continue
		var tipo_camada := str(camada.get("type", ""))
		if tipo_camada == "tilelayer":
			if not _carregar_camada_terreno(camada, atlas, Vector2i(int(dados.get("tilewidth", 32)), int(dados.get("tileheight", 32)))):
				return false
			continue
		if tipo_camada != "objectgroup":
			continue
		var opacidade := clampf(float(camada.get("opacity", 1.0)), 0.0, 1.0)
		var deslocamento := Vector2(float(camada.get("offsetx", 0.0)), float(camada.get("offsety", 0.0)))
		var nome_camada := str(camada.get("name", ""))
		var limitar_a_floresta_arcana := nome_camada.begins_with("Floresta_Arcana/")
		var limitar_a_clareira_inicial := nome_camada.begins_with("Clareira_Inicial/")
		var objetos: Array = camada.get("objects", [])
		for objeto in objetos:
			if not objeto is Dictionary:
				continue
			var gid_original := int(objeto.get("gid", 0))
			if gid_original == 0:
				continue
			# Os três bits mais altos são reservados pelo Tiled para transformações.
			var gid := gid_original & 0x1fffffff
			var definicao: Dictionary = indice_tiles.get(gid, {})
			if definicao.is_empty():
				return _falhar("Tile GID sem imagem cadastrada: " + str(gid))

			var textura := load(str(definicao.get("caminho", ""))) as Texture2D
			if textura == null:
				return _falhar("Não foi possível carregar a imagem do tile GID " + str(gid))
			var tamanho_textura := textura.get_size()
			var largura := float(objeto.get("width", tamanho_textura.x))
			var altura := float(objeto.get("height", tamanho_textura.y))
			if largura <= 0.0 or altura <= 0.0:
				return _falhar("Objeto Tiled com largura ou altura inválida.")

			var origem := Vector2(float(objeto.get("x", 0.0)), float(objeto.get("y", 0.0))) + deslocamento
			var base_objeto := Vector2(origem.x + largura * 0.5, origem.y)
			if limitar_a_floresta_arcana and not posicao_pertence_a_floresta_arcana(base_objeto):
				continue
			if limitar_a_clareira_inicial and not posicao_pertence_a_clareira_inicial(base_objeto):
				continue
			var sprite := Sprite2D.new()
			sprite.texture = textura
			sprite.centered = true
			sprite.position = Vector2(origem.x + largura * 0.5, origem.y - altura * 0.5)
			sprite.scale = Vector2(largura / tamanho_textura.x, altura / tamanho_textura.y)
			sprite.rotation_degrees = float(objeto.get("rotation", 0.0))
			sprite.modulate = Color(1.0, 1.0, 1.0, opacidade)
			sprite.z_as_relative = false
			# A base do objeto (y) determina a profundidade, não a ordem aleatória do arquivo.
			sprite.z_index = clampi(roundi(origem.y / 8.0), -4096, 4096)
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			add_child(sprite)
			quantidade_objetos += 1

	esta_carregado = quantidade_objetos > 0 or quantidade_celulas_terreno > 0
	erro_carregamento = ""
	if not esta_carregado:
		return _falhar("O mapa Tiled não contém objetos nem células de terreno carregáveis.")
	return true


static func posicao_pertence_a_floresta_arcana(posicao: Vector2) -> bool:
	if not GEOMETRIA_MUNDO.dentro_do_continente(posicao):
		return false
	var dentro_do_ocidente := false
	for continente in GEOMETRIA_MUNDO.obter_continentes():
		if str(continente.get("id", "")) == "ocidente":
			var pontos: PackedVector2Array = continente.get("pontos", PackedVector2Array())
			dentro_do_ocidente = Geometry2D.is_point_in_polygon(posicao, pontos)
			break
	if not dentro_do_ocidente:
		return false
	for regiao in GEOMETRIA_MUNDO.obter_regioes_bioma():
		if str(regiao.get("id", "")) != "deserto_ancestral":
			continue
		var pontos_deserto: PackedVector2Array = regiao.get("pontos", PackedVector2Array())
		if Geometry2D.is_point_in_polygon(posicao, pontos_deserto):
			return false
	return true


static func posicao_pertence_a_clareira_inicial(posicao: Vector2) -> bool:
	# A borda decorada fica restrita ao Império de Aurélia; nunca invade mar,
	# o corredor central de 300 px ou outra região do mapa-múndi.
	if not GEOMETRIA_MUNDO.dentro_do_continente(posicao):
		return false
	var dentro_do_imperio := false
	for continente in GEOMETRIA_MUNDO.obter_continentes():
		if str(continente.get("id", "")) != "imperio":
			continue
		var pontos: PackedVector2Array = continente.get("pontos", PackedVector2Array())
		dentro_do_imperio = Geometry2D.is_point_in_polygon(posicao, pontos)
		break
	if not dentro_do_imperio:
		return false
	var relativo := Vector2((posicao.x - 1190.0) / 430.0, (posicao.y - 1520.0) / 480.0)
	return relativo.length_squared() <= 1.0


func _preparar_atlas_tilesets(tilesets: Variant, caminho_mapa: String, tamanho_celula: Vector2i) -> Dictionary:
	var tile_set := TileSet.new()
	tile_set.tile_size = tamanho_celula
	var fontes: Array = []
	if not tilesets is Array:
		return {"tile_set": tile_set, "fontes": fontes}
	var diretorio_mapa := caminho_mapa.get_base_dir()
	for tileset in tilesets:
		if not tileset is Dictionary:
			continue
		var caminho_imagem := str(tileset.get("image", ""))
		if caminho_imagem.is_empty():
			continue
		var caminho_resolvido := diretorio_mapa.path_join(caminho_imagem).simplify_path()
		var textura := load(caminho_resolvido) as Texture2D
		if textura == null:
			return {"erro": "Não foi possível carregar o atlas do Tiled: " + caminho_resolvido}
		var largura_tile := int(tileset.get("tilewidth", tamanho_celula.x))
		var altura_tile := int(tileset.get("tileheight", tamanho_celula.y))
		var colunas := int(tileset.get("columns", 0))
		if colunas <= 0:
			colunas = int(textura.get_width() / maxi(1, largura_tile))
		var quantidade := int(tileset.get("tilecount", 0))
		if largura_tile <= 0 or altura_tile <= 0 or colunas <= 0 or quantidade <= 0:
			return {"erro": "O atlas do Tiled tem dimensões ou quantidade de tiles inválidas."}
		var atlas_fonte := TileSetAtlasSource.new()
		atlas_fonte.texture = textura
		atlas_fonte.texture_region_size = Vector2i(largura_tile, altura_tile)
		for indice_tile in range(quantidade):
			var coordenada := Vector2i(indice_tile % colunas, int(indice_tile / colunas))
			if (coordenada.x + 1) * largura_tile > textura.get_width() or (coordenada.y + 1) * altura_tile > textura.get_height():
				return {"erro": "O tile %d ultrapassa os limites do atlas %s." % [indice_tile, caminho_resolvido]}
			atlas_fonte.create_tile(coordenada)
		var identificador_fonte := tile_set.get_next_source_id()
		tile_set.add_source(atlas_fonte, identificador_fonte)
		fontes.append({
			"firstgid": int(tileset.get("firstgid", 0)),
			"tilecount": quantidade,
			"columns": colunas,
			"source_id": identificador_fonte
		})
	return {"tile_set": tile_set, "fontes": fontes}


func _carregar_camada_terreno(camada: Dictionary, atlas: Dictionary, tamanho_celula: Vector2i) -> bool:
	var dados_celulas: Variant = camada.get("data", [])
	if not dados_celulas is Array:
		return _falhar("A camada de terreno precisa usar dados JSON em array.")
	var largura := int(camada.get("width", 0))
	var altura := int(camada.get("height", 0))
	if largura <= 0 or altura <= 0 or dados_celulas.size() != largura * altura:
		return _falhar("A camada de terreno tem dimensões incompatíveis com seus dados.")
	var tile_set: TileSet = atlas.get("tile_set")
	var fontes: Array = atlas.get("fontes", [])
	var mapa := TileMapLayer.new()
	mapa.name = str(camada.get("name", "Terreno"))
	mapa.tile_set = tile_set
	mapa.position = Vector2(
		float(camada.get("offsetx", 0.0)) + float(camada.get("x", 0)) * tamanho_celula.x,
		float(camada.get("offsety", 0.0)) + float(camada.get("y", 0)) * tamanho_celula.y
	)
	mapa.modulate = Color(1.0, 1.0, 1.0, clampf(float(camada.get("opacity", 1.0)), 0.0, 1.0))
	mapa.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mapa.z_index = int(camada.get("z", 0))
	for indice in range(dados_celulas.size()):
		var gid_original := int(dados_celulas[indice])
		if gid_original == 0:
			continue
		# Este primeiro atlas usa tiles sem rotação/espelhamento; remove os bits reservados do Tiled.
		var gid := gid_original & 0x1fffffff
		var encontrou := false
		for fonte in fontes:
			var primeiro_gid := int(fonte.get("firstgid", 0))
			var quantidade := int(fonte.get("tilecount", 0))
			if gid < primeiro_gid or gid >= primeiro_gid + quantidade:
				continue
			var local_id := gid - primeiro_gid
			var colunas := maxi(1, int(fonte.get("columns", 1)))
			var coordenadas := Vector2i(local_id % colunas, int(local_id / colunas))
			mapa.set_cell(Vector2i(indice % largura, int(indice / largura)), int(fonte.get("source_id", 0)), coordenadas)
			encontrou = true
			quantidade_celulas_terreno += 1
			break
		if not encontrou:
			mapa.queue_free()
			return _falhar("GID de terreno sem atlas compatível: " + str(gid))
	if quantidade_celulas_terreno > 0:
		add_child(mapa)
	else:
		mapa.free()
	return true


func _indexar_tiles(tilesets: Variant, caminho_mapa: String) -> Dictionary:
	var resultado: Dictionary = {}
	if not tilesets is Array:
		return resultado
	var diretorio_mapa := caminho_mapa.get_base_dir()
	for tileset in tilesets:
		if not tileset is Dictionary:
			continue
		var primeiro_gid := int(tileset.get("firstgid", 0))
		for tile in tileset.get("tiles", []):
			if not tile is Dictionary:
				continue
			var id_tile := int(tile.get("id", -1))
			if id_tile < 0:
				continue
			var caminho_imagem := str(tile.get("image", ""))
			if caminho_imagem.is_empty():
				continue
			var caminho_resolvido := diretorio_mapa.path_join(caminho_imagem).simplify_path()
			resultado[primeiro_gid + id_tile] = {
				"caminho": caminho_resolvido,
				"largura": int(tile.get("imagewidth", 0)),
				"altura": int(tile.get("imageheight", 0))
			}
	return resultado


func _limpar_objetos() -> void:
	for filho in get_children():
		filho.queue_free()
	quantidade_objetos = 0
	quantidade_celulas_terreno = 0
	esta_carregado = false
	erro_carregamento = ""


func _falhar(mensagem: String) -> bool:
	erro_carregamento = mensagem
	push_error("MAPA TILED: " + mensagem)
	return false
