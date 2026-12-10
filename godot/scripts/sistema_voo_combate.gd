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

## Lê anatomia e determina se a criatura ainda consegue sustentar voo controlado.
static func condicao_das_asas(criatura: Dictionary) -> Dictionary:
	var partes: Dictionary = criatura.get("estadoAnatomicoPartes", criatura.get("anatomiaPartes", {}))
	var asas := 0
	var danificadas := 0
	var amputadas := 0
	for id in partes:
		var nome := str(id).to_lower()
		if not (nome.contains("asa") or nome.contains("wing")):
			continue
		asas += 1
		var bruto: Variant = partes[id]
		var dados: Dictionary = bruto if bruto is Dictionary else {}
		var condicao := str(dados.get("estado", "integro")).to_lower()
		if condicao in ["ferido", "comprometido", "fraturado", "destruido", "amputado"]:
			danificadas += 1
		if condicao in ["destruido", "amputado"]:
			amputadas += 1
	return {"total":asas,"danificadas":danificadas,"amputadas":amputadas,"vooEstavel":amputadas == 0 and danificadas == 0,"vooPossivel":amputadas == 0 and danificadas < 2}

## Falha de sustentação: uma asa ferida pode ceder durante manobra; amputação provoca queda.
static func deve_falhar_voo(criatura: Dictionary) -> bool:
	var estado := str(criatura.get("estadoVoo", SOLO))
	if estado not in [DECOLANDO, FORA_DA_ARENA, RETORNANDO, MERGULHANDO]:
		return false
	var asas := condicao_das_asas(criatura)
	if int(asas.get("danificadas", 0)) <= 0:
		return false
	if int(asas.get("amputadas", 0)) > 0:
		return true
	var turno := int(criatura.get("turnoAereo", 0))
	return posmod(turno, 4) == 0

## Perfis distintos impedem que toda criatura alada use o mesmo ciclo de voo.
## O perfil é derivado dos dados da espécie e pode ser sobrescrito no bestiário.
static func obter_perfil_voo(criatura: Dictionary) -> Dictionary:
	var especie := str(criatura.get("especieId", criatura.get("id", ""))).to_lower()
	var corpo := str(criatura.get("tipoCorpo", criatura.get("categoriaCorpo", ""))).to_lower()
	var porte := str(criatura.get("porte", "medio")).to_lower()
	var elemento := str(criatura.get("elemento", "")).to_lower()
	var perfil_explicito := str(criatura.get("perfilVoo", "")).to_lower()
	if perfil_explicito in ["dragao", "wyvern", "ave", "planador", "colossal"]:
		especie = perfil_explicito
	if especie.contains("dragao") or especie.contains("dragon") or especie.contains("wyvern") or corpo == "dragao_alado":
		var fogo := elemento in ["fogo", "chama", "chamas", "lava", "fire", "flame"]
		return {"id":"dragao","frequencia":4,"ataque":"rajada_fogo" if fogo else "mergulho_dragao","animacao":"retorno_fogo_aereo" if fogo else "mergulho_dragao","perfilImpacto":"mergulho_aereo"}
	if especie.contains("ave") or especie.contains("bird") or corpo == "ave":
		return {"id":"ave","frequencia":3,"ataque":"rasante_ave","animacao":"rasante_ave","perfilImpacto":"mergulho_aereo"}
	if especie.contains("planador") or especie.contains("glider") or corpo == "planador":
		return {"id":"planador","frequencia":6,"ataque":"mergulho_planador","animacao":"mergulho_planador","perfilImpacto":"mergulho_aereo"}
	if especie == "colossal" or porte in ["colossal", "gigante", "enorme"]:
		return {"id":"colossal","frequencia":7,"ataque":"impacto_descendente","animacao":"impacto_descendente","perfilImpacto":"impacto_pesado"}
	return {"id":"alado","frequencia":5,"ataque":"rasante_alado","animacao":"rasante_aereo","perfilImpacto":"mergulho_aereo"}

## Escolha tática determinística: estado atual, espécie, vida, asas e pressão corpo a corpo.
## O servidor chama isto durante a resposta da criatura; o cliente não escolhe comandos.
static func decidir_comportamento(inimigo: Dictionary) -> String:
	if not criatura_tem_voo(inimigo):
		return ""
	var estado := str(inimigo.get("estadoVoo", SOLO))
	if estado == FORA_DA_ARENA:
		return "retornar"
	if estado == DECOLANDO:
		return "sumir"
	if estado == RETORNANDO:
		return "mergulhar"
	if estado == MERGULHANDO:
		return "pousar"
	if estado != SOLO or int(inimigo.get("vida", 1)) <= 0:
		return ""
	var asas := condicao_das_asas(inimigo)
	if not bool(asas.get("vooPossivel", true)):
		return ""
	var vida_maxima := maxi(1, int(inimigo.get("vidaMaxima", inimigo.get("vida", 1))))
	var vida_ratio := float(inimigo.get("vida", vida_maxima)) / float(vida_maxima)
	var turno := int(inimigo.get("turnoAereo", inimigo.get("turnoAtaqueEspecial", 0)))
	var perfil := obter_perfil_voo(inimigo)
	var distancia := str(inimigo.get("distanciaJogador", "media")).to_lower()
	var pressao_corpo_a_corpo := bool(inimigo.get("jogadorUsaCorpoACorpo", distancia == "perto"))
	var frequencia := int(perfil.get("frequencia", 5))
	if pressao_corpo_a_corpo:
		frequencia -= 1
	if vida_ratio <= 0.35:
		frequencia += 2
	if not bool(asas.get("vooEstavel", true)):
		frequencia += 3
	return "decolar" if posmod(turno, maxi(3, frequencia)) == 0 else ""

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
				estado["ataqueAereoPendente"] = "rajada_fogo" if elemento.to_lower() in ["fogo", "chama", "chamas", "lava", "fire", "flame"] else "rasante"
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
	var perfil := obter_perfil_voo(criatura)
	var tipo_perfil := str(perfil.get("id", "alado"))
	var multiplicador_impacto := 1.18 if tipo_perfil == "colossal" else (1.08 if tipo_perfil == "dragao" else 1.0)
	var dano := maxi(1, int(round(float(criatura.get("vidaMaxima", criatura.get("vida", 1))) * (0.06 + altura_segura * 0.12) * (1.35 if asa_amputada else 1.0) * multiplicador_impacto)))
	criatura["vida"] = maxi(0, int(criatura.get("vida", 1)) - dano)
	criatura["estadoVoo"] = ATORDOADO
	criatura["altitudeCombate"] = 0.0
	criatura["turnosAtordoado"] = 1 if not asa_amputada else 2
	criatura["danoQueda"] = dano
	criatura["quedaViolenta"] = asa_amputada or altura_segura >= 0.7 or tipo_perfil == "colossal"
	var estilo_queda := "queda_lateral" if tipo_perfil == "dragao" else ("pouso_forcado" if tipo_perfil == "ave" else ("planeio_emergencial" if tipo_perfil == "planador" else ("impacto_terreno" if tipo_perfil == "colossal" else "queda_descontrolada")))
	criatura["quedaVisual"] = {
		"perfil":tipo_perfil,
		"estilo":estilo_queda,
		"alturaInicial":altura_segura,
		"asaAmputada":asa_amputada,
		"impactoCenario":tipo_perfil in ["dragao", "colossal"] and (asa_amputada or altura_segura >= 0.7),
		"ondaImpacto":tipo_perfil == "colossal" or (tipo_perfil == "dragao" and altura_segura >= 0.8)
	}
	return criatura
