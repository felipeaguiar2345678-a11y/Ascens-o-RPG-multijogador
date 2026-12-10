extends SceneTree

const ACESSO = preload("res://scripts/sistema_acesso_descanso_estabelecimento.gd")

func _initialize() -> void:
	if not ACESSO.pode_descansar("aurelia_estalagem", Vector2(120.0, 78.0), Vector2.ZERO):
		_falhar("Mira deve permitir descanso perto do balcão da estalagem.")
		return
	if ACESSO.pode_descansar("aurelia_estalagem", Vector2(190.0, 78.0), Vector2.ZERO):
		_falhar("A estalagem não pode permitir descanso longe de Mira.")
		return
	if ACESSO.pode_descansar("aurelia_biblioteca", Vector2(120.0, 78.0), Vector2(1190.0, 1543.0)):
		_falhar("A biblioteca não pode herdar acesso ao descanso.")
		return
	if not ACESSO.pode_descansar("", Vector2.ZERO, Vector2(1190.0, 1543.0)):
		_falhar("A fogueira da Clareira deve continuar permitindo descanso.")
		return
	if not ACESSO.pode_descansar("", Vector2.ZERO, Vector2(1096.0, 1485.0)):
		_falhar("O Abrigo do Viajante deve continuar permitindo descanso.")
		return
	if ACESSO.pode_descansar("", Vector2.ZERO, Vector2(900.0, 900.0)):
		_falhar("Local sem ponto seguro não pode permitir descanso.")
		return
	print("OK: descanso autorizado somente na estalagem junto a Mira ou nos pontos seguros do mundo.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
