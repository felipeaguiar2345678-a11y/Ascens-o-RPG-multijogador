extends Node3D
## Seleção espacial de alvos e emissão de pedidos que serão resolvidos pelo servidor.
## Nenhum recurso, diálogo, comércio ou dano é confirmado neste cliente.

signal alvo_interacao_alterado(entidade: Node3D)
signal pedido_interacao_autoritativo(payload: Dictionary)

@export_range(1.0, 5.0, 0.1) var alcance_maximo := 2.6
@export var exigir_alvo_visivel := true

var jogador: CharacterBody3D
var alvo_atual: Node3D


func definir_jogador(ator: CharacterBody3D) -> void:
	jogador = ator


func obter_alvo_atual() -> Node3D:
	if not is_instance_valid(alvo_atual):
		alvo_atual = null
	return alvo_atual


func solicitar_interacao() -> bool:
	var alvo := _selecionar_alvo()
	if alvo == null:
		return false
	var dados: Dictionary = alvo.call("obter_dados_interacao")
	if dados.is_empty():
		return false
	var snapshot: Dictionary = {}
	if jogador.has_method("criar_snapshot_espacial_3d"):
		snapshot = jogador.call("criar_snapshot_espacial_3d")
	if snapshot.is_empty():
		return false
	# A identidade e a posição do alvo são somente uma solicitação.
	# O servidor ainda precisa validar sessão, distância, estado e disponibilidade.
	pedido_interacao_autoritativo.emit({
		"coordVersion": 3,
		"entity": dados,
		"actor": snapshot,
		"requestedAtMs": Time.get_ticks_msec()
	})
	return true


func _selecionar_alvo() -> Node3D:
	if not is_instance_valid(jogador):
		return null
	var melhor: Node3D
	var melhor_prioridade := -1
	var menor_distancia := alcance_maximo
	for candidato_bruto in get_tree().get_nodes_in_group("entidades_interagiveis_3d"):
		if not is_instance_valid(candidato_bruto) or not candidato_bruto is Node3D:
			continue
		var candidato := candidato_bruto as Node3D
		if not candidato.has_method("obter_dados_interacao"):
			continue
		var dados: Dictionary = candidato.call("obter_dados_interacao")
		if dados.is_empty():
			continue
		var distancia := jogador.global_position.distance_to(candidato.global_position)
		if distancia > alcance_maximo:
			continue
		var prioridade := int(dados.get("priority", 0))
		if melhor == null or prioridade > melhor_prioridade or (prioridade == melhor_prioridade and distancia < menor_distancia):
			if exigir_alvo_visivel and not _linha_de_visao_livre(candidato):
				continue
			melhor = candidato
			melhor_prioridade = prioridade
			menor_distancia = distancia
	if melhor != alvo_atual:
		alvo_atual = melhor
		alvo_interacao_alterado.emit(alvo_atual)
	return melhor


func _linha_de_visao_livre(alvo: Node3D) -> bool:
	if not is_instance_valid(jogador) or not is_instance_valid(alvo):
		return false
	var espaco := get_world_3d().direct_space_state
	var origem := jogador.global_position + Vector3.UP * 0.9
	var destino := alvo.global_position + Vector3.UP * 0.6
	var consulta := PhysicsRayQueryParameters3D.create(origem, destino)
	consulta.exclude = [jogador.get_rid()]
	consulta.collide_with_areas = false
	consulta.collide_with_bodies = true
	var resultado := espaco.intersect_ray(consulta)
	return resultado.is_empty()
