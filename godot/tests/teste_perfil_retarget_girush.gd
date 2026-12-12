extends SceneTree

const ModifierScript = preload("res://scripts/3d/retarget_skeleton_modifier_3d.gd")
const PERFIL_PATH := "res://assets/characters/retargeting/girush_innerscene_retarget_profile.json"
const GIRUSH_PATH := "res://assets/characters/girush_stylized_humanoid/prepared/girush_human_yw.glb"
const BASES := {
	"masculina": "res://assets/characters/innerscene/base_humanoide/base_masculina.glb",
	"feminina": "res://assets/characters/innerscene/base_humanoide/base_feminina.glb"
}

func _initialize() -> void:
	call_deferred("_executar")


func _coletar(no: Node, esqueletos: Array[Skeleton3D], malhas: Array[MeshInstance3D], players: Array[AnimationPlayer]) -> void:
	if no is Skeleton3D:
		esqueletos.append(no)
	if no is MeshInstance3D and no.mesh != null and no.skin != null:
		malhas.append(no)
	if no is AnimationPlayer:
		players.append(no)
	for filho in no.get_children():
		_coletar(filho, esqueletos, malhas, players)


func _localizar_animacao(player: AnimationPlayer, esperado: String) -> String:
	for nome in player.get_animation_list():
		if nome == esperado or nome.ends_with("/" + esperado) or nome.ends_with(":" + esperado):
			return nome
	return ""


func _testar_animacao_real(player: AnimationPlayer, skeleton: Skeleton3D, nome_esperado: String, falhas: Array[String]) -> void:
	var nome := _localizar_animacao(player, nome_esperado)
	if nome.is_empty():
		falhas.append("Animação " + nome_esperado + " não foi encontrada no AnimationPlayer do Girush.")
		return
	player.stop()
	# Cada clip começa da pose neutra para não herdar resíduos do clip anterior.
	skeleton.reset_bone_poses()
	skeleton.force_update_all_bone_transforms()
	player.play(nome)
	player.advance(0.35)
	skeleton.force_update_all_bone_transforms()
	var ossos_movidos := 0
	for indice in range(skeleton.get_bone_count()):
		var pose := skeleton.get_bone_global_pose(indice)
		var repouso := skeleton.get_bone_global_rest(indice)
		if not pose.is_equal_approx(repouso):
			ossos_movidos += 1
	if ossos_movidos == 0:
		falhas.append("A animação " + nome_esperado + " foi iniciada, mas não alterou nenhuma pose óssea.")
	else:
		print("Animação real ", nome_esperado, " (", nome, "): ", ossos_movidos, " ossos com pose diferente do repouso.")


func _testar_retarget_com_rig_real(player: AnimationPlayer, origem: Skeleton3D, destino: Skeleton3D, rotulo: String, falhas: Array[String]) -> void:
	var clip := _localizar_animacao(player, "run")
	if clip.is_empty():
		falhas.append(rotulo + ": clip run ausente para integração real.")
		return
	player.stop()
	origem.reset_bone_poses()
	destino.reset_bone_poses()
	origem.force_update_all_bone_transforms()
	destino.force_update_all_bone_transforms()
	player.play(clip)
	player.advance(0.35)
	origem.force_update_all_bone_transforms()

	# Pares candidatos usados apenas para testar a integração dos dois Skeleton3D reais.
	# Não são promovidos a mapeamento anatômico definitivo pelo teste.
	var candidatos: Array[Dictionary] = [
		{"source": "Humerus.L", "target": "upperarm01.L"},
		{"source": "Humerus.R", "target": "upperarm01.R"},
		{"source": "LowerArm.L", "target": "lowerarm01.L"},
		{"source": "LowerArm.R", "target": "lowerarm01.R"},
		{"source": "Femur.L", "target": "upperleg01.L"},
		{"source": "Femur.R", "target": "upperleg01.R"},
		{"source": "Tibia.L", "target": "lowerleg01.L"},
		{"source": "Tibia.R", "target": "lowerleg01.R"},
		{"source": "Spine1", "target": "spine05"},
		{"source": "head", "target": "head"}
	]
	var pares: Array[Dictionary] = []
	for par in candidatos:
		if origem.find_bone(StringName(par.source)) >= 0 and destino.find_bone(StringName(par.target)) >= 0:
			pares.append(par)
	if pares.size() != candidatos.size():
		falhas.append(rotulo + ": apenas " + str(pares.size()) + "/" + str(candidatos.size()) + " pares candidatos existem nos Skeleton3D reais.")
	if pares.is_empty():
		falhas.append(rotulo + ": nenhum par candidato encontrado nos Skeleton3D reais.")
		player.stop()
		return

	var modifier = ModifierScript.new()
	destino.add_child(modifier)
	if not modifier.configurar(origem, pares):
		falhas.append(rotulo + ": modificador rejeitou pares candidatos reais.")
		modifier.queue_free()
		player.stop()
		return
	if not modifier.aplicar_retarget():
		falhas.append(rotulo + ": aplicação em Skeleton3D real falhou: " + str(modifier.ultimo_relatorio))
		modifier.queue_free()
		player.stop()
		return
	destino.force_update_all_bone_transforms()

	var fontes_em_movimento := 0
	var destinos_movidos := 0
	for par in pares:
		var idx_origem := origem.find_bone(StringName(par.source))
		var idx_destino := destino.find_bone(StringName(par.target))
		var pose_origem := origem.get_bone_global_pose(idx_origem)
		var rest_origem := origem.get_bone_global_rest(idx_origem)
		if pose_origem.is_equal_approx(rest_origem):
			continue
		fontes_em_movimento += 1
		var pose_destino := destino.get_bone_global_pose(idx_destino)
		var rest_destino := destino.get_bone_global_rest(idx_destino)
		if not pose_destino.is_equal_approx(rest_destino):
			destinos_movidos += 1
	if fontes_em_movimento == 0:
		falhas.append(rotulo + ": run não moveu nenhum dos ossos candidatos selecionados.")
	elif destinos_movidos != fontes_em_movimento:
		falhas.append(rotulo + ": transferência parcial: " + str(destinos_movidos) + "/" + str(fontes_em_movimento) + " destinos acompanharam ossos-fonte animados.")
	else:
		print("Integração real ", rotulo, ": ", destinos_movidos, "/", fontes_em_movimento,
			" ossos candidatos animados transferidos; ", pares.size(), "/", candidatos.size(), " pares estruturais disponíveis.")
	modifier.queue_free()
	player.stop()
	origem.reset_bone_poses()
	destino.reset_bone_poses()
	destino.force_update_all_bone_transforms()


func _instanciar_esqueleto(caminho: String, rotulo: String, falhas: Array[String]) -> Dictionary:
	var packed := load(caminho) as PackedScene
	if packed == null:
		falhas.append(rotulo + ": cena não importada: " + caminho)
		return {}
	var instancia := packed.instantiate()
	root.add_child(instancia)
	await process_frame
	var esqueletos: Array[Skeleton3D] = []
	var malhas: Array[MeshInstance3D] = []
	var players: Array[AnimationPlayer] = []
	_coletar(instancia, esqueletos, malhas, players)
	if esqueletos.is_empty():
		falhas.append(rotulo + ": nenhum Skeleton3D encontrado.")
		instancia.queue_free()
		return {}
	var principal: Skeleton3D = esqueletos[0]
	for candidato in esqueletos:
		if candidato.get_bone_count() > principal.get_bone_count():
			principal = candidato
	return {"instance": instancia, "skeleton": principal, "meshes": malhas, "players": players}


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
	if (girush["meshes"] as Array).is_empty():
		falhas.append("Girush não apresentou MeshInstance3D com Skin no import do Godot.")
	var players_girush: Array = girush.get("players", [])
	if players_girush.is_empty():
		falhas.append("Girush não apresentou AnimationPlayer no import do Godot.")
	else:
		var player_girush: AnimationPlayer = players_girush[0]
		var nomes_animacao := player_girush.get_animation_list()
		print("Animações importadas do Girush: ", nomes_animacao)
		for esperada in ["stand_free", "run", "run_armed"]:
			_testar_animacao_real(player_girush, girush_skeleton, esperada, falhas)

	var bases: Dictionary = {}
	for genero in BASES:
		var base := await _instanciar_esqueleto(BASES[genero], "Innerscene " + genero, falhas)
		if base.is_empty():
			continue
		bases[genero] = base
		var skeleton: Skeleton3D = base["skeleton"]
		if skeleton.get_bone_count() != 163:
			falhas.append("Innerscene " + genero + " deveria conter 163 ossos; encontrado: " + str(skeleton.get_bone_count()))
		if (base["meshes"] as Array).is_empty():
			falhas.append("Innerscene " + genero + " não apresentou MeshInstance3D com Skin no import do Godot.")

	# Exercita o modificador com Skeleton3D e animação importados de GLB real.
	# Os pares continuam candidatos de integração, não anatomia liberada.
	if not players_girush.is_empty():
		for genero in bases:
			var base_real: Dictionary = bases[genero]
			_testar_retarget_com_rig_real(
				players_girush[0], girush_skeleton, base_real["skeleton"],
				"Innerscene " + genero, falhas
			)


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


	# O bloco de dedos é aninhado no JSON e não é percorrido pelo loop genérico acima.
	# Validar explicitamente as cinco cadeias da fonte e os 15 ossos de cada mão no destino.
	var dedos: Dictionary = grupos.get("fingers", {})
	var cadeias: Dictionary = dedos.get("source_chains", {})
	var cadeias_verificadas := 0
	for lado in ["L", "R"]:
		var lista: Array = cadeias.get(lado, [])
		if lista.size() != 5:
			falhas.append("Girush deveria declarar cinco cadeias de dedos no lado " + lado + ".")
			continue
		for cadeia in lista:
			if not cadeia is Array or cadeia.size() != 3:
				falhas.append("Cadeia de dedo inválida no lado " + lado + ": " + str(cadeia))
				continue
			for nome_osso in cadeia:
				if girush_skeleton.find_bone(str(nome_osso)) < 0:
					falhas.append("Girush não contém osso de dedo declarado: " + str(nome_osso))
				else:
					cadeias_verificadas += 1
		for genero in bases:
			var target_dedos: Skeleton3D = bases[genero]["skeleton"]
			for dedo in range(1, 6):
				for segmento in range(1, 4):
					var nome_destino := "finger%d-%d.%s" % [dedo, segmento, lado]
					if target_dedos.find_bone(nome_destino) < 0:
						falhas.append("Innerscene " + genero + " não contém osso de dedo: " + nome_destino)
			for metacarpo in range(1, 5):
				var nome_metacarpo := "metacarpal%d.%s" % [metacarpo, lado]
				if target_dedos.find_bone(nome_metacarpo) < 0:
					falhas.append("Innerscene " + genero + " não contém metacarpo: " + nome_metacarpo)

	if pares_verificados < 15:
		falhas.append("Poucos pares anatômicos foram verificados: " + str(pares_verificados))

	print("Auditoria estrutural: Girush=", girush_skeleton.get_bone_count(),
		" ossos; pares verificados=", pares_verificados,
		"; ossos de dedos verificados=", cadeias_verificadas,
		"; malhas com Skin Girush=", (girush["meshes"] as Array).size(),
		"; malhas com Skin masculina=", ((bases.get("masculina", {}).get("meshes", [])) as Array).size(),
		"; malhas com Skin feminina=", ((bases.get("feminina", {}).get("meshes", [])) as Array).size(),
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
