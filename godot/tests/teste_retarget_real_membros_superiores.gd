extends SceneTree

const ModifierScript = preload("res://scripts/3d/retarget_skeleton_modifier_3d.gd")
const GIRUSH_PATH := "res://assets/characters/girush_stylized_humanoid/prepared/girush_human_yw.glb"
const BASES := {
	"masculina": "res://assets/characters/innerscene/base_humanoide/base_masculina.glb",
	"feminina": "res://assets/characters/innerscene/base_humanoide/base_feminina.glb"
}
const SIDES := ["L", "R"]
const BONES := [
	{"source": "Clavicle", "target": "clavicle"},
	{"source": "Humerus", "target": "upperarm01"},
	{"source": "HumerusRoll", "target": "upperarm02"},
	{"source": "LowerArm", "target": "lowerarm01"},
	{"source": "LowerArm", "suffix": ".001", "target": "lowerarm02"}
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
	push_error("REAL_UPPER_BODY_RETARGET_TEST: " + message)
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

func _bone_names(side: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item in BONES:
		var suffix: String = item.get("suffix", "")
		result.append({
			"source": str(item.source) + "." + side + suffix,
			"target": str(item.target) + "." + side
		})
	return result

func _mappings(side: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for pair in _bone_names(side):
		result.append({"source": pair.source, "target": pair.target})
	return result

func _validate_hierarchy(target: Skeleton3D, side: String, gender: String) -> bool:
	var expected_parents := [
		["upperarm02." + side, "upperarm01." + side],
		["lowerarm01." + side, "upperarm02." + side],
		["lowerarm02." + side, "lowerarm01." + side]
	]
	for pair in expected_parents:
		var child := target.find_bone(pair[0])
		var parent := target.find_bone(pair[1])
		if child < 0 or parent < 0 or target.get_bone_parent(child) != parent:
			_fail(gender + " " + side + ": cadeia de braço destino descontínua em " + pair[0])
			return false
	return true

func _run_clip(source: Skeleton3D, player: AnimationPlayer, target: Skeleton3D, modifier, gender: String, side: String, clip: Dictionary, clip_path: String) -> int:
	var pairs := _bone_names(side)
	var passed := 0
	for time in clip.times:
		player.stop()
		source.reset_bone_poses()
		source.force_update_all_bone_transforms()
		player.play(clip_path)
		player.advance(float(time))
		source.force_update_all_bone_transforms()
		target.reset_bone_poses()
		target.force_update_all_bone_transforms()

		var lengths_before: Dictionary = {}
		for pair in pairs:
			var index := target.find_bone(pair.target)
			var source_index := source.find_bone(pair.source)
			if index < 0 or source_index < 0:
				_fail(gender + " " + side + ": osso ausente " + str(pair))
				return passed
			var parent := target.get_bone_parent(index)
			if parent < 0:
				_fail(gender + " " + side + ": osso destino sem pai: " + pair.target)
				return passed
			lengths_before[pair.target] = target.get_bone_global_pose(parent).origin.distance_to(target.get_bone_global_pose(index).origin)

		if not modifier.aplicar_retarget():
			_fail(gender + " " + side + " " + clip.name + ": aplicação falhou: " + str(modifier.ultimo_relatorio))
			return passed
		target.force_update_all_bone_transforms()

		for pair in pairs:
			var error := _delta(target, pair.target).angle_to(_delta(source, pair.source))
			if error > ANGLE_TOLERANCE:
				_fail(gender + " " + side + " " + clip.name + " t=" + str(time) + ": erro " + pair.target + " <- " + pair.source + " = " + str(rad_to_deg(error)) + " graus")
				return passed
			var index := target.find_bone(pair.target)
			var parent := target.get_bone_parent(index)
			var length_after := target.get_bone_global_pose(parent).origin.distance_to(target.get_bone_global_pose(index).origin)
			if absf(length_after - float(lengths_before[pair.target])) > LENGTH_TOLERANCE:
				_fail(gender + " " + side + " " + clip.name + " t=" + str(time) + ": comprimento alterado em " + pair.target)
				return passed
			passed += 1
	print("UPPER_BODY ", gender, " ", side, " ", clip.name, " checks=", passed)
	return passed

func _run() -> void:
	var source_data := await _load_rig(GIRUSH_PATH)
	if source_data.is_empty():
		_fail("não foi possível carregar GLB Girush")
		return
	var source: Skeleton3D = source_data.skeleton
	var players: Array = source_data.players
	if players.is_empty():
		_fail("AnimationPlayer ausente no Girush")
		return
	var player: AnimationPlayer = players[0]
	var expected := 0
	var passed := 0

	for gender in BASES:
		var target_data := await _load_rig(BASES[gender])
		if target_data.is_empty():
			_fail("não foi possível carregar base " + gender)
			return
		var target: Skeleton3D = target_data.skeleton
		var modifier := ModifierScript.new()
		target.add_child(modifier)
		for side in SIDES:
			if not _validate_hierarchy(target, side, gender):
				return
			var mappings := _mappings(side)
			if mappings.size() != BONES.size():
				_fail("mapeamento incompleto para " + gender + " " + side)
				return
			if not modifier.configurar(source, mappings):
				_fail(gender + " " + side + ": modificador rejeitou mapeamento: " + str(modifier.ultimo_relatorio))
				return
			for clip in CLIPS:
				var clip_path := _find_animation(player, clip.name)
				if clip_path.is_empty():
					_fail("clip não encontrado: " + clip.name)
					return
				var count: int = int(clip.times.size()) * BONES.size()
				expected += count
				var before := passed
				passed += _run_clip(source, player, target, modifier, gender, side, clip, clip_path)
				if passed - before != count:
					return
		modifier.queue_free()
		target_data.instance.queue_free()
		await process_frame

	source_data.instance.queue_free()
	await process_frame
	if passed != expected:
		_fail("esperadas " + str(expected) + " comparações; aprovadas " + str(passed))
		return
	print("REAL_UPPER_BODY_RETARGET_TEST: PASS (" + str(passed) + "/" + str(expected) + " comparações)")
	print("UPPER_BODY_POLICY: rests e comprimentos do destino preservados; comparação angular relativa à pose de repouso.")
	quit(0)

# CI trigger: test real upper-limb chains against imported source clips.
