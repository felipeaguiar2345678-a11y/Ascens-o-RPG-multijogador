extends SceneTree

const REGISTRO = preload("res://scripts/3d/registro_interacoes_espaciais_3d.gd")
const CONTRATO = preload("res://scripts/3d/contrato_espacial_3d.gd")

func _initialize() -> void:
	_testar()

func _testar() -> void:
	var falhas: Array[String] = []
	var registro = REGISTRO.new()
	var snapshot := CONTRATO.criar_snapshot("aurelia", Vector3(4.0, 1.0, 5.0), 0.0, Vector3.ZERO, true)

	if not registro.registrar_alvo("npc:viajante", "npc", "aurelia", Vector3(6.0, 1.0, 5.0), 2.5):
		falhas.append("Registro de NPC válido foi rejeitado.")
	if not registro.pode_interagir("npc:viajante", snapshot):
		falhas.append("Jogador próximo não conseguiu interagir com NPC.")
	if registro.registrar_alvo("npc:viajante", "npc", "aurelia", Vector3.ZERO):
		falhas.append("ID duplicado foi aceito.")
	if registro.registrar_alvo("porta:invalida", "sprite", "aurelia", Vector3.ZERO):
		falhas.append("Tipo de alvo não permitido foi aceito.")
	if registro.pode_interagir("npc:viajante", CONTRATO.criar_snapshot("floresta_arcana", Vector3(4.0, 1.0, 5.0), 0.0, Vector3.ZERO, true)):
		falhas.append("Interação entre regiões diferentes foi aceita.")
	if registro.pode_interagir("npc:viajante", {"region_id": "aurelia"}):
		falhas.append("Snapshot incompleto foi aceito.")
	if not registro.registrar_alvo("porta:ferreiro", "porta", "aurelia", Vector3(5.0, 1.0, 5.0), 1.8):
		falhas.append("Registro de porta válido foi rejeitado.")
	if not registro.atualizar_alvo("porta:ferreiro", "aurelia_interior", Vector3(8.0, 0.0, 8.0)):
		falhas.append("Atualização de alvo não foi aceita.")
	if registro.pode_interagir("porta:ferreiro", snapshot):
		falhas.append("Alvo atualizado para outra região ainda aceitou interação.")
	if not registro.remover_alvo("npc:viajante") or registro.pode_interagir("npc:viajante", snapshot):
		falhas.append("Alvo removido permaneceu interativo.")

	if not falhas.is_empty():
		for falha in falhas:
			push_error(falha)
		quit(1)
		return
	print("OK: registro espacial 3D de NPCs, portas, comerciantes, recursos e baús.")
	quit(0)
