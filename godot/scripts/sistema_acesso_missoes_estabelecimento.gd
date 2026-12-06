extends RefCounted
## Validação pura de proximidade para os NPCs que oferecem missões.
const POSICAO_IREN_MUNDO := Vector2(1370.0, 1510.0)
const DISTANCIA_IREN := 92.0
const POSICAO_ORVEN_LOCAL := Vector2(120.0, 78.0)
const DISTANCIA_ORVEN := 58.0

static func pode_interagir(npc_id: String, esta_em_interior: bool, estabelecimento_id: String, posicao_local: Vector2, posicao_mundo: Vector2) -> bool:
	if npc_id == "iren_viajante":
		if esta_em_interior or not is_finite(posicao_mundo.x) or not is_finite(posicao_mundo.y):
			return false
		return posicao_mundo.distance_to(POSICAO_IREN_MUNDO) <= DISTANCIA_IREN
	if npc_id == "orven_guilda":
		if not esta_em_interior or estabelecimento_id != "aurelia_guilda":
			return false
		if not is_finite(posicao_local.x) or not is_finite(posicao_local.y):
			return false
		return posicao_local.distance_to(POSICAO_ORVEN_LOCAL) <= DISTANCIA_ORVEN
	return false
