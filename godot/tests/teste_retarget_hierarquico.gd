extends SceneTree

const ModifierScript = preload("res://scripts/3d/retarget_skeleton_modifier_3d.gd")

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	push_error("RETARGET_HIERARCHY_TEST: " + message)
	quit(1)

func _add_chain(skeleton: Skeleton3D, names: Array[String], segment_length: float) -> void:
	for i in names.size():
		var index := skeleton.add_bone(names[i])
		if i > 0:
			skeleton.set_bone_parent(index, index - 1)
		skeleton.set_bone_rest(index, Transform3D(Basis.IDENTITY, Vector3(0.0, segment_length if i > 0 else 0.0, 0.0)))

func _run() -> void:
	var source := Skeleton3D.new()
	source.name = "Source"
	_add_chain(source, ["root", "Femur", "Other"], 1.0)
	var target := Skeleton3D.new()
	target.name = "Target"
	_add_chain(target, ["root", "upperleg01", "upperleg02", "upperleg03"], 1.0)
	root.add_child(source)
	root.add_child(target)

	# Rotação de origem de 60 graus; destino divide em 20/30/50.
	var source_delta := Quaternion(Vector3.FORWARD, deg_to_rad(60.0))
	source.set_bone_pose(1, Transform3D(Basis(source_delta), Vector3.ZERO))
	source.force_update_all_bone_transforms()
	target.force_update_all_bone_transforms()

	var modifier := ModifierScript.new()
	modifier.name = "RetargetModifier"
	target.add_child(modifier)
	var mappings: Array[Dictionary] = [
		{"source": "Femur", "target": "upperleg03", "chain_id": "thigh", "rotation_fraction": 0.5},
		{"source": "Femur", "target": "upperleg01", "chain_id": "thigh", "rotation_fraction": 0.2},
		{"source": "Femur", "target": "upperleg02", "chain_id": "thigh", "rotation_fraction": 0.3}
	]
	if not modifier.configurar(source, mappings):
		_fail("configuração da cadeia foi rejeitada")
		return
	if not modifier.aplicar_retarget():
		_fail("aplicação falhou: " + str(modifier.ultimo_relatorio))
		return
	target.force_update_all_bone_transforms()

	var last := target.find_bone("upperleg03")
	var actual := target.get_bone_global_pose(last).basis.orthonormalized().get_rotation_quaternion()
	var expected := source_delta
	var angular_error := actual.angle_to(expected)
	if angular_error > deg_to_rad(0.1):
		_fail("rotação global final não recompôs 60 graus; erro=" + str(rad_to_deg(angular_error)))
		return

	# Cada segmento deve receber o incremento esperado, não a rotação total repetida.
	var angulos_esperados := [12.0, 30.0, 60.0]
	for i in range(3):
		var pose_global := target.get_bone_global_pose(i + 1)
		var rotacao_global := pose_global.basis.orthonormalized().get_rotation_quaternion()
		var angulo_obtido := rad_to_deg(Quaternion.IDENTITY.angle_to(rotacao_global))
		if absf(angulo_obtido - angulos_esperados[i]) > 0.1:
			_fail("distribuição cumulativa incorreta no segmento %d: esperado %.2f°, obtido %.2f°" % [i + 1, angulos_esperados[i], angulo_obtido])
			return

	# A rotação distribuída não pode encurtar nem esticar os segmentos de repouso.
	for i in range(1, 4):
		var pai_global := target.get_bone_global_pose(i - 1)
		var filho_global := target.get_bone_global_pose(i)
		var comprimento := pai_global.origin.distance_to(filho_global.origin)
		if absf(comprimento - 1.0) > 0.0001:
			_fail("comprimento do segmento %d foi alterado: %.6f" % [i, comprimento])
			return

	# Repetir com a ordem original invertida deve produzir o mesmo resultado.
	var target_reverse := Skeleton3D.new()
	target_reverse.name = "TargetReverse"
	_add_chain(target_reverse, ["root", "upperleg01", "upperleg02", "upperleg03"], 1.0)
	root.add_child(target_reverse)
	var modifier_reverse := ModifierScript.new()
	target_reverse.add_child(modifier_reverse)
	var reverse_mappings: Array[Dictionary] = [
		{"source": "Femur", "target": "upperleg01", "chain_id": "thigh", "rotation_fraction": 0.2},
		{"source": "Femur", "target": "upperleg02", "chain_id": "thigh", "rotation_fraction": 0.3},
		{"source": "Femur", "target": "upperleg03", "chain_id": "thigh", "rotation_fraction": 0.5}
	]
	if not modifier_reverse.configurar(source, reverse_mappings) or not modifier_reverse.aplicar_retarget():
		_fail("a cadeia em ordem inversa não foi aplicada")
		return
	target_reverse.force_update_all_bone_transforms()
	var reverse_actual := target_reverse.get_bone_global_pose(3).basis.orthonormalized().get_rotation_quaternion()
	var order_error := actual.angle_to(reverse_actual)
	if order_error > deg_to_rad(0.1):
		_fail("resultado depende da ordem de entrada; erro=" + str(rad_to_deg(order_error)))
		return

	# Frações inválidas não podem passar pela validação.
	var invalid_target := Skeleton3D.new()
	_add_chain(invalid_target, ["root", "a", "b"], 1.0)
	root.add_child(invalid_target)
	var invalid_modifier := ModifierScript.new()
	invalid_target.add_child(invalid_modifier)
	var invalid: Array[Dictionary] = [
		{"source": "Femur", "target": "a", "chain_id": "bad", "rotation_fraction": 0.2},
		{"source": "Femur", "target": "b", "chain_id": "bad", "rotation_fraction": 0.2}
	]
	if invalid_modifier.configurar(source, invalid):
		_fail("frações cuja soma não é 1.0 foram aceitas")
		return

	# Uma tentativa inválida não pode apagar a configuração válida já carregada.
	if modifier.configurar(source, invalid):
		_fail("configuração inválida foi aceita sobre modificador ativo")
		return
	if modifier.mapeamentos.size() != mappings.size() or not modifier.aplicar_retarget():
		_fail("configuração inválida corrompeu o perfil anterior do modificador")
		return

	# Um chain_id não pode agrupar ossos de destino que sejam irmãos.
	var disconnected_target := Skeleton3D.new()
	for bone_name in ["root", "left", "right"]:
		disconnected_target.add_bone(bone_name)
	disconnected_target.set_bone_parent(1, 0)
	disconnected_target.set_bone_parent(2, 0)
	root.add_child(disconnected_target)
	var disconnected_modifier := ModifierScript.new()
	disconnected_target.add_child(disconnected_modifier)
	var disconnected: Array[Dictionary] = [
		{"source": "Femur", "target": "left", "chain_id": "bad_topology", "rotation_fraction": 0.5},
		{"source": "Femur", "target": "right", "chain_id": "bad_topology", "rotation_fraction": 0.5}
	]
	if disconnected_modifier.configurar(source, disconnected):
		_fail("chain_id com ossos irmãos foi aceito")
		return

	# Um chain_id também não pode misturar duas origens distintas.
	var mixed_target := Skeleton3D.new()
	_add_chain(mixed_target, ["root", "segment_a", "segment_b"], 1.0)
	root.add_child(mixed_target)
	var mixed_modifier := ModifierScript.new()
	mixed_target.add_child(mixed_modifier)
	var mixed: Array[Dictionary] = [
		{"source": "Femur", "target": "segment_a", "chain_id": "mixed_source", "rotation_fraction": 0.5},
		{"source": "Other", "target": "segment_b", "chain_id": "mixed_source", "rotation_fraction": 0.5}
	]
	if mixed_modifier.configurar(source, mixed):
		_fail("chain_id com duas origens distintas foi aceito")
		return

	print("RETARGET_HIERARCHY_TEST: PASS")
	print("source_delta_deg=60.0 final_error_deg=", rad_to_deg(angular_error))
	print("order_error_deg=", rad_to_deg(order_error))
	print("mapping_order=parent_first")
	quit(0)
