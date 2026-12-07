extends SceneTree

const PalcoCombate = preload("res://scripts/palco_combate.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var palco := PalcoCombate.new()
	palco.size = Vector2(360.0, 190.0)
	root.add_child(palco)
	await process_frame
	var jogador := {"nome":"Aventureiro de teste","vida":100,"vidaMaxima":100,"mana":30,"manaMaxima":30}
	var inimigo := {
		"id":"lobo_emboscador_teste",
		"nome":"Lobo Sombrio",
		"vida":120,
		"vidaMaxima":120,
		"ataque":15,
		"defesa":4,
		"agilidade":12,
		"especieId":"lobo_sombrio",
		"tipoCorpo":"quadrupede"
	}
	palco.configurar_grupo(jogador, [inimigo], "lobo_emboscador_teste")
	var evento := {
		"eventoId":"teste:emboscada:001",
		"individuoId":"lobo_emboscador_teste",
		"peerAlvo":2,
		"tipo":"emboscada",
		"direcao":-1.0,
		"duracao":0.42
	}
	if not palco.reproduzir_abertura_ataque(evento):
		_falhar("A arena não reproduziu o bote que iniciou a emboscada.")
		return
	var visuais: Dictionary = palco.get("_visuais_criaturas_compartilhados")
	var ator: Node = visuais.get("lobo_emboscador_teste")
	if not is_instance_valid(ator) or float(ator.get("_tempo_ataque_autonomo")) <= 0.0:
		_falhar("O mesmo indivíduo precisa entrar na arena já executando o bote.")
		return
	if float(palco.get("_impacto")) < 0.7:
		_falhar("A entrada precisa apresentar a reação visual do aventureiro ao ataque.")
		return
	if str(palco.get("_lado_efeito")) != "heroi" or str(palco.get("_tipo_efeito")) != "fisico":
		_falhar("O impacto da emboscada deve atingir visualmente o aventureiro, não parecer um golpe dele.")
		return
	if palco.reproduzir_abertura_ataque(evento):
		_falhar("O mesmo evento de emboscada não pode reiniciar a animação.")
		return
	palco.queue_free()
	print("TRANSICAO_EMBOSCADA_OK: bote reaproveitado no palco, reação inicial e deduplicação.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
