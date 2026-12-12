extends SceneTree

const ModifierScript = preload("res://scripts/3d/retarget_skeleton_modifier_3d.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var raiz := Node3D.new()
	root.add_child(raiz)
	var origem := Skeleton3D.new()
	origem.name = "Origem"
	raiz.add_child(origem)
	var destino := Skeleton3D.new()
	destino.name = "Destino"
	raiz.add_child(destino)
	_criar_rig_sintetico(origem, 1.0)
	_criar_rig_sintetico(destino, 1.25)
	origem.reset_bone_poses()
	destino.reset_bone_poses()
	origem.force_update_all_bone_transforms()
	destino.force_update_all_bone_transforms()

	var modifier = ModifierScript.new()
	destino.add_child(modifier)
	# Ordem deliberadamente invertida: o modificador deve ordenar pai antes do filho.
	var pares: Array[Dictionary] = [
		{"source": "forearm", "target": "forearm", "retarget_translation": false},
		{"source": "upper_arm", "target": "upper_arm", "retarget_translation": false}
	]
	if not modifier.configurar(origem, pares):
		push_error("Falha ao configurar modificador sintético.")
		quit(1)
		return

	var rotacao := Quaternion(Vector3.FORWARD, 0.7)
	origem.set_bone_pose_rotation(origem.find_bone("upper_arm"), rotacao)
	origem.force_update_all_bone_transforms()
	if not modifier.aplicar_retarget():
		push_error("Modificador não aplicou todos os pares: %s" % modifier.ultimo_relatorio)
		quit(1)
		return
	destino.force_update_all_bone_transforms()

	var idx_braco := destino.find_bone("upper_arm")
	var idx_antebraco := destino.find_bone("forearm")
	var pose_braco := destino.get_bone_global_pose(idx_braco)
	var rest_braco := destino.get_bone_global_rest(idx_braco)
	var pose_antebraco := destino.get_bone_global_pose(idx_antebraco)
	var esperado_braco := (rest_braco.basis * Basis(rotacao)).get_rotation_quaternion()
	var erro_braco := pose_braco.basis.get_rotation_quaternion().angle_to(esperado_braco)
	if erro_braco > 0.01:
		push_error("Rotação não chegou ao braço destino. Erro: %f" % erro_braco)
		quit(1)
		return
	if pose_braco.origin.distance_to(rest_braco.origin) > 0.001:
		push_error("O centro articular do braço foi deslocado indevidamente.")
		quit(1)
		return

	var deslocamento_esperado := pose_braco.basis * destino.get_bone_rest(idx_antebraco).origin
	var posicao_esperada := pose_braco.origin + deslocamento_esperado
	if pose_antebraco.origin.distance_to(posicao_esperada) > 0.001:
		push_error("A articulação filha não acompanhou a rotação do pai.")
		quit(1)
		return
	var comprimento_real := pose_antebraco.origin.distance_to(pose_braco.origin)
	var comprimento_rest := destino.get_bone_rest(idx_antebraco).origin.length()
	if absf(comprimento_real - comprimento_rest) > 0.001:
		push_error("O comprimento do segmento destino foi alterado.")
		quit(1)
		return

	# Segunda passada: uma rotação-fonte é distribuída explicitamente por dois ossos-alvo.
	destino.reset_bone_poses()
	destino.force_update_all_bone_transforms()
	var cadeia: Array[Dictionary] = [
		{"source": "upper_arm", "target": "upper_arm", "chain_id": "upper_arm_chain", "rotation_fraction": 0.2},
		{"source": "upper_arm", "target": "forearm", "chain_id": "upper_arm_chain", "rotation_fraction": 0.3},
		{"source": "upper_arm", "target": "hand", "chain_id": "upper_arm_chain", "rotation_fraction": 0.5}
	]
	if not modifier.configurar(origem, cadeia):
		push_error("Modificador rejeitou cadeia anatômica explícita.")
		quit(1)
		return
	if not modifier.aplicar_retarget():
		push_error("Modificador não aplicou cadeia distribuída: %s" % modifier.ultimo_relatorio)
		quit(1)
		return
	destino.force_update_all_bone_transforms()
	var rotacao_global_final := destino.get_bone_global_pose(idx_antebraco).basis.get_rotation_quaternion()
	var idx_mao := destino.find_bone("hand")
	var rotacao_global_esperada := destino.get_bone_global_rest(idx_mao).basis.get_rotation_quaternion() * rotacao
	var erro_cadeia := rotacao_global_final.angle_to(rotacao_global_esperada)
	if erro_cadeia > 0.01:
		push_error("A cadeia destino não recompôs a rotação-fonte. Erro: %f" % erro_cadeia)
		quit(1)
		return
	print("OK: cadeia explícita distribuiu a rotação e recompôs a orientação-fonte.")
	print("OK: retarget preservou rotação, articulação filha e comprimento do destino.")
	raiz.queue_free()
	quit(0)

func _criar_rig_sintetico(rig: Skeleton3D, fator: float) -> void:
	var raiz := rig.add_bone("root")
	rig.set_bone_rest(raiz, Transform3D.IDENTITY)
	var braco := rig.add_bone("upper_arm")
	rig.set_bone_parent(braco, raiz)
	var base_braco := Basis.IDENTITY if fator <= 1.0 else Basis(Vector3.UP, 0.25)
	rig.set_bone_rest(braco, Transform3D(base_braco, Vector3(0.0, 1.0 * fator, 0.0)))
	var antebraco := rig.add_bone("forearm")
	rig.set_bone_parent(antebraco, braco)
	var base_antebraco := Basis.IDENTITY if fator <= 1.0 else Basis(Vector3.RIGHT, -0.18)
	rig.set_bone_rest(antebraco, Transform3D(base_antebraco, Vector3(0.0, 0.8 * fator, 0.0)))
	var mao := rig.add_bone("hand")
	rig.set_bone_parent(mao, antebraco)
	var base_mao := Basis.IDENTITY if fator <= 1.0 else Basis(Vector3.FORWARD, 0.12)
	rig.set_bone_rest(mao, Transform3D(base_mao, Vector3(0.0, 0.6 * fator, 0.0)))
