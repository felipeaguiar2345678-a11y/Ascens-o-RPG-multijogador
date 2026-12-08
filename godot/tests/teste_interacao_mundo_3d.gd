extends SceneTree
## Verifica seleção espacial e emissão de pedido sem conceder recompensas no cliente.

const CONTROLADOR = preload("res://scripts/jogador_exploracao_25d.gd")
const INTERACAO = preload("res://scripts/gerenciador_interacoes_3d.gd")
const RECURSO = preload("res://scripts/recurso_coletavel_3d.gd")

var _pedido_recebido: Dictionary = {}


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var mundo := Node3D.new()
	root.add_child(mundo)
	var jogador := CharacterBody3D.new()
	jogador.set_script(CONTROLADOR)
	mundo.add_child(jogador)
	jogador.global_position = Vector3.ZERO

	var gerenciador := Node3D.new()
	gerenciador.set_script(INTERACAO)
	mundo.add_child(gerenciador)
	gerenciador.call("definir_jogador", jogador)
	gerenciador.connect("pedido_interacao_autoritativo", Callable(self, "_capturar_pedido"))

	var recurso := Area3D.new()
	recurso.set_script(RECURSO)
	recurso.set("identificador_persistente", "clareira:erva:001")
	recurso.set("recurso_id", "erva_arcana")
	recurso.global_position = Vector3(1.0, 0.0, 0.0)
	mundo.add_child(recurso)
	await process_frame
	await physics_frame

	if not bool(gerenciador.call("solicitar_interacao")):
		_falhar("O recurso próximo não foi selecionado para interação.")
		return
	if str(_pedido_recebido.get("entity", {}).get("entityId", "")) != "clareira:erva:001":
		_falhar("O pedido não preservou o identificador persistente do recurso.")
		return
	if int(_pedido_recebido.get("coordVersion", -1)) != 3:
		_falhar("O pedido não levou a versão espacial 3.")
		return
	if not (_pedido_recebido.get("actor", {}) is Dictionary) or int(_pedido_recebido.get("actor", {}).get("coordVersion", -1)) != 3:
		_falhar("O pedido não incluiu o snapshot espacial do personagem.")
		return
	if recurso.get("quantidade_solicitada") != 1:
		_falhar("A interação alterou a quantidade do recurso localmente.")
		return

	recurso.global_position = Vector3(20.0, 0.0, 0.0)
	if bool(gerenciador.call("solicitar_interacao")):
		_falhar("O gerenciador aceitou interação fora do alcance.")
		return

	mundo.queue_free()
	print("OK: interação espacial 3D, alvo persistente, snapshot do ator e coleta somente mediante confirmação do servidor.")
	quit(0)


func _capturar_pedido(payload: Dictionary) -> void:
	_pedido_recebido = payload.duplicate(true)


func _falhar(mensagem: String) -> void:
	push_error("TESTE INTERAÇÃO MUNDO 3D: " + mensagem)
	quit(1)
