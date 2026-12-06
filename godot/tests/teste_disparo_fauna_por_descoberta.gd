extends SceneTree
const Politica = preload("res://scripts/sistema_descoberta_fauna.gd")

func _initialize() -> void:
	var contexto := {"ecossistemaId":"floresta_arcana","bioma":"bosque","habitat":"floresta","terreno":"terrestre","perigoBase":20}
	var vazio := Politica.avaliar(contexto, [])
	assert(bool(vazio.get("ok", false)), "Habitat sem espécies deve solicitar geração")
	assert(str(vazio.get("chave", "")) == "floresta_arcana|bosque|floresta", "Chave global deve separar ecossistema, bioma e habitat")
	assert(int(vazio.get("quantidadeSolicitada", 0)) == 5, "Catálogo vazio deve solicitar variedade inicial limitada")
	var parcial := Politica.avaliar(contexto, [{"id":"a"},{"id":"b"}])
	assert(bool(parcial.get("ok", false)) and int(parcial.get("faltam", 0)) == 1, "Duas espécies devem indicar déficit de uma")
	assert(int(parcial.get("quantidadeSolicitada", 0)) == 3, "A reposição parcial deve continuar limitada")
	var suficiente := Politica.avaliar(contexto, [{"id":"a"},{"id":"b"},{"id":"c"}])
	assert(not bool(suficiente.get("ok", true)), "Três espécies devem impedir novas chamadas à IA")
	assert(str(suficiente.get("motivo", "")) == "catalogo_suficiente", "Deve informar catálogo suficiente")
	var urbano := contexto.duplicate(true)
	urbano["terreno"] = "urbano"
	assert(not bool(Politica.avaliar(urbano, []).get("ok", true)), "Cidade não deve disparar fauna selvagem")
	assert(not bool(Politica.avaliar({"ecossistemaId":"x"}, []).get("ok", true)), "Contexto incompleto deve ser recusado")
	print("OK: descoberta de habitat só solicita fauna quando catálogo está abaixo do mínimo")
	quit(0)
