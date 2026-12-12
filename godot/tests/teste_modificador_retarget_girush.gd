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

	_criar_rig_sintetico(origem, 0.0, 1.0)
	_criar_rig_sintetico(destino, 0.0, 1.25)
	origem.reset_bone_poses()
	destino.reset_bone_poses()
	origem.force_update_all_bone_transforms()
	destino.force_update_all_bone_transforms()

	var modifier = ModifierScript.new()
	destino.add_child(modifier)
	var pares: Array[Dictionary] = [
		{"source": "upper_arm", "target": "upper_arm", "retarget_translation": false},
		{"source": "forearm", "target": "forearm", "retarget_translation": false}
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
	var idx := destino.find_bone("upper_arm")
	var pose := destino.get_bone_global_pose(idx)
	var rest := destino.get_bone_global_rest(idx)
	var angulo := pose.basis.get_rotation_quaternion().angle_to(
		(rest.basis * Basis(rotacao)).get_rotation_quaternion()
	)
	if angulo > 0.01:
		push_error("Rotação de origem não chegou ao osso destino. Erro: %f" % angulo)
		quit(1)
		return
	if pose.origin.distance_to(rest.origin) > 0.001:
		push_error("O centro articular do destino foi deslocado indevidamente.")
		quit(1)
		return

	print("OK: modificador Skeleton3D sintético aplicou rotação sem deslocar articulação.")
	raiz.queue_free()
	quit(0)


func _criar_rig_sintetico(rig: Skeleton3D, _deslocamento: float, fator: float) -> void:
	var raiz := rig.add_bone("root")
	rig.set_bone_rest(raiz, Transform3D(Basis.IDENTITY, Vector3.ZERO))
	var braco := rig.add_bone("upper_arm")
	rig.set_bone_parent(braco, raiz)
	rig.set_bone_rest(braco, Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0 * fator, 0.0)))
	var antebraco := rig.add_bone("forearm")
	rig.set_bone_parent(antebraco, braco)
	rig.set_bone_rest(antebraco, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.8 * fator, 0.0)))
