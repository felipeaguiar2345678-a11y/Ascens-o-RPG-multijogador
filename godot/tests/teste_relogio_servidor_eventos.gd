extends SceneTree

const RELOGIO = preload("res://scripts/sistema_relogio_servidor.gd")
var _falhou := false

func _initialize() -> void:
	_validar_estimativa_monotonica()
	_validar_tempo_decorrido_evento()
	_validar_evento_futuro_e_referencia_invalida()
	if _falhou:
		quit(1)
		return
	print("OK: relógio do servidor, monotônico e duração de eventos.")
	quit(0)

func _validar_estimativa_monotonica() -> void:
	var estimado := RELOGIO.estimar_agora_unix_ms(500000, 1000, 1750)
	if estimado != 500750:
		_falhar("A estimativa deve avançar pelo tempo monotônico local.")

func _validar_tempo_decorrido_evento() -> void:
	var decorrido := RELOGIO.calcular_decorrido_evento_ms(499000, 500000, 1000, 1750)
	if decorrido != 1750:
		_falhar("A idade do evento deve usar a referência do servidor.")

func _validar_evento_futuro_e_referencia_invalida() -> void:
	var futuro := RELOGIO.calcular_decorrido_evento_ms(501000, 500000, 1000, 1750)
	if futuro != 0:
		_falhar("Evento ligeiramente futuro deve ter idade zero, nunca negativa.")
	var invalido := RELOGIO.calcular_decorrido_evento_ms(499000, 0, 1000, 1750)
	if invalido != -1:
		_falhar("Sem âncora válida, o cálculo deve solicitar fallback.")
	var monotono_invalido := RELOGIO.estimar_agora_unix_ms(500000, 2000, 1999)
	if monotono_invalido != -1:
		_falhar("Uma amostra monotônica regressiva deve ser rejeitada.")

func _falhar(mensagem: String) -> void:
	_falhou = true
	push_error(mensagem)
