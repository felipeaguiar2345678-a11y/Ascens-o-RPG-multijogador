extends SceneTree

const MODELOS := {
	"masculino": "res://assets/characters/quaternius/universal_base_characters/Universal Base Characters[Standard]/Base Characters/Godot - UE/Superhero_Male_FullBody.gltf",
	"feminino": "res://assets/characters/quaternius/universal_base_characters/Universal Base Characters[Standard]/Base Characters/Godot - UE/Superhero_Female_FullBody.gltf"
}


func _initialize() -> void:
	call_deferred("_executar")


func _coletar_esqueletos(no: Node, destino: Array) -> void:
	if no is Skeleton3D:
		destino.append(no)
	for filho in no.get_children():
		_coletar_esqueletos(filho, destino)


func _coletar_malhas_pele(no: Node, destino: Array) -> void:
	if no is MeshInstance3D and no.mesh != null and no.skin != null:
		destino.append(no)
	for filho in no.get_children():
		_coletar_malhas_pele(filho, destino)


func _executar() -> void:
	var falhas: Array[String] = []
	for genero in MODELOS:
		var caminho: String = MODELOS[genero]
		var cena := load(caminho) as PackedScene
		if cena == null:
			falhas.append("Godot não importou o modelo " + genero + ": " + caminho)
			continue

		var instancia := cena.instantiate()
		if instancia == null:
			falhas.append("Não foi possível instanciar o modelo " + genero)
			continue
		root.add_child(instancia)
		await process_frame

		var esqueletos: Array = []
		var malhas: Array = []
		_coletar_esqueletos(instancia, esqueletos)
		_coletar_malhas_pele(instancia, malhas)
		if esqueletos.is_empty():
			falhas.append("Modelo " + genero + " não contém Skeleton3D.")
		else:
			var maior_contagem := 0
			for esqueleto in esqueletos:
				maior_contagem = maxi(maior_contagem, esqueleto.get_bone_count())
			if maior_contagem < 60:
				falhas.append("Esqueleto " + genero + " tem menos de 60 ossos: " + str(maior_contagem))
			else:
				print("OK: modelo ", genero, " importado com ", maior_contagem, " ossos.")
		if malhas.is_empty():
			falhas.append("Modelo " + genero + " não contém MeshInstance3D com Skin.")
		else:
			print("OK: modelo ", genero, " contém ", malhas.size(), " malha(s) com Skin.")
		instancia.queue_free()
		await process_frame

	if not falhas.is_empty():
		for falha in falhas:
			push_error(falha)
		quit(1)
		return
	print("OK: bases humanoides masculina e feminina foram importadas e instanciadas pelo Godot 4.7.2.")
	quit(0)
