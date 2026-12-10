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

	# A altura igual na emenda nao basta: comparamos a inclinacao
	# estimada nos dois segmentos de malha que compartilham a fronteira.
	# Cada derivada usa os vertices da propria regiao e o vertice compartilhado,
	# reproduzindo a comparacao de normais entre as duas malhas.
	var passo_normal: float = float(gerenciador.tamanho_regiao_3d) / float(gerenciador.subdivisoes)
	var tolerancia_inclinacao := 0.08
	for indice in range(-3, 4):
		var x_fronteira: float = float(indice) * float(gerenciador.tamanho_regiao_3d)
		var z_fronteira: float = float(indice) * float(gerenciador.tamanho_regiao_3d)
		var inclinacao_x_esquerda := _inclinacao_x(gerenciador, x_fronteira - passo_normal * 0.5, 12.0, passo_normal * 0.5)
		var inclinacao_x_direita := _inclinacao_x(gerenciador, x_fronteira + passo_normal * 0.5, 12.0, passo_normal * 0.5)
		var inclinacao_z_superior := _inclinacao_z(gerenciador, 12.0, z_fronteira - passo_normal * 0.5, passo_normal * 0.5)
		var inclinacao_z_inferior := _inclinacao_z(gerenciador, 12.0, z_fronteira + passo_normal * 0.5, passo_normal * 0.5)
		if absf(inclinacao_x_esquerda - inclinacao_x_direita) > tolerancia_inclinacao:
			var altura_x_antes: float = gerenciador.obter_altura_local_3d(Vector2(x_fronteira - passo_normal * 2.0, 12.0))
			var altura_x_centro: float = gerenciador.obter_altura_local_3d(Vector2(x_fronteira, 12.0))
			var altura_x_depois: float = gerenciador.obter_altura_local_3d(Vector2(x_fronteira + passo_normal * 2.0, 12.0))
			var contexto_x_antes: Dictionary = AMBIENTES.obter_contexto(gerenciador.origem_mundo_2d + Vector2(x_fronteira - passo_normal * 2.0, 12.0) * gerenciador.pixels_por_unidade)
			var contexto_x_centro: Dictionary = AMBIENTES.obter_contexto(gerenciador.origem_mundo_2d + Vector2(x_fronteira, 12.0) * gerenciador.pixels_por_unidade)
			var contexto_x_depois: Dictionary = AMBIENTES.obter_contexto(gerenciador.origem_mundo_2d + Vector2(x_fronteira + passo_normal * 2.0, 12.0) * gerenciador.pixels_por_unidade)
			print("DIAGNOSTICO COSTURA X indice=%d esquerda=%.6f direita=%.6f delta=%.6f x=%.2f z=12.00 alturas=[%.6f,%.6f,%.6f] contextos=[%s,%s,%s] amostras=[%s | %s | %s]" % [indice, inclinacao_x_esquerda, inclinacao_x_direita, absf(inclinacao_x_esquerda - inclinacao_x_direita), x_fronteira, altura_x_antes, altura_x_centro, altura_x_depois, str(contexto_x_antes.get("ecossistemaId", "vazio")), str(contexto_x_centro.get("ecossistemaId", "vazio")), str(contexto_x_depois.get("ecossistemaId", "vazio")), _resumo_amostra(gerenciador, x_fronteira - passo_normal, 12.0), _resumo_amostra(gerenciador, x_fronteira, 12.0), _resumo_amostra(gerenciador, x_fronteira + passo_normal, 12.0)])
			_falhar("A inclinacao X divergiu na costura regional (%d)." % indice, gerenciador)
			return
		if absf(inclinacao_z_superior - inclinacao_z_inferior) > tolerancia_inclinacao:
			var altura_z_antes: float = gerenciador.obter_altura_local_3d(Vector2(12.0, z_fronteira - passo_normal * 2.0))
			var altura_z_centro: float = gerenciador.obter_altura_local_3d(Vector2(12.0, z_fronteira))
			var altura_z_depois: float = gerenciador.obter_altura_local_3d(Vector2(12.0, z_fronteira + passo_normal * 2.0))
			var contexto_z_antes: Dictionary = AMBIENTES.obter_contexto(gerenciador.origem_mundo_2d + Vector2(12.0, z_fronteira - passo_normal * 2.0) * gerenciador.pixels_por_unidade)
			var contexto_z_centro: Dictionary = AMBIENTES.obter_contexto(gerenciador.origem_mundo_2d + Vector2(12.0, z_fronteira) * gerenciador.pixels_por_unidade)
			var contexto_z_depois: Dictionary = AMBIENTES.obter_contexto(gerenciador.origem_mundo_2d + Vector2(12.0, z_fronteira + passo_normal * 2.0) * gerenciador.pixels_por_unidade)
			print("DIAGNOSTICO COSTURA Z indice=%d superior=%.6f inferior=%.6f delta=%.6f x=12.00 z=%.2f alturas=[%.6f,%.6f,%.6f] contextos=[%s,%s,%s] terrenos=[%s,%s,%s]" % [indice, inclinacao_z_superior, inclinacao_z_inferior, absf(inclinacao_z_superior - inclinacao_z_inferior), z_fronteira, altura_z_antes, altura_z_centro, altura_z_depois, str(contexto_z_antes.get("ecossistemaId", "vazio")), str(contexto_z_centro.get("ecossistemaId", "vazio")), str(contexto_z_depois.get("ecossistemaId", "vazio")), str(contexto_z_antes.get("terreno", "vazio")), str(contexto_z_centro.get("terreno", "vazio")), str(contexto_z_depois.get("terreno", "vazio"))])
			_falhar("A inclinacao Z divergiu na costura regional (%d)." % indice, gerenciador)
			return

	var amostras := [
		{"nome":"Lago de Aurelia","ponto":Vector2(1530.0, 820.0),"agua":true},
		{"nome":"Rio principal","ponto":Vector2(1320.0, 1330.0),"agua":true},
		{"nome":"Lagoa do pantano","ponto":Vector2(1815.0, 1450.0),"agua":true},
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



func _inclinacao_x(gerenciador: Node, x: float, z: float, passo: float) -> float:
	var antes: float = gerenciador.obter_altura_local_3d(Vector2(x - passo, z))
	var depois: float = gerenciador.obter_altura_local_3d(Vector2(x + passo, z))
	return (depois - antes) / (passo * 2.0)


func _inclinacao_z(gerenciador: Node, x: float, z: float, passo: float) -> float:
	var antes: float = gerenciador.obter_altura_local_3d(Vector2(x, z - passo))
	var depois: float = gerenciador.obter_altura_local_3d(Vector2(x, z + passo))
	return (depois - antes) / (passo * 2.0)

func _falhar(mensagem: String, gerenciador: Node) -> void:
	push_error(mensagem)
	gerenciador.queue_free()
	quit(1)

# Reexecucao de diagnostico da costura regional no CI.


func _resumo_amostra(gerenciador: Node, x: float, z: float) -> String:
	var mundo: Vector2 = gerenciador.origem_mundo_2d + Vector2(x, z) * gerenciador.pixels_por_unidade
	var contexto: Dictionary = AMBIENTES.obter_contexto(mundo)
	var ruido: FastNoiseLite = gerenciador.get("_ruido")
	return "x=%.2f h=%.6f n=%.6f eco=%s habitat=%s terreno=%s agua=%s" % [x, gerenciador.obter_altura_local_3d(Vector2(x, z)), ruido.get_noise_2d(mundo.x, mundo.y), str(contexto.get("ecossistemaId", "vazio")), str(contexto.get("habitat", "vazio")), str(contexto.get("terreno", "vazio")), str(contexto.get("agua", false))]
