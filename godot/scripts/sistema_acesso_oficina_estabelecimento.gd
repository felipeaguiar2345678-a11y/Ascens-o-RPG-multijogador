extends RefCounted
## Regra compartilhada para uso da bancada dentro da Ferraria de Aurélia.
const ESTABELECIMENTO := "aurelia_ferraria"
const POSICAO_BANCADA_LOCAL := Vector2(120.0, 112.0)
const DISTANCIA_MAXIMA := 55.0


static func esta_no_alcance(estabelecimento_id: String, posicao_local: Vector2) -> bool:
	if estabelecimento_id != ESTABELECIMENTO:
		return false
	if not is_finite(posicao_local.x) or not is_finite(posicao_local.y):
		return false
	return posicao_local.distance_to(POSICAO_BANCADA_LOCAL) <= DISTANCIA_MAXIMA
