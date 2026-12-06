extends RefCounted
## Regras de acesso à curandeira Maelis, exclusivamente dentro da clínica.

const ESTABELECIMENTO := "aurelia_clinica"
const POSICAO_NPC_LOCAL := Vector2(120.0, 78.0)
const DISTANCIA_INTERACAO := 58.0
const PRECO_TRATAMENTO_BRONZE := 25

static func pode_interagir(estabelecimento_id: String, posicao_local: Vector2) -> bool:
	if estabelecimento_id != ESTABELECIMENTO:
		return false
	if not is_finite(posicao_local.x) or not is_finite(posicao_local.y):
		return false
	return posicao_local.distance_to(POSICAO_NPC_LOCAL) <= DISTANCIA_INTERACAO
