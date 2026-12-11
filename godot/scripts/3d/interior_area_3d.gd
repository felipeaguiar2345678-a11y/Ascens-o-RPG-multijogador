extends Node3D
class_name InteriorArea3D

@export var area_id: String = ""
@export var ponto_entrada: Vector3 = Vector3(0.0, 0.0, 4.0)

## Ligado ao botão/portal de saída de cada interior.
func sair() -> bool:
	return get_node("/root/GerenciadorAreas3D").sair_para_exterior()
