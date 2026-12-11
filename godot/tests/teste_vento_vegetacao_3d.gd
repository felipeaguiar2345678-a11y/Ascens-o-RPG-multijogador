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
	var transformacoes_iniciais: Dictionary = {}
	for nome in nomes:
		var visual := vegetacao.get_node_or_null(nome) as MultiMeshInstance3D
		if visual == null or visual.multimesh == null or visual.multimesh.instance_count == 0:
			falhas.append("Grupo sem instâncias para animação: " + nome)
			continue
		transformacoes_iniciais[nome] = visual.multimesh.get_instance_transform(0)

	# SceneTree.process_frame não garante um intervalo de tempo estável em headless.
	# Aplicamos um delta explícito para testar deterministicamente a função usada por _process.
	mundo.call("_atualizar_vento", 0.37)

	for nome in nomes:
		var visual := vegetacao.get_node_or_null(nome) as MultiMeshInstance3D
		if visual == null or not transformacoes_iniciais.has(nome):
			continue
		var antes: Transform3D = transformacoes_iniciais[nome]
		var depois := visual.multimesh.get_instance_transform(0)
		if antes.basis.is_equal_approx(depois.basis):
			falhas.append("O vento não alterou a orientação das instâncias: " + nome)
		if not antes.origin.is_equal_approx(depois.origin):
			falhas.append("O vento deslocou a base da planta em vez de incliná-la no próprio ponto: " + nome)

	if mundo.get("_tempo_vento") <= 0.0:
		falhas.append("Relógio interno do vento não avançou.")

	mundo.queue_free()
	await process_frame
	if not falhas.is_empty():
		for falha in falhas:
			push_error(falha)
		quit(1)
		return
	print("OK: vento procedural altera a inclinação de árvores, pinheiros, arbustos e grama sem deslocar as bases.")
	quit(0)
