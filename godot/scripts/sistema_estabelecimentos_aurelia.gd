extends RefCounted
## Registro lógico dos estabelecimentos de Aurélia.
## Não instancia portas nem interiores: fornece IDs e permissões estáveis para
## os sistemas de mundo, interação e servidor consumirem na implementação física.

const ESTABELECIMENTOS := {
	"aurelia_ferraria": {
		"nome": "Ferraria de Aurélia",
		"distrito": "oficios",
		"servicos": ["forjar", "reparar", "desmontar", "aprimorar"]
	},
	"aurelia_clinica": {
		"nome": "Casa do Curandeiro",
		"distrito": "cura",
		"servicos": ["curar", "recuperar"]
	},
	"aurelia_mercado_armas": {
		"nome": "Arsenal do Mercado",
		"distrito": "comercio",
		"servicos": ["comprar_armas", "vender_materiais"]
	},
	"aurelia_mercado_armaduras": {
		"nome": "Armaduraria do Mercado",
		"distrito": "comercio",
		"servicos": ["comprar_armaduras", "vender_materiais"]
	},
	"aurelia_alquimia": {
		"nome": "Casa de Alquimia",
		"distrito": "comercio",
		"servicos": ["comprar_pocoes", "comprar_materiais"]
	},
	"aurelia_guilda": {
		"nome": "Guilda de Aventureiros",
		"distrito": "aventureiros",
		"servicos": ["consultar_contratos", "aceitar_missao", "entregar_missao"]
	},
	"aurelia_biblioteca": {
		"nome": "Biblioteca de Aurélia",
		"distrito": "cultura",
		"servicos": ["consultar_livros", "pesquisar_conhecimento"]
	},
	"aurelia_estalagem": {
		"nome": "Estalagem de Aurélia",
		"distrito": "residencial",
		"servicos": ["descansar", "socializar"]
	}
}


static func listar_ids() -> Array[String]:
	var ids: Array[String] = []
	for id in ESTABELECIMENTOS.keys():
		ids.append(str(id))
	ids.sort()
	return ids


static func listar_estabelecimentos() -> Array[Dictionary]:
	var resultado: Array[Dictionary] = []
	for id in listar_ids():
		var registro: Dictionary = ESTABELECIMENTOS[id].duplicate(true)
		registro["id"] = id
		resultado.append(registro)
	return resultado


static func obter_estabelecimento(id: String) -> Dictionary:
	if not ESTABELECIMENTOS.has(id):
		return {}
	var registro: Dictionary = ESTABELECIMENTOS[id].duplicate(true)
	registro["id"] = id
	return registro


static func possui_servico(id: String, servico: String) -> bool:
	if not ESTABELECIMENTOS.has(id) or servico.strip_edges().is_empty():
		return false
	var registro: Dictionary = ESTABELECIMENTOS[id]
	return servico in registro.get("servicos", [])


static func obter_estabelecimento_do_servico(servico: String) -> String:
	if servico.strip_edges().is_empty():
		return ""
	for id in listar_ids():
		if possui_servico(id, servico):
			return id
	return ""
