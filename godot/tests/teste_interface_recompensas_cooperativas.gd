extends SceneTree
## Confirma que a cena cooperativa recebe e apresenta as rolagens individuais
## enviadas pelo servidor após a vitória do grupo.

const AVENTURA = preload("res://scripts/aventura_cooperativa.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var aventura = AVENTURA.new()
	root.add_child(aventura)
	await process_frame
	var interface = aventura.get_node_or_null("InterfaceRecompensasCooperativas")
	if interface == null:
		_falhar("A aventura cooperativa não carregou a interface de recompensas.")
		return
	var drops := [
		{"nome":"Erva Lunar","itemId":"erva_lunar","obtido":true,"quantidade":2,"chanceFinal":1.0,"raridade":"comum"},
		{"nome":"Ovo Arcano","itemId":"ovo_arcano","obtido":false,"quantidade":0,"chanceFinal":0.02,"raridade":"raro"}
	]
	var rede := root.get_node_or_null("RedeMultiplayer")
	if rede == null:
		_falhar("O autoload RedeMultiplayer não está disponível no teste.")
		return
	rede.combate_finalizado.emit("vitoria", drops)
	await process_frame
	if not bool(interface.fundo.visible) or not bool(interface.painel.visible):
		_falhar("A roleta não abriu após receber o resultado individual do combate cooperativo.")
		return
	if interface.lista_resultados.get_child_count() != drops.size():
		_falhar("A roleta não apresentou todas as tentativas enviadas pelo servidor.")
		return
	print("TESTE DE RECOMPENSAS COOPERATIVAS: a cena abre a roleta individual e apresenta todas as tentativas.")
	aventura.queue_free()
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE RECOMPENSAS COOPERATIVAS: " + mensagem)
	quit(1)
