extends SceneTree
const Registro = preload("res://scripts/sistema_estabelecimentos_aurelia.gd")

func _initialize() -> void:
	var ids := Registro.listar_ids()
	if ids.size() != 8:
		_falhar("O catálogo deve conter os oito estabelecimentos definidos.")
		return
	var vistos := {}
	for id in ids:
		if vistos.has(id):
			_falhar("ID de estabelecimento duplicado: " + id)
			return
		vistos[id] = true
		var registro := Registro.obter_estabelecimento(id)
		if str(registro.get("id", "")) != id or str(registro.get("nome", "")).is_empty():
			_falhar("Registro sem identidade ou nome válido: " + id)
			return
		if (registro.get("servicos", []) as Array).is_empty():
			_falhar("Estabelecimento sem serviços: " + id)
			return
	if not Registro.possui_servico("aurelia_ferraria", "forjar"):
		_falhar("A ferraria deve permitir forja.")
		return
	if Registro.possui_servico("aurelia_biblioteca", "forjar"):
		_falhar("A biblioteca não pode oferecer serviço de ferraria.")
		return
	if Registro.obter_estabelecimento_do_servico("aceitar_missao") != "aurelia_guilda":
		_falhar("Aceitar missão deve apontar para a guilda.")
		return
	if not Registro.possui_servico("aurelia_biblioteca", "consultar_livros") or not Registro.possui_servico("aurelia_biblioteca", "pesquisar_conhecimento"):
		_falhar("A biblioteca precisa oferecer consulta e pesquisa de conhecimento.")
		return
	if not Registro.possui_servico("aurelia_estalagem", "descansar") or not Registro.possui_servico("aurelia_estalagem", "socializar"):
		_falhar("A estalagem precisa oferecer descanso e socialização.")
		return
	if not Registro.obter_estabelecimento("nao_existe").is_empty():
		_falhar("ID desconhecido não pode retornar estabelecimento.")
		return
	var copia := Registro.obter_estabelecimento("aurelia_ferraria")
	(copia["servicos"] as Array).append("servico_inventado")
	if Registro.possui_servico("aurelia_ferraria", "servico_inventado"):
		_falhar("Alterar uma cópia não pode modificar o catálogo.")
		return
	print("TESTE DO REGISTRO DE ESTABELECIMENTOS DE AURELIA: aprovado.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DO REGISTRO DE ESTABELECIMENTOS DE AURELIA: " + mensagem)
	quit(1)
