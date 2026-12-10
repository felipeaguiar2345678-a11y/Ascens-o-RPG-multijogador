extends SceneTree

const Geometria = preload("res://scripts/sistema_geometria_mundo.gd")

func _initialize() -> void:
	for ponto_mar in [Vector2(1200, 100), Vector2(955, 1385), Vector2(1200, 760)]:
		if not Geometria.posicao_no_mar_navegavel_mini_versao(ponto_mar):
			_falhar("Uma área oceânica válida foi rejeitada: " + str(ponto_mar))
			return
	for ponto_terra in [Vector2(1260, 1010), Vector2(1190, 1520), Vector2(400, 900)]:
		if Geometria.posicao_no_mar_navegavel_mini_versao(ponto_terra):
			_falhar("O oceano foi permitido sobre terra ativa: " + str(ponto_terra))
			return
		if not Geometria.posicao_desembarque_valida_mini_versao(ponto_terra):
			_falhar("Um ponto terrestre ativo não permite desembarque: " + str(ponto_terra))
			return
	for ponto_reservado in [Vector2(1200, 300), Vector2(1400, 2040), Vector2(1900, 1400)]:
		if not Geometria.posicao_em_terra_reservada(ponto_reservado):
			_falhar("Uma massa terrestre futura deixou de ser identificada como reservada: " + str(ponto_reservado))
			return
		if Geometria.posicao_no_mar_navegavel_mini_versao(ponto_reservado):
			_falhar("Uma região futura foi aberta como rota marítima: " + str(ponto_reservado))
			return
	if Geometria.posicao_no_mar_navegavel_mini_versao(Vector2(0, 0)):
		_falhar("O canto externo ao limite circular foi aceito como oceano.")
		return
	if Geometria.posicao_desembarque_valida_mini_versao(Vector2(1200, 100)):
		_falhar("O sistema permitiu desembarque em água.")
		return
	if Geometria.posicao_no_mar_navegavel_mini_versao(Vector2(NAN, 10)):
		_falhar("O sistema aceitou coordenada não finita para navegação.")
		return
	print("TESTE DE GEOGRAFIA MARÍTIMA: mar navegável, terra ativa, desembarque e continentes reservados aprovados.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE DE GEOGRAFIA MARÍTIMA: " + mensagem)
	quit(1)
