extends RefCounted
class_name AdaptadorCoordenadas3D

const UNIDADES_POR_METRO: float = 30.0
const CENTRO_MUNDO := Vector2(1200.0, 1200.0)

static func mundo_2d_para_3d(posicao: Vector2, altura: float = 0.0) -> Vector3:
	return Vector3(
		posicao.x / UNIDADES_POR_METRO,
		altura,
		posicao.y / UNIDADES_POR_METRO
	)

static func mundo_3d_para_2d(posicao: Vector3) -> Vector2:
	return Vector2(
		posicao.x * UNIDADES_POR_METRO,
		posicao.z * UNIDADES_POR_METRO
	)

static func velocidade_2d_para_3d(velocidade: float) -> float:
	return velocidade / UNIDADES_POR_METRO
