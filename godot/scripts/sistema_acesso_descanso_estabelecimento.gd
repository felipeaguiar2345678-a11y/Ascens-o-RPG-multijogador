extends RefCounted
## Centraliza as permissões de descanso sem conceder autoridade ao cliente.

const PONTOS_DESCANSO_MUNDO := [
	Vector2(1190.0, 1543.0),
	Vector2(1096.0, 1485.0)
]
const NPC_ESTALAGEM := Vector2(120.0, 78.0)
const ALCANCE_ESTALAGEM := 52.0
const ALCANCE_MUNDO := 82.0


static func pode_descansar(estabelecimento_id: String, posicao_local: Vector2, posicao_mundo: Vector2) -> bool:
	if estabelecimento_id == "aurelia_estalagem":
		return posicao_local.distance_to(NPC_ESTALAGEM) <= ALCANCE_ESTALAGEM
	if not estabelecimento_id.is_empty():
		return false
	for ponto in PONTOS_DESCANSO_MUNDO:
		if posicao_mundo.distance_to(ponto) <= ALCANCE_MUNDO:
			return true
	return false
