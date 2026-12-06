extends SceneTree

const Alocador = preload("res://scripts/sistema_alocacao_territorios_ecologicos.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var especie := {
		"id":"fauna_teste_central",
		"ecossistemaId":"central",
		"bioma":"planicie",
		"habitat":"planicie",
		"ecologia":{"territorio":{}}
	}
	# Descobre um ponto austral real a partir do classificador e da costa
	# atuais. Não fixa uma coordenada presumida que pode cair em água ou
	# atravessar a fronteira de um bioma após ajustes cartográficos.
	var centro_austral := Vector2.ZERO
	for y in range(1900, 2161, 12):
		for x in range(1000, 1501, 12):
			var candidato := Vector2(float(x), float(y))
			if Alocador.validar_candidato(especie, candidato, 72.0):
				centro_austral = candidato
				break
		if centro_austral != Vector2.ZERO:
			break
	if centro_austral == Vector2.ZERO:
		_falhar("Não encontrou território central válido na região austral do mapa 2400x2400.")
		return
	var ocupado := [{
		"centro":{"x":centro_austral.x,"y":centro_austral.y},
		"raio":72.0
	}]
	if Alocador.territorio_sem_sobreposicao(centro_austral, 72.0, ocupado):
		_falhar("Aceitou sobreposição com território existente.")
		return
	if not Alocador.territorio_sem_sobreposicao(centro_austral + Vector2(350.0, 0.0), 72.0, ocupado):
		_falhar("Rejeitou território distante e sem sobreposição.")
		return
	if Alocador.validar_candidato(especie, centro_austral, 181.0):
		_falhar("Aceitou raio acima do limite de território gerado.")
		return
	print("OK: alocação ecológica respeita bioma, limites 2400x2400 e distância entre territórios. Ponto austral: ", centro_austral)
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
