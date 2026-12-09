extends SceneTree
## Verifica o ciclo de vida das nove regiões ao redor do personagem:
## não recria a região enquanto o ator permanece nela e descarta as regiões
## que saem do raio de streaming ao atravessar uma fronteira.

const GERENCIADOR = preload("res://scripts/gerenciador_regioes_terreno_25d.gd")
const PONTE = preload("res://scripts/ponte_coordenadas_25d.gd")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var gerenciador := GERENCIADOR.new() as Node3D
	# O teste valida o streaming, não a densidade final da malha.
	gerenciador.subdivisoes = 4
	gerenciador.raio_regioes = 1
	root.add_child(gerenciador)

	var posicao_a := Vector2(1190.0, 1520.0)
	gerenciador.atualizar_regioes(posicao_a)
	await process_frame
	var regioes_a: Dictionary = gerenciador.get("_regioes_carregadas")
	if regioes_a.size() != 9:
		_falhar("O primeiro carregamento deveria manter exatamente nove regiões.", gerenciador)
		return

	var chave_a := _chave_regiao(gerenciador, posicao_a)
	if not regioes_a.has(chave_a):
		_falhar("A região do personagem não foi carregada.", gerenciador)
		return
	var regiao_preservada_id := (regioes_a[chave_a] as Node3D).get_instance_id()
	# A travessia de 290 px equivale a duas células regionais para oeste.
	# A região central antiga sai da janela; a coluna oeste é a sobreposição.
	var chave_sobreposta := chave_a + Vector2i(-1, 0)
	if not regioes_a.has(chave_sobreposta):
		_falhar("A região de sobreposição não existia antes da travessia.", gerenciador)
		return
	var regiao_sobreposta_id := (regioes_a[chave_sobreposta] as Node3D).get_instance_id()

	# A API nativa 3D usa X/Z para streaming; variações de altura não
	# devem recarregar a janela horizontal ao subir ou cair.
	var local_a: Vector3 = PONTE.mundo_2d_para_local_3d(
		posicao_a,
		gerenciador.origem_mundo_2d,
		gerenciador.pixels_por_unidade
	)
	gerenciador.atualizar_regioes_3d(Vector3(local_a.x, 18.0, local_a.z))
	await process_frame
	var regioes_altura: Dictionary = gerenciador.get("_regioes_carregadas")
	if regioes_altura.size() != 9 or (regioes_altura[chave_a] as Node3D).get_instance_id() != regiao_preservada_id:
		_falhar("A mudança de altura 3D reconstruiu indevidamente o streaming horizontal.", gerenciador)
		return

	# Uma atualização dentro da mesma região não deve reconstruir o cenário.
	gerenciador.atualizar_regioes(posicao_a + Vector2(2.0, 0.0))
	await process_frame
	var regioes_sem_mover: Dictionary = gerenciador.get("_regioes_carregadas")
	if (regioes_sem_mover[chave_a] as Node3D).get_instance_id() != regiao_preservada_id:
		_falhar("O streaming recriou a região sem cruzar uma fronteira.", gerenciador)

	# Cruzar para oeste desloca a janela 3x3: três regiões antigas saem,
	# três novas entram e as seis sobrepostas permanecem carregadas.
	var posicao_b := Vector2(900.0, 1520.0)
	gerenciador.atualizar_regioes(posicao_b)
	await process_frame
	var regioes_b: Dictionary = gerenciador.get("_regioes_carregadas")
	var chave_b := _chave_regiao(gerenciador, posicao_b)
	if regioes_b.size() != 9 or not regioes_b.has(chave_b):
		_falhar("A janela regional não acompanhou o personagem após a travessia.", gerenciador)
		return
	var regiao_fora_da_janela := chave_a + Vector2i(1, 0)
	if regioes_b.has(regiao_fora_da_janela):
		_falhar("Uma região que saiu da janela de streaming permaneceu carregada.", gerenciador)
		return
	# A região de sobreposição deve manter a mesma instância: o gerenciador
	# não deve destruir e reconstruir todo o terreno a cada fronteira.
	if not regioes_b.has(chave_sobreposta):
		_falhar("A região sobreposta foi descartada durante a travessia.", gerenciador)
		return
	if (regioes_b[chave_sobreposta] as Node3D).get_instance_id() != regiao_sobreposta_id:
		_falhar("A região sobreposta foi reconstruída durante a travessia.", gerenciador)
		return

	for chave in regioes_b.keys():
		if not regioes_b[chave] is Node3D:
			_falhar("O registro de uma região carregada está inválido.", gerenciador)
			return

	gerenciador.queue_free()
	print("OK: janela 3x3 estável, sem reconstrução local e com descarte após cruzar fronteira.")
	quit(0)


func _chave_regiao(gerenciador: Node3D, posicao: Vector2) -> Vector2i:
	var local: Vector3 = PONTE.mundo_2d_para_local_3d(
		posicao,
		gerenciador.origem_mundo_2d,
		gerenciador.pixels_por_unidade
	)
	return Vector2i(
		floori(local.x / gerenciador.tamanho_regiao_3d),
		floori(local.z / gerenciador.tamanho_regiao_3d)
	)


func _falhar(mensagem: String, gerenciador: Node) -> void:
	push_error(mensagem)
	gerenciador.queue_free()
	quit(1)
