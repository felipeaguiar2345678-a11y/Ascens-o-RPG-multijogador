extends RefCounted
class_name SistemaDurabilidadeEquipamentos
## Durabilidade real por instância equipada. Toda alteração deve ser calculada no servidor.

const DURABILIDADE_MAXIMA := 100
const SLOTS_DURAVEIS := ["mao_principal", "mao_secundaria", "cabeca", "torso", "pernas", "maos", "pes", "costas"]

static func normalizar(registros: Dictionary, equipamentos: Dictionary, instancias_por_slot: Dictionary = {}) -> Dictionary:
	var resultado: Dictionary = {}
	for slot in SLOTS_DURAVEIS:
		var item_id := str(equipamentos.get(slot, "")).strip_edges()
		if item_id.is_empty():
			continue
		var bruto: Variant = registros.get(slot, {})
		var registro: Dictionary = bruto if bruto is Dictionary else {}
		var instancia_id := str(instancias_por_slot.get(slot, registro.get("instanciaId", "")))
		var mesma_instancia := str(registro.get("itemId", "")) == item_id and (instancia_id.is_empty() or str(registro.get("instanciaId", instancia_id)) == instancia_id)
		if not mesma_instancia:
			resultado[slot] = {"itemId":item_id,"instanciaId":instancia_id,"atual":DURABILIDADE_MAXIMA,"maxima":DURABILIDADE_MAXIMA}
		else:
			var maxima := clampi(int(registro.get("maxima", DURABILIDADE_MAXIMA)), 1, DURABILIDADE_MAXIMA)
			resultado[slot] = {"itemId":item_id,"instanciaId":instancia_id,"atual":clampi(int(registro.get("atual", maxima)), 0, maxima),"maxima":maxima}
	return resultado

static func obter_estado(registros: Dictionary, slot: String, item_id: String, instancia_id: String = "") -> Dictionary:
	var bruto: Variant = registros.get(slot, {})
	var registro: Dictionary = bruto if bruto is Dictionary else {}
	if item_id.is_empty() or str(registro.get("itemId", "")) != item_id or (not instancia_id.is_empty() and str(registro.get("instanciaId", "")) != instancia_id):
		return {"itemId":item_id,"instanciaId":instancia_id,"atual":DURABILIDADE_MAXIMA,"maxima":DURABILIDADE_MAXIMA}
	var maxima := clampi(int(registro.get("maxima", DURABILIDADE_MAXIMA)), 1, DURABILIDADE_MAXIMA)
	return {"itemId":item_id,"instanciaId":str(registro.get("instanciaId", instancia_id)),"atual":clampi(int(registro.get("atual", maxima)), 0, maxima),"maxima":maxima}

static func multiplicador_eficiencia(durabilidade: int) -> float:
	var valor := clampi(durabilidade, 0, DURABILIDADE_MAXIMA)
	if valor >= 75:
		return 1.0
	if valor >= 50:
		return 0.90
	if valor >= 25:
		return 0.75
	if valor > 0:
		return 0.50
	return 0.25

static func multiplicador_dano(registros: Dictionary, slot: String, item_id: String) -> float:
	return multiplicador_eficiencia(int(obter_estado(registros, slot, item_id).get("atual", DURABILIDADE_MAXIMA)))

static func multiplicador_defesa(registros: Dictionary, slot: String, item_id: String) -> float:
	return multiplicador_eficiencia(int(obter_estado(registros, slot, item_id).get("atual", DURABILIDADE_MAXIMA)))

static func chance_falha(durabilidade: int, familia_arma: String = "") -> float:
	var valor := clampi(durabilidade, 0, DURABILIDADE_MAXIMA)
	var chance := 0.0
	if valor == 0:
		chance = 0.25
	elif valor <= 25:
		chance = 0.08
	elif valor <= 50:
		chance = 0.02
	if familia_arma in ["bisento", "machado", "kanabo"] and valor <= 50:
		chance += 0.02
	return minf(0.35, chance)

static func aplicar_desgaste(registros: Dictionary, slot: String, item_id: String, pontos: int, semente_servidor: int, familia_arma: String = "") -> Dictionary:
	var atualizado := registros.duplicate(true)
	var estado := obter_estado(atualizado, slot, item_id)
	if item_id.is_empty() or pontos <= 0:
		atualizado[slot] = estado
		return {"registros":atualizado,"estado":estado,"falhou":false,"chanceFalha":0.0}
	var durabilidade := maxi(0, int(estado.get("atual", DURABILIDADE_MAXIMA)) - pontos)
	estado["atual"] = durabilidade
	atualizado[slot] = estado
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(semente_servidor) + 1
	var chance := chance_falha(durabilidade, familia_arma)
	var falhou := rng.randf() < chance
	return {"registros":atualizado,"estado":estado,"falhou":falhou,"chanceFalha":chance}

static func calcular_custo_reparo(item: Dictionary, durabilidade_atual: int) -> int:
	var atual := clampi(durabilidade_atual, 0, DURABILIDADE_MAXIMA)
	var faltante := DURABILIDADE_MAXIMA - atual
	if faltante <= 0:
		return 0
	var raridade := str(item.get("raridade", "comum")).to_lower()
	var multiplicador_raridade := 1.0
	match raridade:
		"incomum": multiplicador_raridade = 1.2
		"rara": multiplicador_raridade = 1.5
		"epica", "épica": multiplicador_raridade = 2.0
		"lendaria", "lendária": multiplicador_raridade = 3.0
		"mitica", "mítica": multiplicador_raridade = 4.5
		"suprema": multiplicador_raridade = 6.0
	var peso := maxi(1, int(item.get("peso", 1)))
	var valor_base := maxi(1, int(item.get("dano", item.get("defesa", 1))))
	return maxi(1, int(ceil(float(faltante) * (0.12 + float(peso) * 0.035 + float(valor_base) * 0.012) * multiplicador_raridade)))

static func reparar_item(registros: Dictionary, slot: String, item_id: String) -> Dictionary:
	var atualizado := registros.duplicate(true)
	var estado := obter_estado(atualizado, slot, item_id)
	estado["atual"] = int(estado.get("maxima", DURABILIDADE_MAXIMA))
	atualizado[slot] = estado
	return {"registros":atualizado,"estado":estado}

static func classificar_estado(durabilidade: int) -> String:
	if durabilidade <= 0:
		return "quebrado"
	if durabilidade <= 25:
		return "critico"
	if durabilidade <= 50:
		return "danificado"
	if durabilidade <= 75:
		return "desgastado"
	return "integro"
