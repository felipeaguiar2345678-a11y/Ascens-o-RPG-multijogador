extends SceneTree

const Validacao = preload("res://scripts/3d/validacao_movimento_3d.gd")
const ModeloTerreno = preload("res://scripts/3d/modelo_terreno_clareira_3d.gd")

func _initialize() -> void:
	var modelo_a := ModeloTerreno.new()
	var modelo_b := ModeloTerreno.new()
	for ponto in [Vector2(40.0, 50.0), Vector2(12.0, 14.0), Vector2(68.0, 61.0), Vector2(79.0, 40.0)]:
		if not is_equal_approx(modelo_a.altura(ponto.x, ponto.y), modelo_b.altura(ponto.x, ponto.y)):
			_falhar("Instâncias do modelo de terreno produziram alturas diferentes.")
			return
	var altura := modelo_a.altura(40.0, 50.0)
	if not Validacao.altura_compativel_com_terreno(Vector3(40.0, altura + 0.03, 50.0), altura, true):
		_falhar("Posição corretamente apoiada no solo foi rejeitada.")
		return
	if Validacao.altura_compativel_com_terreno(Vector3(40.0, altura + 3.0, 50.0), altura, true):
		_falhar("Grounded muito acima do solo foi aceito.")
		return
	if Validacao.altura_compativel_com_terreno(Vector3(40.0, altura - 1.0, 50.0), altura, false):
		_falhar("Posição abaixo do solo foi aceita.")
		return
	if not Validacao.altura_compativel_com_terreno(Vector3(40.0, altura + 2.0, 50.0), altura, false):
		_falhar("Posição aérea válida foi rejeitada.")
		return
	print("TESTE ALTURA TERRENO 3D: modelo compartilhado, grounded e limite de subsolo verificados.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE ALTURA TERRENO 3D: " + mensagem)
	quit(1)
