extends SceneTree

const AVATAR = preload("res://scripts/3d/avatar_personagem_3d.gd")
const CATALOGO = preload("res://scripts/catalogo_criacao_personagem.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var perfil_humano: Dictionary = CATALOGO.montar_perfil("masculino", "masc_cabelo_curto", "humano", "guerreiro")
	var perfil_gigante: Dictionary = CATALOGO.montar_perfil("masculino", "masc_cabelo_prateado", "gigante", "guerreiro")
	assert(not perfil_humano.is_empty(), "Perfil humano deveria ser válido.")
	assert(not perfil_gigante.is_empty(), "Perfil gigante deveria ser válido.")

	var humano: Node3D = AVATAR.new()
	var gigante: Node3D = AVATAR.new()
	root.add_child(humano)
	root.add_child(gigante)
	humano.configurar(perfil_humano)
	gigante.configurar(perfil_gigante)

	assert(is_equal_approx(humano.scale.y, 1.0), "Humano deve manter altura-base.")
	assert(is_equal_approx(gigante.scale.y, 1.35), "Gigante deve preservar escala racial colossal.")
	assert(humano.get_child_count() >= 7, "Avatar humano precisa conter partes 3D.")
	assert(gigante.get_child_count() > humano.get_child_count(), "Traços raciais do gigante devem ser construídos.")
	for parte in humano.get_children():
		assert(parte is MeshInstance3D, "Todas as partes do avatar precisam ser malhas 3D.")
	print("AVATAR 3D: perfis humano/gigante e geometria espacial validados.")
	quit()
