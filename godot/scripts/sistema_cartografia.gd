extends RefCounted
## Operações puras de cartografia, sem dependência da cena ou da rede.

static func suavizar_caminho_aberto(pontos: PackedVector2Array, subdivisoes: int = 8) -> PackedVector2Array:
	if pontos.size() < 3 or subdivisoes < 2:
		return pontos.duplicate()
	var resultado := PackedVector2Array()
	for indice in range(pontos.size() - 1):
		var p0 := pontos[maxi(indice - 1, 0)]
		var p1 := pontos[indice]
		var p2 := pontos[indice + 1]
		var p3 := pontos[mini(indice + 2, pontos.size() - 1)]
		for passo in range(subdivisoes):
			var t := float(passo) / float(subdivisoes)
			var t2 := t * t
			var t3 := t2 * t
			var curva := 0.5 * (
				(2.0 * p1)
				+ (-p0 + p2) * t
				+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
				+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
			)
			resultado.append(curva)
	resultado.append(pontos[pontos.size() - 1])
	return resultado
