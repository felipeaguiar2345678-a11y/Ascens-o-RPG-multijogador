extends SceneTree

const PERFIL_PATH := "res://assets/characters/retargeting/girush_innerscene_retarget_profile.json"
const GIRUSH_PATH := "res://assets/characters/girush_stylized_humanoid/prepared/girush_human_yw.glb"
const BASES := {
	"masculina": "res://assets/characters/innerscene/base_humanoide/base_masculina.glb",
	"feminina": "res://assets/characters/innerscene/base_humanoide/base_feminina.glb"
}

func _initialize() -> void:
	call_deferred("_executar")


func _coletar(no: Node, esqueletos: Array[ Skeleton3D ], malhas: Array[ MeshInstance3D ]) -> void:
	if no is Skeleton3D:
		esqueletos.append(no)
	if no is MeshInstance3D and no.mesh != null and no.skin != null:
		malhas.append(no)
	for filho in no.get_children():
		_coletar(filho, esqueletos, malhas)


func _instanciar_esqueleto(caminho: String, rotulo: String, falhas: Array[String]) -> Dictionary:
	var packed := load(caminho) as PackedScene
	if packed == null:
		falhas.append(rotulo + ": cena não importada: " + caminho)
		return {}
	var instancia := packed.instantiate()
	root.add_child(instancia)
	await process_frame
	var esqueletos: Array[ Skeleton3D ] = []
	var malhas: Array[ MeshInstance3D ] = []
	_coletar(instancia, esqueletos, malhas)
	if esqueletos.is_empty():
		falhas.append(rotulo + ": nenhum Skeleton3D encontrado.")
		instancia.queue_free()
		return {}
	var principal: Skeleton3D = esqueletos[0]
	for candidato in esqueletos:
		if candidato.get_bone_count() > principal.get_bone_count():
			principal = candidato
	return {"instance": instancia, "skeleton": principal, "meshes": malhas}


func _executar() -> void:
	var falhas: Array[String] = []
	var perfil := JSON.parse_string(FileAccess.get_file_as_string(PERFIL_PATH)) as Dictionary
	if perfil.is_empty():
		push_error("Perfil de retargeting ausente ou inválido: " + PERFIL_PATH)
		quit(1)
		return

	var girush := await _instanciar_esqueleto(GIRUSH_PATH, "Girush", falhas)
	if girush.is_empty():
		_finalizar(falhas)
		return
	var girush_skeleton: Skeleton3D = girush["skeleton"]
	if girush_skeleton.get_bone_count() != 65:
		falhas.append("Girush deveria conter 65 ossos; encontrado: " + str(girush_skeleton.get_bone_count()))

	var bases: Dictionary = {}
	for genero in BASES:
		var base := await _instanciar_esqueleto(BASES[genero], "Innerscene " + genero, falhas)
		if base.is_empty():
			continue
		bases[genero] = base
		var skeleton: Skeleton3D = base["skeleton"]
		if skeleton.get_bone_count() != 163:
			falhas.append("Innerscene " + genero + " deveria conter 163 ossos; encontrado: " + str(skeleton.get_bone_count()))

	var grupos: Dictionary = perfil.get("groups", {})
	var pares_verificados := 0
	for nome_grupo in grupos:
		var entradas = grupos[nome_grupo]
		if not entradas is Array:
			continue
		for par in entradas:
			if not par is Dictionary:
				continue
			var destino := str(par.get("target", ""))
			var source_value = par.get("source")
			var confianca := str(par.get("confidence", ""))
			if source_value == null or destino.is_empty() or confianca == "unmapped":
				continue
			var origem := str(source_value)
			if girush_skeleton.find_bone(origem) < 0:
				falhas.append("Girush não contém osso mapeado: " + origem + " (" + nome_grupo + ")")
				continue
			# Sockets são aliases/pontos de anexação, não ossos MakeHuman.
			# Validamos o osso-fonte que ancora cada socket, sem exigir destino anatômico.
			if nome_grupo == "equipment_sockets":
				continue
			for genero in bases:
				var target: Skeleton3D = bases[genero]["skeleton"]
				if target.find_bone(destino) < 0:
					falhas.append("Innerscene " + genero + " não contém destino anatômico: " + destino)
			pares_verificados += 1

	if pares_verificados < 15:
		falhas.append("Poucos pares anatômicos foram verificados: " + str(pares_verificados))

	print("Auditoria estrutural: Girush=", girush_skeleton.get_bone_count(),
		" ossos; pares verificados=", pares_verificados,
		"; bases Innerscene carregadas=", bases.size(), ".")
	print("ATENÇÃO: esta auditoria verifica presença estrutural, não comprova deformação em movimento.")

	girush["instance"].queue_free()
	for genero in bases:
		bases[genero]["instance"].queue_free()
	await process_frame
	_finalizar(falhas)


func _finalizar(falhas: Array[String]) -> void:
	if not falhas.is_empty():
		for falha in falhas:
			push_error(falha)
		quit(1)
		return
	print("OK: perfil e esqueletos carregados; deformação ainda requer teste de animação.")
	quit(0)
