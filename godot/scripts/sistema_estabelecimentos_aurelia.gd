extends RefCounted
## Registro lógico dos estabelecimentos de Aurélia.
## Não instancia portas nem interiores: fornece IDs e permissões estáveis para
## os sistemas de mundo, interação e servidor consumirem na implementação física.

const CENTRO_CIDADE_MUNDO_2D := Vector2(1260.0, 1010.0)
const PROFUNDIDADE_AREA_PORTA_3D := 1.05
const ESCALA_3D_POR_PIXEL := 10.0
## Coordenadas extraídas das oito primeiras quadras desenhadas em _desenhar_aurelia().
## O deslocamento vertical de +400 px é aplicado pelo desenho do mapa 2D.
const POSICOES_RELATIVAS_ESTABELECIMENTOS_2D := [
	Vector2(-126.0, -132.0), Vector2(-42.0, -157.0),
	Vector2(54.0, -151.0), Vector2(139.0, -118.0),
	Vector2(151.0, -28.0), Vector2(132.0, 91.0),
	Vector2(58.0, 151.0), Vector2(-42.0, 158.0)
]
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


## Posição do centro da construção 3D, alinhada à quadra 2D correspondente.
static func obter_posicao_estabelecimento_3d(id: String) -> Vector3:
	var indice := ORDEM_ANGULAR_ESTABELECIMENTOS.find(id)
	if indice < 0 or indice >= POSICOES_RELATIVAS_ESTABELECIMENTOS_2D.size():
		return Vector3(INF, INF, INF)
	var deslocamento: Vector2 = POSICOES_RELATIVAS_ESTABELECIMENTOS_2D[indice]
	return Vector3(deslocamento.x / ESCALA_3D_POR_PIXEL, 0.0, deslocamento.y / ESCALA_3D_POR_PIXEL)


## Centro da área de entrada projetado no plano 2D autoritativo.
## A porta fica na fachada voltada para o centro da cidade.
static func obter_posicao_porta_mundo_2d(id: String) -> Vector2:
	var posicao_3d := obter_posicao_estabelecimento_3d(id)
	if not is_finite(posicao_3d.x) or not is_finite(posicao_3d.z):
		return Vector2.INF
	var radial := Vector2(posicao_3d.x, posicao_3d.z)
	if radial.length_squared() <= 0.0001:
		return Vector2.INF
	var porta_3d := radial - radial.normalized() * PROFUNDIDADE_AREA_PORTA_3D
	return CENTRO_CIDADE_MUNDO_2D + porta_3d * ESCALA_3D_POR_PIXEL
