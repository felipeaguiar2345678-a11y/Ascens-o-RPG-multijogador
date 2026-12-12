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
	push_error("REAL_FOOT_TEST: " + message)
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

func _delta(skeleton: Skeleton3D, name: String) -> Quaternion:
	var index := skeleton.find_bone(name)
	var rest := skeleton.get_bone_global_rest(index)
	var pose := skeleton.get_bone_global_pose(index)
	return (rest.basis.orthonormalized().inverse() * pose.basis.orthonormalized()).orthonormalized().get_rotation_quaternion().normalized()

func _sample(player: AnimationPlayer, source: Skeleton3D, side: String) -> Dictionary:
	var bone := "Foot." + side
	var clip := _find_animation(player, "run")
	var index := source.find_bone(bone)
	if clip.is_empty() or index < 0:
		return {}
	var best := {}
	var angle_best := 0.0
	for sample in range(1, 25):
		var time := float(sample) * 0.05
		player.stop()
		source.reset_bone_poses()
		source.force_update_all_bone_transforms()
		player.play(clip)
		player.advance(time)
		source.force_update_all_bone_transforms()
		var q := _delta(source, bone)
		var angle := Quaternion.IDENTITY.angle_to(q)
		if angle > angle_best:
			angle_best = angle
			best = {"time": time, "delta": q, "angle": angle}
	if angle_best < deg_to_rad(0.5):
		return {}
	return best

func _test(source: Skeleton3D, player: AnimationPlayer, target: Skeleton3D, gender: String, side: String) -> bool:
	var source_name := "Foot." + side
	var target_name := "foot." + side
	var source_index := source.find_bone(source_name)
	var target_index := target.find_bone(target_name)
	if source_index < 0 or target_index < 0:
		_fail(gender + " " + side + ": osso do pé ausente.")
		return false
	var parent_index := target.get_bone_parent(target_index)
	if parent_index < 0:
		_fail(gender + " " + side + ": pé sem pai anatômico.")
		return false
	var sample := _sample(player, source, side)
	if sample.is_empty():
		_fail("Animação run sem rotação mensurável em " + source_name + ".")
		return false

	var modifier := ModifierScript.new()
	target.add_child(modifier)
	var mappings: Array[Dictionary] = [{"source": source_name, "target": target_name}]
	if not modifier.configurar(source, mappings):
		_fail(gender + " " + side + ": configuração do retarget do pé rejeitada.")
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

	var before_parent := target.get_bone_global_pose(parent_index).origin
	var before_foot := target.get_bone_global_pose(target_index).origin
	var length_before := before_parent.distance_to(before_foot)
	if not modifier.aplicar_retarget():
		_fail(gender + " " + side + ": aplicação falhou: " + str(modifier.ultimo_relatorio))
		modifier.queue_free()
		return false
	target.force_update_all_bone_transforms()

	var actual := _delta(target, target_name)
	var error := actual.angle_to(sample.delta)
	if error > ANGLE_TOLERANCE:
		_fail(gender + " " + side + ": erro angular " + str(rad_to_deg(error)) + " graus.")
		modifier.queue_free()
		return false
	var after_parent := target.get_bone_global_pose(parent_index).origin
	var after_foot := target.get_bone_global_pose(target_index).origin
	var length_after := after_parent.distance_to(after_foot)
	if absf(length_after - length_before) > LENGTH_TOLERANCE:
		_fail(gender + " " + side + ": comprimento do pé alterado.")
		modifier.queue_free()
		return false

	print("FOOT ", gender, " ", side,
		" source_angle_deg=", rad_to_deg(sample.angle),
		" target_angle_deg=", rad_to_deg(Quaternion.IDENTITY.angle_to(actual)),
		" angular_error_deg=", rad_to_deg(error),
		" segment_length_before=", length_before,
		" after=", length_after)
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
		_fail("AnimationPlayer não encontrado.")
		return
	var player: AnimationPlayer = players[0]
	if _find_animation(player, "run").is_empty():
		_fail("clip run não encontrado.")
		return
	var passed := 0
	for gender in BASES:
		var target_data := await _load_rig(BASES[gender])
		if target_data.is_empty():
			_fail("não foi possível carregar base " + gender + ".")
			return
		var target: Skeleton3D = target_data.skeleton
		for side in SIDES:
			if _test(source, player, target, gender, side):
				passed += 1
		target_data.instance.queue_free()
		await process_frame
	source_data.instance.queue_free()
	await process_frame
	if passed != 4:
		_fail("esperadas 4 cadeias de pé válidas; concluídas: " + str(passed))
		return
	print("REAL_FOOT_TEST: PASS (4/4 cadeias)")
	print("FOOT_SECONDARY_SOURCE_SEGMENT: Foot.L.001/Foot.R.001 sem alvo dedicado no HM08; manter sem mapeamento automático até teste anatômico dos dedos.")
	quit(0)
