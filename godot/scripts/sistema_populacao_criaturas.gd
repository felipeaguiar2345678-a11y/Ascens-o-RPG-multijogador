extends RefCounted
## Simulação matemática de populações declaradas no catálogo.
## Não cria espécies: cada população pertence a um ID já registrado.
const SEGUNDOS_POR_DIA := 86400.0
const MAX_DIAS_POR_AVANCO := 3650.0
const ECOLOGIA_FAMILIAS = preload("res://scripts/sistema_ecologia_familias_criaturas.gd")

## Converte o peso ecológico da família em densidade e reprodução populacional.
## Espécies raras mantêm um núcleo mínimo, mas não ocupam o habitat como espécies comuns.
static func configurar_por_familia(config: Dictionary, familia_id: String) -> Dictionary:
	if not validar_configuracao(config) or not ECOLOGIA_FAMILIAS.PESO_BASE.has(familia_id):
		return {}
	var peso := float(ECOLOGIA_FAMILIAS.PESO_BASE[familia_id])
	var fator := clampf(sqrt(peso / 8.0), 0.12, 1.9)
	var resultado := config.duplicate(true)
	var minimo_original := int(config.get("minima", 0))
	var maximo_original := int(config.get("maxima", 1))
	var inicial_original := int(config.get("quantidadeInicial", 0))
	var minimo := 1 if peso < 1.0 else mini(minimo_original, maxi(1, roundi(float(minimo_original) * fator)))
	var maximo := maxi(minimo, roundi(float(maximo_original) * fator))
	var inicial := clampi(roundi(float(inicial_original) * fator), minimo, maximo)
	resultado["minima"] = minimo
	resultado["maxima"] = maximo
	resultado["quantidadeInicial"] = inicial
	resultado["nascimentosPorDia"] = float(config.get("nascimentosPorDia", 0.0)) * fator
	resultado["mortesPorDia"] = float(config.get("mortesPorDia", 0.0)) * (1.0 / maxf(0.5, fator))
	resultado["familiaVisualId"] = familia_id
	resultado["pesoEcologicoFamilia"] = peso
	resultado["fatorDensidadeFamilia"] = fator
	return resultado

## Ajusta a chance de encontro pela raridade ecológica e pela população viva.
## A densidade nunca substitui o filtro de habitat, horário ou perigo.
static func fator_frequencia_encontro(criatura: Dictionary, estado_populacional: Dictionary = {}) -> float:
	var familia := str(criatura.get("familiaVisualId", ""))
	var peso := float(ECOLOGIA_FAMILIAS.PESO_BASE.get(familia, 8.0))
	var fator_familia := clampf(sqrt(peso / 8.0), 0.08, 1.9)
	if not estado_populacional.is_empty():
		var quantidade := maxi(0, int(estado_populacional.get("quantidade", 0)))
		var capacidade := maxi(1, int(estado_populacional.get("maxima", 1)))
		var ocupacao := clampf(float(quantidade) / float(capacidade), 0.0, 1.0)
		fator_familia *= clampf(0.25 + ocupacao * 0.75, 0.15, 1.0)
	return clampf(fator_familia, 0.025, 2.0)

## Espécies lunares recebem população muito menor e retorno controlado pelo fenômeno.
## A capacidade não é uma rolagem: é o teto persistente do habitat para aquela espécie.
static func configurar_por_criatura(config: Dictionary, criatura: Dictionary) -> Dictionary:
 var familia := str(criatura.get("familiaVisualId", ""))
 var resultado := configurar_por_familia(config, familia) if not familia.is_empty() else config.duplicate(true)
 if resultado.is_empty():
  return {}
 var ecologia: Dictionary = criatura.get("ecologiaLunar", {}) if criatura.get("ecologiaLunar", {}) is Dictionary else {}
 if ecologia.is_empty():
  return resultado
 var densidade := clampf(float(criatura.get("capacidadePopulacionalLunar", ecologia.get("densidadeMaxima", 0.01))), 0.001, 1.0)
 var maximo_base := maxi(1, int(config.get("maxima", 1)))
 var maximo_lunar := maxi(1, roundi(float(maximo_base) * densidade))
 resultado["maxima"] = maximo_lunar
 resultado["minima"] = 1
 resultado["quantidadeInicial"] = 1
 resultado["nascimentosPorDia"] = minf(float(resultado.get("nascimentosPorDia", 0.0)), 0.01)
 resultado["mortesPorDia"] = maxf(float(resultado.get("mortesPorDia", 0.0)), 0.001)
 resultado["eventoCelesteExclusivo"] = str(criatura.get("eventoCelesteExclusivo", ""))
 resultado["intervaloRespawnHorasLunar"] = clampf(float(criatura.get("intervaloRespawnHorasLunar", 168.0)), 1.0, 8760.0)
 resultado["limiteGrupoLunar"] = clampi(int(criatura.get("limiteGrupoLunar", 1)), 1, 5)
 resultado["exclusivaNoturna"] = true
 return resultado

## Agenda o retorno usando o ciclo próprio da lua, sem respawn instantâneo.
static func calcular_proximo_respawn(criatura: Dictionary, morte_unix: int) -> int:
 var horas := clampf(float(criatura.get("intervaloRespawnHorasLunar", 0.0)), 0.0, 8760.0)
 if horas <= 0.0 or morte_unix <= 0:
  return 0
 return morte_unix + roundi(horas * 3600.0)

static func validar_configuracao(config: Variant) -> bool:
	if config == null:
		return true
	if not (config is Dictionary):
		return false
	var inicial := int(config.get("quantidadeInicial", -1))
	var minimo := int(config.get("minima", 0))
	var maximo := int(config.get("maxima", -1))
	var nascimentos := float(config.get("nascimentosPorDia", -1.0))
	var mortes := float(config.get("mortesPorDia", -1.0))
	if minimo < 0 or maximo < 1 or minimo > maximo:
		return false
	if inicial < minimo or inicial > maximo:
		return false
	if not is_finite(nascimentos) or not is_finite(mortes) or nascimentos < 0.0 or nascimentos > 100000.0 or mortes < 0.0 or mortes > 100000.0:
		return false
	return true

## Mede a ocupação real do habitat sem permitir ultrapassar a capacidade declarada.
## Retorna uma visão compacta para interfaces e decisões ecológicas.
static func resumir_estado(estado: Dictionary) -> Dictionary:
	if not _estado_valido(estado):
		return {"ok":false,"erro":"Estado populacional inválido."}
	var quantidade := int(estado["quantidade"])
	var capacidade := int(estado["maxima"])
	return {
		"ok":true,
		"quantidade":quantidade,
		"minima":int(estado["minima"]),
		"capacidade":capacidade,
		"ocupacao":calcular_ocupacao(quantidade, capacidade),
		"vagas":maxi(0, capacidade - quantidade),
		"alimento":clampf(float(estado.get("ultimaDisponibilidadeAlimentar", 1.0)), 0.0, 1.0),
		"totalNascimentos":int(estado.get("totalNascimentos", 0)),
		"totalMortesNaturais":int(estado.get("totalMortesNaturais", 0)),
		"totalMortesFome":int(estado.get("totalMortesFome", 0))
	}

static func calcular_ocupacao(quantidade: int, capacidade: int) -> float:
	if capacidade <= 0:
		return 1.0
	return clampf(float(maxi(0, quantidade)) / float(capacidade), 0.0, 1.0)

## Retorno ecológico só é permitido quando existe alimento suficiente e espaço populacional.
static func avaliar_condicoes_habitat(estado: Dictionary, alimento_disponivel: float, minimo_alimento: float = 0.65) -> Dictionary:
	if not _estado_valido(estado) or not is_finite(alimento_disponivel) or alimento_disponivel < 0.0 or alimento_disponivel > 1.0:
		return {"ok":false,"podeRetornar":false,"motivo":"dados_habitat_invalidos"}
	var quantidade := int(estado.get("quantidade", 0))
	var capacidade := int(estado.get("maxima", 0))
	var ocupacao := calcular_ocupacao(quantidade, capacidade)
	if alimento_disponivel < clampf(minimo_alimento, 0.0, 1.0):
		return {"ok":true,"podeRetornar":false,"motivo":"alimento_insuficiente","ocupacao":ocupacao}
	if quantidade > capacidade:
		return {"ok":true,"podeRetornar":false,"motivo":"capacidade_excedida","ocupacao":ocupacao}
	return {"ok":true,"podeRetornar":true,"motivo":"habitat_sustentavel","ocupacao":ocupacao}

static func criar_estado(config: Dictionary, agora_unix: int = -1) -> Dictionary:
	if not validar_configuracao(config):
		return {}
	var agora := agora_unix if agora_unix >= 0 else int(Time.get_unix_time_from_system())
	return {
		"quantidade":int(config.get("quantidadeInicial", 0)),
		"minima":int(config.get("minima", 0)),
		"maxima":int(config.get("maxima", 1)),
		"nascimentosPorDia":float(config.get("nascimentosPorDia", 0.0)),
		"mortesPorDia":float(config.get("mortesPorDia", 0.0)),
		"restoNascimentos":0.0,
		"restoMortes":0.0,
		"restoMortesFome":0.0,
		"ultimaSimulacaoUnix":agora,
		"totalNascimentos":0,
		"totalMortesNaturais":0,
		"totalMortesFome":0,
		"ultimaDisponibilidadeAlimentar":1.0,
		"ocupacaoCapacidade":float(config.get("quantidadeInicial", 0)) / maxf(1.0, float(config.get("maxima", 1)))
	}

## alimento_disponivel é um índice declarado pelo mundo entre 0 e 1.
## Sem informação de alimento, o mundo deve passar 1 apenas se a disponibilidade
## plena estiver confirmada; este módulo nunca presume dieta ou presas.
static func avancar(estado: Dictionary, agora_unix: int, alimento_disponivel: float = 1.0, protecao_fome: float = 0.0) -> Dictionary:
	if not _estado_valido(estado) or alimento_disponivel < 0.0 or alimento_disponivel > 1.0 or protecao_fome < 0.0 or protecao_fome > 0.625:
		return {"ok":false,"erro":"Estado populacional ou disponibilidade de alimento inválidos."}
	var ultima := int(estado.get("ultimaSimulacaoUnix", 0))
	if agora_unix < ultima:
		return {"ok":false,"erro":"O relógio da simulação não pode retroceder."}
	var dias := minf(float(agora_unix - ultima) / SEGUNDOS_POR_DIA, MAX_DIAS_POR_AVANCO)
	if dias <= 0.0:
		return {"ok":true,"alterou":false,"estado":estado.duplicate(true)}
	var atualizado := estado.duplicate(true)
	var quantidade := int(atualizado["quantidade"])
	var capacidade_restante := maxi(0, int(atualizado["maxima"]) - quantidade)
	var fator_capacidade := clampf(float(capacidade_restante) / maxf(1.0, float(atualizado["maxima"])), 0.0, 1.0)
	var nascimentos_brutos := float(atualizado["nascimentosPorDia"]) * alimento_disponivel * fator_capacidade * dias + float(atualizado.get("restoNascimentos", 0.0))
	var mortes_brutas := float(atualizado["mortesPorDia"]) * dias + float(atualizado.get("restoMortes", 0.0))
	var mortes_fome_brutas := float(quantidade) * 0.10 * (1.0 - alimento_disponivel) * (1.0 - protecao_fome) * dias + float(atualizado.get("restoMortesFome", 0.0))
	var nascimentos := maxi(0, floori(nascimentos_brutos))
	var mortes := maxi(0, floori(mortes_brutas))
	var mortes_fome := maxi(0, floori(mortes_fome_brutas))
	atualizado["restoNascimentos"] = nascimentos_brutos - floorf(nascimentos_brutos)
	atualizado["restoMortes"] = mortes_brutas - floorf(mortes_brutas)
	atualizado["restoMortesFome"] = mortes_fome_brutas - floorf(mortes_fome_brutas)
	var nascimentos_aplicados := mini(nascimentos, maxi(0, int(atualizado["maxima"]) - quantidade))
	quantidade += nascimentos_aplicados
	var vagas_para_mortes := maxi(0, quantidade - int(atualizado["minima"]))
	# Fome e causas naturais compartilham o mesmo limite de mortalidade diária:
	# a fome substitui parte das mortes naturais previstas, em vez de duplicar óbitos.
	var mortes_naturais_restantes := maxi(0, mortes - mortes_fome)
	var mortes_naturais_aplicadas := mini(mortes_naturais_restantes, vagas_para_mortes)
	var mortes_fome_aplicadas := mini(mortes_fome, maxi(0, vagas_para_mortes - mortes_naturais_aplicadas))
	var mortes_aplicadas := mortes_naturais_aplicadas + mortes_fome_aplicadas
	quantidade -= mortes_aplicadas
	atualizado["quantidade"] = quantidade
	atualizado["ultimaDisponibilidadeAlimentar"] = alimento_disponivel
	atualizado["ocupacaoCapacidade"] = calcular_ocupacao(quantidade, int(atualizado["maxima"]))
	atualizado["totalNascimentos"] = int(atualizado.get("totalNascimentos", 0)) + nascimentos_aplicados
	atualizado["totalMortesNaturais"] = int(atualizado.get("totalMortesNaturais", 0)) + mortes_naturais_aplicadas
	atualizado["totalMortesFome"] = int(atualizado.get("totalMortesFome", 0)) + mortes_fome_aplicadas
	atualizado["ultimaSimulacaoUnix"] = agora_unix
	return {"ok":true,"alterou":true,"diasSimulados":dias,"nascimentos":nascimentos_aplicados,"mortesNaturais":mortes_naturais_aplicadas,"mortesPorFome":mortes_fome_aplicadas,"estado":atualizado}

static func _estado_valido(estado: Dictionary) -> bool:
	var quantidade := int(estado.get("quantidade", -1))
	var minimo := int(estado.get("minima", -1))
	var maximo := int(estado.get("maxima", -1))
	if minimo < 0 or maximo < minimo or quantidade < minimo or quantidade > maximo:
		return false
	var nascimentos := float(estado.get("nascimentosPorDia", -1.0))
	var mortes := float(estado.get("mortesPorDia", -1.0))
	if not is_finite(nascimentos) or not is_finite(mortes) or nascimentos < 0.0 or mortes < 0.0:
		return false
	for chave in ["restoNascimentos", "restoMortes", "restoMortesFome", "ultimaDisponibilidadeAlimentar", "ocupacaoCapacidade"]:
		if estado.has(chave) and not is_finite(float(estado[chave])):
			return false
	if int(estado.get("totalNascimentos", 0)) < 0 or int(estado.get("totalMortesNaturais", 0)) < 0 or int(estado.get("totalMortesFome", 0)) < 0:
		return false
	if int(estado.get("ultimaSimulacaoUnix", -1)) < 0:
		return false
	return true
