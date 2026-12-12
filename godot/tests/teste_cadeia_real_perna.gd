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
const SOURCE_BONES := ["Tibia.", "Tibia."]
const TARGET_BONES := ["lowerleg01.", "lowerleg02."]

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	push_error("REAL_LOWER_LEG_TEST: " + message)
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

func _global_delta(skeleton: Skeleton3D, bone_name: String) -> Quaternion:
	var index := skeleton.find_bone(bone_name)
	var rest := skeleton.get_bone_global_rest(index)
	var pose := skeleton.get_bone_global_pose(index)
	return (rest.basis.orthonormalized().inverse() * pose.basis.orthonormalized()).orthonormalized().get_rotation_quaternion().normalized()

func _find_joint_sample(player: AnimationPlayer, source: Skeleton3D, side: String) -> Dictionary:
	var clip := _find_animation(player, "run")
	var proximal := "Tibia." + side
	var distal := "Tibia." + side + ".001"
	if clip.is_empty() or source.find_bone(proximal) < 0 or source.find_bone(distal) < 0:
		return {}
	var best := {}
	var best_score := 0.0
	for sample in range(1, 25):
		var time := float(sample) * 0.05
		player.stop()
		source.reset_bone_poses()
		source.force_update_all_bone_transforms()
		player.play(clip)
		player.advance(time)
		source.force_update_all_bone_transforms()
		var q1 := _global_delta(source, proximal)
		var q2 := _global_delta(source, distal)
		var a1 := Quaternion.IDENTITY.angle_to(q1)
		var a2 := Quaternion.IDENTITY.angle_to(q2)
		var score := a1 + a2
		if score > best_score:
			best_score = score
			best = {"time": time, "proximal": q1, "distal": q2, "angle_proximal": a1, "angle_distal": a2}
	if best_score < deg_to_rad(0.5):
		return {}
	return best

func _test_lower_leg(source: Skeleton3D, player: AnimationPlayer, target: Skeleton3D, gender: String, side: String) -> bool:
	var source_proximal := "Tibia." + side
	var source_distal := "Tibia." + side + ".001"
	var target_proximal := "lowerleg01." + side
	var target_distal := "lowerleg02." + side
	var source_indices := [source.find_bone(source_proximal), source.find_bone(source_distal)]
	var target_indices := [target.find_bone(target_proximal), target.find_bone(target_distal)]
	if source_indices[0] < 0 or source_indices[1] < 0 or target_indices[0] < 0 or target_indices[1] < 0:
		_fail(gender + " " + side + ": ossos da perna ausentes.")
		return false
	if target.get_bone_parent(target_indices[1]) != target_indices[0]:
		_fail(gender + " " + side + ": lowerleg01 e lowerleg02 não formam cadeia contínua.")
		return false
	var sample := _find_joint_sample(player, source, side)
	if sample.is_empty():
		_fail("A animação run não gerou rotação mensurável na cadeia Tibia." + side + ".")
		return false

	var modifier := ModifierScript.new()
	target.add_child(modifier)
	var mappings: Array[Dictionary] = [
		{"source": source_proximal, "target": target_proximal},
		{"source": source_distal, "target": target_distal}
	]
	if not modifier.configurar(source, mappings):
		_fail(gender + " " + side + ": configuração do retarget da perna rejeitada.")
		modifier.queue_free()
		return false

	player.stop()
	source.reset_bone_poses()
	source.force_update_all_bone_transforms()
	player.play(_find_animation(player, "run"))
	player.advance(float(sample.time))
	source.force_update_all_bone_transforms()
	target.reset_bone_poses()
	target.force_update_all_bone_transforms()

	var parent_index := target.get_bone_parent(target_indices[0])
	var before_parent := target.get_bone_global_pose(parent_index).origin
	var before_joint := target.get_bone_global_pose(target_indices[0]).origin
	var before_ankle := target.get_bone_global_pose(target_indices[1]).origin
	var length_proximal_before := before_parent.distance_to(before_joint)
	var length_distal_before := before_joint.distance_to(before_ankle)

	if not modifier.aplicar_retarget():
		_fail(gender + " " + side + ": aplicação falhou: " + str(modifier.ultimo_relatorio))
		modifier.queue_free()
		return false
	target.force_update_all_bone_transforms()

	var actual_proximal := _global_delta(target, target_proximal)
	var actual_distal := _global_delta(target, target_distal)
	var error_proximal := actual_proximal.angle_to(sample.proximal)
	var error_distal := actual_distal.angle_to(sample.distal)
	if error_proximal > ANGLE_TOLERANCE or error_distal > ANGLE_TOLERANCE:
		_fail(gender + " " + side + ": divergência angular proximal/distal " +
			str(rad_to_deg(error_proximal)) + "/" + str(rad_to_deg(error_distal)) + " graus.")
		modifier.queue_free()
		return false

	var after_parent := target.get_bone_global_pose(parent_index).origin
	var after_joint := target.get_bone_global_pose(target_indices[0]).origin
	var after_ankle := target.get_bone_global_pose(target_indices[1]).origin
	var length_proximal_after := after_parent.distance_to(after_joint)
	var length_distal_after := after_joint.distance_to(after_ankle)
	if absf(length_proximal_after - length_proximal_before) > LENGTH_TOLERANCE:
		_fail(gender + " " + side + ": comprimento proximal alterado.")
		modifier.queue_free()
		return false
	if absf(length_distal_after - length_distal_before) > LENGTH_TOLERANCE:
		_fail(gender + " " + side + ": comprimento distal alterado.")
		modifier.queue_free()
		return false

	print("LOWER_LEG ", gender, " ", side,
		" source_angles_deg=", rad_to_deg(sample.angle_proximal), "/", rad_to_deg(sample.angle_distal),
		" errors_deg=", rad_to_deg(error_proximal), "/", rad_to_deg(error_distal),
		" lengths_before=", length_proximal_before, "/", length_distal_before,
		" after=", length_proximal_after, "/", length_distal_after)
	modifier.queue_free()
	player.stop()
	source.reset_bone_poses()
	target.reset_bone_poses()
	target.force_update_all_bone_transforms()
	return true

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
	if _find_animation(player, "run").is_empty():
		_fail("clip run não encontrado.")
		return

	var passed := 0
	for gender in BASES:
		var target_data := await _load_rig(BASES[gender])
		if target_data.is_empty():
			_fail("não foi possível carregar a base Innerscene " + gender + ".")
			return
		var target: Skeleton3D = target_data.skeleton
		for side in SIDES:
			if _test_lower_leg(source, player, target, gender, side):
				passed += 1
		target_data.instance.queue_free()
		await process_frame
	source_data.instance.queue_free()
	await process_frame
	if passed != 4:
		_fail("esperadas 4 cadeias de perna válidas; concluídas: " + str(passed))
		return
	print("REAL_LOWER_LEG_TEST: PASS (4/4 cadeias)")
	quit(0)
