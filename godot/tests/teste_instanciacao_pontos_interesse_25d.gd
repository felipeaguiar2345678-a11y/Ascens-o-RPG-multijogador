extends SceneTree

const Validador = preload("res://scripts/sistema_validacao_pontos_interesse.gd")
const Construtor = preload("res://scripts/pontos_interesse_25d.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var raiz := Node3D.new()
	raiz.name = "TestePontosInteresse"
	root.add_child(raiz)
	var candidatos: Array = Validador.obter_candidatos()
	if candidatos.size() != 7:
		_falhar("O catálogo não contém os sete pontos de interesse previstos.")
		return
	var ids: Dictionary = {}
	for candidato in candidatos:
		var resultado: Dictionary = Validador.validar_candidato(candidato)
		if not bool(resultado.get("ok", false)):
			_falhar("Candidato deixou de ser válido: " + str(resultado))
			return
		var id := str(candidato.get("id", ""))
		if ids.has(id):
			_falhar("ID de ponto de interesse duplicado: " + id)
			return
		ids[id] = true
		var local := Construtor.construir(raiz, Vector3.ZERO, candidato)
		if not is_instance_valid(local):
			_falhar("Não construiu a estrutura física " + id)
			return
		if local.get_child_count() < 5:
			_falhar("Estrutura sem composição visual suficiente: " + id)
			return
		var colisao := local.find_children("*", "StaticBody3D", true, false)
		if colisao.is_empty():
			_falhar("Estrutura sem colisão física: " + id)
			return
		var interacao := local.get_node_or_null("Interacao") as Area3D
		if interacao == null:
			_falhar("Estrutura sem área de interação: " + id)
			return
		if id == "vale_ribeirinho_caverna":
			for nome_tunel in ["TunelPiso", "TunelParedeEsquerda", "TunelParedeDireita", "TunelTeto"]:
				if local.find_child(nome_tunel, true, false) == null:
					_falhar("A caverna não contém o trecho caminhável " + nome_tunel)
					return
		var dados := interacao.call("obter_dados_interacao") as Dictionary
		if str(dados.get("entityId", "")) != "poi_" + id or str(dados.get("entityType", "")) != "objeto":
			_falhar("Contrato de interação inconsistente: " + id + " " + str(dados))
			return
	await process_frame
	if raiz.get_child_count() != 7:
		_falhar("A árvore final não preservou os sete locais instanciados.")
		return
	print("OK: sete pontos de interesse têm geometria própria, colisão física e interação identificada.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE INSTANCIAÇÃO DE POIs 2.5D: " + mensagem)
	quit(1)
