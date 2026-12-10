extends "res://scripts/entidade_interagivel_3d.gd"
## Entidade de coleta 3D. O servidor decide estoque, respawn, ferramenta e recompensa.

@export var recurso_id := "erva_arcana"
@export_range(1, 999, 1) var quantidade_solicitada := 1
@export var ferramenta_requerida := ""


func _ready() -> void:
	tipo_interacao = "recurso"
	if dados_publicos.is_empty():
		dados_publicos = {
			"resourceId": recurso_id,
			"quantityRequested": quantidade_solicitada,
			"requiredTool": ferramenta_requerida
		}
	super._ready()
