extends SceneTree

const CATALOGO = preload("res://scripts/sistema_estabelecimentos_aurelia.gd")
const IDS := [
	"aurelia_ferraria", "aurelia_clinica", "aurelia_mercado_armas",
	"aurelia_mercado_armaduras", "aurelia_alquimia", "aurelia_guilda",
	"aurelia_biblioteca", "aurelia_estalagem"
]

func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var ids_cenas := {}
	for id in IDS:
		var dados: Dictionary = CATALOGO.obter_estabelecimento(id)
		var caminho := str(dados.get("cena_interior", ""))
		if caminho.is_empty() or not ResourceLoader.exists(caminho):
			_falhar("Cena de interior ausente para " + id)
			return
		var cena := load(caminho) as PackedScene
		if not is_instance_valid(cena):
			_falhar("Não foi possível carregar a cena de " + id)
			return
		var interior := cena.instantiate() as Node3D
		if not is_instance_valid(interior) or str(interior.get("estabelecimento_id")) != id:
			_falhar("Cena não corresponde ao ID " + id)
			if is_instance_valid(interior):
				interior.free()
			return
		root.add_child(interior)
		await process_frame
		for marcador in ["PontoSaida", "PontoNPC", "PontoServico"]:
			if not is_instance_valid(interior.get_node_or_null(marcador)):
				_falhar("Interior %s sem marcador %s" % [id, marcador])
				interior.queue_free()
				return
		var area_saida := interior.get_node_or_null("AreaSaida") as Area3D
		if not is_instance_valid(area_saida) or str(area_saida.get_meta("estabelecimento_id", "")) != id or str(area_saida.get_meta("tipo_interacao", "")) != "sair_estabelecimento":
			_falhar("Interior %s sem porta/área de saída vinculada." % id)
			interior.queue_free()
			return
		if not is_instance_valid(interior.get_node_or_null("Porta_Saida")):
			_falhar("Interior %s sem porta física de retorno." % id)
			interior.queue_free()
			return
		if not bool(interior.get_meta("interior_compartilhavel", false)):
			_falhar("Interior não declarou identidade compartilhável: " + id)
			interior.queue_free()
			return
		if interior.get_child_count() < 8:
			_falhar("Interior sem estrutura/decoracao suficiente: " + id)
			interior.queue_free()
			return
		if ids_cenas.has(caminho):
			_falhar("Dois estabelecimentos estão usando a mesma cena: " + caminho)
			interior.queue_free()
			return
		ids_cenas[caminho] = true
		interior.queue_free()
		await process_frame
	print("OK: oito cenas próprias de interiores carregam com decoração, pontos de NPC/serviço e porta física de saída.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
