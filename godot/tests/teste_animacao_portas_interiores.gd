extends SceneTree

const CATALOGO = preload("res://scripts/sistema_estabelecimentos_aurelia.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	for id in CATALOGO.listar_ids():
		var dados: Dictionary = CATALOGO.obter_estabelecimento(id)
		var cena := load(str(dados.get("cena_interior", ""))) as PackedScene
		if cena == null:
			_falhar("Não foi possível carregar a cena do interior: " + id)
			return
		var interior := cena.instantiate() as Node3D
		if interior == null:
			_falhar("Interior não instanciou como Node3D: " + id)
			return
		root.add_child(interior)
		await process_frame
		var eixo := interior.get_node_or_null("Eixo_Porta") as Node3D
		var folha := interior.get_node_or_null("Eixo_Porta/Porta_Saida") as MeshInstance3D
		if not is_instance_valid(eixo) or not is_instance_valid(folha):
			_falhar("A porta de %s precisa de eixo articulado e folha visual independente." % id)
			return
		if not interior.has_method("definir_porta_aberta"):
			_falhar("O interior %s não oferece controle de abertura da porta." % id)
			return
		interior.call("definir_porta_aberta", true)
		await create_timer(0.36).timeout
		if not is_equal_approx(eixo.rotation.y, deg_to_rad(-82.0)):
			_falhar("A porta de %s não completou a animação de abertura." % id)
			return
		interior.call("definir_porta_aberta", false)
		await create_timer(0.36).timeout
		if not is_zero_approx(eixo.rotation.y):
			_falhar("A porta de %s não completou a animação de fechamento." % id)
			return
		interior.queue_free()
		await process_frame
	print("OK: as oito portas articuladas abrem e fecham por animação.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
