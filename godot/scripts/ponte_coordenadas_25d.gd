extends RefCounted
## Conversão explícita entre o plano 2D autoritativo e o plano local do cenário 3D.
## A origem é uma âncora do mapa, não uma posição de rede nem um novo sistema físico.

const PIXELS_POR_UNIDADE_PADRAO := 10.0
const ORIGEM_MUNDO_CLAREIRA := Vector2(1190.0, 1400.0)


static func mundo_2d_para_local_3d(
	posicao_mundo: Vector2,
	origem_mundo: Vector2 = ORIGEM_MUNDO_CLAREIRA,
	pixels_por_unidade: float = PIXELS_POR_UNIDADE_PADRAO,
	altura: float = 0.0
) -> Vector3:
	var escala := maxf(pixels_por_unidade, 0.001)
	return Vector3(
		(posicao_mundo.x - origem_mundo.x) / escala,
		altura,
		(posicao_mundo.y - origem_mundo.y) / escala
	)


static func local_3d_para_mundo_2d(
	posicao_local: Vector3,
	origem_mundo: Vector2 = ORIGEM_MUNDO_CLAREIRA,
	pixels_por_unidade: float = PIXELS_POR_UNIDADE_PADRAO
) -> Vector2:
	var escala := maxf(pixels_por_unidade, 0.001)
	return origem_mundo + Vector2(posicao_local.x, posicao_local.z) * escala


static func sincronizar_no_3d(
	no_visual: Node3D,
	posicao_mundo: Vector2,
	origem_mundo: Vector2 = ORIGEM_MUNDO_CLAREIRA,
	pixels_por_unidade: float = PIXELS_POR_UNIDADE_PADRAO,
	altura: float = 0.0
) -> void:
	if not is_instance_valid(no_visual):
		return
	no_visual.position = mundo_2d_para_local_3d(
		posicao_mundo,
		origem_mundo,
		pixels_por_unidade,
		altura
	)
