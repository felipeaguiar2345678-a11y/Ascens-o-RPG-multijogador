extends SceneTree
## Valida o fluxo real de snapshot: identidade, família, modelo local e porte.

const GERENCIADOR = preload("res://scripts/gerenciador_criaturas_25d.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var gerenciador := GERENCIADOR.new()
	root.add_child(gerenciador)
	gerenciador.receber_criaturas_persistentes([{
		"id": "criatura_teste_lobo_arcano",
		"especieId": "lobo_arcano",
		"nome": "Lobo Arcano",
		"porte": "grande",
		"posicao3D": Vector3(3.0, 0.0, 4.0),
		"modelo3D": "res://assets/criaturas/teste_modelo_criatura_25d.tscn"
	}])
	var entidade := gerenciador.obter_entidade("criatura_teste_lobo_arcano")
	if not is_instance_valid(entidade):
		_falhar("O snapshot autoritativo não criou a entidade visual.")
		return
	var modelo := entidade.get_node_or_null("ModeloEspecie3D") as Node3D
	if not is_instance_valid(modelo):
		_falhar("O modelo local da espécie não foi instanciado.")
		return
	if entidade.has_meta("visual_provisorio"):
		_falhar("Uma espécie com modelo local recebeu a marca de visual provisório.")
		return
	if modelo.scale.x < 1.3:
		_falhar("A escala de porte grande da família bestial não foi aplicada.")
		return
	if str(entidade.get_meta("modelo_3d_carregado", "")) != "res://assets/criaturas/teste_modelo_criatura_25d.tscn":
		_falhar("O identificador do modelo carregado não foi preservado.")
		return
	gerenciador.queue_free()
	print("OK: snapshot cria criatura 3D com modelo de espécie e escala anatômica.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
