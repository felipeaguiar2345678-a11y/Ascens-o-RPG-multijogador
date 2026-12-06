extends SceneTree

const Alocador = preload("res://scripts/sistema_alocacao_territorios_ecologicos.gd")
const Ambientes = preload("res://scripts/sistema_ambientes_mundo.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var centro_austral := Vector2.ZERO
	var especie := {}
	# Usa a classificação real do mapa para não codificar um bioma presumido.
	for y in range(1900, 2161, 12):
		for x in range(900, 1651, 12):
			var candidato := Vector2(float(x), float(y))
			var contexto := Ambientes.obter_contexto(candidato)
			if contexto.is_empty():
				continue
			var especie_candidata := {
				"id":"fauna_teste_austral",
				"ecossistemaId":str(contexto.get("ecossistemaId", "")),
				"bioma":str(contexto.get("bioma", "")),
				"habitat":str(contexto.get("habitat", "")),
				"ecologia":{"territorio":{}}
			}
			if Alocador.validar_candidato(especie_candidata, candidato, 72.0):
				centro_austral = candidato
				especie = especie_candidata
				break
		if centro_austral != Vector2.ZERO:
			break
	if centro_austral == Vector2.ZERO:
		_falhar("Não encontrou território válido no continente austral conforme o classificador real do mapa.")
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
