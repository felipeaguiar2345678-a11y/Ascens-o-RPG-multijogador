extends RefCounted
## Valida os pontos de interesse planejados antes de qualquer instanciação.
## A validação usa a geografia ativa e o contexto real do mundo; não reposiciona
## silenciosamente estruturas e não altera a ecologia da fauna.
const GEOMETRIA = preload("res://scripts/sistema_geometria_mundo.gd")
const AMBIENTES = preload("res://scripts/sistema_ambientes_mundo.gd")
const MARGEM_SEGURANCA := 8.0
const AMOSTRAS_PERIMETRO := 16
const DISTANCIA_EXTRA_POI := 36.0

static func obter_candidatos() -> Array:
	return [
		# O raio cobre a pegada física máxima de cada construção, não só seu ponto central.
		{"id":"clareira_ocidental_ruinas","nome":"Ruínas da Clareira Ocidental","posicao":Vector2(400.0,900.0),"raio":76.0},
		{"id":"bosque_alto_observatorio","nome":"Observatório do Bosque Alto","posicao":Vector2(700.0,900.0),"raio":74.0},
		{"id":"istmo_marco_antigo","nome":"Marco Antigo do Istmo","posicao":Vector2(968.0,1240.0),"raio":20.0},
		{"id":"aurelia_arredores_fazenda","nome":"Fazenda dos Arredores de Aurélia","posicao":Vector2(1080.0,1460.0),"raio":76.0},
		{"id":"campos_imperiais_ruinas","nome":"Ruínas dos Campos Imperiais","posicao":Vector2(1370.0,1600.0),"raio":80.0},
		# Afastado do corredor fluvial para acomodar o acampamento inteiro em terra seca.
		{"id":"margem_rio_acampamento","nome":"Acampamento da Margem do Rio","posicao":Vector2(1600.0,1200.0),"raio":66.0},
		# A antiga posição (1320,1350) coincide com o traçado do rio e é rejeitada.
		{"id":"vale_ribeirinho_caverna","nome":"Caverna da Encosta Seca","posicao":Vector2(1550.0,1500.0),"raio":68.0}
	]

static func validar_candidato(candidato: Dictionary) -> Dictionary:
	var id := str(candidato.get("id", ""))
	var posicao: Variant = candidato.get("posicao", null)
	var raio := float(candidato.get("raio", 0.0))
	if id.is_empty() or not (posicao is Vector2) or not is_finite(raio) or raio < 6.0 or raio > 80.0:
		return {"ok":false,"id":id,"motivo":"dados_invalidos"}
	var margem := raio + MARGEM_SEGURANCA
	if not GEOMETRIA.dentro_do_limite_circular(posicao, margem):
		return {"ok":false,"id":id,"motivo":"fora_do_limite"}
	if GEOMETRIA.posicao_em_terra_reservada(posicao) or not GEOMETRIA.posicao_na_mini_versao(posicao, margem):
		return {"ok":false,"id":id,"motivo":"fora_da_terra_ativa_ou_sem_recuo_costeiro"}
	var contexto_centro: Dictionary = AMBIENTES.obter_contexto(posicao)
	if contexto_centro.is_empty() or bool(contexto_centro.get("agua", false)) or str(contexto_centro.get("terreno", "")) == "aquatico":
		return {"ok":false,"id":id,"motivo":"centro_em_agua_ou_sem_contexto"}
	for indice in range(AMOSTRAS_PERIMETRO):
		var angulo := TAU * float(indice) / float(AMOSTRAS_PERIMETRO)
		var ponto: Vector2 = posicao + Vector2(cos(angulo), sin(angulo)) * raio
		if not GEOMETRIA.dentro_do_limite_circular(ponto, MARGEM_SEGURANCA):
			return {"ok":false,"id":id,"motivo":"perimetro_fora_do_limite"}
		if GEOMETRIA.posicao_em_terra_reservada(ponto) or not GEOMETRIA.posicao_na_mini_versao(ponto, MARGEM_SEGURANCA):
			return {"ok":false,"id":id,"motivo":"perimetro_fora_da_terra_ativa"}
		var contexto: Dictionary = AMBIENTES.obter_contexto(ponto)
		if contexto.is_empty() or bool(contexto.get("agua", false)) or str(contexto.get("terreno", "")) == "aquatico":
			return {"ok":false,"id":id,"motivo":"perimetro_invade_agua"}
	return {
		"ok":true,
		"id":id,
		"posicao":{"x":posicao.x,"y":posicao.y},
		"raio":raio,
		"ecossistemaId":str(contexto_centro.get("ecossistemaId", "")),
		"bioma":str(contexto_centro.get("bioma", "")),
		"habitat":str(contexto_centro.get("habitat", ""))
	}

static func validar_todos(candidatos: Array = []) -> Dictionary:
	var lista := candidatos if not candidatos.is_empty() else obter_candidatos()
	var aprovados: Array = []
	var rejeitados: Array = []
	for candidato in lista:
		if not (candidato is Dictionary):
			rejeitados.append({"id":"","motivo":"registro_invalido"})
			continue
		var resultado := validar_candidato(candidato)
		if bool(resultado.get("ok", false)):
			var colisao := false
			for anterior in aprovados:
				var a: Vector2 = Vector2(float(resultado.posicao.x), float(resultado.posicao.y))
				var b: Vector2 = Vector2(float(anterior.posicao.x), float(anterior.posicao.y))
				if a.distance_to(b) < float(resultado.raio) + float(anterior.raio) + DISTANCIA_EXTRA_POI:
					colisao = true
					break
			if colisao:
				rejeitados.append({"id":str(resultado.id),"motivo":"sobreposicao_com_outro_ponto_de_interesse"})
			else:
				aprovados.append(resultado)
		else:
			rejeitados.append(resultado)
	return {"ok":rejeitados.is_empty(),"candidatos":lista.size(),"aprovados":aprovados,"rejeitados":rejeitados}
