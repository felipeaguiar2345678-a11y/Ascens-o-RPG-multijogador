extends Area3D
class_name PortaEstabelecimento3D

@export_enum("ferreiro", "curandeiro", "biblioteca", "estalagem", "comerciante", "guilda", "armazem", "residencia") var area_id: String = "ferreiro"

## Chamado pelo sistema de interação após validação espacial no servidor.
func interagir(jogador: CharacterBody3D) -> bool:
	if not is_instance_valid(jogador):
		return false
	if not jogador.is_in_group("jogadores_locais"):
		return false
	return get_node("/root/GerenciadorAreas3D").entrar(area_id, jogador)
