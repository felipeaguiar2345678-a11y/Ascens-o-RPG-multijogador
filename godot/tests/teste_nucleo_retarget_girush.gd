extends SceneTree

const Retarget = preload("res://scripts/3d/retarget_transform_3d.gd")

func _initialize() -> void:
	var falhas: Array[String] = []
	_testar_pose_neutra(falhas)
	_testar_rotacao_relativa(falhas)
	_testar_rest_pose_destino(falhas)
	_testar_translacao_controlada(falhas)
	_testar_conversao_global_local(falhas)
	_testar_distribuicao_cadeia(falhas)
	_testar_cadeia_eixo_composto(falhas)
	if not falhas.is_empty():
		for falha in falhas:
			push_error(falha)
		quit(1)
		return
	print("OK: núcleo matemático de retarget — 7 grupos de testes aprovados.")
	print("NOTA: testes numéricos sintéticos; ainda não representam deformação de GLB real.")
	quit(0)


func _testar_pose_neutra(falhas: Array[String]) -> void:
	var origem := Transform3D(Basis.IDENTITY, Vector3(1.0, 2.0, 3.0))
	var destino := Transform3D(Basis(Vector3.UP, 0.4), Vector3(8.0, 1.0, -2.0))
	var resultado := Retarget.transferir_pose_global(origem, origem, destino)
	if resultado.origin.distance_to(destino.origin) > 0.0001:
		falhas.append("Pose neutra alterou a posição de repouso do destino.")
	if resultado.basis.get_rotation_quaternion().angle_to(destino.basis.get_rotation_quaternion()) > 0.0001:
		falhas.append("Pose neutra alterou a orientação de repouso do destino.")


func _testar_rotacao_relativa(falhas: Array[String]) -> void:
	var origem_repouso := Transform3D(Basis(Vector3.UP, 0.3), Vector3.ZERO)
	var delta_rotacao := Basis(Vector3.RIGHT, 0.65)
	var origem_pose := Transform3D(origem_repouso.basis * delta_rotacao, Vector3.ZERO)
	var destino_repouso := Transform3D(Basis(Vector3.FORWARD, -0.8), Vector3(0.0, 1.0, 0.0))
	var resultado := Retarget.transferir_pose_global(origem_repouso, origem_pose, destino_repouso)
	var esperado := (destino_repouso.basis * delta_rotacao).orthonormalized()
	if resultado.basis.get_rotation_quaternion().angle_to(esperado.get_rotation_quaternion()) > 0.001:
		falhas.append("Delta de rotação não foi transferido relativamente à rest pose.")


func _testar_rest_pose_destino(falhas: Array[String]) -> void:
	var origem_repouso := Transform3D(Basis.IDENTITY, Vector3.ZERO)
	var origem_pose := Transform3D(Basis(Vector3.UP, 1.1), Vector3.ZERO)
	var destino_repouso := Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(2.0, 3.0, 4.0))
	var resultado := Retarget.transferir_pose_global(origem_repouso, origem_pose, destino_repouso)
	if resultado.origin.distance_to(destino_repouso.origin) > 0.0001:
		falhas.append("A transferência de rotação deslocou a articulação de destino.")


func _testar_translacao_controlada(falhas: Array[String]) -> void:
	var origem_repouso := Transform3D(Basis.IDENTITY, Vector3.ZERO)
	var origem_pose := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.5, 0.0))
	var destino_repouso := Transform3D(Basis.IDENTITY, Vector3(1.0, 2.0, 3.0))
	var bloqueada := Retarget.transferir_pose_global(origem_repouso, origem_pose, destino_repouso, false)
	var permitida := Retarget.transferir_pose_global(origem_repouso, origem_pose, destino_repouso, true, 2.0)
	if bloqueada.origin.distance_to(destino_repouso.origin) > 0.0001:
		falhas.append("Translação foi aplicada em osso sem permissão.")
	if permitida.origin.distance_to(Vector3(1.0, 3.0, 3.0)) > 0.0001:
		falhas.append("Translação autorizada não respeitou o fator de escala.")


func _testar_conversao_global_local(falhas: Array[String]) -> void:
	var pai := Transform3D(Basis(Vector3.UP, 0.7), Vector3(3.0, 0.0, 2.0))
	var local := Transform3D(Basis(Vector3.RIGHT, 0.4), Vector3(0.0, 1.0, 0.0))
	var global_pose := pai * local
	var recuperado := Retarget.converter_global_para_local(pai, global_pose)
	if recuperado.origin.distance_to(local.origin) > 0.0001:
		falhas.append("Conversão global para local perdeu a posição relativa ao pai.")
	if recuperado.basis.get_rotation_quaternion().angle_to(local.basis.get_rotation_quaternion()) > 0.001:
		falhas.append("Conversão global para local perdeu a orientação relativa ao pai.")


func _testar_distribuicao_cadeia(falhas: Array[String]) -> void:
	var delta := Quaternion(Vector3.RIGHT, 1.2)
	var pesos: Array[float] = [1.0, 2.0, 1.0]
	var partes := Retarget.distribuir_rotacao_cadeia(delta, pesos)
	if partes.size() != 3:
		falhas.append("Distribuição de cadeia não retornou um delta por segmento.")
		return
	var composta := Quaternion.IDENTITY
	for parte in partes:
		composta = composta * parte
	if composta.angle_to(delta) > 0.001:
		falhas.append("A composição dos deltas distribuídos não recompôs a rotação fonte.")
	var sem_pesos := Retarget.distribuir_rotacao_cadeia(delta, [])
	var pesos_invalidos: Array[float] = [1.0, -0.5]
	if not sem_pesos.is_empty() or not Retarget.distribuir_rotacao_cadeia(delta, pesos_invalidos).is_empty():
		falhas.append("Distribuição aceitou cadeia vazia ou pesos negativos.")


func _testar_cadeia_eixo_composto(falhas: Array[String]) -> void:
	# Eixo arbitrário (não alinhado aos eixos principais) e pesos desiguais.
	var eixo := Vector3(1.0, 2.0, -3.0).normalized()
	var delta := Quaternion(eixo, 2.1)
	var pesos: Array[float] = [0.2, 0.3, 0.5]
	var partes := Retarget.distribuir_rotacao_cadeia(delta, pesos)
	if partes.size() != 3:
		falhas.append("Cadeia de eixo composto não retornou três segmentos.")
		return
	var composta := Quaternion.IDENTITY
	for i in range(partes.size()):
		var esperado := Quaternion.IDENTITY.slerp(delta, pesos[i]).normalized()
		if partes[i].angle_to(esperado) > 0.001:
			falhas.append("Segmento %d não recebeu a fração angular esperada." % i)
		composta = composta * partes[i]
	if composta.angle_to(delta) > 0.001:
		falhas.append("Cadeia de eixo arbitrário não recompôs a rotação original.")

	# Os pesos são normalizados: [2, 3, 5] deve equivaler a [0.2, 0.3, 0.5].
	var pesos_nao_normalizados: Array[float] = [2.0, 3.0, 5.0]
	var partes_normalizadas := Retarget.distribuir_rotacao_cadeia(delta, pesos_nao_normalizados)
	if partes_normalizadas.size() != partes.size():
		falhas.append("Normalização dos pesos alterou a quantidade de segmentos.")
		return
	for i in range(partes.size()):
		if partes_normalizadas[i].angle_to(partes[i]) > 0.001:
			falhas.append("Pesos proporcionais produziram frações diferentes no segmento %d." % i)
