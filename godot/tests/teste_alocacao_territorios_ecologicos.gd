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
	var centro_austral := Vector2(1200.0, 2000.0)
	if not Alocador.validar_candidato(especie, centro_austral, 72.0):
		_falhar("Território válido na região austral do mapa 2400x2400 foi rejeitado.")
		return
	var ocupado := [{
		"centro":{"x":1200.0,"y":2000.0},
		"raio":72.0
	}]
	if Alocador.territorio_sem_sobreposicao(centro_austral, 72.0, ocupado):
		_falhar("Aceitou sobreposição com território existente.")
		return
	if not Alocador.territorio_sem_sobreposicao(Vector2(1550.0, 2000.0), 72.0, ocupado):
		_falhar("Rejeitou território distante e sem sobreposição.")
		return
	if Alocador.validar_candidato(especie, Vector2(1200.0, 2000.0), 181.0):
		_falhar("Aceitou raio acima do limite de território gerado.")
		return
	print("OK: alocação ecológica respeita bioma, limites 2400x2400 e distância entre territórios.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
