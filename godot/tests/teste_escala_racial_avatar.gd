extends SceneTree

const AVATAR = preload("res://scripts/avatar_personagem.gd")
const CATALOGO = preload("res://scripts/catalogo_criacao_personagem.gd")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	for raca in CATALOGO.ANATOMIA_RACAS:
		var anatomia: Dictionary = CATALOGO.ANATOMIA_RACAS[raca]
		var avatar := AVATAR.new()
		avatar.configurar({
			"racaId": raca,
			"sexo": "masculino",
			"aparenciaId": "",
			"anatomiaRacial": anatomia.duplicate(true),
			"equipamentos": {}
		})
		var altura_esperada := float(anatomia["altura"])
		if not is_equal_approx(avatar.scale.y, altura_esperada):
			_falhar("A raça %s perdeu sua altura racial: esperado %s, obtido %s." % [raca, altura_esperada, avatar.scale.y])
			avatar.free()
			return
		avatar.free()

	# A altura individual recebida do perfil prevalece até para gigantes.
	var gigante_personalizado := AVATAR.new()
	gigante_personalizado.configurar({
		"racaId": "gigante",
		"sexo": "feminino",
		"aparenciaId": "",
		"anatomiaRacial": {"altura": 1.48, "porte": "colossal", "orelhas": "humanas"},
		"equipamentos": {}
	})
	if not is_equal_approx(gigante_personalizado.scale.y, 1.48):
		_falhar("A altura individual do gigante foi sobrescrita pela raça.")
		gigante_personalizado.free()
		return
	gigante_personalizado.free()

	# Perfis antigos sem anatomia recuperam os dados raciais do catálogo.
	var anao_legado := AVATAR.new()
	anao_legado.configurar({"racaId": "anao", "sexo": "masculino", "equipamentos": {}})
	if not is_equal_approx(anao_legado.scale.y, float(CATALOGO.ANATOMIA_RACAS["anao"]["altura"])):
		_falhar("Perfil legado de anão não recuperou a altura racial.")
		anao_legado.free()
		return
	anao_legado.free()

	print("OK: alturas raciais e altura individual preservadas no avatar.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
