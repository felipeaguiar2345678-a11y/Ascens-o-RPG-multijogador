extends SceneTree

const CENA_MUNDO: PackedScene = preload("res://scenes/3d/mundo_3d.tscn")
const CONTRATO = preload("res://scripts/3d/contrato_espacial_3d.gd")


func _initialize() -> void:
	_testar()


func _testar() -> void:
	var falhas: Array[String] = []
	var mundo := CENA_MUNDO.instantiate()
	root.add_child(mundo)
	await process_frame
	await physics_frame

	var perfil := {
		"racaId": "elfo",
		"aparenciaId": "masc_cabelo_longo",
		"sexo": "masculino",
		"anatomiaRacial": {
			"altura": 1.0, "porte": "medio", "orelhas": "elficas_pontudas",
			"chifres": "nenhum", "asas": "nenhuma", "cauda": "nenhuma"
		},
		"equipamentos": {}
	}
	mundo.call("_ao_jogador_entrou", 9001, Vector2.ZERO, perfil)
	if not mundo.get("_jogadores_remotos").has(9001):
		falhas.append("O mundo não criou um avatar 3D para o jogador remoto.")

	var primeiro := CONTRATO.criar_snapshot(
		"clareira_inicial", Vector3(12.0, 0.4, 18.0), 0.25, Vector3.ZERO, true
	)
	mundo.call("_ao_snapshot_remoto_recebido", 9001, primeiro)
	var remotos: Dictionary = mundo.get("_jogadores_remotos")
	if remotos.has(9001):
		var ator := remotos[9001].get("node") as Node3D
		if not is_instance_valid(ator) or not ator.global_position.is_equal_approx(Vector3(12.0, 0.4, 18.0)):
			falhas.append("O primeiro snapshot não posicionou o avatar remoto.")

	var segundo := CONTRATO.criar_snapshot(
		"clareira_inicial", Vector3(14.0, 0.4, 18.0), 0.8, Vector3.ZERO, true
	)
	mundo.call("_ao_snapshot_remoto_recebido", 9001, segundo)
	mundo.call("_atualizar_jogadores_remotos", 0.1)
	remotos = mundo.get("_jogadores_remotos")
	if remotos.has(9001):
		var ator_atual := remotos[9001].get("node") as Node3D
		if is_instance_valid(ator_atual) and ator_atual.global_position.x <= 12.0:
			falhas.append("A interpolação não aproximou o avatar da posição confirmada.")

	mundo.call("_ao_jogador_saiu", 9001)
	if mundo.get("_jogadores_remotos").has(9001):
		falhas.append("O avatar remoto não foi removido ao desconectar.")

	mundo.queue_free()
	await process_frame
	if not falhas.is_empty():
		for falha in falhas:
			push_error(falha)
		quit(1)
		return
	print("OK: avatares remotos 3D, snapshots XYZ, interpolação e remoção.")
	quit(0)
