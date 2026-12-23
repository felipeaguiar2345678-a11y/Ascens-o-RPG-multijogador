extends RefCounted
class_name CatalogoRegioes3D

## Registro autoritativo compartilhado de limites regionais.
## Uma região só pode aceitar movimento depois de ser cadastrada aqui.
## A transição entre IDs exige uma operação autoritativa separada no servidor.

const REGIOES: Dictionary = {
	"clareira_inicial": {
		"ativa": true,
		"limites_minimos": Vector2(0.0, 0.0),
		"limites_maximos": Vector2(80.0, 80.0),
		"altura_minima": -8.0,
		"altura_maxima": 24.0,
		"cena": "res://scenes/3d/regioes/clareira_inicial.tscn"
	}
}


static func possui(regiao_id: String) -> bool:
	return REGIOES.has(regiao_id)


static func obter(regiao_id: String) -> Dictionary:
	if not REGIOES.has(regiao_id):
		return {}
	var definicao: Dictionary = REGIOES[regiao_id]
	return definicao.duplicate(true)


static func regiao_ativa(regiao_id: String) -> bool:
	var dados := obter(regiao_id)
	return not dados.is_empty() and bool(dados.get("ativa", false))


static func ids_ativos() -> Array[String]:
	var resultado: Array[String] = []
	for chave in REGIOES:
		if regiao_ativa(str(chave)):
			resultado.append(str(chave))
	resultado.sort()
	return resultado


## Valida X/Z e altura no mesmo contrato regional usado pelo servidor.
static func posicao_dentro_dos_limites(regiao_id: String, posicao: Vector3) -> bool:
	if not is_finite(posicao.x) or not is_finite(posicao.y) or not is_finite(posicao.z):
		return false
	var dados := obter(regiao_id)
	if dados.is_empty() or not bool(dados.get("ativa", false)):
		return false
	var minimos: Vector2 = dados.get("limites_minimos", Vector2.ZERO)
	var maximos: Vector2 = dados.get("limites_maximos", Vector2.ZERO)
	var altura_minima := float(dados.get("altura_minima", -INF))
	var altura_maxima := float(dados.get("altura_maxima", INF))
	return posicao.x >= minimos.x and posicao.x <= maximos.x and posicao.z >= minimos.y and posicao.z <= maximos.y and posicao.y >= altura_minima and posicao.y <= altura_maxima
