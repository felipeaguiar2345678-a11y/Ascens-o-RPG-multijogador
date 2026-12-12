extends Node

const AVATAR_GIRUSH := preload("res://scripts/3d/avatar_girush_3d.gd")

func _ready() -> void:
	var avatar: Variant = AVATAR_GIRUSH.new()
	add_child(avatar)
	var perfil := {
		"racaId": "humano",
		"anatomiaRacial": {"altura": 1.0, "porte": "medio"}
	}
	assert(avatar.configurar(perfil), "Girush não configurou.")
	await get_tree().process_frame
	assert(avatar.esqueleto != null, "Skeleton3D ausente.")
	assert(avatar.esqueleto.get_bone_count() == 65, "Quantidade de ossos inesperada.")
	assert(avatar.possui_animacao("stand_free"), "Idle ausente.")
	assert(avatar.possui_animacao("run"), "Run ausente.")
	for slot in ["cabeca", "torso", "costas", "mao_principal", "mao_secundaria", "arma_montada", "pe_esquerdo", "pe_direito"]:
		assert(avatar.obter_ponto_anexo(slot) != null, "Anexo ausente: " + slot)
	assert(avatar.tocar_animacao("run"), "Não foi possível iniciar run.")
	await get_tree().process_frame
	assert(avatar.animacoes.current_animation == "run", "Run não ficou ativa.")

	var inventario_visual := Node3D.new()
	inventario_visual.name = "InventarioVisualTeste"
	avatar.add_child(inventario_visual)
	var arma := Node3D.new()
	arma.name = "ArmaTeste"
	inventario_visual.add_child(arma)
	assert(avatar.equipar("mao_principal", arma), "Não foi possível equipar na mão principal.")
	assert(arma.get_parent() == avatar.obter_ponto_anexo("mao_principal"), "Arma não foi anexada ao osso da mão.")
	avatar.remover_equipamento("mao_principal")
	await get_tree().process_frame
	assert(not is_instance_valid(arma), "Arma removida continuou válida.")

	var item_invalido := Node3D.new()
	assert(not avatar.equipar("slot_inexistente", item_invalido), "Slot inexistente aceitou equipamento.")
	item_invalido.free()

	var perfil_gigante := {
		"racaId": "gigante",
		"anatomiaRacial": {"altura": 1.3, "porte": "robusto"}
	}
	assert(avatar.configurar(perfil_gigante), "Reconfiguração racial falhou.")
	await get_tree().process_frame
	assert(is_equal_approx(avatar.modelo.scale.x, 1.28 * 1.08), "Escala horizontal do gigante incorreta.")
	assert(is_equal_approx(avatar.modelo.scale.y, 1.3), "Altura racial do gigante incorreta.")
	assert(avatar.obter_ponto_anexo("cabeca") != null, "Anexos não foram recriados após reconfiguração.")

	print("ADAPTADOR_GIRUSH_OK: rig, idle/run, anexos, equipamento, remoção e escala racial.")
	get_tree().quit()
