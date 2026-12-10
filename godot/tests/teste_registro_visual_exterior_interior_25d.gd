extends SceneTree

const REGISTRO = preload("res://scripts/registro_entidades_visuais_25d.gd")
const INTERIOR = preload("res://scripts/apresentacao_interior_estabelecimento.gd")


func _initialize() -> void:
	var registro = REGISTRO.new()
	var interior = INTERIOR.new()
	interior.estabelecimento_id = "aurelia_ferraria"
	interior.definir_registro_entidades_visuais(registro)
	var ator := Node2D.new()
	var ator_substituto := Node2D.new()

	if not interior._registrar_entidade_visual("jogador:1", ator, {"racaId": "humano"}):
		_falhar("Não registrou o ator local no registro compartilhado.")
		return
	var primeiro: Dictionary = registro.obter_registro("jogador:1")
	if primeiro.get("ambiente_id", "") != "interior:aurelia_ferraria":
		_falhar("O registro não identificou o ambiente interior.")
		return
	var geracao_inicial := int(primeiro.get("geracao", 0))
	if not interior._registrar_entidade_visual("jogador:1", ator, {"racaId": "elfo"}):
		_falhar("Snapshot do mesmo ator no interior falhou.")
		return
	var repetido: Dictionary = registro.obter_registro("jogador:1")
	if int(repetido.get("geracao", 0)) != geracao_inicial:
		_falhar("Snapshot repetido incrementou a geração do ator.")
		return
	if repetido.get("perfil_visual", {}).get("racaId", "") != "elfo":
		_falhar("O perfil visual não foi atualizado no registro compartilhado.")
		return

	if not interior._registrar_entidade_visual("jogador:1", ator_substituto):
		_falhar("A substituição da origem visual falhou.")
		return
	var substituido: Dictionary = registro.obter_registro("jogador:1")
	if int(substituido.get("geracao", 0)) != geracao_inicial + 1:
		_falhar("A substituição não avançou exatamente uma geração.")
		return
	interior._remover_entidade_visual("jogador:1")
	if not registro.obter_registro("jogador:1").is_empty():
		_falhar("A desmontagem não removeu a entrada do interior.")
		return

	print("TESTE DE REGISTRO COMPARTILHADO 2.5D: ambiente, idempotência, troca de origem e remoção aprovados.")
	interior.free()
	ator.free()
	ator_substituto.free()
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE DE REGISTRO COMPARTILHADO 2.5D: " + mensagem)
	quit(1)
