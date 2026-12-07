extends SceneTree

const Equipamentos = preload("res://scripts/sistema_equipamentos.gd")
const SistemaCombate = preload("res://scripts/sistema_combate.gd")
const Avatar = preload("res://scripts/avatar_personagem.gd")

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
	print("TESTE DE INTEGRAÇÃO DE EQUIPAMENTOS: atributos, combate, afinidade de arma e aparência sincronizados.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE INTEGRAÇÃO DE EQUIPAMENTOS: " + mensagem)
	quit(1)
