extends SceneTree

const ModifierScript = preload("res://scripts/3d/retarget_skeleton_modifier_3d.gd")
const GIRUSH_PATH := "res://assets/characters/girush_stylized_humanoid/prepared/girush_human_yw.glb"
const BASES := {
	"masculina": "res://assets/characters/innerscene/base_humanoide/base_masculina.glb",
	"feminina": "res://assets/characters/innerscene/base_humanoide/base_feminina.glb"
}
# Girush não possui uma cadeia cervical separada: a rotação da cabeça
# é distribuída progressivamente pelos três ossos cervicais do destino e cabeça.
const CHAIN := [
	{"target": "neck01", "fraction": 0.25},
	{"target": "neck02", "fraction": 0.25},
	{"target": "neck03", "fraction": 0.25},
	{"target": "head", "fraction": 0.25}
]
const CLIPS := [
	{"name": "stand_free", "times": [0.08, 0.20, 0.32, 0.44, 0.56, 0.68, 0.80]},
	{"name": "run", "times": [0.08, 0.20, 0.32, 0.44, 0.56, 0.68, 0.80, 0.92, 1.04, 1.16]},
	{"name": "run_armed", "times": [0.08, 0.20, 0.32, 0.44, 0.56, 0.68, 0.80, 0.92, 1.04, 1.16]}
]
const SYNTHETIC_TURNS := [
	{"axis": Vector3.RIGHT, "angle": 32.0},
	{"axis": Vector3.UP, "angle": -27.0},
	{"axis": Vector3.FORWARD, "angle": 19.0}
]
const ANGLE_TOLERANCE := deg_to_rad(1.0)
const LENGTH_TOLERANCE := 0.0001

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	push_error("REAL_NECK_HEAD_RETARGET_TEST: " + message)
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
	if source.find_bone("head") < 0:
		_fail("osso head ausente na fonte Girush")
		return false
	var expected_parents := [
		["neck01", "spine01"],
		["neck02", "neck01"],
		["neck03", "neck02"],
		["head", "neck03"]
	]
	for pair in expected_parents:
		var child := target.find_bone(pair[0])
		var parent := target.find_bone(pair[1])
		if child < 0 or parent < 0 or target.get_bone_parent(child) != parent:
			_fail("cadeia cervical destino descontínua: " + str(pair))
			return false
	return true

func _mappings() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item in CHAIN:
		result.append({
			"source": "head",
			"target": item.target,
			"chain_id": "girush_head_to_innerscene_neck",
			"rotation_fraction": item.fraction
		})
	return result

func _validate_pose(source: Skeleton3D, target: Skeleton3D, modifier, descricao_caso: String) -> int:
	target.reset_bone_poses()
	target.force_update_all_bone_transforms()
	var lengths_before: Dictionary = {}
	for item in CHAIN:
		var index := target.find_bone(item.target)
		var parent := target.get_bone_parent(index)
		if parent < 0:
			_fail(descricao_caso + ": destino sem pai em " + item.target)
			return 0
		lengths_before[item.target] = target.get_bone_global_pose(parent).origin.distance_to(target.get_bone_global_pose(index).origin)

	var source_delta := _delta(source, "head")
	if not modifier.aplicar_retarget():
		_fail(descricao_caso + ": aplicação rejeitada: " + str(modifier.ultimo_relatorio))
		return 0
	target.force_update_all_bone_transforms()

	var cumulative := 0.0
	var passed := 0
	for item in CHAIN:
		cumulative += float(item.fraction)
		var expected_delta := Quaternion.IDENTITY.slerp(source_delta, cumulative).normalized()
		var actual_delta := _delta(target, item.target)
		var error := actual_delta.angle_to(expected_delta)
		if error > ANGLE_TOLERANCE:
			_fail(descricao_caso + ": " + item.target + " distribuição acumulada " + str(cumulative) + " erro=" + str(rad_to_deg(error)) + " graus")
			return passed
		var index := target.find_bone(item.target)
		var parent := target.get_bone_parent(index)
		var length_after := target.get_bone_global_pose(parent).origin.distance_to(target.get_bone_global_pose(index).origin)
		if absf(length_after - float(lengths_before[item.target])) > LENGTH_TOLERANCE:
			_fail(descricao_caso + ": comprimento do destino alterado em " + item.target)
			return passed
		passed += 1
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
	var total_passed := 0
	var expected_total := 0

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
		if not modifier.configurar(source, _mappings()):
			_fail(gender + ": modificador rejeitou a distribuição cervical: " + str(modifier.ultimo_relatorio))
			return

		for clip_data in CLIPS:
			var clip_path := _find_animation(player, clip_data.name)
			if clip_path.is_empty():
				_fail("clip não encontrado: " + clip_data.name)
				return
			for time in clip_data.times:
				player.stop()
				source.reset_bone_poses()
				source.force_update_all_bone_transforms()
				player.play(clip_path)
				player.advance(float(time))
				source.force_update_all_bone_transforms()
				var descricao_caso: String = gender + " " + str(clip_data.name) + " t=" + str(time)
				var count := _validate_pose(source, target, modifier, descricao_caso)
				if count != CHAIN.size():
					return
				total_passed += count
				expected_total += CHAIN.size()
			print("NECK_HEAD_ANIMATION ", gender, " ", clip_data.name, " checks=", clip_data.times.size() * CHAIN.size())

		# Três rotações controladas em eixos distintos garantem que a cadeia
		# distribua movimento real, mesmo se os clips locomotores quase não moverem a cabeça.
		player.stop()
		for turn in SYNTHETIC_TURNS:
			source.reset_bone_poses()
			source.force_update_all_bone_transforms()
			var head_index := source.find_bone("head")
			var head_pose := source.get_bone_pose(head_index)
			head_pose.basis = head_pose.basis * Basis(Quaternion(turn.axis, deg_to_rad(float(turn.angle))))
			source.set_bone_pose(head_index, head_pose)
			source.force_update_all_bone_transforms()
			var descricao_caso: String = gender + " synthetic_head_turn axis=" + str(turn.axis) + " angle=" + str(turn.angle)
			var count := _validate_pose(source, target, modifier, descricao_caso)
			if count != CHAIN.size():
				return
			total_passed += count
			expected_total += CHAIN.size()
		print("NECK_HEAD_SYNTHETIC ", gender, " checks=", SYNTHETIC_TURNS.size() * CHAIN.size())

		modifier.queue_free()
		target_data.instance.queue_free()
		await process_frame

	source_data.instance.queue_free()
	await process_frame
	if total_passed != expected_total or expected_total != 240:
		_fail("esperadas 240 comparações; realizadas " + str(total_passed) + "/" + str(expected_total))
		return
	print("REAL_NECK_HEAD_RETARGET_TEST: PASS (" + str(total_passed) + "/240 comparações)")
	print("NECK_HEAD_POLICY: rotação de head Girush distribuída em neck01/02/03/head; rests e comprimentos Innerscene preservados.")
	quit(0)
