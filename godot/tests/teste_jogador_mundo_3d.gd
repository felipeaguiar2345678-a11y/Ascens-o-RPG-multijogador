extends SceneTree

const CENA_JOGADOR: PackedScene = preload("res://scenes/3d/jogador_mundo_3d.tscn")
const CONTRATO = preload("res://scripts/3d/contrato_espacial_3d.gd")


func _initialize() -> void:
	_testar()


func _testar() -> void:
	var falhas: Array[String] = []
	var jogador := CENA_JOGADOR.instantiate() as CharacterBody3D
	if jogador == null:
		push_error("Cena do jogador 3D não instancia CharacterBody3D.")
		quit(1)
		return
	root.add_child(jogador)
	await process_frame
	await physics_frame

	if jogador.get_script() != load("res://scripts/3d/jogador_3d.gd"):
		falhas.append("Controlador do jogador 3D não está ligado à cena.")
	if jogador.get_node_or_null("Colisao") == null:
		falhas.append("Colisão física do jogador não existe.")
	if jogador.get_node_or_null("VisualRoot") == null:
		falhas.append("Ponto de montagem do modelo humanoide não existe.")
	if jogador.get_node_or_null("CameraRig/Camera3D") == null:
		falhas.append("Câmera de terceira pessoa não existe na cena do jogador.")
	else:
		var camera := jogador.get_node("CameraRig/Camera3D") as Camera3D
		if camera.projection != Camera3D.PROJECTION_PERSPECTIVE:
			falhas.append("A câmera do jogador não está em perspectiva.")

	var perfil_gigante := {
		"racaId":"gigante",
		"aparenciaId":"masc_cabelo_prateado",
		"sexo":"masculino",
		"anatomiaRacial":{"altura":1.35,"porte":"colossal","orelhas":"humanas","chifres":"nenhum","asas":"nenhuma","cauda":"nenhuma"},
		"equipamentos":{"cabeca":"","torso":"","pernas":"","pes":"","mao_principal":"","mao_secundaria":""}
	}
	var avatar: Node3D = jogador.configurar_perfil_visual(perfil_gigante)
	if avatar == null or avatar.name != "AvatarPersonagem3D":
		falhas.append("Jogador 3D não aplicou o perfil espacial recebido.")
	elif not is_equal_approx(avatar.scale.y, 1.35):
		falhas.append("Avatar do jogador não preservou a altura racial do gigante.")
	var colisao_gigante := jogador.get_node("Colisao") as CollisionShape3D
	var forma_gigante := colisao_gigante.shape as CapsuleShape3D
	if forma_gigante == null:
		falhas.append("Colisão do gigante deixou de ser uma cápsula.")
	elif not is_equal_approx(forma_gigante.height, 1.8 * 1.35):
		falhas.append("Colisão física não acompanhou a altura do gigante.")
	elif not is_equal_approx(colisao_gigante.position.y, forma_gigante.height * 0.5):
		falhas.append("Centro da colisão não foi reposicionado após escalar o gigante.")

	var snapshot: Dictionary = jogador.criar_snapshot_espacial()
	if not CONTRATO.validar_snapshot(snapshot):
		falhas.append("Jogador não produz snapshot espacial 3D válido.")
	elif not CONTRATO.posicao_de_snapshot(snapshot).is_equal_approx(jogador.global_position):
		falhas.append("Snapshot não preserva a posição global do jogador.")

	jogador.queue_free()
	await process_frame
	if not falhas.is_empty():
		for falha in falhas:
			push_error(falha)
		quit(1)
		return
	print("OK: cena modular do jogador 3D, colisão, suporte visual, câmera em perspectiva e snapshot.")
	quit(0)
