extends SceneTree

const Durabilidade = preload("res://scripts/sistema_durabilidade_equipamentos.gd")
const Equipamentos = preload("res://scripts/sistema_equipamentos.gd")
const Combate = preload("res://scripts/sistema_combate.gd")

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
	print("DURABILIDADE EQUIPAMENTOS OK: desgaste por instância, penalidades reais, falha determinística e reparo calculado.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DURABILIDADE: " + mensagem)
	quit(1)
