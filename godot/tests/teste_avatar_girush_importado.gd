extends Node

const ANIMACOES_OBRIGATORIAS := ["run", "run_armed", "stand_free"]

func _ready() -> void:
	call_deferred("_validar")

func _falhar(mensagem: String) -> void:
	push_error("GIRUSH VALIDATION FAILED: " + mensagem)
	get_tree().quit(1)

func _validar() -> void:
	var caminho := "res://assets/characters/girush_stylized_humanoid/prepared/girush_human_yw.glb"
	var cena := load(caminho) as PackedScene
	if cena == null:
		_falhar("GLB não foi importado como PackedScene.")
		return

	var instancia := cena.instantiate()
	add_child(instancia)
	await get_tree().process_frame

	var skeletons: Array[Skeleton3D] = []
	var players: Array[AnimationPlayer] = []
	var meshes: Array[MeshInstance3D] = []
	_coletar(instancia, skeletons, players, meshes)

	if skeletons.is_empty():
		_falhar("Nenhum Skeleton3D foi importado.")
		return
	var maior_contagem_ossos := 0
	for skeleton in skeletons:
		maior_contagem_ossos = maxi(maior_contagem_ossos, skeleton.get_bone_count())
	if maior_contagem_ossos < 50:
		_falhar("Rig contém apenas %d ossos; esperado pelo menos 50." % maior_contagem_ossos)
		return

	var meshes_com_skin := 0
	var total_surface := 0
	var meshes_visiveis := 0
	for mesh_instance in meshes:
		if mesh_instance.mesh == null:
			continue
		total_surface += mesh_instance.mesh.get_surface_count()
		if mesh_instance.visible and mesh_instance.mesh.get_aabb().size.length() > 0.01:
			meshes_visiveis += 1
		if mesh_instance.skin != null and mesh_instance.skin.get_bind_count() > 0:
			meshes_com_skin += 1
	if meshes_com_skin == 0:
		_falhar("Nenhuma MeshInstance3D chegou com Skin e binds de deformação.")
		return
	if total_surface == 0 or meshes_visiveis == 0:
		_falhar("As malhas importadas não possuem superfícies visíveis com geometria.")
		return

	if players.is_empty():
		_falhar("Nenhum AnimationPlayer foi importado.")
		return

	var animacoes_validas := {}
	var player_animacao: AnimationPlayer
	for player in players:
		for nome in player.get_animation_list():
			var animacao := player.get_animation(nome)
			if animacao == null:
				continue
			if animacao.length > 0.0 and animacao.get_track_count() > 0:
				animacoes_validas[nome] = {
					"player": player,
					"animation": animacao
				}
				if player_animacao == null:
					player_animacao = player

	for nome_obrigatorio in ANIMACOES_OBRIGATORIAS:
		if not animacoes_validas.has(nome_obrigatorio):
			_falhar("Animação '%s' ausente, vazia ou sem trilhas." % nome_obrigatorio)
			return

	var teste: Dictionary = animacoes_validas["run"]
	var animacao_run: Animation = teste["animation"]
	var player_run: AnimationPlayer = teste["player"]
	player_run.play("run")
	player_run.seek(0.0, true)
	await get_tree().process_frame
	var pose_inicial := _capturar_pose(skeletons)

	player_run.seek(minf(0.2, animacao_run.length * 0.5), true)
	await get_tree().process_frame
	var pose_animada := _capturar_pose(skeletons)

	if player_run.get_current_animation() != "run":
		_falhar("AnimationPlayer não iniciou a animação run.")
		return
	if player_run.get_current_animation_position() <= 0.0:
		_falhar("A animação run não avançou para uma posição reproduzível.")
		return
	if pose_inicial.size() != pose_animada.size() or pose_inicial.is_empty():
		_falhar("Não foi possível comparar as poses do esqueleto.")
		return

	var ossos_movidos := 0
	for indice in range(pose_inicial.size()):
		if not pose_inicial[indice].is_equal_approx(pose_animada[indice]):
			ossos_movidos += 1
	if ossos_movidos == 0:
		_falhar("A animação run toca, mas não altera nenhuma pose óssea; possível rig/trilhas desconectados.")
		return

	print("GIRUSH GLB VALIDADO: %d ossos; %d malhas; %d malhas com Skin; %d superfícies; %d malhas visíveis." % [
		maior_contagem_ossos, meshes.size(), meshes_com_skin, total_surface, meshes_visiveis
	])
	print("Animações com duração e trilhas: %s" % ", ".join(animacoes_validas.keys()))
	print("Reprodução/seek de 'run': OK; ossos com pose alterada: %d" % ossos_movidos)
	get_tree().quit(0)

func _capturar_pose(skeletons: Array[Skeleton3D]) -> Array[Transform3D]:
	var resultado: Array[Transform3D] = []
	for skeleton in skeletons:
		for indice in range(skeleton.get_bone_count()):
			resultado.append(skeleton.get_bone_pose(indice))
	return resultado

func _coletar(no: Node, skeletons: Array[Skeleton3D], players: Array[AnimationPlayer], meshes: Array[MeshInstance3D]) -> void:
	if no is Skeleton3D:
		skeletons.append(no)
	if no is AnimationPlayer:
		players.append(no)
	if no is MeshInstance3D:
		meshes.append(no)
	for filho in no.get_children():
		_coletar(filho, skeletons, players, meshes)
