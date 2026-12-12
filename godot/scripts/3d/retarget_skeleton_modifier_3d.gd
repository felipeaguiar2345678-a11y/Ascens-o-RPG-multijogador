extends SkeletonModifier3D
class_name RetargetSkeletonModifier3D

## Protótipo de runtime: transfere deltas relativos à rest pose entre dois Skeleton3D.
## Deve ser filho do Skeleton3D de DESTINO. Só usa pares explícitos; nunca adivinha anatomia.
## O Skeleton3D de origem deve estar recebendo animação de seu AnimationMixer/AnimationPlayer.

const TransformMath = preload("res://scripts/3d/retarget_transform_3d.gd")
var skeleton_origem: Skeleton3D
var mapeamentos: Array[Dictionary] = []
var ultimo_relatorio: Dictionary = {}

func configurar(origem: Skeleton3D, pares: Array[Dictionary]) -> bool:
	if origem == null or pares.is_empty():
		push_error("Retarget: origem e pares anatômicos explícitos são obrigatórios.")
		return false
	skeleton_origem = origem
	mapeamentos = pares.duplicate(true)
	return _validar_mapeamentos()

func _validate_bone_names() -> void:
	_validar_mapeamentos()

func _process_modification_with_delta(_delta: float) -> void:
	aplicar_retarget()

func aplicar_retarget() -> bool:
	var destino := get_skeleton()
	if destino == null or skeleton_origem == null or mapeamentos.is_empty():
		return false
	var aplicados := 0
	var falhas: Array[String] = []
	for par in mapeamentos:
		var nome_origem := StringName(par.get("source", ""))
		var nome_destino := StringName(par.get("target", ""))
		var idx_origem := skeleton_origem.find_bone(nome_origem)
		var idx_destino := destino.find_bone(nome_destino)
		if idx_origem < 0 or idx_destino < 0:
			falhas.append("%s -> %s: osso ausente" % [nome_origem, nome_destino])
			continue

		var origem_repouso := skeleton_origem.get_bone_global_rest(idx_origem)
		var origem_pose := skeleton_origem.get_bone_global_pose(idx_origem)
		var destino_repouso := destino.get_bone_global_rest(idx_destino)
		var destino_pose_global := TransformMath.transferir_pose_global(
			origem_repouso, origem_pose, destino_repouso, false
		)

		# A articulação filha acompanha o pai já retargeteado usando seu offset local de repouso.
		var pai_destino := destino.get_bone_parent(idx_destino)
		var pai_pose_global := Transform3D.IDENTITY
		if pai_destino >= 0:
			pai_pose_global = destino.get_bone_global_pose(pai_destino)
			destino_pose_global.origin = pai_pose_global * destino.get_bone_rest(idx_destino).origin
		else:
			destino_pose_global.origin = destino_repouso.origin

		if bool(par.get("retarget_translation", false)):
			var delta_origem := origem_repouso.basis.orthonormalized().inverse() * (
				origem_pose.origin - origem_repouso.origin
			)
			destino_pose_global.origin += (
				destino_repouso.basis.orthonormalized() * delta_origem
				* float(par.get("translation_scale", 1.0))
			)

		var destino_pose_local := destino_pose_global
		if pai_destino >= 0:
			destino_pose_local = TransformMath.converter_global_para_local(
				pai_pose_global, destino_pose_global
			)
		destino.set_bone_pose(idx_destino, destino_pose_local)
		aplicados += 1

	ultimo_relatorio = {"aplicados": aplicados, "falhas": falhas, "total": mapeamentos.size()}
	return falhas.is_empty() and aplicados == mapeamentos.size()

func _validar_mapeamentos() -> bool:
	var destino := get_skeleton()
	if destino == null or skeleton_origem == null:
		return false
	var vistos_origem: Dictionary = {}
	var vistos_destino: Dictionary = {}
	for par in mapeamentos:
		var origem := StringName(par.get("source", ""))
		var alvo := StringName(par.get("target", ""))
		if origem == &"" or alvo == &"":
			push_error("Retarget: par sem nome de origem ou destino.")
			return false
		if vistos_origem.has(origem) or vistos_destino.has(alvo):
			push_error("Retarget: mapeamento duplicado; use distribuição de cadeia dedicada.")
			return false
		if skeleton_origem.find_bone(origem) < 0 or destino.find_bone(alvo) < 0:
			push_error("Retarget: osso não encontrado: %s -> %s" % [origem, alvo])
			return false
		vistos_origem[origem] = true
		vistos_destino[alvo] = true
	return true
