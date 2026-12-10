extends SceneTree

const CATALOGO = preload("res://scripts/sistema_estabelecimentos_aurelia.gd")
const TRANSICOES = preload("res://scripts/sistema_transicoes_estabelecimentos.gd")
const TAMANHO_MUNDO := Vector2(2400.0, 2400.0)


func _initialize() -> void:
	_executar()


func _executar() -> void:
	var ids: Array[String] = CATALOGO.listar_ids()
	if ids.size() != 8:
		_falhar("Aurélia precisa manter os oito estabelecimentos registrados.")
		return

	var portas: Array[Vector2] = []
	for id in ids:
		var registro := CATALOGO.obter_estabelecimento(id)
		if registro.is_empty() or str(registro.get("cena_interior", "")).is_empty():
			_falhar("O estabelecimento %s não possui registro ou cena interior." % id)
			return
		var porta: Vector2 = CATALOGO.obter_posicao_porta_mundo_2d(id)
		if not _posicao_valida(porta):
			_falhar("A porta de %s está fora dos limites ou possui coordenadas inválidas." % id)
			return
		for porta_existente in portas:
			if porta.distance_to(porta_existente) < 24.0:
				_falhar("Duas portas de Aurélia estão sobrepostas ou próximas demais.")
				return
		portas.append(porta)

		var entrada := TRANSICOES.avaliar_entrada(id, porta, true, false)
		if not bool(entrada.get("ok", false)):
			_falhar("A posição da porta %s não é aceita pelo validador autoritativo." % id)
			return
		var retorno: Vector2 = TRANSICOES.obter_posicao_retorno(id)
		if not _posicao_valida(retorno):
			_falhar("O retorno de %s não é uma posição válida no mundo." % id)
			return
		if retorno.distance_to(porta) < TRANSICOES.DISTANCIA_RETORNO_PORTA_2D - 0.1:
			_falhar("O retorno de %s não afasta o jogador da porta." % id)
			return

	print("TESTE DE PORTAS DE AURÉLIA: oito entradas, coordenadas, separação e retornos aprovados.")
	quit(0)


func _posicao_valida(posicao: Vector2) -> bool:
	return is_finite(posicao.x) and is_finite(posicao.y) and posicao.x >= 0.0 and posicao.y >= 0.0 and posicao.x <= TAMANHO_MUNDO.x and posicao.y <= TAMANHO_MUNDO.y


func _falhar(mensagem: String) -> void:
	push_error("TESTE DE PORTAS DE AURÉLIA: " + mensagem)
	quit(1)
