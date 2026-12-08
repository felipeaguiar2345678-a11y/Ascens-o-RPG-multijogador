extends SceneTree

const Durabilidade = preload("res://scripts/sistema_durabilidade_equipamentos.gd")
const Equipamentos = preload("res://scripts/sistema_equipamentos.gd")
const Combate = preload("res://scripts/sistema_combate.gd")
const Repositorio = preload("res://scripts/repositorio_personagem_servidor.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var equipamentos := {"mao_principal":"espada_madeira","torso":"peitoral_placas","mao_secundaria":"escudo_aco"}
	var registros := Durabilidade.normalizar({}, equipamentos)
	if int(registros.get("mao_principal", {}).get("atual", 0)) != 100:
		_falhar("Equipamento recém-equipado não começa com durabilidade cheia.")
		return
	var arma_id := "espada_madeira"
	var desgaste := Durabilidade.aplicar_desgaste(registros, "mao_principal", arma_id, 30, 8123, "espada")
	registros = desgaste["registros"]
	if int(registros["mao_principal"]["atual"]) != 70:
		_falhar("O desgaste não foi aplicado à instância correta da arma.")
		return
	if not is_equal_approx(Durabilidade.multiplicador_dano(registros, "mao_principal", arma_id), 0.90):
		_falhar("A arma desgastada não reduziu seu dano.")
		return
	var defesa_cheia := Equipamentos.calcular_penalidades(equipamentos, {"forca":50,"agilidade":20}, Durabilidade.normalizar({}, equipamentos))
	var defesa_danificada := Equipamentos.calcular_penalidades(equipamentos, {"forca":50,"agilidade":20}, {
		"mao_principal":{"itemId":"espada_madeira","atual":70,"maxima":100},
		"torso":{"itemId":"peitoral_placas","atual":20,"maxima":100},
		"mao_secundaria":{"itemId":"escudo_aco","atual":10,"maxima":100}
	})
	if int(defesa_danificada.get("defesa", 0)) >= int(defesa_cheia.get("defesa", 0)):
		_falhar("Armadura e escudo danificados não reduziram a defesa efetiva.")
		return
	if Durabilidade.multiplicador_eficiencia(0) >= Durabilidade.multiplicador_eficiencia(25) or Durabilidade.multiplicador_eficiencia(25) >= Durabilidade.multiplicador_eficiencia(50):
		_falhar("Os estágios de desgaste não reduzem progressivamente a eficiência.")
		return
	if Durabilidade.chance_falha(100) != 0.0 or Durabilidade.chance_falha(0) <= Durabilidade.chance_falha(50):
		_falhar("A chance de falha não aumenta conforme o equipamento se deteriora.")
		return
	var falha_a := Durabilidade.aplicar_desgaste(registros, "mao_principal", arma_id, 50, 991, "espada")
	var falha_b := Durabilidade.aplicar_desgaste(registros, "mao_principal", arma_id, 50, 991, "espada")
	if bool(falha_a.get("falhou", false)) != bool(falha_b.get("falhou", false)):
		_falhar("A falha não é determinística com a semente do servidor.")
		return
	var reparo := Durabilidade.reparar_item(falha_a["registros"], "mao_principal", arma_id)
	if int(reparo["estado"].get("atual", 0)) != 100:
		_falhar("O reparo não restaurou a durabilidade máxima.")
		return
	var custo := Durabilidade.calcular_custo_reparo(Equipamentos.obter("peitoral_placas"), 25)
	if custo <= 0 or custo <= Durabilidade.calcular_custo_reparo(Equipamentos.obter("peitoral_couro"), 25):
		_falhar("O custo de reparo não considera peso e raridade/valor da peça.")
		return
	if Durabilidade.classificar_estado(0) != "quebrado" or Durabilidade.classificar_estado(20) != "critico" or Durabilidade.classificar_estado(90) != "integro":
		_falhar("Os estados visuais de integridade não correspondem à durabilidade.")
		return
	var perfil := {"personagemCriado":true,"nome":"Teste","forca":10,"inteligencia":10,"agilidade":10,"vitalidade":10,"espirito":10,"vidaMaxima":100,"manaMaxima":50,"vida":100,"mana":50,"classeId":"espadachim","equipamentos":equipamentos,"durabilidadeEquipamentos":registros,"habilidades":[],"invocacoes":[]}
	var criatura := {"id":"alvo","nome":"Alvo","vida":30,"vidaMaxima":30,"ataque":1,"defesa":0,"agilidade":1,"poderMagico":0}
	var estado := Combate.criar_estado(perfil, criatura)
	if estado.is_empty():
		_falhar("O combate não aceitou um perfil com durabilidade persistida.")
		return
	if int(estado["jogador"].get("armaDano", 0)) >= int(Equipamentos.obter(arma_id).get("dano", 0)):
		_falhar("O combate não aplicou a penalidade de dano da arma desgastada.")
		return
	if int(estado["jogador"].get("defesa", 0)) <= 0:
		_falhar("O combate perdeu a defesa dos equipamentos equipados.")
		return
	var durabilidade_para_combate := {
		"mao_principal":{"itemId":"espada_madeira","atual":70,"maxima":100},
		"torso":{"itemId":"peitoral_placas","atual":20,"maxima":100},
		"mao_secundaria":{"itemId":"escudo_aco","atual":10,"maxima":100}
	}
	var perfil_combate: Dictionary = perfil.duplicate(true)
	perfil_combate["agilidade"] = 0
	perfil_combate["durabilidadeEquipamentos"] = durabilidade_para_combate
	var criatura_resistente := {"id":"alvo_resistente","nome":"Alvo resistente","vida":500,"vidaMaxima":500,"ataque":1,"defesa":0,"agilidade":100,"poderMagico":0}
	var estado_batalha := Combate.criar_estado(perfil_combate, criatura_resistente)
	var rodada := Combate.executar_rodada(estado_batalha, Combate.ACAO_ATAQUE, 654321, "alvo_resistente")
	if not bool(rodada.get("ok", false)):
		_falhar("O combate não executou uma rodada com desgaste.")
		return
	var jogador_apos_rodada: Dictionary = rodada["estado"]["jogador"]
	var durabilidades_apos_rodada: Dictionary = jogador_apos_rodada.get("durabilidadeEquipamentos", {})
	if int(durabilidades_apos_rodada.get("mao_principal", {}).get("atual", 100)) != 69:
		_falhar("O golpe não desgastou a arma equipada.")
		return
	if int(durabilidades_apos_rodada.get("torso", {}).get("atual", 20)) >= 20 or int(durabilidades_apos_rodada.get("mao_secundaria", {}).get("atual", 10)) >= 10:
		_falhar("Receber impacto não desgastou armadura e escudo.")
		return

	# Confere persistência no perfil e cobrança do ferreiro numa única gravação.
	var repositorio = Repositorio.new()
	var uid := "ci_durabilidade_%s" % str(Time.get_ticks_usec())
	var criado := repositorio.criar_personagem(uid, "Teste Durab", "masculino", "masc_cabelo_curto", "humano", "espadachim")
	if criado.is_empty():
		_falhar("Não criou perfil para testar a persistência de durabilidade.")
		return
	if not bool(repositorio.conceder_moedas(uid, "bronze", 10000).get("ok", false)):
		_falhar("Não concedeu moedas de teste ao ferreiro.")
		return
	if not bool(repositorio.comprar_item_loja(uid, "espada_madeira", 2).get("ok", false)):
		_falhar("Não comprou arma para testar a instância persistida.")
		return
	if not bool(repositorio.equipar_item(uid, "espada_madeira").get("ok", false)):
		_falhar("Não equipou arma para testar a persistência.")
		return
	var perfil_com_arma: Dictionary = repositorio.carregar_ou_criar(uid)
	var copias_arma: Array = []
	for item_inventario in perfil_com_arma.get("inventario", []):
		if str(item_inventario.get("itemId", "")) == "espada_madeira":
			copias_arma.append(str(item_inventario.get("instanciaId", "")))
	if copias_arma.size() != 2 or copias_arma[0].is_empty() or copias_arma[1].is_empty() or copias_arma[0] == copias_arma[1]:
		_falhar("Duas cópias da mesma espada não receberam identidades físicas distintas.")
		return
	var instancia_original := str(perfil_com_arma.get("instanciasEquipamento", {}).get("mao_principal", ""))
	if instancia_original.is_empty():
		_falhar("A arma equipada não recebeu identidade de instância.")
		return
	var desgaste_persistido := repositorio.registrar_durabilidade_combate(uid, {
		"mao_principal":{"itemId":"espada_madeira","instanciaId":instancia_original,"atual":40,"maxima":100}
	})
	if not bool(desgaste_persistido.get("ok", false)):
		_falhar("O servidor não persistiu o desgaste do combate.")
		return
	var apos_desgaste: Dictionary = repositorio.carregar_ou_criar(uid)
	if not bool(repositorio.desequipar_slot(uid, "mao_principal").get("ok", false)):
		_falhar("Não conseguiu desequipar a cópia desgastada.")
		return
	if not bool(repositorio.equipar_item(uid, "espada_madeira", copias_arma[1]).get("ok", false)):
		_falhar("Não conseguiu equipar a segunda cópia física escolhida.")
		return
	var segunda_equipada: Dictionary = repositorio.carregar_ou_criar(uid)
	if str(segunda_equipada.get("instanciasEquipamento", {}).get("mao_principal", "")) != copias_arma[1] or int(segunda_equipada.get("durabilidadeInstancias", {}).get(copias_arma[1], {}).get("atual", 100)) != 100:
		_falhar("A segunda cópia herdou indevidamente o desgaste da primeira.")
		return
	if not bool(repositorio.desequipar_slot(uid, "mao_principal").get("ok", false)):
		_falhar("Não conseguiu alternar entre as cópias físicas.")
		return
	if not bool(repositorio.equipar_item(uid, "espada_madeira", instancia_original).get("ok", false)):
		_falhar("Não conseguiu re-equipar a cópia desgastada específica.")
		return
	var reequipada: Dictionary = repositorio.carregar_ou_criar(uid)
	var instancia_reequipada := str(reequipada.get("instanciasEquipamento", {}).get("mao_principal", ""))
	if instancia_reequipada != instancia_original or int(reequipada.get("durabilidadeInstancias", {}).get(instancia_original, {}).get("atual", 100)) != 40:
		_falhar("A cópia física perdeu seu histórico de desgaste ao ser desequipada.")
		return
	var tentativa_reparo_cliente := repositorio.registrar_durabilidade_combate(uid, {
		"mao_principal":{"itemId":"espada_madeira","instanciaId":instancia_original,"atual":100,"maxima":100}
	})
	if bool(tentativa_reparo_cliente.get("ok", false)):
		_falhar("O cliente conseguiu restaurar durabilidade sem pagar ao ferreiro.")
		return
	var reparo_servidor := repositorio.reparar_equipamento(uid, "mao_principal")
	if not bool(reparo_servidor.get("ok", false)) or not bool(reparo_servidor.get("reparado", false)):
		_falhar("O ferreiro não reparou a arma com pagamento em moedas.")
		return
	var perfil_reparado: Dictionary = repositorio.carregar_ou_criar(uid)
	var durabilidade_salva: Dictionary = perfil_reparado.get("durabilidadeEquipamentos", {})
	if int(durabilidade_salva.get("mao_principal", {}).get("atual", 0)) != 100:
		_falhar("A durabilidade reparada não permaneceu salva no perfil.")
		return
	print("DURABILIDADE EQUIPAMENTOS OK: desgaste por instância, penalidades reais, falha determinística, persistência e reparo pago.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DURABILIDADE: " + mensagem)
	quit(1)
