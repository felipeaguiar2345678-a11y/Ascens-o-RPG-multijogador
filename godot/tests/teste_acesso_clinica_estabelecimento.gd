extends SceneTree

const ACESSO = preload("res://scripts/sistema_acesso_clinica_estabelecimento.gd")

func _initialize() -> void:
	assert(ACESSO.pode_interagir("aurelia_clinica", Vector2(120.0, 78.0)), "Maelis deve atender dentro da clínica.")
	assert(ACESSO.pode_interagir("aurelia_clinica", Vector2(120.0, 136.0)), "O limite exato de atendimento deve ser aceito.")
	assert(not ACESSO.pode_interagir("aurelia_clinica", Vector2(120.0, 136.1)), "A clínica deve rejeitar jogadores distantes.")
	assert(not ACESSO.pode_interagir("aurelia_guilda", Vector2(120.0, 78.0)), "A cura não pode ser usada na guilda.")
	assert(not ACESSO.pode_interagir("", Vector2(120.0, 78.0)), "A cura não pode ser usada na rua.")
	assert(not ACESSO.pode_interagir("aurelia_clinica", Vector2(INF, 78.0)), "Posições inválidas devem ser rejeitadas.")
	print("TESTE DE ACESSO À CLÍNICA: aprovado.")
	quit(0)
