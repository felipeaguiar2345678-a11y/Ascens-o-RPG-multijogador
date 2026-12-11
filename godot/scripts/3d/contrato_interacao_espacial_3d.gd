extends RefCounted
class_name ContratoInteracaoEspacial3D

## Regra compartilhada para validar proximidade entre jogador e alvo no mundo 3D.
## A posição usada precisa vir de snapshots já validados pelo servidor.
const DISTANCIA_MAXIMA_SEGURA_METROS := 12.0


static func validar_proximidade(
	regiao_jogador: String,
	posicao_jogador: Vector3,
	regiao_alvo: String,
	posicao_alvo: Vector3,
	distancia_maxima: float
) -> bool:
	if regiao_jogador.strip_edges().is_empty() or regiao_alvo.strip_edges().is_empty():
		return false
	if regiao_jogador != regiao_alvo:
		return false
	if not _vetor_finito(posicao_jogador) or not _vetor_finito(posicao_alvo):
		return false
	if not is_finite(distancia_maxima) or distancia_maxima <= 0.0:
		return false
	if distancia_maxima > DISTANCIA_MAXIMA_SEGURA_METROS:
		return false
	return posicao_jogador.distance_squared_to(posicao_alvo) <= distancia_maxima * distancia_maxima


static func _vetor_finito(posicao: Vector3) -> bool:
	return is_finite(posicao.x) and is_finite(posicao.y) and is_finite(posicao.z)
