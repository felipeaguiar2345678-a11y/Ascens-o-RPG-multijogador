extends SceneTree

const CENA_MUNDO: PackedScene = preload("res://scenes/3d/mundo_3d.tscn")

func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var mundo := CENA_MUNDO.instantiate() as MundoReconstrucao3D
	if mundo == null:
		push_error("Não foi possível instanciar o mundo para testar o vento.")
		quit(1)
		return
	root.add_child(mundo)
	await process_frame

	var vegetacao := mundo.get_node_or_null("Vegetacao") as Node3D
	if vegetacao == null:
		push_error("Agrupador de vegetação não foi criado.")
		mundo.queue_free()
		quit(1)
		return

	var falhas: Array[String] = []
	var nomes := ["ArvoresComuns", "ArvoresVariadas", "ArvoresCopasLargas", "ArvoresCopasEsguias", "PinheirosAltos", "Arbustos", "GramaAlta"]
	# A vegetação é carregada por streaming: o primeiro raio de chunks não
	# precisa conter todas as categorias. O teste percorre os 16 chunks para
	# validar o catálogo completo sem exigir que tudo fique carregado em jogo.
	for z in range(4):
		for x in range(4):
			mundo.call("_criar_vegetacao_chunk", Vector2i(x, z))
	await process_frame
	mundo.call("_atualizar_vento", 0.0)
	var grupos: Array = mundo.get("_vegetacao_animada")
	var visuais_por_nome: Dictionary = {}
	for grupo in grupos:
		var referencia_visual: Variant = grupo.get("visual")
		if not is_instance_valid(referencia_visual) or not referencia_visual is MultiMeshInstance3D:
			continue
		var visual := referencia_visual as MultiMeshInstance3D
		if visual.multimesh != null and visual.multimesh.instance_count > 0:
			visuais_por_nome[visual.name] = visual

	mundo.set("_tempo_vento", 0.0)
	for nome in nomes:
		var visual := visuais_por_nome.get(nome) as MultiMeshInstance3D
		if visual == null:
			falhas.append("Categoria sem instâncias animáveis em todos os chunks: " + nome)
			continue

		var grupo_encontrado: Dictionary = {}
		for grupo in grupos:
			if grupo.get("visual") == visual:
				grupo_encontrado = grupo
				break
		if grupo_encontrado.is_empty():
			falhas.append("Grupo não foi registrado no controlador de vento: " + nome)
			continue

		var bases: Array = grupo_encontrado.get("bases", [])
		var amplitude := float(grupo_encontrado.get("amplitude", 0.0))
		if bases.size() != visual.multimesh.instance_count:
			falhas.append("Quantidade de transformações-base diverge das instâncias: " + nome)
			continue
		if amplitude <= 0.0:
			falhas.append("Amplitude de vento inválida: " + nome)
			continue

		var encontrou_inclinacao := false
		for i in range(bases.size()):
			var antes: Transform3D = bases[i]
			var depois: Transform3D = mundo.call("_calcular_transform_vento", antes, i, amplitude, 2.0)
			if not antes.basis.is_equal_approx(depois.basis):
				encontrou_inclinacao = true
			if not antes.origin.is_equal_approx(depois.origin):
				falhas.append("O vento deslocou a base da planta em vez de incliná-la no próprio ponto: " + nome)
				break
			if depois.basis.determinant() <= 0.0:
				falhas.append("A transformação de vento gerou uma base inválida: " + nome)
				break
		if not encontrou_inclinacao:
			falhas.append("O cálculo de vento não alterou a orientação de nenhuma instância: " + nome)

	# Exercita também o caminho de atualização que envia os resultados ao MultiMesh.
	mundo.call("_atualizar_vento", 2.0)
	if not is_equal_approx(float(mundo.get("_tempo_vento")), 2.0):
		falhas.append("Relógio interno do vento não recebeu o delta controlado.")

	mundo.queue_free()
	await process_frame
	if not falhas.is_empty():
		for falha in falhas:
			push_error(falha)
		quit(1)
		return
	print("OK: cálculo de vento inclina as cinco silhuetas arbóreas, arbustos e grama sem deslocar as bases; atualização MultiMesh exercitada.")
	quit(0)
