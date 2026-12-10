extends SceneTree

const Equipamentos = preload("res://scripts/sistema_equipamentos.gd")
const SistemaCombate = preload("res://scripts/sistema_combate.gd")
const Avatar = preload("res://scripts/avatar_personagem.gd")
const Repositorio = preload("res://scripts/repositorio_personagem_servidor.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var perfil := {
		"personagemCriado": true,
		"nome": "Teste de Integração",
		"classeId": "mago",
		"nivel": 1,
		"vida": 100,
		"vidaMaxima": 100,
		"mana": 50,
		"manaMaxima": 50,
		"forca": 5,
		"inteligencia": 10,
		"agilidade": 20,
		"vitalidade": 9,
		"espirito": 8,
		"equipamentos": {
			"mao_principal": "espada_madeira",
			"torso": "peitoral_placas",
			"colar": "colar_mana",
			"cinto": "cinto_viajante"
		}
	}
	var base := {
		"forca": 5, "inteligencia": 10, "agilidade": 20,
		"vitalidade": 9, "espirito": 8, "vidaMaxima": 100, "manaMaxima": 50
	}
	var efetivos := Equipamentos.calcular_atributos_efetivos(base, perfil["equipamentos"], "mago")
	if int(efetivos.get("vidaMaxima", 0)) != 110:
		_falhar("O bônus de vida do cinto não chegou aos atributos efetivos.")
		return
	if int(efetivos.get("manaMaxima", 0)) != 70:
		_falhar("O bônus de mana do colar não chegou aos atributos efetivos.")
		return
	if int(efetivos.get("defesaEquipamento", 0)) != 20:
		_falhar("A defesa do peitoral não foi calculada.")
		return
	if int(efetivos.get("pesoEquipamento", 0)) != 11 or int(efetivos.get("penalidadeAgilidade", 0)) != 12:
		_falhar("Peso pesado e penalidade de agilidade não foram aplicados em conjunto.")
		return
	if int(efetivos.get("velocidadePercentual", 0)) != 70:
		_falhar("A penalidade de peso não chegou ao modificador de velocidade.")
		return
	var criatura := {
		"id": "lobo_teste_integracao",
		"nome": "Lobo de Teste",
		"vidaMaxima": 80,
		"ataque": 5,
		"defesa": 2,
		"agilidade": 4,
		"tipoCorpo": "quadrupede"
	}
	var estado := SistemaCombate.criar_estado(perfil, criatura, {"periodo": "dia"})
	if estado.is_empty():
		_falhar("O combate não foi criado com o perfil equipado.")
		return
	var jogador: Dictionary = estado.get("jogador", {})
	if int(jogador.get("vidaMaxima", 0)) != 110 or int(jogador.get("manaMaxima", 0)) != 70:
		_falhar("O combate não recebeu os limites de vida e mana dos acessórios.")
		return
	if int(jogador.get("defesa", 0)) != 23:
		_falhar("O combate não recebeu a defesa do equipamento e a vitalidade.")
		return
	if int(jogador.get("armaDano", 0)) != 4 or not is_equal_approx(float(jogador.get("armaCompatibilidade", 1.0)), 0.5):
		_falhar("A penalidade de arma fora da afinidade da classe não chegou ao combate.")
		return
	var avatar := Avatar.new()
	root.add_child(avatar)
	avatar.configurar(perfil)
	if avatar.equipamentos != perfil["equipamentos"]:
		_falhar("O avatar visual não recebeu os mesmos slots persistidos do perfil.")
		return
	avatar.queue_free()
	await process_frame

	# O ciclo de persistência deve preservar os mesmos slots após recarga e snapshot global.
	var repositorio = Repositorio.new()
	var uid := "ci_equipamentos_%s" % str(Time.get_ticks_usec())
	var perfil_persistente: Dictionary = repositorio.criar_personagem(
		uid, "Equipamento Teste", "masculino", "masc_cabelo_curto", "humano", "guerreiro"
	)
	if perfil_persistente.is_empty():
		_falhar("Não criou personagem para validar a persistência dos equipamentos.")
		return
	var itens_teste := [
		{"itemId":"espada_madeira","nome":"Espada de Madeira","categoria":"arma","raridade":"comum","quantidade":1},
		{"itemId":"peitoral_placas","nome":"Peitoral de Placas","categoria":"armadura","raridade":"raro","quantidade":1},
		{"itemId":"colar_mana","nome":"Colar de Mana","categoria":"acessorio","raridade":"epico","quantidade":1},
		{"itemId":"cinto_viajante","nome":"Cinto de Viajante","categoria":"acessorio","raridade":"comum","quantidade":1}
	]
	if not repositorio.conceder_drops(uid, itens_teste):
		_falhar("Não preparou os equipamentos no inventário do personagem.")
		return
	for item_id in ["espada_madeira", "peitoral_placas", "colar_mana", "cinto_viajante"]:
		var resultado_equipar: Dictionary = repositorio.equipar_item(uid, item_id)
		if not bool(resultado_equipar.get("ok", false)):
			_falhar("Não equipou o item antes do teste de persistência: " + item_id)
			return
	var perfil_recarregado: Dictionary = repositorio.carregar_ou_criar(uid)
	var slots_esperados := {
		"mao_principal":"espada_madeira",
		"torso":"peitoral_placas",
		"colar":"colar_mana",
		"cinto":"cinto_viajante"
	}
	var slots_recarregados: Dictionary = perfil_recarregado.get("equipamentos", {})
	for slot in slots_esperados:
		if str(slots_recarregados.get(slot, "")) != str(slots_esperados[slot]):
			_falhar("O slot %s não sobreviveu ao salvamento e recarregamento." % slot)
			return
	var snapshot_global: Dictionary = repositorio.exportar_perfil_persistente(uid)
	if snapshot_global.is_empty():
		_falhar("Não exportou o snapshot global do personagem equipado.")
		return
	var equipamentos_snapshot: Dictionary = snapshot_global.get("perfil", {}).get("equipamentos", {})
	for slot in slots_esperados:
		if str(equipamentos_snapshot.get(slot, "")) != str(slots_esperados[slot]):
			_falhar("O snapshot global perdeu ou alterou o slot: " + slot)
			return
	if not repositorio.importar_perfil_persistente(uid, snapshot_global):
		_falhar("Não importou o snapshot global íntegro do personagem equipado.")
		return
	var perfil_round_trip: Dictionary = repositorio.carregar_ou_criar(uid)
	var slots_round_trip: Dictionary = perfil_round_trip.get("equipamentos", {})
	for slot in slots_esperados:
		if str(slots_round_trip.get(slot, "")) != str(slots_esperados[slot]):
			_falhar("O slot %s não sobreviveu ao ciclo exportação/importação." % slot)
			return
	print("TESTE DE INTEGRAÇÃO DE EQUIPAMENTOS: atributos, combate, afinidade, avatar, salvamento e snapshot global sincronizados.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE INTEGRAÇÃO DE EQUIPAMENTOS: " + mensagem)
	quit(1)
