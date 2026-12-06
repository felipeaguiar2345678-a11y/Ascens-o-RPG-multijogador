extends SceneTree

const Visual = preload("res://scripts/criatura_errante_visual.gd")

func _initialize() -> void:
	var casos := [
		{"especieId":"lobo_arcano","esperado":"quadrupede"},
		{"especieId":"dragao_de_brasa","esperado":"reptil"},
		{"especieId":"aranha_cavernosa","esperado":"inseto"},
		{"especieId":"ave_tempestuosa","esperado":"ave"},
		{"especieId":"peixe_abissal","esperado":"aquatico"},
		{"especieId":"slime_azul","esperado":"gelatinoso"},
		{"especieId":"fungo_colossal","esperado":"vegetal_fungico"},
		{"especieId":"golem_de_cristal","esperado":"mineral"},
		{"especieId":"sapo_venenoso","esperado":"anfibio"}
	]
	for caso in casos:
		var criatura := Visual.new()
		criatura.configurar({"id":"teste_" + str(caso.especieId),"especieId":caso.especieId})
		var obtido := criatura.obter_familia_visual()
		if obtido != caso.esperado:
			_falhar("%s: esperado %s, recebido %s." % [caso.especieId, caso.esperado, obtido])
			return
		criatura.free()
	print("TESTE DE SILHUETAS POR FAMÍLIA DE CRIATURA: aprovado.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE SILHUETAS POR FAMÍLIA: " + mensagem)
	quit(1)
