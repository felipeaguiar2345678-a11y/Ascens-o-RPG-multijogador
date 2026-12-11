extends SceneTree

const GERENCIADOR_SCRIPT = preload("res://scripts/3d/gerenciador_areas_3d.gd")

func _initialize() -> void:
	var falhas: Array[String] = []
	var ids: Dictionary = GERENCIADOR_SCRIPT.AREAS_INTERIORES
	if ids.size() != 8:
		falhas.append("O catálogo deve conter exatamente oito estabelecimentos.")
	for id in ["ferreiro", "curandeiro", "biblioteca", "estalagem", "comerciante", "guilda", "armazem", "residencia"]:
		if not ids.has(id):
			falhas.append("Estabelecimento ausente no catálogo: " + id)
	for id in ids:
		if not String(ids[id]).begins_with("res://scenes/3d/interiores/"):
			falhas.append("Interior fora do diretório de áreas independentes: " + id)
	if GERENCIADOR_SCRIPT.CENA_EXTERNA != "res://scenes/3d/mundo_3d.tscn":
		falhas.append("Cena externa de retorno divergente.")
	if not falhas.is_empty():
		for falha in falhas:
			push_error(falha)
		quit(1)
		return
	print("OK: catálogo de oito áreas internas independentes.")
	quit(0)
