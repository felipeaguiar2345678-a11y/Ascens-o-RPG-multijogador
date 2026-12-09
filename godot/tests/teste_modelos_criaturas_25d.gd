extends SceneTree
## Confirma que o gerenciador aceita um modelo local de espécie sem usar cápsula genérica.

const GERENCIADOR = preload("res://scripts/gerenciador_criaturas_25d.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var gerenciador := GERENCIADOR.new()
	root.add_child(gerenciador)
	var entidade := Area3D.new()
	gerenciador.add_child(entidade)
	gerenciador.call("_criar_marcador_visual", entidade, {
		"especieId": "lobo_arcano",
		"porte": "grande",
		"modelo3D": "res://assets/criaturas/teste_modelo_criatura_25d.tscn"
	})
	var modelo := entidade.get_node_or_null("ModeloEspecie3D") as Node3D
	if not is_instance_valid(modelo):
		_falhar("O modelo local da espécie não foi instanciado.")
		return
	if entidade.has_meta("visual_provisorio"):
		_falhar("Uma espécie com modelo aprovado recebeu o marcador provisório.")
		return
	if modelo.scale.x < 1.3:
		_falhar("A escala visual da criatura grande não foi aplicada.")
		return
	gerenciador.queue_free()
	print("OK: espécie carrega modelo 3D local e aplica porte sem cápsula genérica.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
