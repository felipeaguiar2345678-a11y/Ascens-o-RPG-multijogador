extends SceneTree

const ModifierScript = preload("res://scripts/3d/retarget_skeleton_modifier_3d.gd")
const GIRUSH_PATH := "res://assets/characters/girush_stylized_humanoid/prepared/girush_human_yw.glb"
const BASES := {
	"masculina": "res://assets/characters/innerscene/base_humanoide/base_masculina.glb",
	"feminina": "res://assets/characters/innerscene/base_humanoide/base_feminina.glb"
}
const BONES := [
	{"source": "Spine1", "target": "spine05"},
	{"source": "Spine1.001", "target": "spine04"},
	{"source": "Spine2", "target": "spine03"},
	{"source": "Spine3", "target": "spine02"},
	{"source": "Spine3.002", "target": "spine01"}
]
const CLIPS := [
	{"name": "stand_free", "times": [0.08, 0.20, 0.32, 0.44, 0.56, 0.68, 0.80]},
	{"name": "run", "times": [0.08, 0.20, 0.32, 0.44, 0.56, 0.68, 0.80, 0.92, 1.04, 1.16]},
	{"name": "run_armed", "times": [0.08, 0.20, 0.32, 0.44, 0.56, 0.68, 0.80, 0.92, 1.04, 1.16]}
]
const ANGLE_TOLERANCE := deg_to_rad(1.0)
const LENGTH_TOLERANCE := 0.0001

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	push_error("REAL_SPINE_RETARGET_TEST: " + message)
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

func _validate_chain(source: Skeleton3D, target: Skeleton3D) -> bool:
	for i in range(BONES.size()):
		var s := source.find_bone(BONES[i].source)
		var t := target.find_bone(BONES[i].target)
		if s < 0 or t < 0:
			_fail("osso da coluna ausente: " + str(BONES[i]))
			return false
		if i > 0:
			var previous_target := target.find_bone(BONES[i - 1].target)
			if target.get_bone_parent(t) != previous_target:
				_fail("cadeia destino não contínua em " + BONES[i].target)
				return false
	return true

func _run_clip(source: Skeleton3D, player: AnimationPlayer, target: Skeleton3D, modifier: SkeletonModifier3D, gender: String, clip_data: Dictionary, clip_path: String) -> int:
	var passed := 0
	for time in clip_data.times:
		player.stop()
		source.reset_bone_poses()
		source.force_update_all_bone_transforms()
		player.play(clip_path)
		player.advance(float(time))
		source.force_update_all_bone_transforms()
		target.reset_bone_poses()
		target.force_update_all_bone_transforms()

		var lengths_before: Dictionary = {}
		for item in BONES:
			var index := target.find_bone(item.target)
			var parent := target.get_bone_parent(index)
			if parent < 0:
				_fail(gender + ": osso da coluna sem pai: " + item.target)
				return passed
			lengths_before[item.target] = target.get_bone_global_pose(parent).origin.distance_to(target.get_bone_global_pose(index).origin)

		if not modifier.aplicar_retarget():
			_fail(gender + " " + clip_data.name + " t=" + str(time) + ": aplicação falhou: " + str(modifier.ultimo_relatorio))
			return passed
		target.force_update_all_bone_transforms()

		for item in BONES:
			var error := _delta(target, item.target).angle_to(_delta(source, item.source))
			if error > ANGLE_TOLERANCE:
				_fail(gender + " " + clip_data.name + " t=" + str(time) + ": " + item.target + " <- " + item.source + " erro=" + str(rad_to_deg(error)) + " graus")
				return passed
			var index := target.find_bone(item.target)
			var parent := target.get_bone_parent(index)
			var length_after := target.get_bone_global_pose(parent).origin.distance_to(target.get_bone_global_pose(index).origin)
			if absf(length_after - float(lengths_before[item.target])) > LENGTH_TOLERANCE:
				_fail(gender + " " + clip_data.name + " t=" + str(time) + ": comprimento alterado em " + item.target)
				return passed
			passed += 1
	print("SPINE ", gender, " ", clip_data.name, " bone_pose_checks=", passed)
	return passed

func _run() -> void:
	var source_data := await _load_rig(GIRUSH_PATH)
	if source_data.is_empty():
		_fail("não foi possível carregar GLB Girush.")
		return
	var source: Skeleton3D = source_data.skeleton
	var players: Array = source_data.players
	if players.is_empty():
		_fail("AnimationPlayer ausente.")
		return
	var player: AnimationPlayer = players[0]
	var total_passed := 0
	var expected := 0

	for gender in BASES:
		var target_data := await _load_rig(BASES[gender])
		if target_data.is_empty():
			_fail("não foi possível carregar base " + gender)
			return
		var target: Skeleton3D = target_data.skeleton
		if not _validate_chain(source, target):
			return
		var modifier := ModifierScript.new()
		target.add_child(modifier)
		var mappings: Array[Dictionary] = []
		for item in BONES:
			mappings.append({"source": item.source, "target": item.target})
		if not modifier.configurar(source, mappings):
			_fail(gender + ": perfil da coluna rejeitado pelo modificador.")
			return
		for clip_data in CLIPS:
			var clip_path := _find_animation(player, clip_data.name)
			if clip_path.is_empty():
				_fail("clip não encontrado: " + clip_data.name)
				return
			var count := clip_data.times.size() * BONES.size()
			expected += count
			var before := total_passed
			total_passed += await _run_clip(source, player, target, modifier, gender, clip_data, clip_path)
			if total_passed - before != count:
				return
		modifier.queue_free()
		target_data.instance.queue_free()
		await process_frame
	source_data.instance.queue_free()
	await process_frame
	if total_passed != expected:
		_fail("esperadas " + str(expected) + " comparações; aprovadas " + str(total_passed))
		return
	print("REAL_SPINE_RETARGET_TEST: PASS (" + str(total_passed) + "/" + str(expected) + " comparações)")
	print("SPINE_GAP_POLICY: descontinuidade de repouso da fonte não é copiada; offsets e comprimentos do destino são preservados.")
	quit(0)
