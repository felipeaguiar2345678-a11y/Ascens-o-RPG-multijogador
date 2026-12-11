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
	var nomes := ["ArvoresComuns", "PinheirosAltos", "Arbustos", "GramaAlta"]
	var grupos: Array = mundo.get("_vegetacao_animada")
	var transformacoes_iniciais: Dictionary = {}

	# Restaura a pose-base e fixa o relógio para que o teste não dependa
	# da frequência de _process nem da temporização do runner headless.
	for grupo in grupos:
		var visual := grupo.get("visual") as MultiMeshInstance3D
		var bases: Array = grupo.get("bases", [])
		if not is_instance_valid(visual) or visual.multimesh == null:
			falhas.append("Grupo de vento sem MultiMesh válido.")
			continue
		for i in range(mini(bases.size(), visual.multimesh.instance_count)):
			visual.multimesh.set_instance_transform(i, bases[i])

	mundo.set("_tempo_vento", 0.0)
	for nome in nomes:
		var visual := vegetacao.get_node_or_null(nome) as MultiMeshInstance3D
		if visual == null or visual.multimesh == null or visual.multimesh.instance_count == 0:
			falhas.append("Grupo sem instâncias para animação: " + nome)
			continue
		transformacoes_iniciais[nome] = visual.multimesh.get_instance_transform(0)

	mundo.call("_atualizar_vento", 2.0)

	for nome in nomes:
		var visual := vegetacao.get_node_or_null(nome) as MultiMeshInstance3D
		if visual == null or visual.multimesh == null or not transformacoes_iniciais.has(nome):
			continue
		var bases: Array = []
		for grupo in grupos:
			if (grupo.get("visual") as Node) == visual:
				bases = grupo.get("bases", [])
				break
		var encontrou_inclinacao := false
		for i in range(mini(bases.size(), visual.multimesh.instance_count)):
			var antes: Transform3D = bases[i]
			var depois := visual.multimesh.get_instance_transform(i)
			if not antes.basis.is_equal_approx(depois.basis):
				encontrou_inclinacao = true
			if not antes.origin.is_equal_approx(depois.origin):
				falhas.append("O vento deslocou a base da planta em vez de incliná-la no próprio ponto: " + nome)
				break
		if not encontrou_inclinacao:
			falhas.append("O vento não alterou a orientação de nenhuma instância: " + nome)

	if not is_equal_approx(float(mundo.get("_tempo_vento")), 2.0):
		falhas.append("Relógio interno do vento não recebeu o delta controlado.")

	mundo.queue_free()
	await process_frame
	if not falhas.is_empty():
		for falha in falhas:
			push_error(falha)
		quit(1)
		return
	print("OK: vento procedural altera a inclinação de árvores, pinheiros, arbustos e grama sem deslocar as bases.")
	quit(0)
