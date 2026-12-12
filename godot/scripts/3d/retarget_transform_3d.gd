extends RefCounted
class_name RetargetTransform3D

## Núcleo matemático isolado do retargeting.
## Recebe transforms globais de repouso e pose; não altera Skeleton3D nem assets.
## A transferência de rotação é relativa à rest pose, não uma cópia de rotação local.

static func delta_relativo_repouso(
	origem_repouso: Transform3D,
	origem_pose: Transform3D
) -> Transform3D:
	var inversa := origem_repouso.affine_inverse()
	return inversa * origem_pose


static func transferir_pose_global(
	origem_repouso: Transform3D,
	origem_pose: Transform3D,
	destino_repouso: Transform3D,
	permitir_translacao: bool = false,
	escala_translacao: float = 1.0,
	fracao_rotacao: float = 1.0
) -> Transform3D:
	var delta := delta_relativo_repouso(origem_repouso, origem_pose)

	# Remover escala/shear das bases antes de extrair a orientação.
	var rotacao_origem := origem_repouso.basis.orthonormalized()
	var rotacao_delta := rotacao_origem.inverse() * origem_pose.basis.orthonormalized()
	rotacao_delta = rotacao_delta.orthonormalized()
	var delta_quaternion := rotacao_delta.get_rotation_quaternion().normalized()
	var fracao_segura := clampf(fracao_rotacao, 0.0, 1.0)
	rotacao_delta = Basis(Quaternion.IDENTITY.slerp(delta_quaternion, fracao_segura).normalized())

	var rotacao_destino := destino_repouso.basis.orthonormalized()
	var base_destino := (rotacao_destino * rotacao_delta).orthonormalized()

	var posicao_destino := destino_repouso.origin
	if permitir_translacao:
		var deslocamento_local := rotacao_origem.inverse() * (origem_pose.origin - origem_repouso.origin)
		posicao_destino += rotacao_destino * deslocamento_local * escala_translacao

	return Transform3D(base_destino, posicao_destino)


## Divide um delta angular de um osso-fonte entre segmentos sucessivos do destino.
## Os pesos representam a participação de cada segmento no arco total; são normalizados.
## A composição dos deltas resultantes recompõe a rotação original (mesmo eixo).
## Não decide anatomia nem escolhe pesos: isso deve vir da auditoria espacial da cadeia.
static func distribuir_rotacao_cadeia(delta: Quaternion, pesos: Array[float]) -> Array[Quaternion]:
	var resultado: Array[Quaternion] = []
	var soma_pesos := 0.0
	for peso in pesos:
		if peso < 0.0:
			return []
		soma_pesos += peso
	if pesos.is_empty() or soma_pesos <= 0.000001:
		return []

	var delta_normalizado := delta.normalized()
	for peso in pesos:
		var fracao := peso / soma_pesos
		resultado.append(Quaternion.IDENTITY.slerp(delta_normalizado, fracao).normalized())
	return resultado


static func transferir_rotacao_local(
	origem_repouso_global: Transform3D,
	origem_pose_global: Transform3D,
	destino_repouso_global: Transform3D
) -> Basis:
	return transferir_pose_global(
		origem_repouso_global,
		origem_pose_global,
		destino_repouso_global,
		false
	).basis


static func converter_global_para_local(
	destino_pai_pose_global: Transform3D,
	destino_bone_pose_global: Transform3D
) -> Transform3D:
	return destino_pai_pose_global.affine_inverse() * destino_bone_pose_global
