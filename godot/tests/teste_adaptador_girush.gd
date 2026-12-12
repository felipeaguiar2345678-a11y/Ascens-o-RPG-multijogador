extends Node

const AVATAR_GIRUSH := preload("res://scripts/3d/avatar_girush_3d.gd")

func _ready() -> void:
	var avatar := AVATAR_GIRUSH.new() as Node3D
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
	assert(avatar.obter_ponto_anexo("cabeca") != null, "Anexo de cabeça ausente.")
	assert(avatar.obter_ponto_anexo("mao_principal") != null, "Anexo da mão principal ausente.")
	assert(avatar.tocar_animacao("run"), "Não foi possível iniciar run.")
	await get_tree().process_frame
	assert(avatar.animacoes.current_animation == "run", "Run não ficou ativa.")
	print("ADAPTADOR_GIRUSH_OK: rig, idle/run e anexos de equipamento.")
	get_tree().quit()
