extends Node3D
class_name RegiaoExterna3D

## Invólucro de uma região externa independente.
## O conteúdo jogável é instanciado como filho; estado persistente fica fora desta cena.

@export var region_id: String = "clareira_inicial"
@export var cena_conteudo: PackedScene

var conteudo: Node3D
var jogador: CharacterBody3D


func _ready() -> void:
	if region_id.strip_edges().is_empty():
		push_error("Região externa sem identificador.")
		return
	if cena_conteudo == null:
		push_error("A região %s não recebeu uma cena de conteúdo." % region_id)
		return
	conteudo = cena_conteudo.instantiate() as Node3D
	if conteudo == null:
		push_error("O conteúdo da região %s precisa ter raiz Node3D." % region_id)
		return
	conteudo.name = "ConteudoRegiao"
	add_child(conteudo)
	call_deferred("_vincular_jogador")


func _vincular_jogador() -> void:
	if not is_instance_valid(conteudo):
		return
	jogador = conteudo.get_node_or_null("Jogador3D") as CharacterBody3D
	if jogador == null:
		push_error("A região %s não encontrou Jogador3D no conteúdo." % region_id)
		return
	jogador.regiao_atual = region_id


func obter_jogador() -> CharacterBody3D:
	if not is_instance_valid(jogador):
		_vincular_jogador()
	return jogador


func restaurar_jogador_apos_transicao_regional(dados: Dictionary) -> void:
	var ator := obter_jogador()
	if ator == null:
		return
	var spawn: Variant = dados.get("posicao_destino", Vector3.ZERO)
	if spawn is Vector3 and is_finite(spawn.x) and is_finite(spawn.y) and is_finite(spawn.z):
		ator.global_position = spawn
	var rotacao_y := float(dados.get("rotacao_y", ator.rotation.y))
	if is_finite(rotacao_y):
		ator.rotation.y = rotacao_y
	ator.regiao_atual = region_id


func obter_id_regiao() -> String:
	return region_id
