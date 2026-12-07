extends RefCounted
class_name SistemaVooCombate

## Máquina de estados aérea autoritativa. A apresentação visual apenas reproduz estes estados.
const SOLO := "solo"
const DECOLANDO := "decolando"
const FORA_DA_ARENA := "fora_da_arena"
const RETORNANDO := "retornando"
const MERGULHANDO := "mergulhando"
const CAINDO := "caindo"
const ATORDOADO := "atordoado"

static func criatura_tem_voo(criatura: Dictionary) -> bool:
	var corpo := str(criatura.get("tipoCorpo", criatura.get("categoriaCorpo", ""))).to_lower()
	return bool(criatura.get("podeVoar", false)) or corpo in ["ave", "voador", "alado", "dragao_alado"]

static func criar_estado(criatura: Dictionary) -> Dictionary:
	return {
		"estadoVoo": str(criatura.get("estadoVoo", SOLO)),
		"altitudeCombate": clampf(float(criatura.get("altitudeCombate", 0.0)), 0.0, 1.0),
		"turnosForaDaArena": 0,
		"turnosAtordoado": 0,
		"ataqueAereoPendente": ""
	}

## Comandos representam decisões da IA do monstro; o servidor valida e grava o resultado.
static func transicionar(estado_original: Dictionary, comando: String, elemento: String = "") -> Dictionary:
	var estado := estado_original.duplicate(true)
	match comando:
		"decolar":
			if str(estado.get("estadoVoo", SOLO)) == SOLO:
				estado["estadoVoo"] = DECOLANDO
				estado["altitudeCombate"] = 0.45
		"sumir":
			if str(estado.get("estadoVoo", "")) in [DECOLANDO, RETORNANDO]:
				estado["estadoVoo"] = FORA_DA_ARENA
				estado["altitudeCombate"] = 1.0
				estado["turnosForaDaArena"] = 1
		"retornar":
			if str(estado.get("estadoVoo", "")) == FORA_DA_ARENA:
				estado["estadoVoo"] = RETORNANDO
				estado["turnosForaDaArena"] = 0
				estado["ataqueAereoPendente"] = "rajada_fogo" if elemento.to_lower() in ["fogo", "chama", "lava"] else "rasante"
		"mergulhar":
			if str(estado.get("estadoVoo", "")) in [RETORNANDO, DECOLANDO]:
				estado["estadoVoo"] = MERGULHANDO
				estado["altitudeCombate"] = 0.25
		"pousar":
			estado["estadoVoo"] = SOLO
			estado["altitudeCombate"] = 0.0
				estado["ataqueAereoPendente"] = ""
	return estado

## Golpes físicos de curto alcance não alcançam alvos fora da arena ou em altitude elevada.
static func pode_ser_atingida_por_acao(criatura: Dictionary, acao: String, habilidade: Dictionary = {}) -> bool:
	# Ações defensivas, consumíveis, fuga e Supremas não são bloqueadas pelo voo.
	if acao not in ["ataque", "magia", "habilidade"]:
		return true
	var estado := str(criatura.get("estadoVoo", SOLO))
	var altitude := float(criatura.get("altitudeCombate", 0.0))
	if estado not in [FORA_DA_ARENA, DECOLANDO, RETORNANDO, MERGULHANDO] or (estado != FORA_DA_ARENA and altitude < 0.55):
		return true
	var categoria := str(habilidade.get("categoria", "")).to_lower()
	var alcance := str(habilidade.get("alcance", habilidade.get("tipoAlcance", ""))).to_lower()
	var magico := acao == "magia" or (acao == "habilidade" and categoria in ["magica", "elemental", "distancia", "ranged"])
	var distancia := acao == "habilidade" and alcance in ["distancia", "longo", "aereo", "ranged"]
	return magico or distancia

## Asa comprometida pode derrubar a criatura durante voo; amputação torna a queda mais provável.
static func aplicar_falha_aerea(criatura_original: Dictionary, altura: float) -> Dictionary:
	var criatura := criatura_original.duplicate(true)
	var partes: Dictionary = criatura.get("estadoAnatomicoPartes", criatura.get("anatomiaPartes", {}))
	var asa_danificada := false
	var asa_amputada := false
	for id in partes:
		var nome := str(id).to_lower()
		if not (nome.contains("asa") or nome.contains("wing")):
			continue
		var bruto: Variant = partes[id]
		var dados: Dictionary = bruto if bruto is Dictionary else {}
		var condicao := str(dados.get("estado", "integro")).to_lower()
		asa_danificada = asa_danificada or condicao in ["ferido", "comprometido", "fraturado", "destruido", "amputado"]
		asa_amputada = asa_amputada or condicao in ["destruido", "amputado"]
	if not asa_danificada or str(criatura.get("estadoVoo", SOLO)) not in [DECOLANDO, FORA_DA_ARENA, RETORNANDO, MERGULHANDO]:
		return criatura
	var altura_segura := clampf(altura, 0.0, 1.0)
	var dano := maxi(1, int(round(float(criatura.get("vidaMaxima", criatura.get("vida", 1))) * (0.06 + altura_segura * 0.12) * (1.35 if asa_amputada else 1.0))))
	criatura["vida"] = maxi(0, int(criatura.get("vida", 1)) - dano)
	criatura["estadoVoo"] = ATORDOADO
	criatura["altitudeCombate"] = 0.0
	criatura["turnosAtordoado"] = 1 if not asa_amputada else 2
	criatura["danoQueda"] = dano
	criatura["quedaViolenta"] = asa_amputada or altura_segura >= 0.7
	return criatura
