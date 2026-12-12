extends SceneTree

const ModifierScript = preload("res://scripts/3d/retarget_skeleton_modifier_3d.gd")
const GIRUSH_PATH := "res://assets/characters/girush_stylized_humanoid/prepared/girush_human_yw.glb"
const BASES := {
	"masculina": "res://assets/characters/innerscene/base_humanoide/base_masculina.glb",
	"feminina": "res://assets/characters/innerscene/base_humanoide/base_feminina.glb"
}
const SIDES := ["L", "R"]
const ANGLE_TOLERANCE := deg_to_rad(1.0)
const LENGTH_TOLERANCE := 0.0001
const SAMPLE_TIMES := [0.05, 0.15, 0.25, 0.35, 0.45, 0.55, 0.65, 0.75, 0.85, 0.95, 1.05, 1.15]

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	push_error("REAL_LOWER_BODY_COMBINED_TEST: " + message)
	quit(1)

func _collect(node: Node, skeletons: Array[Skeleton3D], players: Array[AnimationPlayer]) -> void:
	if node is Skeleton3D:
		skeletons.append(node)
	if node is AnimationPlayer:
		players.append(node)
	for child in node.get_children():
		_collect(child, skeletons, players)

func _load_rig(path: String) -> Dictionary:
	var packed := load(path) as PackedScene
	if packed == null:
		return {}
	var instance := packed.instantiate()
	root.add_child(instance)
	await process_frame
	var skeletons: Array[Skeleton3D] = []
	var players: Array[AnimationPlayer] = []
	_collect(instance, skeletons, players)
	if skeletons.is_empty():
		instance.queue_free()
		return {}
	var main := skeletons[0]
	for candidate in skeletons:
		if candidate.get_bone_count() > main.get_bone_count():
			main = candidate
	return {"instance": instance, "skeleton": main, "players": players}

func _find_animation(player: AnimationPlayer, expected: String) -> String:
	for name in player.get_animation_list():
		if name == expected or name.ends_with("/" + expected) or name.ends_with(":" + expected):
			return name
	return ""

func _delta(skeleton: Skeleton3D, bone_name: String) -> Quaternion:
	var index := skeleton.find_bone(bone_name)
	var rest := skeleton.get_bone_global_rest(index)
	var pose := skeleton.get_bone_global_pose(index)
	return (rest.basis.orthonormalized().inverse() * pose.basis.orthonormalized()).orthonormalized().get_rotation_quaternion().normalized()

func _mappings(target: Skeleton3D, side: String) -> Array[Dictionary]:
	var upper_a := "upperleg01." + side
	var upper_b := "upperleg02." + side
	var ia := target.find_bone(upper_a)
	var ib := target.find_bone(upper_b)
	if ia < 0 or ib < 0 or target.get_bone_parent(ib) != ia:
		return []
	var la := target.get_bone_rest(ia).origin.length()
	var lb := target.get_bone_rest(ib).origin.length()
	if la + lb <= 0.00001:
		return []
	var total := la + lb
	return [
		{"source": "Femur." + side, "target": upper_a, "chain_id": "thigh_" + side, "rotation_fraction": la / total},
		{"source": "Femur." + side, "target": upper_b, "chain_id": "thigh_" + side, "rotation_fraction": lb / total},
		{"source": "Tibia." + side, "target": "lowerleg01." + side},
		{"source": "Tibia." + side + ".001", "target": "lowerleg02." + side},
		{"source": "Foot." + side, "target": "foot." + side}
	]

func _test_side(source: Skeleton3D, player: AnimationPlayer, target: Skeleton3D, gender: String, side: String, clip: String) -> int:
	var mappings := _mappings(target, side)
	if mappings.size() != 5:
		_fail(gender + " " + side + ": cadeia de destino incompleta ou descontínua.")
		return 0
	var required_source := ["Femur." + side, "Tibia." + side, "Tibia." + side + ".001", "Foot." + side]
	var required_target := ["upperleg01." + side, "upperleg02." + side, "lowerleg01." + side, "lowerleg02." + side, "foot." + side]
	for bone in required_source:
		if source.find_bone(bone) < 0:
			_fail("osso fonte ausente: " + bone)
			return 0
	for bone in required_target:
		if target.find_bone(bone) < 0:
			_fail("osso destino ausente: " + bone)
			return 0

	var modifier := ModifierScript.new()
	target.add_child(modifier)
	if not modifier.configurar(source, mappings):
		_fail(gender + " " + side + ": modificador rejeitou o retarget simultâneo.")
		modifier.queue_free()
		return 0

	var passed := 0
	for time in SAMPLE_TIMES:
		player.stop()
		source.reset_bone_poses()
		source.force_update_all_bone_transforms()
		player.play(clip)
		player.advance(float(time))
		source.force_update_all_bone_transforms()
		target.reset_bone_poses()
		target.force_update_all_bone_transforms()

		var tracked := ["upperleg01." + side, "upperleg02." + side, "lowerleg01." + side, "lowerleg02." + side, "foot." + side]
		var lengths_before: Dictionary = {}
		for bone in tracked:
			var index := target.find_bone(bone)
			var parent := target.get_bone_parent(index)
			if parent < 0:
				_fail(gender + " " + side + ": osso sem pai: " + bone)
				modifier.queue_free()
				return passed
			lengths_before[bone] = target.get_bone_global_pose(parent).origin.distance_to(target.get_bone_global_pose(index).origin)

		if not modifier.aplicar_retarget():
			_fail(gender + " " + side + " t=" + str(time) + ": aplicação falhou: " + str(modifier.ultimo_relatorio))
			modifier.queue_free()
			return passed
		target.force_update_all_bone_transforms()

		var comparisons := [
			["upperleg02." + side, "Femur." + side],
			["lowerleg01." + side, "Tibia." + side],
			["lowerleg02." + side, "Tibia." + side + ".001"],
			["foot." + side, "Foot." + side]
		]
		for pair in comparisons:
			var error := _delta(target, pair[0]).angle_to(_delta(source, pair[1]))
			if error > ANGLE_TOLERANCE:
				_fail(gender + " " + side + " t=" + str(time) + ": erro angular " + pair[0] + " <- " + pair[1] + " = " + str(rad_to_deg(error)) + " graus.")
				modifier.queue_free()
				return passed

		for bone in tracked:
			var index := target.find_bone(bone)
			var parent := target.get_bone_parent(index)
			var after := target.get_bone_global_pose(parent).origin.distance_to(target.get_bone_global_pose(index).origin)
			if absf(after - float(lengths_before[bone])) > LENGTH_TOLERANCE:
				_fail(gender + " " + side + " t=" + str(time) + ": comprimento alterado em " + bone)
				modifier.queue_free()
				return passed
		passed += 1

	print("LOWER_BODY_COMBINED ", gender, " ", side, " samples=", passed,
		" angular_tolerance_deg=", rad_to_deg(ANGLE_TOLERANCE),
		" length_tolerance_m=", LENGTH_TOLERANCE)
	modifier.queue_free()
	player.stop()
	source.reset_bone_poses()
	target.reset_bone_poses()
	target.force_update_all_bone_transforms()
	return passed

func _run() -> void:
	var source_data := await _load_rig(GIRUSH_PATH)
	if source_data.is_empty():
		_fail("não foi possível carregar o GLB Girush.")
		return
	var source: Skeleton3D = source_data.skeleton
	var players: Array = source_data.players
	if players.is_empty():
		_fail("AnimationPlayer não encontrado no Girush.")
		return
	var player: AnimationPlayer = players[0]
	var clip := _find_animation(player, "run")
	if clip.is_empty():
		_fail("clip run não encontrado.")
		return

	var expected := SAMPLE_TIMES.size() * 4
	var passed := 0
	for gender in BASES:
		var target_data := await _load_rig(BASES[gender])
		if target_data.is_empty():
			_fail("não foi possível carregar a base " + gender + ".")
			return
		var target: Skeleton3D = target_data.skeleton
		for side in SIDES:
			passed += _test_side(source, player, target, gender, side, clip)
		target_data.instance.queue_free()
		await process_frame
	source_data.instance.queue_free()
	await process_frame
	if passed != expected:
		_fail("esperadas " + str(expected) + " amostras combinadas; concluídas: " + str(passed))
		return
	print("REAL_LOWER_BODY_COMBINED_TEST: PASS (" + str(passed) + "/" + str(expected) + " amostras)")
	quit(0)
