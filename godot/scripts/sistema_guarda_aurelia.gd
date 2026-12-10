extends RefCounted
## Diálogo opcional do guarda no portão sul de Aurélia.
## Não cria missão obrigatória nem altera progresso; apenas orienta o jogador.

const POSICAO_GUARDA := Vector2(1450.0, 1060.0)
const DISTANCIA_INTERACAO := 92.0
const RAIO_COLISAO := 12.0

const FALAS: Array[String] = [
	"Bem-vindo a Aurélia. Pode entrar; mantenha o portão livre para os viajantes.",
	"O mercado fica na praça, próximo ao castelo. O mercador vende poções e equipamento para iniciantes.",
	"Se procura tarefas, fale com Orven na Guilda de Aurélia. Os contratos são opcionais e você pode explorá-los no seu próprio ritmo.",
	"A Floresta Arcana começa além da clareira. Observe o nível das criaturas e prepare poções antes de se afastar."
]


static func obter_fala(indice: int) -> Dictionary:
	if indice < 0 or indice >= FALAS.size():
		return {
			"texto":"O guarda volta à vigília e observa a estrada.",
			"botao":"Conversar",
			"continuar":false
		}
	var ultima := indice == FALAS.size() - 1
	return {
		"texto":FALAS[indice],
		"botao":"Encerrar" if ultima else "Continuar",
		"continuar":true
	}


static func esta_perto(posicao: Vector2) -> bool:
	if not is_finite(posicao.x) or not is_finite(posicao.y):
		return false
	return posicao.distance_to(POSICAO_GUARDA) <= DISTANCIA_INTERACAO
