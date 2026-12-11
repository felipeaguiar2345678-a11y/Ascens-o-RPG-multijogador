extends SceneTree

const AVATAR = preload("res://scripts/3d/avatar_personagem_3d.gd")
const CATALOGO = preload("res://scripts/catalogo_criacao_personagem.gd")

const TONS_PELE := {
	"humano": Color("#c9956d"),
	"elfo": Color("#d6b58f"),
	"anao": Color("#a97858"),
	"orc": Color("#668b55"),
	"fera": Color("#b98565"),
	"draconiano": Color("#817568"),
	"silvestre": Color("#c6c99a"),
	"umbral": Color("#75658e"),
	"gigante": Color("#b58b68")
}

const LARGURAS := {
	"humano":1.0, "elfo":0.86, "anao":1.28, "orc":1.18,
	"fera":1.0, "draconiano":1.18, "silvestre":0.9,
	"umbral":1.0, "gigante":1.32
}

func _coletar_estrutura(no: Node, esqueletos: Array, malhas_com_skin: Array) -> void:
	if no is Skeleton3D:
		esqueletos.append(no)
	if no is MeshInstance3D and no.mesh != null and no.skin != null:
		malhas_com_skin.append(no)
	for filho in no.get_children():
		_coletar_estrutura(filho, esqueletos, malhas_com_skin)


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
		assert(avatar.get_node_or_null("BaseHumanoide") is Node3D, "Avatar deve usar a base humanoide real: " + raca)
		assert(avatar.get_node_or_null("RoupaIntimaInferior") != null, "Personagem deve iniciar com roupa íntima inferior.")
		assert(avatar.get_node_or_null("RoupaIntimaSuperior") == null, "Avatar masculino não deve receber peça superior feminina.")
		assert(avatar.get_node_or_null("ArmaduraTorso") == null, "Personagem não pode iniciar equipado com armadura.")
		assert(avatar.get_node_or_null("Elmo") == null, "Personagem não pode iniciar com elmo.")
		assert(avatar.get_node_or_null("Torso") == null, "Corpo não pode continuar usando cápsulas provisórias.")
		var base := avatar.get_node("BaseHumanoide")
		var esqueletos: Array = []
		var malhas_com_skin: Array = []
		_coletar_estrutura(base, esqueletos, malhas_com_skin)
		assert(not esqueletos.is_empty(), "Base Innerscene precisa manter Skeleton3D: " + raca)
		assert(esqueletos[0].get_bone_count() == 163, "Rig Innerscene precisa manter 163 ossos: " + raca)
		assert(not malhas_com_skin.is_empty(), "Base Innerscene precisa manter malha com Skin: " + raca)
		for malha in malhas_com_skin:
			assert(malha.material_override is StandardMaterial3D, "Malha da raça precisa receber material de pele próprio: " + raca)
			assert((malha.material_override as StandardMaterial3D).albedo_color.is_equal_approx(TONS_PELE[raca]), "Tom de pele racial incorreto: " + raca)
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
	assert(avatar_feminino.get_node_or_null("BaseHumanoide") is Node3D, "Avatar feminino precisa usar a base Innerscene.")
	assert(avatar_feminino.get_node_or_null("RoupaIntimaInferior") != null, "Avatar feminino precisa de roupa íntima inferior.")
	assert(avatar_feminino.get_node_or_null("RoupaIntimaSuperior") != null, "Avatar feminino precisa de roupa íntima superior.")
	var base_feminina := avatar_feminino.get_node("BaseHumanoide")
	var esqueletos_femininos: Array = []
	var malhas_femininas: Array = []
	_coletar_estrutura(base_feminina, esqueletos_femininos, malhas_femininas)
	assert(not esqueletos_femininos.is_empty() and esqueletos_femininos[0].get_bone_count() == 163, "Base feminina precisa preservar o rig de 163 ossos.")
	assert(not malhas_femininas.is_empty(), "Base feminina precisa manter malhas esqueléticas.")
	for malha in malhas_femininas:
		assert(malha.material_override is StandardMaterial3D, "Base feminina precisa receber material de pele.")
		assert((malha.material_override as StandardMaterial3D).albedo_color.is_equal_approx(TONS_PELE["humano"]), "Tom de pele feminino não aplicado.")
	avatar_feminino.free()
	print("AVATAR 3D: nove raças com bases Innerscene reais, rig de 163 ossos, anatomia racial e roupa íntima inicial validados.")
	quit(0)
