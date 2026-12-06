extends RefCounted
## Política pura de descoberta: decide se um habitat precisa de novas espécies.
## Não acessa rede, IA, relógio ou arquivos; a autoridade do servidor executa o resultado.

static func avaliar(contexto: Dictionary, especies_existentes: Array, minimo: int = 3) -> Dictionary:
	if minimo < 1 or minimo > 20:
		return {"ok":false,"motivo":"limite_invalido"}
	var ecossistema := str(contexto.get("ecossistemaId", "")).strip_edges()
	var bioma := str(contexto.get("bioma", "")).strip_edges()
	var habitat := str(contexto.get("habitat", "")).strip_edges()
	var terreno := str(contexto.get("terreno", "")).strip_edges()
	if ecossistema.is_empty() or bioma.is_empty() or habitat.is_empty() or terreno.is_empty():
		return {"ok":false,"motivo":"contexto_incompleto"}
	if terreno == "urbano":
		return {"ok":false,"motivo":"habitat_urbano"}
	var chave := "%s|%s|%s" % [ecossistema, bioma, habitat]
	var quantidade := especies_existentes.size()
	var faltam := maxi(0, minimo - quantidade)
	return {
		"ok":faltam > 0,
		"motivo":"catalogo_insuficiente" if faltam > 0 else "catalogo_suficiente",
		"chave":chave,
		"catalogadas":quantidade,
		"minimo":minimo,
		"faltam":faltam,
		"quantidadeSolicitada":clampi(faltam + 2, 3, 7) if faltam > 0 else 0
	}
