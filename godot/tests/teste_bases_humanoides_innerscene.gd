extends SceneTree

const MODELOS := {
	"masculino": "res://assets/characters/innerscene/base_humanoide/base_masculina.glb",
	"feminino": "res://assets/characters/innerscene/base_humanoide/base_feminina.glb"
}


func _initialize() -> void:
	call_deferred("_executar")


func _coletar(no: Node, esqueletos: Array, malhas: Array) -> void:
	if no is Skeleton3D:
		esqueletos.append(no)
	if no is MeshInstance3D and no.mesh != null and no.skin != null:
		malhas.append(no)
	for filho in no.get_children():
		_coletar(filho, esqueletos, malhas)


func _executar() -> void:
	var falhas: Array[String] = []
	for genero in MODELOS:
		var caminho: String = MODELOS[genero]
		var packed := load(caminho) as PackedScene
		if packed == null:
			falhas.append("Godot 4.7.2 não importou a base " + genero + ": " + caminho)
			continue
		var instancia := packed.instantiate()
		if instancia == null:
			falhas.append("Falha ao instanciar a base " + genero)
			continue
		root.add_child(instancia)
		await process_frame
		var esqueletos: Array = []
		var malhas: Array = []
		_coletar(instancia, esqueletos, malhas)
		var maior_esqueleto := 0
		for esqueleto in esqueletos:
			maior_esqueleto = maxi(maior_esqueleto, esqueleto.get_bone_count())
		if maior_esqueleto < 150:
			falhas.append("Base " + genero + " deveria manter o rig de 163 ossos; encontrado: " + str(maior_esqueleto))
		if malhas.is_empty():
			falhas.append("Base " + genero + " não contém malha com Skin.")
		else:
			print("OK: ", genero, " — ", maior_esqueleto, " ossos; ", malhas.size(), " malha(s) com skin.")
		instancia.queue_free()
		await process_frame
	if not falhas.is_empty():
		for falha in falhas:
			push_error(falha)
		quit(1)
		return
	print("OK: bases humanoides Innerscene masculina e feminina carregadas no Godot.")
	quit(0)
