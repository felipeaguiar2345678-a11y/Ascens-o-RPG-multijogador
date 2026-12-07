extends RefCounted
## Decide o comportamento de uma criatura errante usando apenas contexto confiável do servidor.
## Não inicia combate nem inventa presas, habitats ou invasores: recebe esses sinais de sistemas do mundo.
const VAGANDO := "vagando"
const FUGINDO := "fugindo"
const CACANDO := "cacando"
const BUSCANDO_HABITAT := "buscando_habitat"
const DEFENDENDO_TERRITORIO := "defendendo_territorio"
const PERSEGUINDO_INVASOR := "perseguindo_invasor"
const OBSERVANDO_ALERTA := "observando_alerta"

## Interpreta sinais culturais; espécies diferentes reconhecem apenas o alarme básico.
static func interpretar_sinal_cultural(especie_origem_id: String, especie_receptora_id: String, sinal: Dictionary, perigo: String) -> Dictionary:
	var compativel := not especie_origem_id.is_empty() and especie_origem_id == especie_receptora_id
	if compativel and not sinal.is_empty():
		return {"compreensao":"completa","mensagem":"perigo_identificado","som":str(sinal.get("som", "")),"gesto":str(sinal.get("gesto", "")),"rastro":str(sinal.get("rastro", "")),"tipoPerigo":perigo}
	return {"compreensao":"basica","mensagem":"alerta_de_perigo","tipoPerigo":perigo,"somReconhecido":not sinal.is_empty()}

## Distribui um alerta cultural apenas a membros vivos que estejam ao alcance.
## A espécie de origem transmite detalhes aos semelhantes; outras espécies recebem só o aviso básico.
## O sinal nunca inicia combate e a memória expira para não manter alarmes eternos.
static func propagar_sinal_cultural(individuos: Array, origem_id: String, especie_origem_id: String, sinal: Dictionary, perigo: String, posicao_origem: Vector2, alcance: float, agora_unix: int) -> Dictionary:
	if origem_id.strip_edges().is_empty() or especie_origem_id.strip_edges().is_empty() or sinal.is_empty() or perigo.strip_edges().is_empty():
		return {"ok":false,"erro":"Origem ou sinal cultural inválido.","individuos":individuos.duplicate(true),"receptores":[],"podeIniciarCombate":false}
	if not is_finite(posicao_origem.x) or not is_finite(posicao_origem.y) or posicao_origem.x < 0.0 or posicao_origem.y < 0.0 or posicao_origem.x > 2400.0 or posicao_origem.y > 1600.0:
		return {"ok":false,"erro":"Posição de origem inválida.","individuos":individuos.duplicate(true),"receptores":[],"podeIniciarCombate":false}
	var alcance_seguro := clampf(alcance, 1.0, 300.0)
	var resultado: Array = individuos.duplicate(true)
	var origem_valida := false
	for membro_origem in resultado:
		if membro_origem is Dictionary and str(membro_origem.get("individuoId", "")) == origem_id and bool(membro_origem.get("vivo", true)):
			origem_valida = true
			break
	if not origem_valida:
		return {"ok":false,"erro":"Indivíduo emissor não está vivo no grupo.","individuos":resultado,"receptores":[],"podeIniciarCombate":false}
	var receptores: Array = []
	for indice in range(resultado.size()):
		var membro: Dictionary = resultado[indice]
		if not bool(membro.get("vivo", true)) or str(membro.get("individuoId", "")) == origem_id:
			continue
		var posicao_dados: Dictionary = membro.get("posicaoMundo", {}) if membro.get("posicaoMundo", {}) is Dictionary else {}
		var x := float(posicao_dados.get("x", -1.0))
		var y := float(posicao_dados.get("y", -1.0))
		if not is_finite(x) or not is_finite(y) or x < 0.0 or y < 0.0 or x > 2400.0 or y > 1600.0:
			continue
		var distancia := Vector2(x, y).distance_to(posicao_origem)
		if distancia > alcance_seguro:
			continue
		var leitura := interpretar_sinal_cultural(especie_origem_id, str(membro.get("especieId", "")), sinal, perigo)
		var memoria_bruta: Variant = membro.get("memoriaSinaisCulturais", [])
		var memoria: Array = memoria_bruta.duplicate(true) if memoria_bruta is Array else []
		var registro := {
			"origemIndividuoId":origem_id,
			"especieOrigemId":especie_origem_id,
			"perigo":perigo,
			"compreensao":str(leitura.get("compreensao", "basica")),
			"mensagem":str(leitura.get("mensagem", "alerta_de_perigo")),
			"som":str(leitura.get("som", "")),
			"gesto":str(leitura.get("gesto", "")),
			"rastro":str(leitura.get("rastro", "")),
			"recebidoUnix":agora_unix,
			"expiraUnix":agora_unix + 180,
			"distanciaOrigem":distancia
		}
		var substituiu := false
		for memoria_indice in range(memoria.size() - 1, -1, -1):
			var anterior: Variant = memoria[memoria_indice]
			if anterior is Dictionary and str(anterior.get("origemIndividuoId", "")) == origem_id and str(anterior.get("perigo", "")) == perigo:
				memoria[memoria_indice] = registro
				substituiu = true
				break
		if not substituiu:
			memoria.append(registro)
		while memoria.size() > 12:
			memoria.pop_front()
		membro["memoriaSinaisCulturais"] = memoria
		membro["alertaCulturalAtual"] = registro.duplicate(true)
		resultado[indice] = membro
		receptores.append({"individuoId":str(membro.get("individuoId", "")),"compreensao":registro["compreensao"],"distancia":distancia})
	return {"ok":true,"individuos":resultado,"receptores":receptores,"quantidadeReceptores":receptores.size(),"podeIniciarCombate":false}

## Converte lesões anatômicas persistidas em limitações locomotoras no mundo.
## Não cria cura nem restaura membros: a condição vem do estado anatômico autoritativo.
static func avaliar_adaptacao_anatomica(criatura: Dictionary) -> Dictionary:
	var partes_bruto: Variant = criatura.get("estadoAnatomicoPartes", {})
	var partes: Dictionary = partes_bruto if partes_bruto is Dictionary else {}
	var asas_danificadas := 0
	var asas_inutilizadas := 0
	var pernas_inutilizadas := 0
	var lado_ferido := ""
	for id in partes:
		var nome := str(id).to_lower()
		var bruto: Variant = partes[id]
		var estado_dados: Dictionary = bruto if bruto is Dictionary else {}
		var estado := str(estado_dados.get("estado", "integro")).to_lower()
		if estado == "integro":
			continue
		if nome.contains("asa") or nome.contains("wing"):
			asas_danificadas += 1
			if estado in ["destruido", "amputado"]:
				asas_inutilizadas += 1
			if lado_ferido.is_empty():
				lado_ferido = "esquerdo" if nome.contains("esquerda") or nome.contains("left") else ("direito" if nome.contains("direita") or nome.contains("right") else "indefinido")
		elif (nome.contains("perna") or nome.contains("pata")) and estado in ["destruido", "amputado"]:
			pernas_inutilizadas += 1
			if lado_ferido.is_empty():
				lado_ferido = "esquerdo" if nome.contains("esquerda") or nome.contains("left") else ("direito" if nome.contains("direita") or nome.contains("right") else "indefinido")
	var especie := str(criatura.get("especieId", criatura.get("id", ""))).to_lower()
	var corpo := str(criatura.get("tipoCorpo", "")).to_lower()
	var perfil := "generico"
	if especie.contains("dragao") or especie.contains("wyvern") or corpo == "dragao_alado":
		perfil = "dragao"
	elif especie.contains("ave") or corpo == "ave":
		perfil = "ave"
	elif especie.contains("planador") or corpo == "planador":
		perfil = "planador"
	var asa_perdida := asas_inutilizadas > 0
	var asa_comprometida := asas_danificadas > 0
	var multiplicador := 1.0
	if pernas_inutilizadas > 0:
		multiplicador = 0.68 if pernas_inutilizadas >= 2 else 0.82
	if asa_perdida:
		multiplicador = minf(multiplicador, 0.72 if perfil == "ave" else 0.62)
	elif asa_comprometida:
		multiplicador = minf(multiplicador, 0.86)
	return {
		"perfil":perfil,
		"vooEstavel":not asa_comprometida,
		"vooDisponivel":not asa_perdida and asas_danificadas < 2,
		"asaComprometida":asa_comprometida,
		"asaPerdida":asa_perdida,
		"ladoFerido":lado_ferido,
		"pernasInutilizadas":pernas_inutilizadas,
		"multiplicadorMovimento":multiplicador,
		"protegerLadoFerido":perfil == "dragao" and asa_comprometida,
		"saltosCurtos":perfil == "ave" and asa_perdida,
		"buscarPontoAlto":perfil == "planador" and asa_perdida,
		"manterNoSolo":asa_perdida or asas_danificadas >= 2
	}


## Ajusta o posicionamento de caça às limitações físicas, sem alterar a anatomia.
## Com uma perna perdida, a criatura tenta flanquear; com duas, evita confronto frontal.
static func ajustar_alvo_por_lesao(criatura: Dictionary, posicao: Vector2, alvo: Vector2, ameaca_presente: bool) -> Dictionary:
	var adaptacao := avaliar_adaptacao_anatomica(criatura)
	if not ameaca_presente:
		return {"alvo":alvo,"estado":"vagando","distanciaPreferida":0.0}
	var pernas := int(adaptacao.get("pernasInutilizadas", 0))
	var vetor := alvo - posicao
	if vetor.length_squared() < 0.01:
		vetor = Vector2.RIGHT
	var direcao := vetor.normalized()
	if pernas >= 2:
		var recuo := posicao - alvo
		if recuo.length_squared() < 0.01:
			recuo = -direcao
		return {"alvo":posicao + recuo.normalized() * 105.0,"estado":"recuando_ferido","distanciaPreferida":105.0}
	if pernas == 1:
		var lado := -1.0 if str(adaptacao.get("ladoFerido", "")) == "esquerdo" else 1.0
		var lateral := Vector2(-direcao.y, direcao.x) * lado
		return {"alvo":alvo - direcao * 52.0 + lateral * 42.0,"estado":"flanqueando_ferido","distanciaPreferida":65.0}
	if bool(adaptacao.get("protegerLadoFerido", false)):
		var lado_ferido := str(adaptacao.get("ladoFerido", ""))
		var lado_seguro := -1.0 if lado_ferido == "esquerdo" else 1.0
		var lateral_segura := Vector2(-direcao.y, direcao.x) * lado_seguro
		return {"alvo":alvo - direcao * 44.0 + lateral_segura * 30.0,"estado":"protegendo_ferimento","distanciaPreferida":55.0}
	return {"alvo":alvo,"estado":"","distanciaPreferida":0.0}


static func decidir(criatura: Dictionary, contexto: Dictionary) -> Dictionary:
	var mutacoes := _atributos_mutacoes(criatura.get("evolucao", {}).get("mutacoes", []))
	var distancia := maxf(0.0, float(contexto.get("distanciaAmeaca", INF)))
	var forca_criatura := maxf(0.0, float(contexto.get("forcaCriatura", 0.0)))
	var forca_ameaca := maxf(0.0, float(contexto.get("forcaAmeaca", 0.0)))
	var ameaca_perto := bool(contexto.get("ameacaPresente", false)) and distancia <= 180.0
	var moral := clampf(float(contexto.get("moralMultiplicador", criatura.get("moralMultiplicador", 1.0))), 0.5, 2.0)
	var agressividade := 1.0 + float(mutacoes.get("ataque", 0.0)) * 0.08 + float(mutacoes.get("agilidade", 0.0)) * 0.04
	var resistencia := 1.0 + float(mutacoes.get("defesa", 0.0)) * 0.08 + float(mutacoes.get("vidaMaxima", 0.0)) * 0.04
	if ameaca_perto and forca_ameaca > forca_criatura * resistencia * (0.85 + moral * 0.15):
		return _resultado(FUGINDO, "Uma ameaça próxima é mais forte.", 1.0 + float(mutacoes.get("agilidade", 0.0)) * 0.08)
	if not bool(contexto.get("habitatAdequado", true)):
		return _resultado(BUSCANDO_HABITAT, "O ambiente atual não é adequado.", 1.0)
	if bool(contexto.get("invasorTerritorio", false)) and forca_criatura * agressividade * moral >= forca_ameaca:
		return _resultado(DEFENDENDO_TERRITORIO, "Um invasor entrou no território; a moral sustenta a defesa.", 1.0 + (moral - 1.0) * 0.12)
	if bool(contexto.get("invasorTerritorio", false)) and moral >= 1.25 and forca_criatura * agressividade * moral >= forca_ameaca * 0.8:
		return _resultado(PERSEGUINDO_INVASOR, "A moral elevada encoraja a perseguição do invasor.", 1.0 + (moral - 1.0) * 0.15)
	if bool(contexto.get("presaPresente", false)) and forca_criatura * agressividade * (0.9 + moral * 0.1) > forca_ameaca:
		return _resultado(CACANDO, "Uma presa foi detectada.", 1.0 + float(mutacoes.get("agilidade", 0.0)) * 0.05)
	if ameaca_perto and forca_criatura >= forca_ameaca * 1.15:
		return _resultado(CACANDO, "A criatura identificou uma presa mais fraca.", 1.0 + float(mutacoes.get("agilidade", 0.0)) * 0.05)
	if ameaca_perto:
		return _resultado(FUGINDO, "A criatura evita uma presença próxima.", 1.0)
	var alerta_bruto: Variant = contexto.get("alertaCultural", criatura.get("alertaCulturalAtual", {}))
	var alerta: Dictionary = alerta_bruto if alerta_bruto is Dictionary else {}
	var agora_alerta := int(contexto.get("agoraUnix", Time.get_unix_time_from_system()))
	var expira_alerta := int(alerta.get("expiraUnix", 0))
	if not alerta.is_empty() and expira_alerta > agora_alerta:
		var perigo_alerta := str(alerta.get("perigo", ""))
		if perigo_alerta in ["incendio", "devastacao"] and bool(contexto.get("temRotaSegura", false)):
			return _resultado(FUGINDO, "Um sinal cultural avisou sobre perigo ambiental; a criatura procura uma rota segura.", 1.0)
		return _resultado(OBSERVANDO_ALERTA, "A criatura recebeu um alerta cultural e permanece vigilante sem atacar uma ameaça não confirmada.", 1.0)
	return _resultado(VAGANDO, "A criatura explora a região.", 1.0)

## Decide a reação coletiva após avaliar a força relativa e a moral do grupo.
## coragem_variavel deve ser gerada pelo servidor com RNG determinístico.
## Decide a reação da presa sem aleatoriedade oculta.
## A fuga só é escolhida quando a espécie possui rota segura declarada.
static func decidir_reacao_presa(forca_presa: float, forca_predador: float, coragem: float, agressividade: float, vida_media: float, tem_rota_segura: bool, tem_aliado_proximo: bool, prudencia: float = 1.0, protecao_social: float = 1.0) -> Dictionary:
	var presa := maxf(0.0, forca_presa)
	var predador := maxf(0.0, forca_predador)
	var coragem_valor := clampf(coragem, 0.70, 1.30)
	var agressividade_valor := clampf(agressividade, 0.70, 1.30)
	var prudencia_valor := clampf(prudencia, 0.70, 1.30)
	var protecao_valor := clampf(protecao_social, 0.70, 1.30)
	var vida := clampf(vida_media, 0.0, 1.0)
	var razao := presa / maxf(1.0, predador)
	var acuada := vida <= 0.35 or razao < 0.72
	if tem_rota_segura and acuada and (coragem_valor < 1.08 or prudencia_valor >= 1.12):
		return {"acao":"fugir","motivo":"A ameaça supera a capacidade atual; indivíduos prudentes priorizam uma rota segura."}
	if tem_aliado_proximo and (acuada or agressividade_valor < 0.95 or protecao_valor >= 1.12):
		return {"acao":"defender_com_aliados","motivo":"A proteção social incentiva o grupo a buscar apoio de aliados próximos."}
	if razao >= 0.72 or coragem_valor >= 1.08 or agressividade_valor >= 1.12:
		return {"acao":"defender","motivo":"O grupo decidiu resistir à ameaça."}
	if tem_rota_segura:
		return {"acao":"fugir","motivo":"O grupo escolheu recuar por uma rota segura."}
	return {"acao":"defender","motivo":"Sem rota segura disponível, o grupo protege seus indivíduos."}

## Um grupo que já sobreviveu a uma ameaça reconhecida reage mais cedo na próxima ocasião.
## Sem rota segura, prioriza aliados; nunca revela ameaças de outra espécie ou ecossistema.
static func ajustar_reacao_com_memoria(decisao_atual: Dictionary, tem_rota_segura: bool, tem_aliado_proximo: bool) -> Dictionary:
	var acao := "fugir" if tem_rota_segura else ("defender_com_aliados" if tem_aliado_proximo else "defender")
	return {
		"acao":acao,
		"motivo":"O grupo reconheceu uma ameaça encontrada anteriormente e mudou sua resposta com base na experiência."
	}

## Reconhece táticas recorrentes de uma espécie predadora no mesmo ecossistema e bioma.
## A memória expira após sete dias e nunca generaliza a estratégia para outras espécies.
## Escolhe uma adaptação do predador depois de observar uma resposta real da presa.
## O ajuste é específico da espécie de presa, ecossistema e bioma, sem conceder capacidades novas.
static func avaliar_adaptacao_predador_contra_presa(memoria: Array, especie_presa_id: String, ecossistema_id: String, bioma: String, agora_unix: int) -> Dictionary:
	if especie_presa_id.is_empty() or ecossistema_id.is_empty() or bioma.is_empty() or agora_unix <= 0:
		return {"aprendeu":false,"estrategia":"perseguir","respostaMaisComum":"","experiencias":0}
	var respostas := {}
	var total := 0
	for registro in memoria:
		if not (registro is Dictionary):
			continue
		if str(registro.get("especiePresaId", "")) != especie_presa_id or str(registro.get("ecossistemaId", "")) != ecossistema_id or str(registro.get("bioma", "")) != bioma:
			continue
		var horario := int(registro.get("horarioUnix", 0))
		if horario <= 0 or horario > agora_unix or agora_unix - horario > 604800:
			continue
		var resposta := str(registro.get("contraTatica", ""))
		if resposta not in ["romper_cerco", "mudar_trajeto", "vigilia_antecipada", "manter_coesao", "proteger_individuos_isolados"]:
			continue
		respostas[resposta] = int(respostas.get(resposta, 0)) + 1
		total += 1
	if total == 0:
		return {"aprendeu":false,"estrategia":"perseguir","respostaMaisComum":"","experiencias":0}
	var resposta_escolhida := ""
	var maior := 0
	for resposta in respostas:
		if int(respostas[resposta]) > maior:
			maior = int(respostas[resposta])
			resposta_escolhida = str(resposta)
	var estrategia := "perseguir"
	match resposta_escolhida:
		"romper_cerco":
			estrategia = "rastrear"
		"mudar_trajeto":
			estrategia = "rastrear"
		"vigilia_antecipada":
			estrategia = "flanquear"
		"manter_coesao":
			estrategia = "interceptar"
		"proteger_individuos_isolados":
			estrategia = "cercar"
	return {"aprendeu":true,"estrategia":estrategia,"respostaMaisComum":resposta_escolhida,"experiencias":total,"confianca":snappedf(clampf(float(maior) * 0.2, 0.0, 0.8), 0.01)}

## Prioriza a vivência individual; relatos do bando só orientam quando não há observação direta válida.
## Mantém filtro de presa, ecossistema e bioma, com validade de sete dias.
static func avaliar_estrategia_tatica_individual(memoria: Array, especie_presa_id: String, ecossistema_id: String, bioma: String, agora_unix: int) -> Dictionary:
	var diretas: Array = []
	var indiretas: Array = []
	for registro in memoria:
		if not (registro is Dictionary):
			continue
		if str(registro.get("especiePresaId", "")) != especie_presa_id or str(registro.get("ecossistemaId", "")) != ecossistema_id or str(registro.get("bioma", "")) != bioma:
			continue
		var horario := int(registro.get("horarioUnix", 0))
		if horario <= 0 or horario > agora_unix or agora_unix - horario > 604800 or int(registro.get("expiraUnix", horario + 604800)) <= agora_unix:
			continue
		if str(registro.get("contraTatica", "")) not in ["romper_cerco", "mudar_trajeto", "vigilia_antecipada", "manter_coesao", "proteger_individuos_isolados"]:
			continue
		if str(registro.get("origemAprendizado", "")) == "experiencia_direta":
			diretas.append(registro)
		elif str(registro.get("origemAprendizado", "")) == "relato_do_bando":
			indiretas.append(registro)
	var fonte: Array = diretas if not diretas.is_empty() else indiretas
	if fonte.is_empty():
		return {"aprendeu":false,"estrategia":"perseguir","origemAprendizado":"","confianca":0.0}
	var memoria_avaliada: Array = []
	for registro in fonte:
		memoria_avaliada.append({
			"especiePresaId":especie_presa_id,
			"ecossistemaId":ecossistema_id,
			"bioma":bioma,
			"contraTatica":str(registro.get("contraTatica", "")),
			"horarioUnix":int(registro.get("horarioUnix", 0))
		})
	var resultado := avaliar_adaptacao_predador_contra_presa(memoria_avaliada, especie_presa_id, ecossistema_id, bioma, agora_unix)
	if not bool(resultado.get("aprendeu", false)):
		return resultado
	var origem := "experiencia_direta" if not diretas.is_empty() else "relato_do_bando"
	var confianca_base := 1.0 if origem == "experiencia_direta" else 0.4
	resultado["origemAprendizado"] = origem
	resultado["confianca"] = confianca_base
	resultado["experiencias"] = fonte.size()
	return resultado


static func avaliar_contratativa_predador(memoria: Array, especie_predadora_id: String, ecossistema_id: String, bioma: String, agora_unix: int) -> Dictionary:
	if especie_predadora_id.is_empty() or ecossistema_id.is_empty() or bioma.is_empty() or agora_unix <= 0:
		return {"aprendeu":false,"taticaPredador":"","contratativa":"","experiencias":0}
	var pesos := {}
	var experiencias := 0
	var ultima_hora := 0
	for registro in memoria:
		if not (registro is Dictionary):
			continue
		if str(registro.get("especiePredadoraId", "")) != especie_predadora_id or str(registro.get("ecossistemaId", "")) != ecossistema_id or str(registro.get("bioma", "")) != bioma:
			continue
		var horario := int(registro.get("horarioUnix", 0))
		if horario <= 0 or horario > agora_unix or agora_unix - horario > 604800:
			continue
		var tatica := str(registro.get("estrategiaObservada", ""))
		if tatica not in ["emboscar", "cercar", "interceptar", "perseguir", "atacar_isolado"]:
			continue
		pesos[tatica] = int(pesos.get(tatica, 0)) + 1
		experiencias += 1
		ultima_hora = maxi(ultima_hora, horario)
	if experiencias == 0:
		return {"aprendeu":false,"taticaPredador":"","contratativa":"","experiencias":0}
	var tatica_escolhida := ""
	var maior_peso := 0
	for tatica in pesos:
		var peso := int(pesos[tatica])
		if peso > maior_peso:
			maior_peso = peso
			tatica_escolhida = str(tatica)
	var contratativa := ""
	match tatica_escolhida:
		"emboscar":
			contratativa = "vigilia_antecipada"
		"cercar":
			contratativa = "romper_cerco"
		"interceptar":
			contratativa = "mudar_trajeto"
		"perseguir":
			contratativa = "manter_coesao"
		"atacar_isolado":
			contratativa = "proteger_individuos_isolados"
	return {"aprendeu":not contratativa.is_empty(),"taticaPredador":tatica_escolhida,"contratativa":contratativa,"experiencias":experiencias,"confianca":snappedf(clampf(float(maior_peso) * 0.2, 0.0, 0.8), 0.01),"ultimaExperienciaUnix":ultima_hora}

## Aprende com tentativas reais de caça, limitando o conhecimento ao mesmo alvo ecológico.
## Perda de rastro favorece rastreamento; fuga migratória favorece interceptação apenas com bando suficiente.
## Memórias herdadas têm peso menor e nunca são tratadas como experiência direta.
## Estima o ponto de encontro usando apenas deslocamentos observados entre atualizações.
## A previsão é curta, limitada e nunca extrapola os limites do mapa.
static func calcular_ponto_interceptacao(posicao_atual: Vector2, posicao_anterior: Vector2, intervalo_segundos: float, tempo_antecipacao: float, velocidade_maxima: float = 36.0) -> Dictionary:
	if intervalo_segundos <= 0.0 or tempo_antecipacao <= 0.0 or velocidade_maxima <= 0.0:
		return {"valido":false,"ponto":posicao_atual,"velocidade":Vector2.ZERO}
	var deslocamento := posicao_atual - posicao_anterior
	var velocidade := deslocamento / intervalo_segundos
	if velocidade.length() > velocidade_maxima:
		velocidade = velocidade.normalized() * velocidade_maxima
	var ponto := posicao_atual + velocidade * minf(tempo_antecipacao, 5.0)
	ponto.x = clampf(ponto.x, 0.0, 2400.0)
	ponto.y = clampf(ponto.y, 0.0, 1600.0)
	return {"valido":deslocamento.length() >= 1.0,"ponto":ponto,"velocidade":velocidade}


## Define papéis de caça apenas quando a espécie declara uma organização compatível.
## Espécies sem perfil explícito permanecem com perseguição simples, sem táticas de bando inventadas.
static func selecionar_papeis_caca(perfil: String, estrategia: String, quantidade: int) -> Array[String]:
	var papeis: Array[String] = []
	var total := clampi(quantidade, 0, 40)
	if total <= 0:
		return papeis
	match perfil:
		"bando_terrestre":
			papeis.append("rastreador")
			if total >= 2:
				papeis.append("interceptador" if estrategia == "interceptar" else "flanqueador")
			for i in range(2, total):
				papeis.append("pressionador")
		"emboscador":
			papeis.append("emboscador")
			if total >= 2:
				papeis.append("bloqueador_de_rota")
			for i in range(2, total):
				papeis.append("apoio_de_emboscada")
		"aracnideo":
			papeis.append("tecedor_de_rota")
			if total >= 2:
				papeis.append("emboscador")
			for i in range(2, total):
				papeis.append("bloqueador_de_rota")
		"predador_aereo":
			papeis.append("observador_aereo")
			if total >= 2:
				papeis.append("mergulhador")
			for i in range(2, total):
				papeis.append("perseguidor_aereo")
		"solitario":
			papeis.append("cacador_solitario")
		_:
			papeis.append("rastreador")
			for i in range(1, total):
				papeis.append("acompanhar_sem_cercar")
	return papeis


## Converte a estratégia que cada caçador aprendeu em um papel físico permitido pelo tamanho do grupo.
## A memória individual pode mudar o papel, mas nunca cria coordenação quando o indivíduo caça sozinho.
static func selecionar_papel_caca_individual(estrategia: String, perfil: String, quantidade_aptos: int) -> String:
	var total := maxi(1, quantidade_aptos)
	match estrategia:
		"rastrear":
			return "rastreador"
		"flanquear":
			return "flanqueador" if total >= 2 and perfil != "individual" and perfil != "solitario" else "cacador_solitario"
		"interceptar":
			return "interceptador" if total >= 2 and perfil not in ["individual", "solitario"] else "rastreador"
		"cercar":
			if total >= 3 and perfil not in ["individual", "solitario"]:
				return "bloqueador_de_rota"
			return "flanqueador" if total >= 2 and perfil not in ["individual", "solitario"] else "cacador_solitario"
		"perseguir":
			return "pressionador" if total >= 2 and perfil not in ["individual", "solitario"] else "cacador_solitario"
	return "cacador_solitario" if perfil in ["individual", "solitario"] else "acompanhar_sem_cercar"


static func avaliar_aprendizado_cacada(memoria: Array, especie_presa_id: String, ecossistema_id: String, bioma: String, agora_unix: int) -> Dictionary:
	if especie_presa_id.is_empty() or ecossistema_id.is_empty() or bioma.is_empty() or agora_unix <= 0:
		return {"temAprendizado":false,"estrategiaPreferida":"","confianca":0.0,"experiencias":0}
	var peso_rastreamento := 0.0
	var peso_interceptacao := 0.0
	var evitar := {}
	var experiencias := 0
	var diretas := 0
	var indiretas := 0
	for registro in memoria:
		if not (registro is Dictionary):
			continue
		if str(registro.get("especiePresaId", "")) != especie_presa_id or str(registro.get("ecossistemaId", "")) != ecossistema_id or str(registro.get("bioma", "")) != bioma:
			continue
		var horario := int(registro.get("horarioUnix", 0))
		if horario <= 0 or horario > agora_unix or agora_unix - horario > 604800:
			continue
		var resultado := str(registro.get("resultado", ""))
		if resultado not in ["perdeu_rastro", "presa_escapou_de_ecossistema"]:
			continue
		var herdado := str(registro.get("origemAprendizado", "")) == "herdado"
		var peso := 0.35 if herdado else 1.0
		if herdado:
			indiretas += 1
		else:
			diretas += 1
		experiencias += 1
		var estrategia_anterior := str(registro.get("estrategiaAnterior", "perseguir"))
		if not estrategia_anterior.is_empty():
			evitar[estrategia_anterior] = true
		if resultado == "perdeu_rastro":
			peso_rastreamento += peso
		else:
			peso_interceptacao += peso
	var preferida := ""
	var maior_peso := maxf(peso_rastreamento, peso_interceptacao)
	if maior_peso > 0.0:
		preferida = "rastrear" if peso_rastreamento >= peso_interceptacao else "interceptar"
	return {
		"temAprendizado":experiencias > 0,
		"estrategiaPreferida":preferida,
		"confianca":snappedf(clampf(maior_peso * 0.18, 0.0, 0.72), 0.01),
		"experiencias":experiencias,
		"experienciasDiretas":diretas,
		"experienciasIndiretas":indiretas,
		"evitarEstrategias":evitar.keys()
	}


## Escolhe uma tática de caça usando força real, personalidade e sinais espaciais.
## Emboscada só é permitida quando a espécie declarou essa capacidade e o habitat é compatível.
static func decidir_estrategia_caca(razao_forca: float, agressividade: float, coragem: float, alvo_isolado: bool, distancia_isolamento: float, pode_emboscar: bool, habitat_compativel: bool, falhas_seguidas: int, perseguicao_segundos: float, quantidade_predadores: int = 1, memoria_cacada: Array = [], especie_presa_id: String = "", ecossistema_id: String = "", bioma: String = "", agora_unix: int = 0) -> Dictionary:
	var razao := maxf(0.0, razao_forca)
	var agressividade_valor := clampf(agressividade, 0.70, 1.30)
	var coragem_valor := clampf(coragem, 0.70, 1.30)
	if falhas_seguidas >= 3 or perseguicao_segundos >= 1800.0 or razao < 0.45:
		return {"estrategia":"desistir","motivo":"O custo e o risco da caça superaram a capacidade do grupo."}
	var aprendizado := avaliar_aprendizado_cacada(memoria_cacada, especie_presa_id, ecossistema_id, bioma, agora_unix)
	if bool(aprendizado.get("temAprendizado", false)):
		var preferida := str(aprendizado.get("estrategiaPreferida", ""))
		if preferida == "interceptar" and quantidade_predadores >= 2 and razao >= 0.65:
			return {"estrategia":"interceptar","motivo":"O grupo aprendeu que a presa escapou pela migração e tenta antecipar sua rota.","confiancaAprendizado":float(aprendizado.get("confianca", 0.0)),"origemAprendizado":"experiencia_direta" if int(aprendizado.get("experienciasDiretas", 0)) > 0 else "herdado"}
		if preferida in ["rastrear", "interceptar"]:
			return {"estrategia":"rastrear","motivo":"O histórico de caça ensinou o grupo a seguir sinais da presa em vez de repetir a perseguição anterior.","confiancaAprendizado":float(aprendizado.get("confianca", 0.0)),"origemAprendizado":"experiencia_direta" if int(aprendizado.get("experienciasDiretas", 0)) > 0 else "herdado"}
	if alvo_isolado and distancia_isolamento >= 45.0 and (agressividade_valor >= 0.90 or razao >= 0.85):
		return {"estrategia":"atacar_isolado","motivo":"Um indivíduo está suficientemente afastado dos seus aliados."}
	if pode_emboscar and habitat_compativel and coragem_valor >= 0.85:
		return {"estrategia":"emboscar","motivo":"A espécie possui capacidade declarada de emboscada neste habitat."}
	if quantidade_predadores >= 3 and razao >= 0.72:
		return {"estrategia":"cercar","motivo":"O número e a força do bando permitem fechar rotas de fuga."}
	return {"estrategia":"perseguir","motivo":"O grupo mantém a perseguição direta da presa declarada."}

## A tradição de caça cooperativa transforma perseguição em cerco quando há bando suficiente.
static func aplicar_tradicao_caca_cooperativa(decisao: Dictionary, tradicoes: Array, quantidade_predadores: int) -> Dictionary:
	var ajustada := decisao.duplicate(true)
	if quantidade_predadores < 3:
		return ajustada
	for tradicao in tradicoes:
		if not (tradicao is Dictionary) or str(tradicao.get("id", "")) != "caca_cooperativa":
			continue
		var forca := clampi(int(tradicao.get("forca", 1)), 1, 5)
		if str(ajustada.get("estrategia", "")) in ["perseguir", "atacar_isolado"]:
			ajustada["estrategia"] = "cercar"
			ajustada["motivo"] = "A tradição de caça cooperativa coordena o bando para fechar rotas de fuga."
			ajustada["bonusCoordenacao"] = snappedf(0.02 * float(forca), 0.01)
		return ajustada
	return ajustada

## Filhotes recebem predisposições de caça de experiências reais recentes do grupo.
## A herança não é repassada novamente: só memoriaCacada, vivida pelo grupo, é fonte.
static func selecionar_aprendizado_herdado(memoria: Array, agora_unix: int) -> Array:
	var selecionadas: Array = []
	var vistos := {}
	for indice in range(memoria.size() - 1, -1, -1):
		var registro = memoria[indice]
		if not (registro is Dictionary):
			continue
		if str(registro.get("origemAprendizado", "")) == "herdado":
			continue
		var horario := int(registro.get("horarioUnix", 0))
		var especie := str(registro.get("especiePresaId", ""))
		var ecossistema := str(registro.get("ecossistemaId", ""))
		var bioma := str(registro.get("bioma", ""))
		var resultado := str(registro.get("resultado", ""))
		if horario <= 0 or horario > agora_unix or agora_unix - horario > 604800:
			continue
		if especie.is_empty() or ecossistema.is_empty() or bioma.is_empty():
			continue
		if resultado not in ["perdeu_rastro", "presa_escapou_de_ecossistema"]:
			continue
		var chave := especie + "|" + ecossistema + "|" + bioma + "|" + str(registro.get("estrategiaAnterior", "")) + "|" + resultado
		if vistos.has(chave):
			continue
		vistos[chave] = true
		var herdado: Dictionary = registro.duplicate(true)
		herdado["origemAprendizado"] = "herdado"
		herdado["herdadoUnix"] = agora_unix
		selecionadas.append(herdado)
		if selecionadas.size() >= 3:
			break
	return selecionadas

## Filhotes herdam sinais defensivos reais recentes ou alertas recebidos pelo grupo.
## Alertas são conhecimento indireto: não são tratados como encontro direto com a ameaça.
static func selecionar_aprendizado_defensivo_herdado(memoria: Array, agora_unix: int) -> Array:
	var selecionadas: Array = []
	var vistos := {}
	for indice in range(memoria.size() - 1, -1, -1):
		var registro = memoria[indice]
		if not (registro is Dictionary) or str(registro.get("origemAprendizado", "")) == "herdado":
			continue
		var horario := int(registro.get("horarioUnix", 0))
		var ecossistema := str(registro.get("ecossistemaId", ""))
		var especie := str(registro.get("especiePredadoraId", ""))
		var perigo := str(registro.get("perigo", ""))
		var alerta_indireto := str(registro.get("tipo", "")) == "alerta_perigo" and perigo in ["predador", "incendio", "devastacao", "invasor"]
		if horario <= 0 or horario > agora_unix or agora_unix - horario > 604800 or ecossistema.is_empty():
			continue
		if especie.is_empty() and not alerta_indireto:
			continue
		var bioma := str(registro.get("bioma", ""))
		var chave := (especie if not especie.is_empty() else "alerta:" + perigo) + "|" + ecossistema + "|" + bioma
		if vistos.has(chave):
			continue
		vistos[chave] = true
		var herdado: Dictionary = registro.duplicate(true)
		herdado["origemAprendizado"] = "herdado"
		herdado["nivelConhecimento"] = "indireto" if alerta_indireto else "vivenciado"
		herdado["herdadoUnix"] = agora_unix
		selecionadas.append(herdado)
		if selecionadas.size() >= 3:
			break
	return selecionadas

## Só adultos vivos transmitem predisposições defensivas; filhotes não repassam lembranças herdadas.
static func combinar_memoria_defensiva_com_heranca(memoria_grupo: Array, individuos: Array, agora_unix: int) -> Array:
	var combinada: Array = []
	var vistos := {}
	for registro in memoria_grupo:
		if not (registro is Dictionary):
			continue
		var horario := int(registro.get("horarioUnix", 0))
		if horario <= 0 or horario > agora_unix or agora_unix - horario > 604800:
			continue
		var chave := str(registro.get("especiePredadoraId", "")) + "|" + str(registro.get("ecossistemaId", "")) + "|" + str(registro.get("bioma", "")) + "|" + str(horario)
		if vistos.has(chave):
			continue
		vistos[chave] = true
		combinada.append(registro.duplicate(true))
	for individuo in individuos:
		if not (individuo is Dictionary) or not bool(individuo.get("vivo", true)) or str(individuo.get("faseVida", "")) != "adulto":
			continue
		for registro in individuo.get("aprendizadoDefensivoHerdado", []):
			if not (registro is Dictionary):
				continue
			var herdado_em := int(registro.get("herdadoUnix", 0))
			if herdado_em <= 0 or herdado_em > agora_unix or agora_unix - herdado_em > 2592000:
				continue
			var chave_herdada := str(registro.get("especiePredadoraId", "")) + "|" + str(registro.get("ecossistemaId", "")) + "|" + str(registro.get("bioma", "")) + "|" + str(registro.get("horarioUnix", 0))
			if vistos.has(chave_herdada):
				continue
			vistos[chave_herdada] = true
			combinada.append(registro.duplicate(true))
	return combinada

## Reúne experiência própria recente e predisposições de indivíduos adultos.
## Duplicatas herdadas são contadas uma única vez para não inflar o aprendizado.
static func combinar_memoria_cacada_com_heranca(memoria_grupo: Array, individuos: Array, agora_unix: int) -> Array:
	var combinada: Array = []
	var vistos := {}
	for registro in memoria_grupo:
		if not (registro is Dictionary):
			continue
		var horario := int(registro.get("horarioUnix", 0))
		if horario <= 0 or horario > agora_unix or agora_unix - horario > 604800:
			continue
		var chave := str(registro.get("especiePresaId", "")) + "|" + str(registro.get("ecossistemaId", "")) + "|" + str(registro.get("bioma", "")) + "|" + str(registro.get("estrategiaAnterior", "")) + "|" + str(registro.get("resultado", "")) + "|" + str(horario)
		if vistos.has(chave):
			continue
		vistos[chave] = true
		combinada.append(registro.duplicate(true))
	for individuo in individuos:
		if not (individuo is Dictionary) or not bool(individuo.get("vivo", true)):
			continue
		if str(individuo.get("faseVida", "")) != "adulto":
			continue
		for registro in individuo.get("aprendizadoHerdado", []):
			if not (registro is Dictionary):
				continue
			var herdado_em := int(registro.get("herdadoUnix", 0))
			if herdado_em <= 0 or herdado_em > agora_unix or agora_unix - herdado_em > 2592000:
				continue
			var chave_herdada := str(registro.get("especiePresaId", "")) + "|" + str(registro.get("ecossistemaId", "")) + "|" + str(registro.get("bioma", "")) + "|" + str(registro.get("estrategiaAnterior", "")) + "|" + str(registro.get("resultado", "")) + "|" + str(registro.get("horarioUnix", 0))
			if vistos.has(chave_herdada):
				continue
			vistos[chave_herdada] = true
			combinada.append(registro.duplicate(true))
	return combinada

## Evita repetir a estratégia que falhou contra a mesma espécie no mesmo ambiente.
static func ajustar_estrategia_com_memoria(estrategia_atual: Dictionary, memoria: Array, especie_presa_id: String, ecossistema_id: String, bioma: String, quantidade_predadores: int, agora_unix: int) -> Dictionary:
	var falhas_recentes := 0
	var ultima_estrategia := ""
	for registro in memoria:
		if not (registro is Dictionary):
			continue
		var horario := int(registro.get("horarioUnix", 0))
		var herdado := str(registro.get("origemAprendizado", "")) == "herdado"
		var referencia_tempo := int(registro.get("herdadoUnix", horario)) if herdado else horario
		var validade := 2592000 if herdado else 604800
		if referencia_tempo <= 0 or referencia_tempo > agora_unix or agora_unix - referencia_tempo > validade:
			continue
		if str(registro.get("especiePresaId", "")) != especie_presa_id or str(registro.get("ecossistemaId", "")) != ecossistema_id or str(registro.get("bioma", "")) != bioma:
			continue
		if str(registro.get("resultado", "")) not in ["perdeu_rastro", "presa_escapou_de_ecossistema"]:
			continue
		falhas_recentes += 1
		ultima_estrategia = str(registro.get("estrategiaAnterior", ""))
	if falhas_recentes == 0:
		return estrategia_atual.duplicate(true)
	var ajustada := estrategia_atual.duplicate(true)
	var estrategia := str(ajustada.get("estrategia", "perseguir"))
	if estrategia == ultima_estrategia or estrategia == "emboscar":
		estrategia = "cercar" if quantidade_predadores >= 3 else "perseguir"
	elif falhas_recentes >= 2 and quantidade_predadores >= 2:
		estrategia = "cercar"
	ajustada["estrategia"] = estrategia
	ajustada["motivo"] = "O bando adaptou a caça após aprender com uma tentativa anterior que falhou."
	ajustada["aprendeuComFalha"] = true
	ajustada["falhasAprendidas"] = falhas_recentes
	return ajustada

## Filhotes recebem uma fração das tendências desenvolvidas pelos adultos.
## Só transmite tendências quando houve experiências recentes registradas pelo grupo.
## Filhotes recebem apenas uma tendência indireta baseada em experiências recentes dos adultos.
## Não herdam ferimentos físicos, raiva ou lembranças pessoais de um jogador específico.
static func selecionar_aprendizado_anatomico_herdado(individuos: Array, agora_unix: int) -> Array:
	var por_parte := {}
	for membro in individuos:
		if not (membro is Dictionary) or not bool(membro.get("vivo", true)) or bool(membro.get("domesticado", false)):
			continue
		var memorias_brutas: Variant = membro.get("aprendizadoAnatomicoIndividual", [])
		if not (memorias_brutas is Array):
			continue
		for memoria in memorias_brutas:
			if not (memoria is Dictionary):
				continue
			var parte := str(memoria.get("parteId", "")).strip_edges()
			var horario := int(memoria.get("ultimaExperienciaUnix", 0))
			if parte.is_empty() or horario <= 0 or horario > agora_unix or agora_unix - horario > 2592000:
				continue
			var atual: Dictionary = por_parte.get(parte, {"parteId":parte,"encontros":0,"ultimaExperienciaUnix":0})
			atual["encontros"] = mini(9, int(atual.get("encontros", 0)) + maxi(1, int(memoria.get("encontros", 1))))
			atual["ultimaExperienciaUnix"] = maxi(int(atual.get("ultimaExperienciaUnix", 0)), horario)
			por_parte[parte] = atual
	var resultado: Array = []
	for parte in por_parte:
		var registro: Dictionary = por_parte[parte]
		resultado.append({
			"parteId":str(registro.get("parteId", "")),
			"encontros":mini(9, int(registro.get("encontros", 1))),
			"ultimaExperienciaUnix":int(registro.get("ultimaExperienciaUnix", 0)),
			"origemAprendizado":"heranca_familiar",
			"confianca":0.35
		})
	resultado.sort_custom(func(a: Dictionary, c: Dictionary) -> bool:
		if int(a.get("encontros", 0)) != int(c.get("encontros", 0)):
			return int(a.get("encontros", 0)) > int(c.get("encontros", 0))
		return int(a.get("ultimaExperienciaUnix", 0)) > int(c.get("ultimaExperienciaUnix", 0))
	)
	return resultado.slice(0, 6)

## Evolui o temperamento com base no resultado real do encontro sobrevivido.
## A raiva imediata é tratada separadamente; uma vitória por pouco não torna a criatura automaticamente mais agressiva.
static func evoluir_personalidade_apos_sobrevivencia(personalidade_base: Dictionary, proporcao_vida: float, quantidade_ferimentos: int, vitorias_anteriores: int) -> Dictionary:
	var resultado := personalidade_base.duplicate(true)
	var prudencia := clampf(float(resultado.get("prudencia", 1.0)), 0.70, 1.50)
	var agressividade := clampf(float(resultado.get("agressividade", 1.0)), 0.70, 1.50)
	var coragem := clampf(float(resultado.get("coragem", 1.0)), 0.70, 1.50)
	var protecao_social := clampf(float(resultado.get("protecaoSocial", 1.0)), 0.70, 1.50)
	var vida := clampf(proporcao_vida, 0.0, 1.0)
	var ferimentos := maxi(0, quantidade_ferimentos)
	if vida <= 0.25:
		prudencia += 0.12
		coragem -= 0.08
		agressividade -= 0.05
	elif vida <= 0.55:
		prudencia += 0.07
		coragem -= 0.03
		agressividade -= 0.02
	elif vida >= 0.80 and ferimentos == 0:
		coragem += 0.04
		agressividade += 0.025
		prudencia -= 0.015
	if ferimentos > 0:
		prudencia += minf(0.06, 0.02 * float(ferimentos))
		protecao_social += 0.015 if ferimentos >= 2 else 0.0
	if vitorias_anteriores >= 2 and vida >= 0.55:
		coragem += 0.015
		agressividade += 0.015
	resultado["prudencia"] = snappedf(clampf(prudencia, 0.70, 1.50), 0.001)
	resultado["agressividade"] = snappedf(clampf(agressividade, 0.70, 1.50), 0.001)
	resultado["coragem"] = snappedf(clampf(coragem, 0.70, 1.50), 0.001)
	resultado["protecaoSocial"] = snappedf(clampf(protecao_social, 0.70, 1.50), 0.001)
	return resultado


## A personalidade de caça evolui por experiências individuais identificadas, sem duplicar eventos.
## Quase morte ou ferimentos elevam prudência; uma vitória limpa fortalece coragem e iniciativa.
static func evoluir_personalidade_caca_individual(base: Dictionary, resultado: String, proporcao_vida: float, quantidade_ferimentos: int, evento_id: String, historico_base: Array = [], horario_unix: int = 0) -> Dictionary:
	var personalidade := base.duplicate(true)
	var historico: Array = historico_base.duplicate(true)
	if evento_id.strip_edges().is_empty() or resultado not in ["sobreviveu_quase_morte", "cacada_quase_falha", "cacada_com_ferimentos", "cacada_limpa"]:
		return {"personalidade":personalidade,"historico":historico,"duplicado":false}
	for evento in historico:
		if evento is Dictionary and str(evento.get("eventoId", "")) == evento_id:
			return {"personalidade":personalidade,"historico":historico,"duplicado":true}
	var prudencia := clampf(float(personalidade.get("prudencia", 1.0)), 0.70, 1.50)
	var agressividade := clampf(float(personalidade.get("agressividade", 1.0)), 0.70, 1.50)
	var coragem := clampf(float(personalidade.get("coragem", 1.0)), 0.70, 1.50)
	var vida := clampf(proporcao_vida, 0.0, 1.0)
	var ferimentos := maxi(0, quantidade_ferimentos)
	if resultado in ["sobreviveu_quase_morte", "cacada_quase_falha"]:
		prudencia += 0.10 if vida <= 0.25 else 0.06
		coragem -= 0.06
		agressividade -= 0.035
		if ferimentos > 0:
			prudencia += minf(0.04, float(ferimentos) * 0.01)
	elif resultado == "cacada_com_ferimentos":
		prudencia += 0.035
		coragem -= 0.02
		agressividade -= 0.015
	elif resultado == "cacada_limpa" and vida >= 0.80 and ferimentos == 0:
		coragem += 0.035
		agressividade += 0.025
		prudencia -= 0.01
	personalidade["prudencia"] = snappedf(clampf(prudencia, 0.70, 1.50), 0.001)
	personalidade["agressividade"] = snappedf(clampf(agressividade, 0.70, 1.50), 0.001)
	personalidade["coragem"] = snappedf(clampf(coragem, 0.70, 1.50), 0.001)
	historico.append({"eventoId":evento_id,"resultado":resultado,"horarioUnix":maxi(0, horario_unix),"proporcaoVida":vida,"ferimentos":ferimentos})
	while historico.size() > 12:
		historico.pop_front()
	return {"personalidade":personalidade,"historico":historico,"duplicado":false}


## Converte temperamento persistido em uma preferência tática individual.
## Prudência alta evita cercos arriscados; coragem e agressividade altas favorecem pressão.
static func ajustar_estrategia_por_personalidade_caca(estrategia_base: String, personalidade: Dictionary, perfil: String, quantidade_aptos: int) -> String:
	var prudencia := clampf(float(personalidade.get("prudencia", 1.0)), 0.70, 1.50)
	var agressividade := clampf(float(personalidade.get("agressividade", 1.0)), 0.70, 1.50)
	var coragem := clampf(float(personalidade.get("coragem", 1.0)), 0.70, 1.50)
	if perfil in ["individual", "solitario"] or quantidade_aptos < 2:
		if prudencia >= 1.18 or coragem <= 0.82:
			return "rastrear"
		return "perseguir" if agressividade >= 1.18 and coragem >= 1.05 else estrategia_base
	if prudencia >= 1.22 or coragem <= 0.80:
		return "rastrear"
	if estrategia_base in ["rastrear", "perseguir"] and agressividade >= 1.20 and coragem >= 1.12:
		return "perseguir"
	if estrategia_base in ["cercar", "interceptar"] and prudencia >= 1.12:
		return "flanquear" if quantidade_aptos >= 2 else "rastrear"
	return estrategia_base


## Traduz temperamento e papel tático em distância, observação e persistência física.
## Não concede habilidades: apenas regula como o indivíduo se posiciona durante a caça.
static func avaliar_postura_caca_individual(personalidade: Dictionary, papel: String, falhas_seguidas: int, quantidade_aptos: int) -> Dictionary:
	var prudencia := clampf(float(personalidade.get("prudencia", 1.0)), 0.70, 1.50)
	var agressividade := clampf(float(personalidade.get("agressividade", 1.0)), 0.70, 1.50)
	var coragem := clampf(float(personalidade.get("coragem", 1.0)), 0.70, 1.50)
	var distancia_base := 54.0
	var deslocamento_lateral := 0.0
	match papel:
		"rastreador":
			distancia_base = 92.0
		"flanqueador":
			distancia_base = 58.0
			deslocamento_lateral = 46.0
		"bloqueador_de_rota":
			distancia_base = 42.0
			deslocamento_lateral = 62.0
		"pressionador", "cacador_solitario":
			distancia_base = 32.0
		"emboscador", "mergulhador":
			distancia_base = 24.0
		"observador_aereo", "tecedor_de_rota":
			distancia_base = 78.0
		"acompanhar_sem_cercar":
			distancia_base = 68.0
	var distancia := clampf(distancia_base + (prudencia - 1.0) * 92.0 - (agressividade - 1.0) * 28.0 - (coragem - 1.0) * 18.0, 18.0, 118.0)
	var observacao := clampf((prudencia - 0.85) * 18.0 + (1.0 - coragem) * 8.0, 0.0, 12.0)
	var persistencia := clampf(1.0 + (coragem - 1.0) * 0.55 + (agressividade - 1.0) * 0.25 - (prudencia - 1.0) * 0.60, 0.65, 1.35)
	var limite_falhas := 2 if persistencia < 0.82 else 3
	var ritmo_aproximacao := clampf(1.0 + (agressividade - 1.0) * 0.25 + (coragem - 1.0) * 0.15 - (prudencia - 1.0) * 0.20, 0.75, 1.20)
	if quantidade_aptos < 2:
		deslocamento_lateral = 0.0
		if papel in ["flanqueador", "bloqueador_de_rota"]:
			distancia = maxf(distancia, 72.0)
	return {
		"distanciaAproximacao":distancia,
		"tempoObservacao":observacao,
		"deslocamentoLateral":deslocamento_lateral,
		"limiteFalhasIndividual":limite_falhas,
		"persistencia":persistencia,
		"ritmoAproximacao":ritmo_aproximacao,
		"deveAbandonar":falhas_seguidas >= limite_falhas
	}


static func herdar_tendencias_temperamentais(personalidade_base: Dictionary, individuos: Array, historico: Array, agora_unix: int) -> Dictionary:
	var recente := false
	for evento in historico:
		if not (evento is Dictionary):
			continue
		var horario := int(evento.get("horarioUnix", 0))
		if horario > 0 and horario <= agora_unix and agora_unix - horario <= 2592000 and str(evento.get("tipo", "")) in ["ameaca", "cooperacao", "conflito"]:
			recente = true
			break
	if not recente:
		return personalidade_base.duplicate(true)
	var atributos := ["prudencia", "protecaoSocial", "agressividade", "coragem", "curiosidade"]
	var somas := {}
	var contagem := 0
	for atributo in atributos:
		somas[atributo] = 0.0
	for individuo in individuos:
		if not (individuo is Dictionary) or not bool(individuo.get("vivo", false)) or str(individuo.get("faseVida", "")) != "adulto":
			continue
		var personalidade: Dictionary = individuo.get("personalidadeIndividual", {})
		for atributo in atributos:
			somas[atributo] = float(somas[atributo]) + clampf(float(personalidade.get(atributo, 1.0)), 0.70, 1.30)
		contagem += 1
	if contagem == 0:
		return personalidade_base.duplicate(true)
	var resultado := personalidade_base.duplicate(true)
	for atributo in atributos:
		var media := float(somas[atributo]) / float(contagem)
		var base := clampf(float(resultado.get(atributo, 1.0)), 0.70, 1.30)
		resultado[atributo] = snappedf(clampf(base * 0.75 + media * 0.25, 0.70, 1.30), 0.001)
	return resultado

## Converte ferimentos realmente observados em uma prioridade defensiva coletiva.
## Não revela ao grupo o golpe usado; apenas ensina quais regiões ficaram vulneráveis.
static func avaliar_memoria_anatomica_defensiva(memoria: Array, ecossistema_id: String, bioma: String, agora_unix: int) -> Dictionary:
	var partes: Array[String] = []
	var encontros := {}
	for registro in memoria:
		if not (registro is Dictionary) or str(registro.get("tipo", "")) != "alerta_perigo" or str(registro.get("perigo", "")) != "invasor":
			continue
		if str(registro.get("ecossistemaId", "")) != ecossistema_id:
			continue
		var bioma_registro := str(registro.get("bioma", ""))
		if not bioma.is_empty() and not bioma_registro.is_empty() and bioma_registro != bioma:
			continue
		var horario := int(registro.get("horarioUnix", 0))
		if horario <= 0 or horario > agora_unix or agora_unix - horario > 604800:
			continue
		var encontro := str(registro.get("encontroId", ""))
		if encontro.is_empty() or encontros.has(encontro):
			continue
		var observadas: Variant = registro.get("partesDanificadasObservadas", [])
		if not (observadas is Array):
			continue
		var adicionou := false
		for parte_var in observadas:
			var parte := str(parte_var).strip_edges()
			if parte.is_empty() or parte.length() > 48:
				continue
			if not partes.has(parte):
				partes.append(parte)
			adicionou = true
		if adicionou:
			encontros[encontro] = true
	if partes.is_empty():
		return {"temAprendizado":false,"partesConhecidas":[],"bonusPrudencia":0.0,"bonusProtecaoSocial":0.0,"postura":"normal"}
	var postura := "protecao_coletiva"
	if partes.has("cauda"):
		postura = "proteger_retaguarda"
	elif partes.has("asa") or partes.has("asa_esquerda") or partes.has("asa_direita"):
		postura = "proteger_membros_superiores"
	elif partes.has("flanco") or partes.has("lateral"):
		postura = "proteger_flancos"
	var intensidade := minf(0.24, float(encontros.size()) * 0.08)
	return {
		"temAprendizado":true,
		"partesConhecidas":partes,
		"quantidadeEncontros":encontros.size(),
		"bonusPrudencia":intensidade,
		"bonusProtecaoSocial":intensidade,
		"postura":postura
	}

## Distribui funções táticas entre adultos vivos durante a defesa do grupo.
static func distribuir_papeis_defensivos(individuos: Array, individuo_protegido_id: String, centro_ameaca: Vector2) -> Array:
	var resultado: Array = []
	var candidatos: Array = []
	var posicao_protegida := Vector2.ZERO
	for individuo in individuos:
		if not (individuo is Dictionary):
			continue
		var copia: Dictionary = individuo.duplicate(true)
		copia.erase("papelDefensivoAtual")
		var dados = copia.get("posicaoMundo", {})
		if str(copia.get("individuoId", "")) == individuo_protegido_id and dados is Dictionary:
			posicao_protegida = Vector2(float(dados.get("x", 0.0)), float(dados.get("y", 0.0)))
		if bool(copia.get("vivo", false)) and str(copia.get("faseVida", "adulto")) != "filhote" and str(copia.get("individuoId", "")) != individuo_protegido_id and dados is Dictionary:
			var pos := Vector2(float(dados.get("x", -1.0)), float(dados.get("y", -1.0)))
			if is_finite(pos.x) and is_finite(pos.y) and pos.x >= 0.0 and pos.y >= 0.0 and pos.x <= 2400.0 and pos.y <= 1600.0:
				candidatos.append({"id":str(copia.get("individuoId", "")), "distancia":pos.distance_to(posicao_protegida), "ameaca":pos.distance_to(centro_ameaca)})
		resultado.append(copia)
	candidatos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.get("distancia", INF)) < float(b.get("distancia", INF)))
	var papeis := {}
	for indice in range(candidatos.size()):
		var id := str(candidatos[indice].get("id", ""))
		if id.is_empty():
			continue
		if indice < 2:
			papeis[id] = "guardiao_dos_vulneraveis"
		elif float(candidatos[indice].get("ameaca", 0.0)) >= float(candidatos[indice].get("distancia", 0.0)):
			papeis[id] = "linha_defensiva"
		else:
			papeis[id] = "retaguarda"
	for indice in range(resultado.size()):
		var membro: Dictionary = resultado[indice]
		var id_membro := str(membro.get("individuoId", ""))
		if id_membro == individuo_protegido_id and bool(membro.get("vivo", false)):
			membro["papelDefensivoAtual"] = "recuo_protegido"
		elif papeis.has(id_membro):
			membro["papelDefensivoAtual"] = papeis[id_membro]
		elif bool(membro.get("vivo", false)):
			membro["papelDefensivoAtual"] = "apoio"
		resultado[indice] = membro
	return resultado


## Converte relatos de ameaça em vigilância coordenada, nunca em ataque automático.
## A formação protege vulneráveis e destaca um observador que reconhece o jogador.
static func avaliar_resposta_alerta_grupo(individuos: Array, individuo_protegido_id: String, centro_ameaca: Vector2, jogador_uid: String, agora_unix: int) -> Dictionary:
	if jogador_uid.strip_edges().is_empty():
		return {"alerta":false,"estado":"normal","podeIniciarCombate":false,"individuos":individuos.duplicate(true)}
	var memoria_valida := false
	var origem_alerta := ""
	for individuo in individuos:
		if not (individuo is Dictionary) or not bool(individuo.get("vivo", false)):
			continue
		var memoria: Array = individuo.get("memoriaAmeacasJogadores", []) if individuo.get("memoriaAmeacasJogadores", []) is Array else []
		for registro in memoria:
			if not (registro is Dictionary) or str(registro.get("uid", "")) != jogador_uid:
				continue
			var expira := int(registro.get("expiraUnix", 0))
			if expira > 0 and agora_unix > expira:
				continue
			memoria_valida = true
			if str(registro.get("origemAprendizado", "")) == "experiencia_direta":
				origem_alerta = "experiencia_direta"
			elif origem_alerta.is_empty():
				origem_alerta = "relato_grupo"
			break
		if memoria_valida and origem_alerta == "experiencia_direta":
			break
	if not memoria_valida:
		return {"alerta":false,"estado":"normal","podeIniciarCombate":false,"individuos":individuos.duplicate(true)}
	var formacao := distribuir_papeis_defensivos(individuos, individuo_protegido_id, centro_ameaca)
	var indice_vigia := -1
	var menor_distancia := INF
	for indice in range(formacao.size()):
		var membro: Dictionary = formacao[indice]
		if not bool(membro.get("vivo", false)) or str(membro.get("faseVida", "adulto")) == "filhote" or str(membro.get("individuoId", "")) == individuo_protegido_id:
			continue
		var posicao: Dictionary = membro.get("posicaoMundo", {}) if membro.get("posicaoMundo", {}) is Dictionary else {}
		var ponto := Vector2(float(posicao.get("x", -1.0)), float(posicao.get("y", -1.0)))
		if ponto.x < 0.0 or ponto.y < 0.0 or ponto.x > 2400.0 or ponto.y > 1600.0:
			continue
		var distancia := ponto.distance_to(centro_ameaca)
		if distancia < menor_distancia:
			menor_distancia = distancia
			indice_vigia = indice
	if indice_vigia >= 0:
		var vigia: Dictionary = formacao[indice_vigia]
		vigia["papelDefensivoAtual"] = "vigia_ameaca_memorizada"
		vigia["jogadorObservadoUid"] = jogador_uid
		vigia["origemAlerta"] = origem_alerta
		formacao[indice_vigia] = vigia
	return {
		"alerta":true,
		"estado":"vigilancia_coordenada",
		"origemAlerta":origem_alerta,
		"vigiaIndividuoId":str(formacao[indice_vigia].get("individuoId", "")) if indice_vigia >= 0 else "",
		"podeIniciarCombate":false,
		"individuos":formacao
	}


static func grupo_deve_continuar_confronto_razao(razao_forca: float, moral_multiplicador: float, coragem_variavel: float) -> bool:
	var moral := clampf(moral_multiplicador, 0.5, 2.0)
	var coragem := clampf(coragem_variavel, 0.0, 0.20)
	var limiar := clampf(0.72 - (moral - 1.0) * 0.20, 0.45, 0.85)
	return razao_forca + coragem >= limiar

static func _atributos_mutacoes(lista: Array) -> Dictionary:
	var resultado := {"ataque":0.0,"defesa":0.0,"agilidade":0.0,"vidaMaxima":0.0,"poderMagico":0.0,"manaMaxima":0.0}
	for mutacao in lista:
		if not (mutacao is Dictionary):
			continue
		var atributo := str(mutacao.get("atributo", ""))
		if resultado.has(atributo):
			resultado[atributo] = float(resultado[atributo]) + 1.0
	return resultado

static func _resultado(estado: String, motivo: String, multiplicador_velocidade: float) -> Dictionary:
	return {"estado":estado,"motivo":motivo,"multiplicadorVelocidade":clampf(multiplicador_velocidade, 0.75, 1.25)}


## Percepção de jogadores: a criatura só reage a sinais que sua espécie consegue perceber.
## A função não inicia combate; ela devolve uma decisão para o controlador autoritativo do mundo.
## Janela curta de reação antes de um ataque autônomo.
## A emboscada tem uma revelação mais rápida; o ataque aberto dá tempo de reação.
static func obter_tempo_preparacao_ataque(estado: String, configuracao: Dictionary = {}) -> float:
	var padrao := 0.75 if estado == "perseguindo" else 0.40 if estado == "emboscando" else 0.0
	var chave := "tempoPreparacaoPerseguicao" if estado == "perseguindo" else "tempoRevelacaoEmboscada"
	return clampf(float(configuracao.get(chave, padrao)), 0.15, 2.5) if padrao > 0.0 else 0.0


## Predicado puro para manter as regras de engajamento testáveis fora da rede.
static func pode_disparar_ataque_autonomo(estado: String, distancia: float, alcance: float, alvo_valido: bool, zona_segura: bool, combate_ativo: bool) -> bool:
	if estado not in ["perseguindo", "emboscando"] or not alvo_valido or zona_segura or combate_ativo:
		return false
	if not is_finite(distancia) or not is_finite(alcance):
		return false
	return distancia >= 0.0 and alcance >= 0.0 and distancia <= alcance


## Avalia lembranças traumáticas diretas. A criatura reconhece o jogador que quase a derrotou
## e recua sem iniciar combate; alertas indiretos do grupo não criam trauma pessoal.
static func avaliar_memoria_traumatica_individual(criatura: Dictionary, uid: String, agora_unix: int) -> Dictionary:
	if uid.strip_edges().is_empty():
		return {"ativa":false}
	var memorias_brutas: Variant = criatura.get("memoriasTraumaExploracao", [])
	if not (memorias_brutas is Array):
		return {"ativa":false}
	var melhor: Dictionary = {}
	for memoria in memorias_brutas:
		if not (memoria is Dictionary) or str(memoria.get("origemAprendizado", "")) != "experiencia_direta":
			continue
		var expiracao := int(memoria.get("expiraUnix", 0))
		var horario := int(memoria.get("horarioUnix", 0))
		if horario <= 0 or horario > agora_unix or expiracao <= agora_unix:
			continue
		var alvos: Variant = memoria.get("jogadoresUids", [])
		if not (alvos is Array) or not alvos.has(uid):
			continue
		if melhor.is_empty() or int(memoria.get("severidade", 0)) > int(melhor.get("severidade", 0)):
			melhor = memoria
	if melhor.is_empty():
		return {"ativa":false}
	return {"ativa":true,"memoria":melhor.duplicate(true),"severidade":clampi(int(melhor.get("severidade", 1)), 1, 3)}


static func avaliar_percepcao_jogador(criatura: Dictionary, jogador: Dictionary, contexto: Dictionary) -> Dictionary:
	if criatura.is_empty() or jogador.is_empty():
		return {"detectou":false,"estado":"vagando","motivo":"alvo_ou_criatura_invalido"}
	if bool(contexto.get("zonaSegura", false)) or bool(contexto.get("jogadorEmCombate", false)) or bool(contexto.get("criaturaEmCombate", false)) or bool(contexto.get("interior", false)):
		return {"detectou":false,"estado":"vagando","podeIniciarCombate":false,"motivo":"combate_bloqueado_pelo_contexto"}
	var ecologia: Dictionary = criatura.get("ecologia", {}) if criatura.get("ecologia", {}) is Dictionary else {}
	var percepcao: Dictionary = ecologia.get("percepcaoJogador", criatura.get("percepcaoJogador", {})) if ecologia.get("percepcaoJogador", criatura.get("percepcaoJogador", {})) is Dictionary else {}
	var distancia := maxf(0.0, float(contexto.get("distancia", INF)))
	var linha_visao := bool(contexto.get("linhaVisao", false))
	var detectou := false
	var sentido := ""
	var alcance_visao := clampf(float(percepcao.get("visao", 110.0)), 0.0, 1200.0)
	var alcance_audicao := clampf(float(percepcao.get("audicao", 0.0)), 0.0, 1200.0)
	var alcance_olfato := clampf(float(percepcao.get("olfato", 0.0)), 0.0, 1200.0)
	if linha_visao and distancia <= alcance_visao:
		detectou = true
		sentido = "visao"
	elif bool(contexto.get("jogadorFazRuido", false)) and distancia <= alcance_audicao:
		detectou = true
		sentido = "audicao"
	elif bool(contexto.get("rastroDetectavel", false)) and distancia <= alcance_olfato:
		detectou = true
		sentido = "olfato"
	if not detectou:
		return {"detectou":false,"estado":"vagando","podeIniciarCombate":false,"motivo":"fora_do_alcance_sensorial"}
	var uid := str(jogador.get("uid", ""))
	var agora_unix := int(contexto.get("agoraUnix", Time.get_unix_time_from_system()))
	var memoria_traumatica := avaliar_memoria_traumatica_individual(criatura, uid, agora_unix)
	if bool(memoria_traumatica.get("ativa", false)):
		return {"detectou":true,"estado":"evitando_ameaca","sentido":sentido,"podeIniciarCombate":false,"traumaDireto":true,"severidadeTrauma":int(memoria_traumatica.get("severidade", 1)),"motivo":"sobrevivencia_dificil_memorizada"}
	var memoria: Array = criatura.get("memoriaAmeacasJogadores", []) if criatura.get("memoriaAmeacasJogadores", []) is Array else []
	var ameaca_conhecida := false
	var ameaca_direta := false
	var ameaca_indireta := false
	var confianca_alerta := 0.0
	for registro in memoria:
		if not (registro is Dictionary) or uid.is_empty() or str(registro.get("uid", "")) != uid:
			continue
		var expira_unix := int(registro.get("expiraUnix", 0))
		if expira_unix > 0 and agora_unix > expira_unix:
			continue
		ameaca_conhecida = true
		if str(registro.get("origemAprendizado", "")) == "relato_grupo":
			ameaca_indireta = true
			confianca_alerta = maxf(confianca_alerta, clampf(float(registro.get("confianca", 0.55)), 0.0, 1.0))
		else:
			ameaca_direta = true
	var raiva := clampf(float(criatura.get("raivaContraJogadores", 0.0)), 0.0, 1.0)
	var expira_raiva := int(criatura.get("raivaExpiraUnix", 0))
	var raiva_ativa := raiva > 0.05 and (expira_raiva <= 0 or agora_unix <= expira_raiva)
	var personalidade: Dictionary = criatura.get("personalidadeIndividual", {}) if criatura.get("personalidadeIndividual", {}) is Dictionary else {}
	var agressividade := clampf(float(personalidade.get("agressividade", ecologia.get("agressividade", 1.0))), 0.0, 1.5)
	var papel := str(percepcao.get("reacao", ecologia.get("reacaoJogador", "neutro"))).to_lower()
	var hostil := (ameaca_direta and raiva_ativa) or (papel == "predador" and agressividade >= 0.85) or (papel == "territorial" and bool(contexto.get("jogadorNoTerritorio", false)) and agressividade >= 0.75)
	if bool(criatura.get("sobreviveuACombateJogadores", false)) and ameaca_direta and raiva_ativa:
		hostil = true
	if not hostil:
		return {"detectou":true,"estado":"observando","sentido":sentido,"ameacaConhecida":ameaca_conhecida,"ameacaConhecidaDiretamente":ameaca_direta,"alertaGrupo":ameaca_indireta and not ameaca_direta,"confiancaAlerta":confianca_alerta,"podeIniciarCombate":false,"motivo":"alerta_indireto_do_grupo" if ameaca_indireta and not ameaca_direta else "criatura_detectou_mas_nao_e_hostil"}
	var caca: Dictionary = ecologia.get("cacaJogadores", {}) if ecologia.get("cacaJogadores", {}) is Dictionary else {}
	var habitats_emboscada: Array = caca.get("habitatsEmboscada", []) if caca.get("habitatsEmboscada", []) is Array else []
	var pode_emboscar := bool(caca.get("emboscada", false)) and habitats_emboscada.has(str(contexto.get("habitat", "")))
	var distancia_engajamento := clampf(float(caca.get("distanciaEngajamento", 34.0)), 12.0, 80.0)
	var telegrapho_concluido := bool(contexto.get("avisoAtaqueConcluido", false))
	var estado := "perseguindo"
	if pode_emboscar and distancia > distancia_engajamento and not telegrapho_concluido:
		estado = "emboscando"
	elif distancia <= distancia_engajamento and telegrapho_concluido:
		estado = "atacando"
	return {
		"detectou":true,
		"estado":estado,
		"sentido":sentido,
		"ameacaConhecida":ameaca_conhecida,
		"estrategia":"emboscada" if estado == "emboscando" else "perseguicao",
		"podeIniciarCombate":estado == "atacando",
		"motivo":"ameaca_memorizada" if ameaca_conhecida else "comportamento_hostil_da_especie"
	}
