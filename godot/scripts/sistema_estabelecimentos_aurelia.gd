extends RefCounted
## Registro lógico dos estabelecimentos de Aurélia.
## Não instancia portas nem interiores: fornece IDs e permissões estáveis para
## os sistemas de mundo, interação e servidor consumirem na implementação física.

const CENTRO_CIDADE_MUNDO_2D := Vector2(1260.0, 1010.0)
const RAIO_PREDIOS_3D := 5.25
const PROFUNDIDADE_AREA_PORTA_3D := 1.05
const ESCALA_3D_POR_PIXEL := 20.0
const ORDEM_ANGULAR_ESTABELECIMENTOS := [
	"aurelia_ferraria", "aurelia_clinica", "aurelia_mercado_armas",
	"aurelia_mercado_armaduras", "aurelia_alquimia", "aurelia_guilda",
	"aurelia_biblioteca", "aurelia_estalagem"
]

const ESTABELECIMENTOS := {
	"aurelia_ferraria": {
		"cena_interior": "res://scenes/interiores/aurelia_ferraria.tscn",
		"nome": "Ferraria de Aurélia",
		"distrito": "oficios",
		"servicos": ["forjar", "reparar", "desmontar", "aprimorar"]
	},
	"aurelia_clinica": {
		"cena_interior": "res://scenes/interiores/aurelia_clinica.tscn",
		"nome": "Casa do Curandeiro",
		"distrito": "cura",
		"servicos": ["curar", "recuperar"]
	},
	"aurelia_mercado_armas": {
		"cena_interior": "res://scenes/interiores/aurelia_mercado_armas.tscn",
		"nome": "Arsenal do Mercado",
		"distrito": "comercio",
		"servicos": ["comprar_armas", "vender_materiais"]
	},
	"aurelia_mercado_armaduras": {
		"cena_interior": "res://scenes/interiores/aurelia_mercado_armaduras.tscn",
		"nome": "Armaduraria do Mercado",
		"distrito": "comercio",
		"servicos": ["comprar_armaduras", "vender_materiais"]
	},
	"aurelia_alquimia": {
		"cena_interior": "res://scenes/interiores/aurelia_alquimia.tscn",
		"nome": "Casa de Alquimia",
		"distrito": "comercio",
		"servicos": ["comprar_pocoes", "comprar_materiais"]
	},
	"aurelia_guilda": {
		"cena_interior": "res://scenes/interiores/aurelia_guilda.tscn",
		"nome": "Guilda de Aventureiros",
		"distrito": "aventureiros",
		"servicos": ["consultar_contratos", "aceitar_missao", "entregar_missao"]
	},
	"aurelia_biblioteca": {
		"cena_interior": "res://scenes/interiores/aurelia_biblioteca.tscn",
		"nome": "Biblioteca de Aurélia",
		"distrito": "cultura",
		"servicos": ["consultar_livros", "pesquisar_conhecimento"]
	},
	"aurelia_estalagem": {
		"cena_interior": "res://scenes/interiores/aurelia_estalagem.tscn",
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


## Projeta o centro da AreaEntrada 3D para o plano 2D autoritativo.
## A fachada aponta para o centro da cidade; a área fica 1,05 unidade à frente.
static func obter_posicao_porta_mundo_2d(id: String) -> Vector2:
	var indice := ORDEM_ANGULAR_ESTABELECIMENTOS.find(id)
	if indice < 0:
		return Vector2.INF
	var angulo := TAU * float(indice) / float(ORDEM_ANGULAR_ESTABELECIMENTOS.size())
	var raio_porta := RAIO_PREDIOS_3D - PROFUNDIDADE_AREA_PORTA_3D
	var deslocamento := Vector2(cos(angulo), sin(angulo)) * raio_porta * ESCALA_3D_POR_PIXEL
	return CENTRO_CIDADE_MUNDO_2D + deslocamento
