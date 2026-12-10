extends Area3D
## Contrato espacial para NPCs, criaturas, recursos e objetos interagíveis.
## A entidade apenas descreve a interação; nunca concede itens ou aplica efeitos localmente.

@export var identificador_persistente := ""
@export_enum("npc", "criatura", "recurso", "objeto", "estabelecimento") var tipo_interacao := "objeto"
@export_range(0.5, 8.0, 0.1) var raio_interacao := 1.8
@export_range(0, 100, 1) var prioridade_interacao := 0
@export var dados_publicos: Dictionary = {}
@export var interacao_habilitada := true

var _forma_interacao: CollisionShape3D


func _ready() -> void:
	add_to_group("entidades_interagiveis_3d")
	monitoring = false
	monitorable = true
	collision_layer = 0
	collision_mask = 1
	if identificador_persistente.strip_edges().is_empty():
		push_warning("Entidade interagível 3D sem identificador persistente: " + str(get_path()))
	_criar_area_interacao()


func _criar_area_interacao() -> void:
	_forma_interacao = get_node_or_null("FormaInteracao") as CollisionShape3D
	if _forma_interacao == null:
		_forma_interacao = CollisionShape3D.new()
		_forma_interacao.name = "FormaInteracao"
		add_child(_forma_interacao)
	var esfera := SphereShape3D.new()
	esfera.radius = maxf(0.5, raio_interacao)
	_forma_interacao.shape = esfera


func obter_dados_interacao() -> Dictionary:
	if not interacao_habilitada or identificador_persistente.strip_edges().is_empty():
		return {}
	return {
		"entityId": identificador_persistente,
		"entityType": tipo_interacao,
		"worldX": global_position.x,
		"worldY": global_position.y,
		"worldZ": global_position.z,
		"priority": prioridade_interacao,
		"publicData": dados_publicos.duplicate(true)
	}
