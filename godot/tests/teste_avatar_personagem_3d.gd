extends SceneTree

const AVATAR = preload("res://scripts/3d/avatar_personagem_3d.gd")
const CATALOGO = preload("res://scripts/catalogo_criacao_personagem.gd")

const LARGURAS := {
	"humano":1.0, "elfo":0.86, "anao":1.28, "orc":1.18,
	"fera":1.0, "draconiano":1.18, "silvestre":0.9,
	"umbral":1.0, "gigante":1.32
}

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	for raca in CATALOGO.RACAS:
		var perfil: Dictionary = CATALOGO.montar_perfil("masculino", "masc_cabelo_curto", raca, "guerreiro")
		assert(not perfil.is_empty(), "Perfil inválido para raça: " + raca)
		var avatar: Node3D = AVATAR.new()
		root.add_child(avatar)
		avatar.configurar(perfil)
		var altura_esperada := float(CATALOGO.ANATOMIA_RACAS[raca]["altura"])
		assert(is_equal_approx(avatar.scale.y, altura_esperada), "Altura racial incorreta: " + raca)
		assert(is_equal_approx(avatar.scale.x, float(LARGURAS[raca])), "Largura racial incorreta: " + raca)
		assert(avatar.get_child_count() >= 9, "Avatar sem partes 3D suficientes: " + raca)
		assert(avatar.get_node_or_null("RoupaIntimaInferior") != null, "Personagem deve iniciar com roupa íntima inferior.")
		assert(avatar.get_node_or_null("RoupaIntimaSuperior") == null, "Avatar masculino não deve receber peça superior feminina.")
		assert(avatar.get_node_or_null("ArmaduraTorso") == null, "Personagem não pode iniciar equipado com armadura.")
		assert(avatar.get_node_or_null("Elmo") == null, "Personagem não pode iniciar com elmo.")
		for parte in avatar.get_children():
			assert(parte is MeshInstance3D, "Parte do avatar não é malha 3D: " + raca)
		if raca == "draconiano":
			assert(avatar.get_node_or_null("ChifreE") != null, "Draconiano precisa de chifres.")
			assert(avatar.get_node_or_null("AsaE") != null, "Draconiano precisa de asas recolhidas.")
			assert(avatar.get_node_or_null("Cauda") != null, "Draconiano precisa de cauda.")
		if raca == "orc":
			assert(avatar.get_node_or_null("PresaE") != null, "Orc precisa de presas.")
		if raca == "gigante":
			assert(is_equal_approx(avatar.scale.y, 1.35), "Gigante deve manter altura colossal.")
		avatar.free()

	var avatar_feminino: Node3D = AVATAR.new()
	root.add_child(avatar_feminino)
	avatar_feminino.configurar(CATALOGO.montar_perfil("feminino", "fem_cabelo_longo", "humano", "guerreiro"))
	assert(avatar_feminino.get_node_or_null("RoupaIntimaInferior") != null, "Avatar feminino precisa de roupa íntima inferior.")
	assert(avatar_feminino.get_node_or_null("RoupaIntimaSuperior") != null, "Avatar feminino precisa de roupa íntima superior.")
	avatar_feminino.free()
	print("AVATAR 3D: nove raças, anatomia por porte, proporções por sexo e roupa íntima inicial validados.")
	quit(0)
