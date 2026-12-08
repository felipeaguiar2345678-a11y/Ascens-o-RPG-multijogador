extends SceneTree
## Verifica criação, validação, interpolação e remoção de apresentações remotas.

const SCRIPT_GERENCIADOR = preload("res://scripts/gerenciador_atores_remotos_25d.gd")
const CONTRATO = preload("res://scripts/contrato_coordenadas_mundo_25d.gd")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var gerenciador := Node3D.new()
	gerenciador.set_script(SCRIPT_GERENCIADOR)
	root.add_child(gerenciador)
	await process_frame
	var primeiro := CONTRATO.criar_snapshot(Vector3(2.0, 1.5, 3.0), 0.2)
	if not bool(gerenciador.call("receber_snapshot", 42, primeiro)):
		_falhar("O primeiro snapshot 3D válido foi rejeitado.")
		return
	if int(gerenciador.call("obter_quantidade_atores")) != 1:
		_falhar("O ator remoto não foi criado.")
		return
	var segundo := CONTRATO.criar_snapshot(Vector3(4.0, 2.0, 5.0), 0.8)
	if not bool(gerenciador.call("receber_snapshot", 42, segundo)):
		_falhar("O segundo snapshot 3D válido foi rejeitado.")
		return
	if bool(gerenciador.call("receber_snapshot", 43, {"coordVersion": 2, "x": 1.0, "y": 2.0})):
		_falhar("Um snapshot legado foi aceito como movimento remoto 3D.")
		return
	if bool(gerenciador.call("receber_snapshot", 44, {"coordVersion": 3, "worldX": NAN, "worldY": 0.0, "worldZ": 0.0})):
		_falhar("Um snapshot com coordenada não finita foi aceito.")
		return
	await process_frame
	await process_frame
	var atores: Dictionary = gerenciador.get("_atores")
	var registro: Dictionary = atores.get(42, {})
	var ator: Node3D = registro.get("ator")
	if not is_instance_valid(ator):
		_falhar("A apresentação remota deixou de existir durante a interpolação.")
		return
	if not ator.has_meta("visual_provisorio"):
		_falhar("A apresentação temporária não foi identificada como provisória.")
		return
	if not bool(gerenciador.call("aplicar_perfil_visual", 42, {"nome":"Nome Atualizado","nivel":13})):\n\t\t_falhar("A atualização do perfil visual foi rejeitada.")\n\t\treturn\n\tif str(ator.get_node("Identificacao").text) != "Nome Atualizado":\n\t\t_falhar("A etiqueta não refletiu a atualização do nome.")\n\t\treturn\n\tgerenciador.call("remover_jogador", 42)
	if int(gerenciador.call("obter_quantidade_atores")) != 0:
		_falhar("O ator desconectado permaneceu no mundo.")
		return
	gerenciador.queue_free()
	print("OK: atores remotos 3D, buffer de snapshots, validação espacial e remoção.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE ATORES REMOTOS 2.5D: " + mensagem)
	quit(1)
