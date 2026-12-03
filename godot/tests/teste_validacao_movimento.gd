extends SceneTree

const Validacao = preload("res://scripts/sistema_validacao_movimento.gd")
const Colisoes = preload("res://scripts/sistema_colisoes_mundo.gd")
const GuardaAurelia = preload("res://scripts/sistema_guarda_aurelia.gd")

func _initialize() -> void:
	var inicio := Vector2(1200.0, 1200.0)

	if not Validacao.posicao_valida(inicio, Vector2(1210.0, 1200.0), 100, 165.0):
		_falhar("Movimento curto e legítimo foi rejeitado.")
		return
	if Validacao.posicao_valida(inicio, Vector2(1300.0, 1200.0), 100, 165.0):
		_falhar("Movimento incompatível com a velocidade foi aceito.")
		return
	if Validacao.posicao_valida(inicio, Vector2(1270.0, 1200.0), 10000, 165.0):
		_falhar("Tempo ocioso foi convertido em crédito ilimitado de movimento.")
		return
	if Validacao.posicao_valida(inicio, Vector2(1210.0, 1200.0), -1, 165.0):
		_falhar("Intervalo negativo foi aceito.")
		return
	if Validacao.posicao_valida(inicio, Vector2(1210.0, 1200.0), 100, 0.0):
		_falhar("Velocidade autorizada nula foi aceita.")
		return
	if Validacao.posicao_valida(inicio, Vector2(INF, 1200.0), 100, 165.0):
		_falhar("Coordenada infinita foi aceita.")
		return
	if Validacao.posicao_inicial_valida(Vector2(-1.0, 1200.0)):
		_falhar("Posição inicial fora dos limites retangulares foi aceita.")
		return
	if Validacao.posicao_inicial_valida(Vector2(2400.0, 1200.0), Vector2(2400.0, 2400.0), true):
		_falhar("Posição inicial fora do limite circular foi aceita.")
		return
	if not Validacao.posicao_inicial_valida(Vector2(1200.0, 1200.0), Vector2(2400.0, 2400.0), true):
		_falhar("Centro do mapa foi rejeitado no modo circular.")
		return

	# A costa é autoritativa: a pé só se atravessa terra contínua; todos os canais são mar.
	if not Validacao.posicao_inicial_valida(Vector2(1260.0, 1010.0), Vector2(2400.0, 2400.0), false, true):
		_falhar("A capital deixou de aceitar uma posição inicial em terra.")
		return
	if Validacao.posicao_inicial_valida(Vector2(1200.0, 100.0), Vector2(2400.0, 2400.0), false, true):
		_falhar("O mar aberto foi aceito como posição inicial terrestre.")
		return
	if not Validacao.posicao_valida(Vector2(1190.0, 1520.0), Vector2(1200.0, 1520.0), 100, 165.0, Vector2(2400.0, 2400.0), false, true):
		_falhar("O movimento em terra firme foi rejeitado.")
		return
	if Colisoes.trajeto_valido(Vector2(930.0, 1385.0), Vector2(990.0, 1385.0), false, {}, [], true):
		_falhar("O personagem atravessou a pé o canal que antes tinha uma ponte.")
		return
	if Validacao.posicao_valida(Vector2(930.0, 1385.0), Vector2(955.0, 1385.0), 100, 165.0, Vector2(2400.0, 2400.0), false, true):
		_falhar("O jogador pôde avançar a pé para dentro do canal marítimo.")
		return
	if Colisoes.trajeto_valido(Vector2(930.0, 1385.0), Vector2(1000.0, 1385.0), false, {}, [], true):
		_falhar("O jogador recebeu permissão para atravessar o canal fora da ponte.")
		return
	if Colisoes.trajeto_valido(Vector2(945.0, 1300.0), Vector2(990.0, 1300.0), false, {}, [], true):
		_falhar("O antigo corredor da ponte ocidental continua caminhável.")
		return

	# O guarda ocupa o lado do portão, sem bloquear o corredor de entrada da cidade.
	if not GuardaAurelia.esta_perto(GuardaAurelia.POSICAO_GUARDA):
		_falhar("A posição do guarda não corresponde ao próprio alcance de interação.")
		return
	if Colisoes.trajeto_valido(
		Vector2(1450.0, 1120.0),
		GuardaAurelia.POSICAO_GUARDA,
		false, {}, [], true
	):
		_falhar("O movimento atravessou o guarda estacionado no portão leste de Aurélia.")
		return
	if not Colisoes.trajeto_valido(
		Vector2(1510.0, 1060.0),
		Vector2(1510.0, 1060.0),
		false, {}, [], true
	):
		_falhar("A colisão do guarda bloqueou o espaço livre ao lado do portão leste.")
		return
	print("TESTE DE VALIDAÇÃO DE MOVIMENTO: limites, velocidade, tempo, canais e guarda de Aurélia aprovados.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE VALIDAÇÃO DE MOVIMENTO: " + mensagem)
	quit(1)
