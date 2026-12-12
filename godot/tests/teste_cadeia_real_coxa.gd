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

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	push_error("REAL_THIGH_CHAIN_TEST: " + message)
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

func _find_moving_source_pose(player: AnimationPlayer, source: Skeleton3D, bone_name: String) -> Dictionary:
	var clip := _find_animation(player, "run")
	if clip.is_empty():
		return {}
	var index := source.find_bone(bone_name)
	if index < 0:
		return {}
	var best := {}
	var best_angle := 0.0
	for sample in range(1, 25):
		var time := float(sample) * 0.05
		player.stop()
		source.reset_bone_poses()
		source.force_update_all_bone_transforms()
		player.play(clip)
		player.advance(time)
		source.force_update_all_bone_transforms()
		var rest := source.get_bone_global_rest(index)
		var pose := source.get_bone_global_pose(index)
		var delta := (rest.basis.orthonormalized().inverse() * pose.basis.orthonormalized()).orthonormalized().get_rotation_quaternion().normalized()
		var angle := Quaternion.IDENTITY.angle_to(delta)
		if angle > best_angle:
			best_angle = angle
			best = {"time": time, "rest": rest, "pose": pose, "delta": delta, "angle": angle}
	if best_angle < deg_to_rad(0.5):
		return {}
	return best

func _test_chain(source: Skeleton3D, player: AnimationPlayer, target: Skeleton3D, gender: String, side: String) -> bool:
	var source_name := "Femur." + side
	var first_name := "upperleg01." + side
	var second_name := "upperleg02." + side
	var source_index := source.find_bone(source_name)
	var first_index := target.find_bone(first_name)
	var second_index := target.find_bone(second_name)
	if source_index < 0 or first_index < 0 or second_index < 0:
		_fail(gender + " " + side + ": falta osso da cadeia (" + source_name + ", " + first_name + ", " + second_name + ").")
		return false
	if target.get_bone_parent(second_index) != first_index:
		_fail(gender + " " + side + ": upperleg01 e upperleg02 não formam cadeia pai-filho contínua.")
		return false
	var source_sample := _find_moving_source_pose(player, source, source_name)
	if source_sample.is_empty():
		_fail("A animação run não produziu rotação mensurável em " + source_name + ".")
		return false

	var first_length := target.get_bone_rest(first_index).origin.length()
	var second_length := target.get_bone_rest(second_index).origin.length()
	if first_length + second_length <= 0.00001:
		_fail(gender + " " + side + ": comprimento de repouso da coxa inválido.")
		return false
	var total := first_length + second_length
	var mappings: Array[Dictionary] = [
		{"source": source_name, "target": first_name, "chain_id": "thigh_" + side, "rotation_fraction": first_length / total},
		{"source": source_name, "target": second_name, "chain_id": "thigh_" + side, "rotation_fraction": second_length / total}
	]
	var modifier := ModifierScript.new()
	target.add_child(modifier)
	if not modifier.configurar(source, mappings):
		_fail(gender + " " + side + ": modificador rejeitou cadeia anatômica da coxa.")
		modifier.queue_free()
		return false

	player.stop()
	source.reset_bone_poses()
	source.force_update_all_bone_transforms()
	player.play(_find_animation(player, "run"))
	player.advance(float(source_sample.time))
	source.force_update_all_bone_transforms()
	target.reset_bone_poses()
	target.force_update_all_bone_transforms()

	var before_first_parent := target.get_bone_parent(first_index)
	var before_parent_origin := target.get_bone_global_pose(before_first_parent).origin
	var before_first_origin := target.get_bone_global_pose(first_index).origin
	var before_second_origin := target.get_bone_global_pose(second_index).origin
	var first_segment_before := before_parent_origin.distance_to(before_first_origin)
	var second_segment_before := before_first_origin.distance_to(before_second_origin)

	if not modifier.aplicar_retarget():
		_fail(gender + " " + side + ": aplicação falhou: " + str(modifier.ultimo_relatorio))
		modifier.queue_free()
		return false
	target.force_update_all_bone_transforms()

	var target_rest := target.get_bone_global_rest(second_index)
	var target_pose := target.get_bone_global_pose(second_index)
	var target_delta := (target_rest.basis.orthonormalized().inverse() * target_pose.basis.orthonormalized()).orthonormalized().get_rotation_quaternion().normalized()
	var angular_error := target_delta.angle_to(source_sample.delta)
	if angular_error > ANGLE_TOLERANCE:
		_fail(gender + " " + side + ": rotação final da cadeia divergiu " + str(rad_to_deg(angular_error)) + " graus.")
		modifier.queue_free()
		return false

	var after_parent_origin := target.get_bone_global_pose(before_first_parent).origin
	var after_first_origin := target.get_bone_global_pose(first_index).origin
	var after_second_origin := target.get_bone_global_pose(second_index).origin
	var first_segment_after := after_parent_origin.distance_to(after_first_origin)
	var second_segment_after := after_first_origin.distance_to(after_second_origin)
	if absf(first_segment_after - first_segment_before) > LENGTH_TOLERANCE:
		_fail(gender + " " + side + ": segmento proximal alterou comprimento.")
		modifier.queue_free()
		return false
	if absf(second_segment_after - second_segment_before) > LENGTH_TOLERANCE:
		_fail(gender + " " + side + ": segmento distal alterou comprimento.")
		modifier.queue_free()
		return false

	print("THIGH_CHAIN ", gender, " ", side,
		" source_delta_deg=", rad_to_deg(source_sample.angle),
		" target_delta_deg=", rad_to_deg(Quaternion.IDENTITY.angle_to(target_delta)),
		" angular_error_deg=", rad_to_deg(angular_error),
		" fractions=", mappings[0].rotation_fraction, "/", mappings[1].rotation_fraction,
		" segment_lengths_before=", first_segment_before, "/", second_segment_before,
		" after=", first_segment_after, "/", second_segment_after)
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
	var clip := _find_animation(player, "run")
	if clip.is_empty():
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
			if _test_chain(source, player, target, gender, side):
				passed += 1
		target_data.instance.queue_free()
		await process_frame
	source_data.instance.queue_free()
	await process_frame
	if passed != 4:
		_fail("esperadas 4 cadeias válidas (masculina/feminina, esquerda/direita); concluídas: " + str(passed))
		return
	print("REAL_THIGH_CHAIN_TEST: PASS (4/4 cadeias)")
	quit(0)
