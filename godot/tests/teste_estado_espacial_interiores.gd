extends SceneTree

const ESTADO_INTERIORES = preload("res://scripts/sistema_estado_espacial_interiores.gd")
const CATALOGO = preload("res://scripts/sistema_estabelecimentos_aurelia.gd")

func _initialize() -> void:
	_executar()


func _executar() -> void:
	var sistema = ESTADO_INTERIORES.new()
	var id := "aurelia_ferraria"
	var porta: Vector2 = CATALOGO.obter_posicao_porta_mundo_2d(id)
	var entrada_a := sistema.entrar(7, "uid-a", 2, id, porta, true, false)
	if not bool(entrada_a.get("ok", false)):
		_falhar("O primeiro jogador não conseguiu entrar no interior.")
		return
	var entrada_b := sistema.entrar(9, "uid-b", 1, id, porta, true, false)
	if not bool(entrada_b.get("ok", false)):
		_falhar("O segundo jogador não conseguiu compartilhar o mesmo interior.")
		return
	if sistema.listar_snapshot(id).size() != 2:
		_falhar("Os dois jogadores não aparecem no snapshot compartilhado.")
		return
	var snapshot: Dictionary = sistema.listar_snapshot(id)[0]
	if snapshot.has("uid") or snapshot.has("geracao_sessao"):
		_falhar("O snapshot público expôs identidade privada da sessão.")
		return

	var restauracao := ESTADO_INTERIORES.new()
	var retomada := restauracao.restaurar(11, "uid-retorno", 4, id, porta, Vector2(175.0, 95.0), true, false)
	if not bool(retomada.get("ok", false)):
		_falhar("A sessão não restaurou a última posição interna confirmada.")
		return
	var estado_retomado: Dictionary = retomada.get("estado", {})
	if estado_retomado.get("posicao_local", Vector2.ZERO) != Vector2(175.0, 95.0):
		_falhar("A posição interna restaurada não corresponde ao último estado salvo.")
		return
	if restauracao.restaurar(12, "uid-invalido", 1, id, porta, Vector2(500.0, 500.0), true, false).get("ok", false):
		_falhar("Uma posição interna salva fora dos limites foi restaurada.")
		return

	var movimento := sistema.validar_movimento(7, "uid-a", 2, Vector2(130.0, 160.0), 100, false)
	if not bool(movimento.get("ok", false)):
		_falhar("Movimento local válido foi rejeitado.")
		return
	if sistema.validar_movimento(7, "uid-antigo", 1, Vector2(130.0, 160.0), 100, false).get("ok", false):
		_falhar("Uma geração de sessão antiga conseguiu mover o personagem.")
		return
	if sistema.validar_movimento(7, "uid-a", 2, Vector2(500.0, 160.0), 100, false).get("ok", false):
		_falhar("Movimento para fora dos limites do interior foi aceito.")
		return
	if sistema.validar_movimento(7, "uid-a", 2, Vector2(210.0, 160.0), 35, false).get("ok", false):
		_falhar("Movimento acima da velocidade permitida foi aceito.")
		return
	if sistema.validar_movimento(7, "uid-a", 2, Vector2(130.0, 160.0), 100, true).get("ok", false):
		_falhar("Movimento durante combate foi aceito.")
		return

	var saida := sistema.sair(7, "uid-a", 2, true, false)
	if not bool(saida.get("ok", false)):
		_falhar("O jogador não conseguiu sair do interior.")
		return
	var retorno: Vector2 = saida.get("posicao_retorno", Vector2(INF, INF))
	if not is_finite(retorno.x) or not is_finite(retorno.y):
		_falhar("A posição de retorno não é válida.")
		return
	if sistema.listar_snapshot(id).size() != 1:
		_falhar("A saída de um jogador removeu os demais ocupantes.")
		return
	if sistema.remover_sessao(9, "uid-b", 0):
		_falhar("Uma sessão incorreta removeu o jogador conectado.")
		return
	if not sistema.remover_sessao(9, "uid-b", 1):
		_falhar("A desconexão válida não removeu a ocupação.")
		return
	if not sistema.listar_snapshot(id).is_empty():
		_falhar("A sala manteve ocupantes fantasmas após desconexão.")
		return
	print("TESTE DE ESTADO ESPACIAL DOS INTERIORES: presença compartilhada, movimento local, privacidade, retorno e desconexão aprovados.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE DE ESTADO ESPACIAL DOS INTERIORES: " + mensagem)
	quit(1)
