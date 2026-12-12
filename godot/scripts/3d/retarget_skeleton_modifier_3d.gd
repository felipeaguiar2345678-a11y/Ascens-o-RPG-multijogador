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
	# Configuração transacional: uma tentativa inválida não pode destruir
	# um perfil anterior que já estava funcionando.
	var origem_anterior := skeleton_origem
	var mapeamentos_anteriores := mapeamentos.duplicate(true)
	skeleton_origem = origem
	mapeamentos = pares.duplicate(true)
	if not _validar_mapeamentos():
		skeleton_origem = origem_anterior
		mapeamentos = mapeamentos_anteriores
		return false
	# Garante que os pais sejam aplicados antes dos filhos, mesmo se o perfil
	# anatômico vier em outra ordem.
	mapeamentos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _profundidade_destino(StringName(a.get("target", ""))) < _profundidade_destino(StringName(b.get("target", "")))
	)
	return true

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
	# Cache dos transforms globais já resolvidos nesta passada: filhos usam
	# o pai retargeteado sem depender de uma atualização intermediária do Skeleton3D.
	var poses_destino_calculadas: Dictionary = {}
	var fracoes_acumuladas_cadeia: Dictionary = {}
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
		var cadeia_id := String(par.get("chain_id", ""))
		var fracao_atual := float(par.get("rotation_fraction", 1.0))
		var fracao_acumulada := fracao_atual
		if not cadeia_id.is_empty():
			fracao_acumulada = float(fracoes_acumuladas_cadeia.get(cadeia_id, 0.0)) + fracao_atual
			fracoes_acumuladas_cadeia[cadeia_id] = fracao_acumulada
		var destino_pose_global := TransformMath.transferir_pose_global(
			origem_repouso, origem_pose, destino_repouso, false, 1.0,
			fracao_acumulada
		)

		# A articulação filha acompanha o pai já retargeteado usando seu offset local de repouso.
		var pai_destino := destino.get_bone_parent(idx_destino)
		var pai_pose_global := Transform3D.IDENTITY
		if pai_destino >= 0:
			if poses_destino_calculadas.has(pai_destino):
				pai_pose_global = poses_destino_calculadas[pai_destino]
			else:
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
		poses_destino_calculadas[idx_destino] = destino_pose_global
		aplicados += 1

	ultimo_relatorio = {"aplicados": aplicados, "falhas": falhas, "total": mapeamentos.size()}
	return falhas.is_empty() and aplicados == mapeamentos.size()

func _profundidade_destino(nome: StringName) -> int:
	var destino := get_skeleton()
	if destino == null:
		return -1
	var indice := destino.find_bone(nome)
	if indice < 0:
		return -1
	var profundidade := 0
	var pai := destino.get_bone_parent(indice)
	while pai >= 0:
		profundidade += 1
		pai = destino.get_bone_parent(pai)
	return profundidade


func _validar_mapeamentos() -> bool:
	var destino := get_skeleton()
	if destino == null or skeleton_origem == null:
		return false
	var vistos_origem: Dictionary = {}
	var vistos_destino: Dictionary = {}
	var somas_cadeia: Dictionary = {}
	var membros_cadeia: Dictionary = {}
	for par in mapeamentos:
		var origem := StringName(par.get("source", ""))
		var alvo := StringName(par.get("target", ""))
		if origem == &"" or alvo == &"":
			push_error("Retarget: par sem nome de origem ou destino.")
			return false
		var cadeia := String(par.get("chain_id", ""))
		if vistos_origem.has(origem):
			if cadeia.is_empty() or String(vistos_origem[origem]) != cadeia:
				push_error("Retarget: origem repetida exige chain_id explícito compartilhado.")
				return false
		if vistos_destino.has(alvo):
			push_error("Retarget: osso de destino duplicado.")
			return false
		if not cadeia.is_empty():
			var fracao := float(par.get("rotation_fraction", -1.0))
			if fracao <= 0.0 or fracao > 1.0:
				push_error("Retarget: rotation_fraction deve estar entre 0 e 1.")
				return false
			somas_cadeia[cadeia] = float(somas_cadeia.get(cadeia, 0.0)) + fracao
			if not membros_cadeia.has(cadeia):
				membros_cadeia[cadeia] = { "source": origem, "targets": [] }
			var grupo: Dictionary = membros_cadeia[cadeia]
			if StringName(grupo["source"]) != origem:
				push_error("Retarget: um chain_id só pode distribuir um único osso de origem.")
				return false
			grupo["targets"].append(alvo)
			membros_cadeia[cadeia] = grupo
		if skeleton_origem.find_bone(origem) < 0 or destino.find_bone(alvo) < 0:
			push_error("Retarget: osso não encontrado: %s -> %s" % [origem, alvo])
			return false
		vistos_origem[origem] = cadeia if not cadeia.is_empty() else "__single__"
		vistos_destino[alvo] = true
	for cadeia_id in somas_cadeia:
		if absf(float(somas_cadeia[cadeia_id]) - 1.0) > 0.001:
			push_error("Retarget: frações da cadeia %s devem somar 1.0." % cadeia_id)
			return false
		var grupo: Dictionary = membros_cadeia[cadeia_id]
		var alvos: Array = grupo["targets"]
		alvos.sort_custom(func(a: StringName, b: StringName) -> bool:
			return _profundidade_destino(a) < _profundidade_destino(b)
		)
		for i in range(1, alvos.size()):
			var indice_atual := destino.find_bone(alvos[i])
			var indice_anterior := destino.find_bone(alvos[i - 1])
			if destino.get_bone_parent(indice_atual) != indice_anterior:
				push_error("Retarget: chain_id %s precisa formar uma cadeia contínua pai-filho." % cadeia_id)
				return false
	return true
