extends Node3D
## NPCs 3D da migração terrestre, usando os mesmos IDs e posições do mundo existente.
## A cena 2D ainda é a autoridade temporária; este nó não cria missões nem serviços locais.

const ENTIDADE_INTERAGIVEL = preload("res://scripts/entidade_interagivel_3d.gd")
const PONTE_COORDENADAS = preload("res://scripts/ponte_coordenadas_25d.gd")
const GUARDA = preload("res://scripts/sistema_guarda_aurelia.gd")
const LOJA = preload("res://scripts/sistema_loja_aurelia.gd")
const ESTABELECIMENTOS = preload("res://scripts/sistema_estabelecimentos_aurelia.gd")

@export var pixels_por_unidade := 20.0
@export var origem_mundo := Vector2(1190.0, 1400.0)

var terreno: Node3D
var entidades: Dictionary = {}


func _ready() -> void:
	_criar_npc("iren_viajante", "Iren • Viajante", Vector2(1370.0, 1510.0), "npc", "viajante", Color("#9a6248"))
	_criar_npc("guarda_aurelia", "Guarda • Aurélia", GUARDA.POSICAO_GUARDA, "objeto", "guarda", Color("#71849b"))
	_criar_npc("aurelia_mercado_armas", "Mercador • Mercado", LOJA.POSICAO_MERCADOR, "estabelecimento", "comerciante", Color("#a47a45"))
	var guilda := ESTABELECIMENTOS.obter_posicao_porta_mundo_2d("aurelia_guilda")
	if is_finite(guilda.x) and is_finite(guilda.y):
		_criar_npc("orven_guilda", "Orven • Guilda", guilda, "npc", "guilda", Color("#786a9b"))
	_criar_representantes_servicos_aurelia()


## Os representantes usam as entradas calculadas pelo catálogo oficial da cidade.
## A interação continua sendo a entrada autoritativa do estabelecimento no servidor.
func _criar_representantes_servicos_aurelia() -> void:
	var representantes: Array[Dictionary] = [
		{"id":"aurelia_ferraria", "nome":"Ferreiro • Ferraria", "funcao":"ferreiro", "cor":Color("#8b6951")},
		{"id":"aurelia_clinica", "nome":"Curandeira • Clínica", "funcao":"curandeira", "cor":Color("#739b82")},
		{"id":"aurelia_mercado_armaduras", "nome":"Armadureiro • Mercado", "funcao":"armadureiro", "cor":Color("#697d9a")},
		{"id":"aurelia_alquimia", "nome":"Alquimista • Aurélia", "funcao":"alquimista", "cor":Color("#8a719f")},
		{"id":"aurelia_biblioteca", "nome":"Bibliotecária • Aurélia", "funcao":"bibliotecaria", "cor":Color("#9b865e")},
		{"id":"aurelia_estalagem", "nome":"Estalajadeira • Aurélia", "funcao":"estalajadeira", "cor":Color("#a87558")}
	]
	for representante in representantes:
		var id := str(representante.get("id", ""))
		var posicao := ESTABELECIMENTOS.obter_posicao_porta_mundo_2d(id)
		if not is_finite(posicao.x) or not is_finite(posicao.y):
			push_warning("Entrada de estabelecimento sem posição válida para NPC: " + id)
			continue
		_criar_npc(
			id,
			str(representante.get("nome", id)),
			posicao,
			"estabelecimento",
			str(representante.get("funcao", "servico")),
			representante.get("cor", Color.WHITE)
		)


func configurar_terreno(gerenciador: Node3D) -> void:
	terreno = gerenciador


func obter_quantidade_npcs() -> int:
	return entidades.size()


func obter_npc(id: String) -> Area3D:
	return entidades.get(id) as Area3D


## Aplica atualizações já validadas pela autoridade multiplayer.
## Posições 3D são absolutas no espaço do mundo e preservam altura; o formato
## 2D antigo continua aceito durante a migração.
func receber_posicoes_npcs(atualizacoes: Array) -> void:
	for bruto in atualizacoes:
		if not bruto is Dictionary:
			continue
		var dados: Dictionary = bruto
		var id := str(dados.get("id", dados.get("npcId", ""))).strip_edges()
		var npc := obter_npc(id)
		if not is_instance_valid(npc):
			continue
		var posicao_3d: Variant = _ler_posicao_3d(dados)
		if posicao_3d is Vector3:
			npc.position = posicao_3d
			continue
		var posicao_2d: Variant = dados.get("posicao", null)
		if posicao_2d is Vector2:
			_aplicar_posicao_legada(npc, posicao_2d)
		elif posicao_2d is Dictionary:
			_aplicar_posicao_legada(npc, Vector2(float(posicao_2d.get("x", NAN)), float(posicao_2d.get("y", NAN))))


func _ler_posicao_3d(dados: Dictionary) -> Variant:
	var bruta: Variant = dados.get("posicao3D", dados.get("position3D", null))
	if bruta is Vector3:
		return bruta if is_finite(bruta.x) and is_finite(bruta.y) and is_finite(bruta.z) else null
	if bruta is Dictionary:
		var x := float(bruta.get("worldX", bruta.get("x", NAN)))
		var y := float(bruta.get("worldY", bruta.get("y", NAN)))
		var z := float(bruta.get("worldZ", bruta.get("z", NAN)))
		if is_finite(x) and is_finite(y) and is_finite(z):
			return Vector3(x, y, z)
	return null


func _aplicar_posicao_legada(npc: Node3D, posicao_mundo: Vector2) -> void:
	if not is_finite(posicao_mundo.x) or not is_finite(posicao_mundo.y):
		return
	var local := PONTE_COORDENADAS.mundo_2d_para_local_3d(posicao_mundo, origem_mundo, pixels_por_unidade)
	if is_instance_valid(terreno) and terreno.has_method("obter_altura_mundo_3d"):
		local.y = float(terreno.call("obter_altura_mundo_3d", local)) + 0.04
	npc.position = local


func _criar_npc(id: String, nome: String, posicao_mundo: Vector2, tipo_interacao: String, funcao: String, cor: Color) -> void:
	if id.is_empty() or entidades.has(id):
		return
	if not is_finite(posicao_mundo.x) or not is_finite(posicao_mundo.y):
		return
	var npc := Area3D.new()
	npc.name = "NPC3D_" + id.validate_node_name()
	npc.set_script(ENTIDADE_INTERAGIVEL)
	npc.set("identificador_persistente", id)
	npc.set("tipo_interacao", tipo_interacao)
	npc.set("raio_interacao", 2.0)
	npc.set("prioridade_interacao", 10)
	npc.set("dados_publicos", {"nome":nome,"funcao":funcao,"cidade":"Aurelia" if id != "iren_viajante" else "Floresta Arcana"})
	npc.set_meta("npc_id", id)
	npc.set_meta("visual_provisorio", true)

	var corpo := MeshInstance3D.new()
	corpo.name = "CorpoProvisorio"
	var malha := CapsuleMesh.new()
	malha.radius = 0.31
	malha.height = 1.55
	corpo.mesh = malha
	corpo.position.y = 0.78
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	material.roughness = 0.78
	corpo.material_override = material
	corpo.set_meta("visual_provisorio", true)
	npc.add_child(corpo)

	var cabeca := MeshInstance3D.new()
	cabeca.name = "CabecaProvisoria"
	var esfera := SphereMesh.new()
	esfera.radius = 0.23
	esfera.height = 0.46
	cabeca.mesh = esfera
	cabeca.position.y = 1.68
	cabeca.material_override = material
	npc.add_child(cabeca)

	var etiqueta := Label3D.new()
	etiqueta.name = "NomeNPC"
	etiqueta.text = nome
	etiqueta.position.y = 2.15
	etiqueta.font_size = 32
	etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiqueta.no_depth_test = true
	npc.add_child(etiqueta)

	var local := PONTE_COORDENADAS.mundo_2d_para_local_3d(posicao_mundo, origem_mundo, pixels_por_unidade)
	if is_instance_valid(terreno) and terreno.has_method("obter_altura_mundo_3d"):
		local.y = float(terreno.call("obter_altura_mundo_3d", local)) + 0.04
	npc.position = local
	add_child(npc)
	entidades[id] = npc
