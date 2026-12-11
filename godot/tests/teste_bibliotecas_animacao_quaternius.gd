extends SceneTree

const PACOTES := [
	{"nome": "UAL1", "caminho": "res://assets/animations/quaternius/ual1/UAL1_Standard.glb", "minimo": 43, "clipes": ["Sword_Attack", "Punch_Jab", "Spell_Simple_Shoot"]},
	{"nome": "UAL2", "caminho": "res://assets/animations/quaternius/ual2/UAL2_Standard.glb", "minimo": 43, "clipes": ["Sword_Heavy_Combo", "Sword_Block", "Melee_Hook"]}
]

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var falhas: Array[String] = []
	for pacote in PACOTES:
		var caminho := str(pacote["caminho"])
		var cena := load(caminho) as PackedScene
		if cena == null:
			falhas.append("Não foi possível importar o GLB como PackedScene: " + caminho)
			continue
		var instancia := cena.instantiate()
		var players: Array[AnimationPlayer] = []
		_coletar_animation_players(instancia, players)
		if players.is_empty():
			falhas.append(str(pacote["nome"]) + " não contém AnimationPlayer importado.")
			instancia.free()
			continue
		var player := players[0]
		var nomes := player.get_animation_list()
		if nomes.size() < int(pacote["minimo"]):
			falhas.append("%s: esperados ao menos %d clipes; encontrados %d." % [pacote["nome"], int(pacote["minimo"]), nomes.size()])
		for clipe in pacote["clipes"]:
			if not player.has_animation(str(clipe)):
				falhas.append("%s: clipe obrigatório ausente: %s" % [pacote["nome"], clipe])
		print("OK %s: %d animações importadas pelo Godot." % [pacote["nome"], nomes.size()])
		instancia.free()
	if not falhas.is_empty():
		for falha in falhas:
			push_error(falha)
		quit(1)
		return
	print("OK: bibliotecas Quaternius Standard importadas e clipes essenciais de combate encontrados.")
	quit(0)

func _coletar_animation_players(no: Node, resultado: Array[AnimationPlayer]) -> void:
	if no is AnimationPlayer:
		resultado.append(no as AnimationPlayer)
	for filho in no.get_children():
		_coletar_animation_players(filho, resultado)
