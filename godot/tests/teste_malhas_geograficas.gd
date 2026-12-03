extends SceneTree

const Geometria = preload("res://scripts/sistema_geometria_mundo.gd")
const Malhas = preload("res://scripts/sistema_malhas_geograficas.gd")

func _initialize() -> void:
	var total_triangulos := 0
	for continente in Geometria.obter_continentes():
		var pontos: PackedVector2Array = continente.get("pontos", PackedVector2Array())
		var malhas: Dictionary = Malhas.criar(pontos, continente.get("cor", Color.WHITE), 0.86)
		if malhas.is_empty() or not malhas.has("base") or not malhas.has("textura"):
			_falhar("Não foi possível criar malhas persistentes para " + str(continente.get("id", "")))
			return
		for chave in ["base", "textura"]:
			var malha: ArrayMesh = malhas[chave]
			if malha.get_surface_count() != 1:
				_falhar("A malha " + chave + " precisa conter uma superfície.")
				return
			var arrays: Array = malha.surface_get_arrays(0)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var cores: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			if vertices.size() != pontos.size() or cores.size() != vertices.size():
				_falhar("A malha não preservou os vértices e as cores do continente.")
				return
			if indices.is_empty() or indices.size() % 3 != 0:
				_falhar("A malha contém uma lista de índices inválida.")
				return
			for indice in indices:
				if indice < 0 or indice >= vertices.size():
					_falhar("A malha contém um índice fora dos limites.")
					return
			if chave == "textura":
				var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
				if uvs.size() != vertices.size():
					_falhar("A malha texturizada não preservou os UVs.")
				total_triangulos += indices.size() / 3
	print("TESTE DE MALHAS GEOGRÁFICAS: %d triângulos retidos em ArrayMesh persistentes." % total_triangulos)
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE DE MALHAS GEOGRÁFICAS: " + mensagem)
	quit(1)
