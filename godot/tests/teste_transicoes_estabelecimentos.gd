extends SceneTree

const TRANSICOES = preload("res://scripts/sistema_transicoes_estabelecimentos.gd")
const CATALOGO = preload("res://scripts/sistema_estabelecimentos_aurelia.gd")

func _initialize() -> void:
	_executar()


func _executar() -> void:
	var id := "aurelia_ferraria"
	var porta: Vector2 = CATALOGO.obter_posicao_porta_mundo_2d(id)
	var resultado := TRANSICOES.avaliar_entrada(id, porta, true, false)
	if not bool(resultado.get("ok", false)):
		_falhar("Entrada válida na porta da ferraria foi rejeitada.")
		return
	if TRANSICOES.avaliar_entrada(id, porta + Vector2(TRANSICOES.DISTANCIA_MAXIMA_PORTA_2D + 1.0, 0.0), true, false).get("ok", false):
		_falhar("Entrada distante da porta foi aceita.")
		return
	if TRANSICOES.avaliar_entrada(id, porta, false, false).get("ok", false):
		_falhar("Entrada sem sessão ativa foi aceita.")
		return
	if TRANSICOES.avaliar_entrada(id, porta, true, true).get("ok", false):
		_falhar("Entrada durante combate foi aceita.")
		return
	if TRANSICOES.avaliar_entrada(id, porta, true, false, id).get("ok", false):
		_falhar("Entrada duplicada em outro interior foi aceita.")
		return
	if TRANSICOES.avaliar_entrada("predio_falso", porta, true, false).get("ok", false):
		_falhar("ID de estabelecimento inexistente foi aceito.")
		return

	var saida := TRANSICOES.avaliar_saida(id, id, true, false)
	if not bool(saida.get("ok", false)):
		_falhar("Saída do próprio interior foi rejeitada.")
		return
	var retorno: Vector2 = saida.get("posicao_retorno", Vector2(INF, INF))
	var direcao := (retorno - CATALOGO.CENTRO_CIDADE_MUNDO_2D).normalized()
	if not is_finite(retorno.x) or not is_finite(retorno.y) or direcao.length_squared() < 0.99:
		_falhar("Ponto de retorno da porta é inválido.")
		return
	if TRANSICOES.avaliar_saida("aurelia_biblioteca", id, true, false).get("ok", false):
		_falhar("Saída por estabelecimento diferente foi aceita.")
		return
	if TRANSICOES.avaliar_saida(id, id, true, true).get("ok", false):
		_falhar("Saída durante combate foi aceita.")
		return

	var ocupacao := {}
	if not TRANSICOES.registrar_ocupante(ocupacao, 7, "uid-a", 2, id):
		_falhar("Primeiro jogador não entrou no registro compartilhado.")
		return
	if not TRANSICOES.registrar_ocupante(ocupacao, 9, "uid-b", 1, id):
		_falhar("Segundo jogador não entrou no mesmo interior compartilhado.")
		return
	if not TRANSICOES.registrar_ocupante(ocupacao, 11, "uid-c", 1, "aurelia_biblioteca"):
		_falhar("Jogador não pôde ocupar outro estabelecimento.")
		return
	var presentes: Array[int] = TRANSICOES.listar_ocupantes(ocupacao, id)
	if presentes != [7, 9]:
		_falhar("Lista de ocupantes não agrupou os dois jogadores no mesmo interior.")
		return
	if TRANSICOES.remover_ocupante(ocupacao, 7, "uid-a", 1):
		_falhar("Uma sessão antiga removeu a presença de uma sessão mais nova.")
		return
	if not TRANSICOES.remover_ocupante(ocupacao, 7, "uid-a", 2):
		_falhar("A sessão correta não conseguiu remover a própria presença.")
		return
	if TRANSICOES.listar_ocupantes(ocupacao, id) != [9]:
		_falhar("A remoção de um ocupante afetou os outros jogadores do interior.")
		return

	print("TESTE DE TRANSIÇÕES DE AURÉLIA: proximidade, sessão, combate, retorno e ocupação compartilhada aprovados.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE DE TRANSIÇÕES DE AURÉLIA: " + mensagem)
	quit(1)
