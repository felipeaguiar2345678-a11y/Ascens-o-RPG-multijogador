extends SceneTree

const CAMINHO_RIG := "res://assets/characters/makehuman/hm08/default.mhskel"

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
	var documento_rig := JSON.parse_string(FileAccess.get_file_as_string(CAMINHO_RIG)) as Dictionary
	var ossos_esperados: Dictionary = documento_rig.get("bones", {})
	if ossos_esperados.size() != 163:
		falhas.append("Rig MakeHuman de referência deveria possuir 163 ossos; encontrado: " + str(ossos_esperados.size()))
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
		if maior_esqueleto != 163:
			falhas.append("Base " + genero + " deveria manter exatamente 163 ossos; encontrado: " + str(maior_esqueleto))
		for esqueleto in esqueletos:
			for nome_osso in ossos_esperados.keys():
				if esqueleto.find_bone(str(nome_osso)) < 0:
					falhas.append("Base " + genero + " não possui o osso compatível com MakeHuman: " + str(nome_osso))
					break
		if malhas.is_empty():
			falhas.append("Base " + genero + " não contém malha com Skin.")
		else:
			for malha in malhas:
				if malha.skin.get_bind_count() != 163:
					falhas.append("Skin da base " + genero + " não contém os 163 binds do rig.")
					break
			print("OK: ", genero, " — ", maior_esqueleto, " ossos compatíveis; ", malhas.size(), " malha(s) com skin.")
		instancia.queue_free()
		await process_frame
	if not falhas.is_empty():
		for falha in falhas:
			push_error(falha)
		quit(1)
		return
	print("OK: bases humanoides Innerscene masculina e feminina carregadas no Godot.")
	quit(0)
