extends SceneTree
## Protege a continuidade do relevo nas bordas de streaming e a classificação
## ecológica da água antes de qualquer migração do movimento físico.

const GERENCIADOR = preload("res://scripts/gerenciador_regioes_terreno_25d.gd")
const AMBIENTES = preload("res://scripts/sistema_ambientes_mundo.gd")

func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var gerenciador := GERENCIADOR.new() as Node3D
	root.add_child(gerenciador)

	# A mesma coordenada de fronteira precisa produzir a mesma altura,
	# independentemente de qual região fornece a amostra compartilhada.
	for eixo in ["x", "z"]:
		for indice in range(-3, 4):
			var chave_esquerda := Vector2i(0, indice)
			var chave_direita := Vector2i(1, indice)
			var altura_a: float = gerenciador._altura(chave_esquerda, gerenciador.tamanho_regiao_3d, gerenciador.tamanho_regiao_3d * 0.5)
			var altura_b: float = gerenciador._altura(chave_direita, 0.0, gerenciador.tamanho_regiao_3d * 0.5)
			if eixo == "z":
				altura_a = gerenciador._altura(Vector2i(indice, 0), gerenciador.tamanho_regiao_3d * 0.5, gerenciador.tamanho_regiao_3d)
				altura_b = gerenciador._altura(Vector2i(indice, 1), gerenciador.tamanho_regiao_3d * 0.5, 0.0)
			if not is_equal_approx(altura_a, altura_b):
				_falhar("A altura divergiu na costura regional (%s, %d)." % [eixo, indice], gerenciador)
				return

	var amostras := [
		{"nome":"Lago de Aurelia","ponto":Vector2(1530.0, 820.0),"agua":true},
		{"nome":"Rio principal","ponto":Vector2(1320.0, 1330.0),"agua":true},
		{"nome":"Lagoa do pantano","ponto":Vector2(1870.0, 1440.0),"agua":true},
		{"nome":"Clareira","ponto":Vector2(1190.0, 1520.0),"agua":false}
	]
	for amostra: Dictionary in amostras:
		var contexto: Dictionary = AMBIENTES.obter_contexto(amostra["ponto"])
		var agua_esperada := bool(amostra["agua"])
		if contexto.is_empty() or bool(contexto.get("agua", false)) != agua_esperada:
			_falhar("Classificacao de agua incorreta em %s." % amostra["nome"], gerenciador)
			return
		if gerenciador.contexto_permite_superficie_agua(contexto) != agua_esperada:
			_falhar("A malha de agua divergiu da ecologia em %s." % amostra["nome"], gerenciador)
			return
		print("OK: agua/ecologia %s." % amostra["nome"])

	gerenciador.queue_free()
	print("OK: costuras de altura continuas e agua alinhada a ecologia.")
	quit(0)


func _falhar(mensagem: String, gerenciador: Node) -> void:
	push_error(mensagem)
	gerenciador.queue_free()
	quit(1)
