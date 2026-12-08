extends SceneTree

const Alocador = preload("res://scripts/sistema_alocacao_territorios_ecologicos.gd")
const Ambientes = preload("res://scripts/sistema_ambientes_mundo.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var centro_floresta := Vector2(400.0, 900.0)
	var contexto := Ambientes.obter_contexto(centro_floresta)
	var especie := {
		"id":"fauna_teste_floresta",
		"ecossistemaId":str(contexto.get("ecossistemaId", "")),
		"bioma":str(contexto.get("bioma", "")),
		"habitat":str(contexto.get("habitat", "")),
		"ecologia":{"territorio":{}}
	}
	if not Alocador.validar_candidato(especie, centro_floresta, 72.0):
		_falhar("Rejeitou território florestal compatível dentro da geografia ativa.")
		return
	var centro_reservado := Vector2(1200.0, 2000.0)
	if Alocador.validar_candidato(especie, centro_reservado, 72.0):
		_falhar("Aceitou território em continente reservado para expansão futura.")
		return
	if Alocador.validar_ponto_habitat(especie, centro_reservado):
		_falhar("Aceitou indivíduo em ponto de continente reservado.")
		return
	var ocupado := [{
		"centro":{"x":centro_floresta.x,"y":centro_floresta.y},
		"raio":72.0
	}]
	if Alocador.territorio_sem_sobreposicao(centro_floresta, 72.0, ocupado):
		_falhar("Aceitou sobreposição com território existente.")
		return
	if not Alocador.territorio_sem_sobreposicao(centro_floresta + Vector2(350.0, 0.0), 72.0, ocupado):
		_falhar("Rejeitou território distante e sem sobreposição.")
		return
	if Alocador.validar_candidato(especie, centro_floresta, 181.0):
		_falhar("Aceitou raio acima do limite de território gerado.")
		return
	print("OK: alocação respeita ecologia, geografia ativa, bordas do habitat e distância entre territórios.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
