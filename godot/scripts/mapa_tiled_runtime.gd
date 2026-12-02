extends Node2D
## Importador compacto de camadas de objetos do formato JSON do Tiled.
## O arquivo .tmj permanece editável no Tiled; a cena de jogo só lê seus objetos.

const MAPA_PADRAO: String = "res://maps/clareira_inicial.tmj"

var quantidade_objetos: int = 0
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
	var camadas: Array = dados.get("layers", [])
	for camada in camadas:
		if not camada is Dictionary:
			continue
		if str(camada.get("type", "")) != "objectgroup" or not bool(camada.get("visible", true)):
			continue
		var opacidade := clampf(float(camada.get("opacity", 1.0)), 0.0, 1.0)
		var deslocamento := Vector2(float(camada.get("offsetx", 0.0)), float(camada.get("offsety", 0.0)))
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

	esta_carregado = quantidade_objetos > 0
	erro_carregamento = ""
	if not esta_carregado:
		return _falhar("O mapa Tiled não contém objetos visuais carregáveis.")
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
	esta_carregado = false
	erro_carregamento = ""


func _falhar(mensagem: String) -> bool:
	erro_carregamento = mensagem
	push_error("MAPA TILED: " + mensagem)
	return false
