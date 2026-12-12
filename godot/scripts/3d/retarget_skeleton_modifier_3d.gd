extends SkeletonModifier3D
class_name RetargetSkeletonModifier3D

## Protótipo de runtime: transfere deltas relativos à rest pose entre dois Skeleton3D.
## Este modificador deve ser filho do Skeleton3D de DESTINO.
## Só processa pares explicitamente aprovados; não infere anatomia por nome.
## O esqueleto fonte deve estar sendo animado por seu AnimationMixer/AnimationPlayer.

const TransformMath = preload("res://scripts/3d/retarget_transform_3d.gd")

var skeleton_origem: Skeleton3D
var mapeamentos: Array[Dictionary] = []
var ultimo_relatorio: Dictionary = {}


func configurar(origem: Skeleton3D, pares: Array[Dictionary]) -> bool:
	if origem == null:
		push_error("Retarget: Skeleton3D de origem não informado.")
		return false
	if pares.is_empty():
		push_error("Retarget: nenhum par anatômico explicitamente aprovado.")
		return false
	skeleton_origem = origem
	mapeamentos = pares.duplicate(true)
	return _validar_mapeamentos()


func _validate_bone_names() -> void:
	_validar_mapeamentos()


func _process_modification_with_delta(_delta: float) -> void:
	aplicar_retarget()


## Exposto para testes e ferramentas de laboratório; no jogo, o Skeleton3D chama o modificador.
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

		# Transforms são relativos ao frame do respectivo Skeleton3D.
		var origem_repouso := skeleton_origem.get_bone_global_rest(idx_origem)
		var origem_pose := skeleton_origem.get_bone_global_pose(idx_origem)
		var destino_repouso := destino.get_bone_global_rest(idx_destino)
		var permitir_translacao := bool(par.get("retarget_translation", false))
		var escala_translacao := float(par.get("translation_scale", 1.0))

		var destino_pose_global := TransformMath.transferir_pose_global(
			origem_repouso,
			origem_pose,
			destino_repouso,
			permitir_translacao,
			escala_translacao
		)

		var pai_destino := destino.get_bone_parent(idx_destino)
		var destino_pose_local := destino_pose_global
		if pai_destino >= 0:
			var pai_pose_global := destino.get_bone_global_pose(pai_destino)
			destino_pose_local = TransformMath.converter_global_para_local(
				pai_pose_global,
				destino_pose_global
			)
		destino.set_bone_pose(idx_destino, destino_pose_local)
		aplicados += 1

	ultimo_relatorio = {
		"aplicados": aplicados,
		"falhas": falhas,
		"total": mapeamentos.size()
	}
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
