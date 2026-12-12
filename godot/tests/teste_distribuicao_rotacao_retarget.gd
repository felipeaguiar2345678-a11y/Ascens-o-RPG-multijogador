extends SceneTree

const TransformMath = preload("res://scripts/3d/retarget_transform_3d.gd")

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	push_error("RETARGET_ROTATION_DISTRIBUTION_TEST: " + message)
	quit(1)

func _compose(parts: Array[Quaternion]) -> Quaternion:
	var result := Quaternion.IDENTITY
	for part in parts:
		result = (result * part).normalized()
	return result

func _run() -> void:
	var cases := [
		{"axis": Vector3.RIGHT, "angle": 0.35, "weights": [0.2, 0.3, 0.5]},
		{"axis": Vector3.UP, "angle": 1.1, "weights": [2.0, 3.0, 5.0]},
		{"axis": Vector3(1.0, 2.0, -0.5).normalized(), "angle": 2.2, "weights": [1.0, 1.0, 1.0, 1.0]},
		{"axis": Vector3(0.2, -0.7, 0.4).normalized(), "angle": -0.8, "weights": [0.1, 0.2, 0.3, 0.4]}
	]
	var max_error := 0.0
	for i in cases.size():
		var item: Dictionary = cases[i]
		var expected := Quaternion(item.axis, item.angle).normalized()
		var parts: Array[float] = []
		for weight in item.weights:
			parts.append(float(weight))
		var distributed := TransformMath.distribuir_rotacao_cadeia(expected, parts)
		if distributed.size() != parts.size():
			_fail("quantidade de segmentos incorreta no caso " + str(i))
			return
		var actual := _compose(distributed)
		var error := actual.angle_to(expected)
		max_error = maxf(max_error, error)
		if error > 0.0001:
			_fail("composição não recompôs rotação no caso %d; erro_rad=%f" % [i, error])
			return

	var invalid_negative: Array[float] = [0.5, -0.1, 0.6]
	var invalid_zero: Array[float] = [0.0, 0.0]
	var invalid_empty: Array[float] = []
	if not TransformMath.distribuir_rotacao_cadeia(Quaternion(Vector3.UP, 0.5), invalid_negative).is_empty():
		_fail("peso negativo foi aceito")
		return
	if not TransformMath.distribuir_rotacao_cadeia(Quaternion(Vector3.UP, 0.5), invalid_zero).is_empty():
		_fail("soma de pesos zero foi aceita")
		return
	if not TransformMath.distribuir_rotacao_cadeia(Quaternion(Vector3.UP, 0.5), invalid_empty).is_empty():
		_fail("lista vazia foi aceita")
		return

	print("RETARGET_ROTATION_DISTRIBUTION_TEST: PASS")
	print("cases=4 invalid_cases=3 max_error_rad=", max_error)
	quit(0)
