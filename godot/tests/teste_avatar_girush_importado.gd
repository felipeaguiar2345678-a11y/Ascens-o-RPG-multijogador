extends Node

func _ready() -> void:
	call_deferred("_validar")

func _validar() -> void:
	var caminho := "res://assets/characters/girush_stylized_humanoid/prepared/girush_human_yw.glb"
	var cena := load(caminho) as PackedScene
	if cena == null:
		push_error("Girush GLB não foi importado como PackedScene.")
		get_tree().quit(1)
		return
	var instancia := cena.instantiate()
	add_child(instancia)
	await get_tree().process_frame
	var skeletons: Array[Skeleton3D] = []
	var players: Array[AnimationPlayer] = []
	_coletar(instancia, skeletons, players)
	if skeletons.is_empty():
		push_error("GLB importado sem Skeleton3D.")
		get_tree().quit(1)
		return
	var ossos := 0
	for skeleton in skeletons:
		ossos = maxi(ossos, skeleton.get_bone_count())
	if ossos < 50:
		push_error("Rig importado com quantidade inesperada de ossos: %d" % ossos)
		get_tree().quit(1)
		return
	var animacoes: Array[String] = []
	for player in players:
		animacoes.append_array(player.get_animation_list())
	if animacoes.is_empty():
		push_error("Nenhuma animação chegou ao Godot.")
		get_tree().quit(1)
		return
	print("GIRUSH GLB: rig válido (%d ossos), %d AnimationPlayer(s), animações: %s" % [
		ossos, players.size(), ", ".join(animacoes)
	])
	get_tree().quit(0)

func _coletar(no: Node, skeletons: Array[Skeleton3D], players: Array[AnimationPlayer]) -> void:
	if no is Skeleton3D:
		skeletons.append(no)
	if no is AnimationPlayer:
		players.append(no)
	for filho in no.get_children():
		_coletar(filho, skeletons, players)
