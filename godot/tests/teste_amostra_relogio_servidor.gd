extends SceneTree

const AMOSTRA = preload("res://scripts/sistema_amostra_relogio_servidor.gd")
var _falhou := false

func _initialize() -> void:
	_validar_amostra_com_latencia()
	_validar_rejeicao_de_amostras()
	_validar_selecao_por_menor_rtt()
	if _falhou:
		quit(1)
		return
	print("OK: amostras NTP, RTT, deslocamento e filtragem.")
	quit(0)

func _validar_amostra_com_latencia() -> void:
	# RTT cliente=40ms; processamento servidor=10ms; offset estimado=495ms.
	var amostra := AMOSTRA.avaliar_amostra(1000, 1510, 1520, 1040, 40)
	if not bool(amostra.get("valida", false)):
		_falhar("Amostra válida deveria ser aceita.")
		return
	if int(amostra.get("rttMs", -1)) != 30:
		_falhar("RTT deve descontar o processamento do servidor.")
	if int(amostra.get("deslocamentoServidorMs", 0)) != 495:
		_falhar("Deslocamento deve usar os quatro timestamps.")
	if int(amostra.get("incertezaMs", -1)) != 15:
		_falhar("Incerteza deve ser metade do RTT estimado.")

func _validar_rejeicao_de_amostras() -> void:
	var regressiva := AMOSTRA.avaliar_amostra(100, 500, 510, 99, 40)
	if bool(regressiva.get("valida", true)):
		_falhar("Amostra com relógio cliente regressivo deve ser rejeitada.")
	var servidor_invertido := AMOSTRA.avaliar_amostra(100, 510, 500, 140, 40)
	if bool(servidor_invertido.get("valida", true)):
		_falhar("Amostra com processamento servidor negativo deve ser rejeitada.")
	var latencia := AMOSTRA.avaliar_amostra(100, 500, 510, 3100, 2600)
	if bool(latencia.get("valida", true)) or str(latencia.get("motivo", "")) != "latencia_excessiva":
		_falhar("Amostra com RTT acima do limite deve ser rejeitada.")

func _validar_selecao_por_menor_rtt() -> void:
	var amostras := [
		{"valida":true,"rttMs":180,"deslocamentoServidorMs":700},
		{"valida":false,"rttMs":1,"deslocamentoServidorMs":999},
		{"valida":true,"rttMs":35,"deslocamentoServidorMs":490}
	]
	var melhor := AMOSTRA.escolher_melhor_amostra(amostras)
	if int(melhor.get("rttMs", -1)) != 35 or int(melhor.get("deslocamentoServidorMs", 0)) != 490:
		_falhar("A seleção deve preferir a amostra válida com menor RTT.")

func _falhar(mensagem: String) -> void:
	_falhou = true
	push_error(mensagem)
