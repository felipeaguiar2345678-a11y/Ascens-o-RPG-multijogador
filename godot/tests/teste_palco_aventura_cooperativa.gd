extends SceneTree

const Palco = preload("res://scripts/palco_aventura_compartilhada.gd")

func _initialize() -> void:
	var palco := Palco.new()
	root.add_child(palco)
	palco.size = Vector2(640, 205)
	var participantes := [
		{"nome":"Aventureiro Um","visual":{"racaId":"humano","nivel":12,"vida":80,"vidaMaxima":100,"mana":40,"manaMaxima":50,"anatomiaRacial":{},"equipamentos":{}}},
		{"nome":"Aventureira Dois","visual":{"racaId":"elfo","nivel":18,"vida":65,"vidaMaxima":90,"mana":70,"manaMaxima":80,"anatomiaRacial":{"orelhas":"elficas_pontudas"},"equipamentos":{"torso":"armadura_arcana"}}},
		{"nome":"Aventureiro Três","visual":{"racaId":"orc","nivel":7,"vida":30,"vidaMaxima":60,"mana":10,"manaMaxima":20,"anatomiaRacial":{},"equipamentos":{}}},
		{"nome":"Aventureiro Quatro","visual":{"racaId":"draconiano","nivel":22,"vida":120,"vidaMaxima":120,"mana":25,"manaMaxima":40,"anatomiaRacial":{"chifres":"draconicos"},"equipamentos":{}}},
		{"nome":"Excedente","visual":{"racaId":"humano"}}
	]
	palco.configurar_participantes(participantes)
	palco.configurar_encontro({"ativo":true,"id":"sentinela","nome":"Sentinela do Bosque","rank":"C","nivel":12,"vidaAtual":180,"vidaMaxima":240})
	if str(palco._encontro.get("nome", "")) != "Sentinela do Bosque":
		_falhar("O palco não recebeu o encontro sincronizado.")
		return
	await process_frame
	if palco._avatares.size() != 4:
		_falhar("O palco não limitou a formação visual a quatro membros.")
		return
	if palco._nomes.size() != 4 or palco._nomes[1] != "Aventureira Dois":
		_falhar("Os nomes dos participantes não foram preservados.")
		return
	for avatar in palco._avatares:
		if str(avatar.get("raca_id")).is_empty():
			_falhar("Um avatar do grupo não recebeu a raça.")
			return

	# A queda recebida no snapshot da Ally deve animar o ator real, não só o histórico.
	var criatura_quebra := {
		"id":"dragao_ally_teste",
		"individuoId":"dragao_ally_teste",
		"nome":"Dragão de teste",
		"vida":100,
		"vidaMaxima":100,
		"tipoCorpo":"reptil",
		"porte":"grande",
		"eventoQuebraVisual":{"eventoId":"ally-quebra-01","duracao":2.6,"direcao":-1.0,"criadoEmUnixMs":int(Time.get_unix_time_from_system() * 1000.0)}
	}
	palco.configurar_encontro({"ativo":true,"combate":{"criatura":criatura_quebra}})
	if palco._visuais_criaturas.size() != 1:
		_falhar("O snapshot cooperativo não criou o ator visual da criatura.")
		return
	var visual_quebra: Node2D = palco._visuais_criaturas["dragao_ally_teste"]
	if str(visual_quebra.get("_estilo_queda_visual")) != "debatendo_chao" or float(visual_quebra.get("_tempo_quebra_visual")) <= 0.0:
		_falhar("O evento de quebra da Ally não iniciou a queda corporal.")
		return
	visual_quebra.call("_process", 0.18)
	var tempo_queda_apos_avanco := float(visual_quebra.get("_tempo_quebra_visual"))
	palco.configurar_encontro({"ativo":true,"combate":{"criatura":criatura_quebra}})
	if not is_equal_approx(float(visual_quebra.get("_tempo_quebra_visual")), tempo_queda_apos_avanco):
		_falhar("A retransmissão do snapshot reiniciou a queda visual da Ally.")
		return

	# Em encontros com vários inimigos, cada ator mantém sua própria reação.
	var criatura_sem_quebra := {
		"id":"lobo_ally_teste",
		"individuoId":"lobo_ally_teste",
		"nome":"Lobo de teste",
		"vida":80,
		"vidaMaxima":80,
		"tipoCorpo":"quadrupede",
		"porte":"medio"
	}
	palco.configurar_encontro({"ativo":true,"combate":{"inimigos":[criatura_quebra, criatura_sem_quebra]}})
	if palco._visuais_criaturas.size() != 2:
		_falhar("O palco cooperativo não criou todos os atores do grupo.")
		return
	var visual_dragao: Node2D = palco._visuais_criaturas["dragao_ally_teste"]
	var visual_lobo: Node2D = palco._visuais_criaturas["lobo_ally_teste"]
	if float(visual_dragao.get("_tempo_quebra_visual")) <= 0.0 or float(visual_lobo.get("_tempo_quebra_visual")) > 0.0:
		_falhar("A queda de uma criatura foi aplicada incorretamente a outro inimigo.")
		return
	palco.configurar_encontro({})
	if not palco._visuais_criaturas.is_empty():
		_falhar("O palco manteve criaturas visuais após encerrar o encontro.")
		return
	if not palco._encontro.is_empty():
		_falhar("O palco manteve um encontro após a limpeza do estado.")
		return
	palco.configurar_participantes([])
	if not palco._avatares.is_empty():
		_falhar("O palco manteve avatares depois de esvaziar o grupo.")
		return
	print("TESTE DO PALCO COOPERATIVO: formação visual, limite de grupo e limpeza aprovados.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DO PALCO COOPERATIVO: " + mensagem)
	quit(1)
