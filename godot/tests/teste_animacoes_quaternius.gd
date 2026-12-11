extends SceneTree

const BIBLIOTECAS := [
	{
		"caminho": "res://assets/animations/quaternius/ual1/UAL1_Standard.glb",
		"clipes": ["Walk_Loop", "Jog_Fwd_Loop", "Sword_Attack", "Roll", "Spell_Simple_Shoot"]
	},
	{
		"caminho": "res://assets/animations/quaternius/ual2/UAL2_Standard.glb",
		"clipes": ["Sword_Heavy_Combo", "Sword_Block", "Shield_OneShot", "Chest_Open", "TreeChopping_Loop"]
	}
]


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var falhas: Array[String] = []
	var total_clipes := 0
	for biblioteca in BIBLIOTECAS:
		var caminho := str(biblioteca["caminho"])
		if not ResourceLoader.exists(caminho):
			falhas.append("Biblioteca GLB não encontrada: " + caminho)
			continue
		var cena := load(caminho) as PackedScene
		if cena == null:
			falhas.append("Godot não importou a biblioteca como PackedScene: " + caminho)
			continue
		var instancia := cena.instantiate()
		root.add_child(instancia)
		await process_frame
		var animation_player := _encontrar_animation_player(instancia)
		if animation_player == null:
			falhas.append("AnimationPlayer não encontrado na biblioteca: " + caminho)
			instancia.queue_free()
			await process_frame
			continue
		var nomes := animation_player.get_animation_list()
		total_clipes += nomes.size()
		if nomes.size() < 40:
			falhas.append("Biblioteca contém menos de 40 clipes importados: " + caminho)
		for esperado in biblioteca["clipes"]:
			if not _contem_clipe(nomes, str(esperado)):
				falhas.append("Clipe essencial ausente (%s): %s" % [esperado, caminho])
		instancia.queue_free()
		await process_frame

	if not falhas.is_empty():
		for falha in falhas:
			push_error(falha)
		quit(1)
		return
	print("OK: duas bibliotecas Quaternius importadas pelo Godot; %d entradas de animação verificadas, incluindo locomoção, espada, magia, escudo, baú e ofícios." % total_clipes)
	quit(0)


func _encontrar_animation_player(no: Node) -> AnimationPlayer:
	if no is AnimationPlayer:
		return no as AnimationPlayer
	for filho in no.get_children():
		var encontrado := _encontrar_animation_player(filho)
		if encontrado != null:
			return encontrado
	return null


func _contem_clipe(nomes: PackedStringArray, esperado: String) -> bool:
	for nome in nomes:
		if nome == esperado or nome.ends_with("/" + esperado):
			return true
	return false
