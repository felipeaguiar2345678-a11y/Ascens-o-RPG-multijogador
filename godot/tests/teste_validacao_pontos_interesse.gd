extends SceneTree

const Validador = preload("res://scripts/sistema_validacao_pontos_interesse.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var contexto_istmo: Dictionary = load("res://scripts/sistema_ambientes_mundo.gd").obter_contexto(Vector2(968.0,1240.0))
	if bool(contexto_istmo.get("agua", true)) or str(contexto_istmo.get("habitat", "")) != "planicie":
		_falhar("O corredor terrestre do istmo foi classificado como oceano ou habitat incorreto: " + str(contexto_istmo))
		return
	var resultado := Validador.validar_todos()
	if resultado.get("aprovados", []).size() != 7:
		_falhar("Nem todos os sete pontos planejados passaram pela validação geométrica: " + str(resultado))
		return
	if not resultado.get("rejeitados", []).is_empty():
		_falhar("O conjunto principal contém pontos rejeitados: " + str(resultado.get("rejeitados", [])))
		return
	var raios_minimos := {
		"clareira_ocidental_ruinas":76.0,
		"bosque_alto_observatorio":74.0,
		"istmo_marco_antigo":20.0,
		"aurelia_arredores_fazenda":76.0,
		"campos_imperiais_ruinas":80.0,
		"margem_rio_acampamento":66.0,
		"vale_ribeirinho_caverna":68.0
	}
	for candidato in Validador.obter_candidatos():
		var id := str(candidato.get("id", ""))
		if float(candidato.get("raio", 0.0)) < float(raios_minimos.get(id, INF)):
			_falhar("A reserva não cobre a pegada física da estrutura: " + id)
			return
	var posicao_ruinas_imperiais := Vector2.ZERO
	for candidato in Validador.obter_candidatos():
		if str(candidato.get("id", "")) == "campos_imperiais_ruinas":
			posicao_ruinas_imperiais = candidato.get("posicao", Vector2.ZERO)
	if posicao_ruinas_imperiais != Vector2(1480.0,1700.0):
		_falhar("As ruínas imperiais precisam permanecer na posição seca validada, afastada do rio e da caverna.")
		return
	var antiga_reserva_rio := Validador.validar_candidato({
		"id":"ruinas_imperiais_sobre_rio",
		"posicao":Vector2(1370.0,1600.0),
		"raio":80.0
	})
	if bool(antiga_reserva_rio.get("ok", true)):
		_falhar("O validador aceitou novamente a pegada imperial que atravessa o rio.")
		return
	var antigo_ponto_caverna := {
		"id":"caverna_antiga_sobre_rio",
		"posicao":Vector2(1320.0,1350.0),
		"raio":18.0
	}
	var rio := Validador.validar_candidato(antigo_ponto_caverna)
	if bool(rio.get("ok", true)):
		_falhar("O validador aceitou a antiga posição da caverna, que coincide com o rio.")
		return
	var terra_reservada := {
		"id":"poi_continente_reservado",
		"posicao":Vector2(1200.0,2000.0),
		"raio":12.0
	}
	var reservado := Validador.validar_candidato(terra_reservada)
	if bool(reservado.get("ok", true)):
		_falhar("O validador aceitou ponto de interesse em continente reservado.")
		return
	print("OK: sete pontos de interesse validados em terra ativa; água e continentes reservados são rejeitados.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE PONTOS DE INTERESSE: " + mensagem)
	quit(1)
