extends SceneTree

const AVATAR = preload("res://scripts/avatar_personagem.gd")
const CATALOGO = preload("res://scripts/catalogo_criacao_personagem.gd")
const PALCO_COMBATE = preload("res://scripts/palco_combate.gd")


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

	# A mesma altura racial é aplicada no eixo vertical do herói em combate.
	for raca in CATALOGO.ANATOMIA_RACAS:
		var anatomia_batalha: Dictionary = CATALOGO.ANATOMIA_RACAS[raca]
		var escala_batalha: Vector2 = PALCO_COMBATE.obter_escala_corporal_com_anatomia_batalha(raca, anatomia_batalha)
		var escala_base: Vector2 = PALCO_COMBATE.obter_escala_corporal_batalha(raca)
		if not is_equal_approx(escala_batalha.y, escala_base.y):
			_falhar("A altura racial de %s foi alterada indevidamente na batalha." % raca)
			return
	var altura_personalizada: Vector2 = PALCO_COMBATE.obter_escala_corporal_com_anatomia_batalha("anao", {"altura": 0.80})
	var altura_anao_base: Vector2 = PALCO_COMBATE.obter_escala_corporal_batalha("anao")
	if not is_equal_approx(altura_personalizada.y, altura_anao_base.y * (0.80 / 0.72)):
		_falhar("A altura individual do personagem não foi aplicada na batalha.")
		return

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

	# Perfis parciais preservam os padrões raciais dos campos ausentes.
	var anao_parcial := AVATAR.new()
	anao_parcial.configurar({
		"racaId": "anao",
		"sexo": "masculino",
		"anatomiaRacial": {"orelhas": "curtas"},
		"equipamentos": {}
	})
	if not is_equal_approx(anao_parcial.scale.y, float(CATALOGO.ANATOMIA_RACAS["anao"]["altura"])):
		_falhar("Perfil parcial de anão perdeu a altura racial.")
		anao_parcial.free()
		return
	anao_parcial.free()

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
