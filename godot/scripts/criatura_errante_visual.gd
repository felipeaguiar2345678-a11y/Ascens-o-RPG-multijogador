extends Node2D
## Marcador provisório para criaturas persistentes; será substituído pelo sprite gerado.

signal interacao_solicitada(criatura_id: String)

var id_criatura_mundo := ""
var _area_interacao: Area2D

var nome_criatura := "Criatura"
var eh_chefe := false
var eh_lider := false
var esta_morta := false
var mutacoes: Array = []
var comportamento := "vagando"
var identidade_visual: Dictionary = {}
var aura_lider := false
var titulo_lider := ""
var especie_id := "criatura"
var habitat := ""
var bioma := ""
var tipo_corpo := ""
var porte_visual := ""
var ecossistema_id := ""
var estado_anatomico_partes: Dictionary = {}
var _tempo_animacao := 0.0
var _estado_visual_controlado_externamente := false
var _modo_combate_visual := false
var _mostrar_rotulo := true
var _habilitar_interacao := true
var _hash_dados_visuais := 0
var _tem_hash_dados_visuais := false
var _tempo_reacao_anatomica := 0.0
var _duracao_reacao_anatomica := 0.0
var _tipo_reacao_anatomica := "recuo"
var _intensidade_reacao_anatomica := 1.0
var _direcao_reacao_anatomica := 1.0
var _tempo_ataque_autonomo := 0.0
var _duracao_ataque_autonomo := 0.0
var _tipo_ataque_autonomo := "perseguicao"
var _perfil_ataque_autonomo := "bote_quadrupede"
var _parte_preparacao_ataque := ""
var _evento_preparacao_ataque := ""
var _direcao_ataque_autonomo := 1.0
var _eventos_ataque_autonomo: Dictionary = {}
var _tempo_impacto_especial := 0.0
var _duracao_impacto_especial := 0.0
var _parte_impacto_especial := ""
var _animacao_impacto_especial := ""
var _direcao_impacto_especial := 1.0
var _eventos_impacto_especial: Dictionary = {}
var _eventos_quebra_visual: Dictionary = {}
var _tempo_quebra_visual := 0.0
var _duracao_quebra_visual := 0.0
var _direcao_quebra_visual := 1.0
var _estado_voo_visual := "solo"
var _altitude_voo_visual := 0.0
var _ataque_aereo_visual := ""
var _perfil_voo_visual := ""
var _estilo_queda_visual := ""
var _queda_impacto_cenario := false
var _queda_onda_impacto := false
var _alvo_posicao_visual := Vector2.ZERO
var _tem_alvo_posicao_visual := false
var _velocidade_visual := Vector2.ZERO
var _tempo_sem_alvo_visual := 0.0
var _direcao_visual := 0.0
var _impulso_arranque_visual := 0.0
var _forca_frenagem_visual := 0.0
var _inclinacao_curva_visual := 0.0
var _deslizamento_visual := 0.0
var _impacto_solo_visual := 0.0
var _marcas_pisadas_visuais: Array[Dictionary] = []
var _distancia_passo_visual := 0.0
var _indice_pata_passo_visual := 0
var _escala_apresentacao_base := 1.0

## Reutiliza o mesmo desenho do mapa no palco de combate, sem nome ou hitbox.
func configurar_visual_combate(dados: Dictionary, escala: float = 1.7) -> void:
	_modo_combate_visual = true
	_mostrar_rotulo = false
	_habilitar_interacao = false
	_escala_apresentacao_base = clampf(escala, 0.8, 3.0)
	configurar(dados)


## Multiplicador anatômico compartilhado pelo mapa e pelo palco de batalha.
## A escala é visual; não altera atributos, dano, alcance ou tamanho físico autoritativo.
static func obter_multiplicador_porte(dados_porte: Variant) -> float:
	var porte := str(dados_porte).strip_edges().to_lower()
	match porte:
		"minimo", "minúsculo", "minusculo", "micro":
			return 0.52
		"pequeno", "baixo":
			return 0.76
		"medio", "médio", "normal", "":
			return 1.0
		"grande":
			return 1.38
		"enorme":
			return 1.9
		"gigante":
			return 2.65
		"colossal", "titânico", "titanico":
			return 3.65
		_:
			return 1.0


func configurar(dados: Dictionary) -> void:
	_hash_dados_visuais = hash(dados)
	_tem_hash_dados_visuais = true
	nome_criatura = str(dados.get("nome", "Criatura"))
	id_criatura_mundo = str(dados.get("id", "")).strip_edges()
	especie_id = str(dados.get("especieId", dados.get("especie", dados.get("tipo", dados.get("id", "criatura"))))).to_lower()
	habitat = str(dados.get("habitat", "")).to_lower()
	bioma = str(dados.get("bioma", "")).to_lower()
	tipo_corpo = str(dados.get("tipoCorpo", dados.get("categoriaCorpo", ""))).to_lower()
	ecossistema_id = str(dados.get("ecossistemaId", "")).to_lower()
	eh_chefe = bool(dados.get("chefe", false))
	eh_lider = bool(dados.get("lider", false))
	esta_morta = bool(dados.get("morto", false))
	mutacoes = dados.get("mutacoes", []).duplicate(true)
	var anatomia_bruta: Variant = dados.get("estadoAnatomicoPartes", {})
	estado_anatomico_partes = anatomia_bruta.duplicate(true) if anatomia_bruta is Dictionary else {}
	_estado_voo_visual = str(dados.get("estadoVoo", "solo")).to_lower()
	_altitude_voo_visual = clampf(float(dados.get("altitudeCombate", 0.0)), 0.0, 1.0)
	_ataque_aereo_visual = str(dados.get("ataqueAereoPendente", ""))
	_perfil_voo_visual = str(dados.get("perfilVoo", "")).to_lower()
	var queda_bruta: Variant = dados.get("quedaVisual", {})
	var queda_dados: Dictionary = queda_bruta if queda_bruta is Dictionary else {}
	_estilo_queda_visual = str(queda_dados.get("estilo", ""))
	_queda_impacto_cenario = bool(queda_dados.get("impactoCenario", false))
	_queda_onda_impacto = bool(queda_dados.get("ondaImpacto", false))
	if _perfil_voo_visual.is_empty():
		if especie_id.contains("dragao") or especie_id.contains("drake") or especie_id.contains("wyvern") or (tipo_corpo == "dragao_alado" and especie_id.contains("serpente")):
			_perfil_voo_visual = "dragao"
		elif especie_id.contains("planador") or tipo_corpo == "planador":
			_perfil_voo_visual = "planador"
		elif obter_familia_visual() == "ave":
			_perfil_voo_visual = "ave"
		elif str(dados.get("porte", "")).to_lower() in ["colossal", "gigante", "enorme"]:
			_perfil_voo_visual = "colossal"
	comportamento = str(dados.get("comportamento", "vagando"))
	identidade_visual = dados.get("identidadeVisual", {}).duplicate(true)
	porte_visual = str(dados.get("porte", dados.get("tamanho", identidade_visual.get("porte", "")))).to_lower()
	var multiplicador_porte := obter_multiplicador_porte(porte_visual)
	scale = Vector2.ONE * _escala_apresentacao_base * multiplicador_porte
	if is_instance_valid(_area_interacao):
		_area_interacao.scale = Vector2.ONE / maxf(scale.x, 0.01)
	aura_lider = bool(dados.get("auraLider", eh_lider))
	titulo_lider = str(dados.get("titulo", ""))
	queue_redraw()
	_atualizar_nome()

## Atualiza a identidade persistente sem recriar o ator de combate.
## O hash evita trabalho por quadro quando o estado recebido não mudou.
func atualizar_visual_combate(dados: Dictionary) -> bool:
	if not _modo_combate_visual:
		return false
	var novo_hash := hash(dados)
	if _tem_hash_dados_visuais and novo_hash == _hash_dados_visuais:
		return false
	# Atualizar HP/anatomia não pode apagar uma reação local já iniciada por
	# evento autoritativo. O ID continua deduplicado, então a animação não reinicia.
	var queda_ativa := _tempo_quebra_visual > 0.0
	var estilo_queda := _estilo_queda_visual
	var tempo_queda := _tempo_quebra_visual
	var duracao_queda := _duracao_quebra_visual
	var direcao_queda := _direcao_quebra_visual
	configurar(dados)
	if queda_ativa and not esta_morta:
		_estilo_queda_visual = estilo_queda
		_tempo_quebra_visual = tempo_queda
		_duracao_quebra_visual = duracao_queda
		_direcao_quebra_visual = direcao_queda
		queue_redraw()
	return true


## Reação visual local disparada por um evento anatômico autoritativo.
## Não altera vida, física real ou estado persistido da criatura.
func reagir_a_amputacao(parte_id: String, configuracao: Dictionary = {}) -> void:
	var parte := parte_id.to_lower()
	_tipo_reacao_anatomica = str(configuracao.get("tipo", "")).to_lower()
	if _tipo_reacao_anatomica.is_empty():
		if "perna" in parte or "pata" in parte:
			_tipo_reacao_anatomica = "desequilibrio"
		elif "asa" in parte or "wing" in parte:
			_tipo_reacao_anatomica = "cambaleio"
		elif "cauda" in parte or "tail" in parte:
			_tipo_reacao_anatomica = "recuo"
		else:
			_tipo_reacao_anatomica = "impacto"
	_duracao_reacao_anatomica = clampf(float(configuracao.get("duracao", 0.72)), 0.25, 1.5)
	_intensidade_reacao_anatomica = clampf(float(configuracao.get("intensidade", 1.0)), 0.35, 1.6)
	_direcao_reacao_anatomica = -1.0 if float(configuracao.get("direcao", 1.0)) < 0.0 else 1.0
	_tempo_reacao_anatomica = _duracao_reacao_anatomica
	queue_redraw()

## Bote curto recebido por evento confiável do servidor. A animação é local,
## mas só começa quando a autoridade confirma o início do ataque.
## Escolhe uma silhueta de movimento pela anatomia/ecologia da espécie.
## A escolha é determinística e não depende do cliente que recebeu o evento.
func obter_perfil_ataque_autonomo() -> String:
	var especie := especie_id.to_lower()
	if _perfil_contem_termos(especie, ["aranha", "arac", "spider", "escorp", "inseto_saltador"]):
		return "salto_aracnideo"
	# A família anatômica resolvida considera espécie e tipo de corpo juntos.
	# Isso evita que o token genérico "serpente" force uma criatura marinha a investir em terra.
	if obter_familia_visual() == "aquatico":
		return "bote_aquatico"
	if _perfil_contem_termos(especie, ["dragao", "drake", "serpente", "wyvern", "basilisco"]):
		return "investida_reptil"
	if _perfil_contem_termos(especie, ["ave", "fenix", "grif", "harpia", "corvo", "aguia"]):
		return "mergulho_aereo"
	match obter_familia_visual():
		"ave": return "mergulho_aereo"
		"aquatico": return "bote_aquatico"
		"inseto": return "salto_aracnideo"
		"mineral": return "impacto_pesado"
		"reptil": return "investida_reptil"
		_: return "bote_quadrupede"

## Postura telegráfica baseada na parte corporal do ataque especial anunciado pelo servidor.
## Não escolhe nem autoriza ataques: apenas apresenta a preparação já validada.
func definir_ataque_telegrafado(dados: Dictionary) -> bool:
	if dados.is_empty():
		_parte_preparacao_ataque = ""
		_evento_preparacao_ataque = ""
		queue_redraw()
		return true
	var parte := str(dados.get("parteAtaque", dados.get("parteCorporal", ""))).to_lower()
	if parte.is_empty():
		var identificador := ("%s %s" % [str(dados.get("id", "")), str(dados.get("nome", ""))]).to_lower()
		if _perfil_contem_termos(identificador, ["cauda", "tail", "chicotada"]):
			parte = "cauda"
		elif _perfil_contem_termos(identificador, ["chifre", "horn", "cornada"]):
			parte = "chifres"
		elif _perfil_contem_termos(identificador, ["asa", "wing", "mergulho"]):
			parte = "asas"
		elif _perfil_contem_termos(identificador, ["mordida", "bite", "cabeca", "head"]):
			parte = "cabeca"
		elif _perfil_contem_termos(identificador, ["garra", "claw", "pata", "perna"]):
			parte = "patas"
	if parte.is_empty():
		_parte_preparacao_ataque = ""
		_evento_preparacao_ataque = ""
		queue_redraw()
		return false
	var aliases := [parte]
	match parte:
		"cauda": aliases.append_array(["tail"])
		"chifres": aliases.append_array(["chifre", "horn", "horns"])
		"asas": aliases.append_array(["asa", "wing", "wing_left", "wing_right"])
		"cabeca": aliases.append_array(["cabeca", "head", "mandibula"])
		"patas": aliases.append_array(["pata", "perna", "leg", "paw"])
	if _parte_indisponivel(aliases):
		_parte_preparacao_ataque = ""
		_evento_preparacao_ataque = ""
		queue_redraw()
		return false
	var evento := str(dados.get("eventoId", "%s:%s" % [str(dados.get("origemId", especie_id)), str(dados.get("id", parte))]))
	if evento == _evento_preparacao_ataque:
		return true
	_evento_preparacao_ataque = evento
	_parte_preparacao_ataque = parte
	queue_redraw()
	return true

## A queda por ruptura é reproduzida uma vez por evento recebido do estado autoritativo.
func reagir_a_quebra(configuracao: Dictionary) -> bool:
	var evento_id := str(configuracao.get("eventoId", "")).strip_edges()
	if evento_id.is_empty() or _eventos_quebra_visual.has(evento_id) or esta_morta or not _modo_combate_visual:
		return false
	# Usa o instante de criação autoritativo, não a hora de recepção do snapshot.
	# Isso impede que uma reconexão ressuscite quedas que já terminaram.
	var criado_em_unix_ms := int(configuracao.get("criadoEmUnixMs", 0))
	if criado_em_unix_ms <= 0:
		return false
	var duracao_total := clampf(float(configuracao.get("duracao", 2.4)), 1.6, 3.6)
	var decorrido_ms := -1
	# Resolve o autoload em tempo de execução: este script também é carregado
	# isoladamente por testes de cena que não instanciam a árvore principal.
	var rede_multiplayer: Node = null
	# Alguns validadores exercitam o visual isolado, fora da SceneTree.
	# Só resolvemos o autoload quando a criatura realmente pertence à árvore.
	if is_inside_tree():
		rede_multiplayer = get_node_or_null("/root/RedeMultiplayer")
	if is_instance_valid(rede_multiplayer) and rede_multiplayer.has_method("calcular_tempo_decorrido_evento_servidor_ms"):
		decorrido_ms = rede_multiplayer.calcular_tempo_decorrido_evento_servidor_ms(criado_em_unix_ms)
	# Compatibilidade segura enquanto o cliente ainda não recebeu a primeira âncora.
	if decorrido_ms < 0:
		var agora_unix_ms := int(Time.get_unix_time_from_system() * 1000.0)
		decorrido_ms = maxi(0, agora_unix_ms - criado_em_unix_ms)
	var decorrido_s := float(decorrido_ms) / 1000.0
	_eventos_quebra_visual[evento_id] = true
	if _eventos_quebra_visual.size() > 64:
		_eventos_quebra_visual.erase(_eventos_quebra_visual.keys()[0])
	if decorrido_s >= duracao_total:
		return false
	_duracao_quebra_visual = duracao_total
	_tempo_quebra_visual = duracao_total - decorrido_s
	_direcao_quebra_visual = -1.0 if float(configuracao.get("direcao", 1.0)) < 0.0 else 1.0
	_estilo_queda_visual = "debatendo_chao"
	_altitude_voo_visual = 0.0
	queue_redraw()
	return true

## Executa a animação corporal somente após receber o evento de impacto do estado autoritativo.
func executar_ataque_especial(dados: Dictionary) -> bool:
	var evento_id := str(dados.get("eventoId", "")).strip_edges()
	if evento_id.is_empty() or _eventos_impacto_especial.has(evento_id) or esta_morta or not _modo_combate_visual:
		return false
	if bool(dados.get("ataqueAereo", false)):
		_estado_voo_visual = str(dados.get("estadoVooVisual", "mergulhando"))
		_altitude_voo_visual = clampf(float(dados.get("altitudeVisual", 0.25)), 0.0, 1.0)
	var parte := str(dados.get("parteAtaque", dados.get("parteCorporal", ""))).to_lower()
	var animacao := str(dados.get("animacaoId", dados.get("ataqueId", ""))).to_lower()
	match parte:
		"tail": parte = "cauda"
		"head", "mandibula", "maxilar", "mordida", "bite": parte = "cabeca"
		"chifre", "horn", "horns": parte = "chifres"
		"asa", "wing": parte = "asas"
	if parte.is_empty():
		if _perfil_contem_termos(animacao, ["cauda", "tail", "chicotada"]):
			parte = "cauda"
		elif _perfil_contem_termos(animacao, ["mordida", "bite", "cabeca", "head"]):
			parte = "cabeca"
		elif _perfil_contem_termos(animacao, ["investida", "charge", "chifre", "horn"]):
			parte = "chifres"
		elif _perfil_contem_termos(animacao, ["asa", "wing", "mergulho"]):
			parte = "asas"
	var aliases := [parte]
	match parte:
		"cauda", "tail": aliases.append_array(["cauda", "tail"])
		"chifres", "chifre", "horn", "horns": aliases.append_array(["chifre", "horn", "horns"])
		"asas", "asa", "wing": aliases.append_array(["asa", "wing", "wing_left", "wing_right"])
		"cabeca", "head", "mandibula", "mordida", "bite": aliases.append_array(["cabeca", "head", "mandibula", "maxilar", "mordida"])
		"patas", "pata", "perna", "leg", "paw": aliases.append_array(["pata", "perna", "leg", "paw"])
	if not parte.is_empty() and _parte_indisponivel(aliases):
		return false
	_eventos_impacto_especial[evento_id] = true
	if _eventos_impacto_especial.size() > 64:
		_eventos_impacto_especial.erase(_eventos_impacto_especial.keys()[0])
	_parte_impacto_especial = parte
	_animacao_impacto_especial = animacao
	_direcao_impacto_especial = -1.0 if float(dados.get("direcao", 1.0)) < 0.0 else 1.0
	_duracao_impacto_especial = clampf(float(dados.get("duracaoAnimacao", 0.72)), 0.36, 1.25)
	_tempo_impacto_especial = _duracao_impacto_especial
	queue_redraw()
	return true

func executar_ataque_autonomo(tipo: String, evento_id: String, direcao: float = 1.0, duracao: float = 0.42, parte_ataque: String = "", perfil_impacto: String = "", animacao_id: String = "") -> bool:
	var id := evento_id.strip_edges()
	if id.is_empty() or _eventos_ataque_autonomo.has(id) or esta_morta:
		return false
	_eventos_ataque_autonomo[id] = true
	if _eventos_ataque_autonomo.size() > 64:
		_eventos_ataque_autonomo.erase(_eventos_ataque_autonomo.keys()[0])
	_tipo_ataque_autonomo = "emboscada" if tipo == "emboscada" else "perseguicao"
	_perfil_ataque_autonomo = obter_perfil_ataque_autonomo()
	_direcao_ataque_autonomo = -1.0 if direcao < 0.0 else 1.0
	_duracao_ataque_autonomo = clampf(duracao, 0.18, 0.8)
	_tempo_ataque_autonomo = _duracao_ataque_autonomo
	# Abertura de emboscada herda a parte corporal do evento do mapa.
	# Assim a arena continua o mesmo ataque, em vez de inventar um bote genérico.
	var parte := parte_ataque.to_lower()
	var perfil := perfil_impacto.to_lower()
	match parte:
		"tail": parte = "cauda"
		"head", "mandibula", "maxilar", "mordida", "bite": parte = "cabeca"
		"chifre", "horn", "horns": parte = "chifres"
		"asa", "wing": parte = "asas"
	if parte.is_empty():
		if perfil in ["mordida", "bote_mordida", "ataque_mordida"]:
			parte = "cabeca"
		elif perfil in ["golpe_cauda", "chicotada_cauda"]:
			parte = "cauda"
	var aliases_parte := [parte]
	match parte:
		"cauda": aliases_parte.append("tail")
		"cabeca": aliases_parte.append_array(["head", "mandibula", "maxilar"])
		"chifres": aliases_parte.append_array(["chifre", "horn", "horns"])
		"asas": aliases_parte.append_array(["asa", "wing", "wing_left", "wing_right"])
	if not parte.is_empty():
		if _parte_indisponivel(aliases_parte):
			# Não reproduz um ataque cuja parte já está amputada/destruída.
			return false
		_parte_impacto_especial = parte
		_animacao_impacto_especial = animacao_id.to_lower() if not animacao_id.is_empty() else perfil
		_direcao_impacto_especial = _direcao_ataque_autonomo
		_duracao_impacto_especial = _duracao_ataque_autonomo
		_tempo_impacto_especial = _duracao_ataque_autonomo
	queue_redraw()
	return true

func definir_posicao_mundo(posicao: Vector2) -> void:
	if not _tem_alvo_posicao_visual:
		global_position = posicao
		_alvo_posicao_visual = posicao
		_tem_alvo_posicao_visual = true
		return
	_alvo_posicao_visual = posicao
	_tempo_sem_alvo_visual = 0.0


## Atrito e irregularidade são estimados pelo bioma/habitat recebido; não substituem colisão do mundo.
func _obter_perfil_terreno_visual() -> Dictionary:
	var terreno := (bioma + " " + habitat + " " + ecossistema_id).to_lower()
	var atrito := 1.0
	var irregularidade := 0.08
	var maciez := 0.0
	var particulas := "poeira"
	if _perfil_contem_termos(terreno, ["gelo", "glacial", "congelado", "neve_compacta"]):
		atrito = 0.34
		irregularidade = 0.12
		particulas = "neve"
	elif _perfil_contem_termos(terreno, ["chuva", "alagado", "brejo", "pantano", "pântano", "lamac", "lama", "mangue"]):
		atrito = 0.56
		irregularidade = 0.24
		maciez = 0.72
		particulas = "lama"
	elif _perfil_contem_termos(terreno, ["praia", "areia", "duna", "deserto"]):
		atrito = 0.72
		irregularidade = 0.18
		maciez = 0.42
		particulas = "areia"
	elif _perfil_contem_termos(terreno, ["montanha", "rocha", "pedreg", "caverna", "vulcan"]):
		atrito = 0.82
		irregularidade = 0.62
		particulas = "pedra"
	elif _perfil_contem_termos(terreno, ["floresta", "bosque", "selva", "raiz"]):
		atrito = 0.88
		irregularidade = 0.34
	elif _perfil_contem_termos(terreno, ["rio", "lago", "aquatico", "aquático"]):
		atrito = 0.64
		irregularidade = 0.16
		particulas = "agua"
	return {"atrito":atrito, "irregularidade":irregularidade, "maciez":maciez, "particulas":particulas}

## Porte e anatomia determinam a inércia visual: massas grandes arrancam e freiam mais devagar.
func _obter_perfil_inercia_visual() -> Dictionary:
	var porte := porte_visual
	var massa := 1.0
	if eh_chefe or porte in ["colossal", "gigante", "enorme"]:
		massa = 2.8
	elif porte in ["grande", "grande_medio", "adulto_grande"]:
		massa = 1.8
	elif porte in ["medio", "médio"]:
		massa = 1.25
	if obter_familia_visual() == "mineral":
		massa *= 1.25
	if comportamento in ["recuando_ferido", "protegendo_ferimento"]:
		massa *= 1.12
	return {
		"massa":massa,
		"aceleracao":520.0 / massa,
		"frenagem":760.0 / massa,
		"velocidadeMaxima":300.0 / sqrt(massa),
		"tempoResposta":0.16 * sqrt(massa)
	}

func _atualizar_inercia_visual(delta: float) -> void:
	if not _tem_alvo_posicao_visual or _modo_combate_visual or delta <= 0.0:
		return
	var perfil: Dictionary = _obter_perfil_inercia_visual()
	var terreno: Dictionary = _obter_perfil_terreno_visual()
	var massa: float = float(perfil.get("massa", 1.0))
	var atrito: float = float(terreno.get("atrito", 1.0))
	var deslocamento := _alvo_posicao_visual - global_position
	var distancia := deslocamento.length()
	if distancia < 0.35:
		global_position = _alvo_posicao_visual
		_velocidade_visual = _velocidade_visual.move_toward(Vector2.ZERO, float(perfil.get("frenagem", 760.0)) * delta)
		return
	var tempo_resposta: float = float(perfil.get("tempoResposta", 0.16))
	var velocidade_desejada := deslocamento / maxf(tempo_resposta, 0.08)
	var velocidade_maxima: float = float(perfil.get("velocidadeMaxima", 300.0)) * lerpf(0.82, 1.0, atrito)
	if velocidade_desejada.length() > velocidade_maxima:
		velocidade_desejada = velocidade_desejada.normalized() * velocidade_maxima
	var mudando_sentido := _velocidade_visual.length() > 8.0 and velocidade_desejada.length() > 8.0 and _velocidade_visual.normalized().dot(velocidade_desejada.normalized()) < 0.35
	var taxa_base: float = float(perfil.get("frenagem", 760.0)) if mudando_sentido or velocidade_desejada.length() < _velocidade_visual.length() else float(perfil.get("aceleracao", 520.0))
	var taxa: float = taxa_base * lerpf(0.72, 1.0, atrito)
	var velocidade_anterior := _velocidade_visual
	var rotacao_anterior := rotation
	_velocidade_visual = _velocidade_visual.move_toward(velocidade_desejada, taxa * delta)
	var aceleracao_local := ((_velocidade_visual - velocidade_anterior) / delta).rotated(-rotation)
	var aceleracao_maxima: float = maxf(float(perfil.get("aceleracao", 520.0)), 1.0)
	_impulso_arranque_visual = clampf(maxf(0.0, -aceleracao_local.x) / aceleracao_maxima, 0.0, 1.0)
	_forca_frenagem_visual = clampf(maxf(0.0, aceleracao_local.x) / aceleracao_maxima, 0.0, 1.0)
	var passo := _velocidade_visual * delta
	var curva_sinal := 0.0
	var intensidade_curva := 0.0
	if velocidade_anterior.length() > 8.0 and velocidade_desejada.length() > 8.0:
		var direcao_anterior := velocidade_anterior.normalized()
		var direcao_desejada := velocidade_desejada.normalized()
		curva_sinal = signf(direcao_anterior.cross(direcao_desejada))
		intensidade_curva = absf(direcao_anterior.cross(direcao_desejada))
	var fator_derrapagem := (1.0 - atrito) * intensidade_curva * clampf(_velocidade_visual.length() / 150.0, 0.0, 1.0)
	_deslizamento_visual = lerpf(_deslizamento_visual, fator_derrapagem, 1.0 - exp(-delta * 5.0))
	if fator_derrapagem > 0.015:
		passo += _velocidade_visual.rotated(PI * 0.5) * curva_sinal * fator_derrapagem * delta * 0.8
	_impacto_solo_visual = lerpf(_impacto_solo_visual, clampf(_velocidade_visual.length() / 240.0, 0.0, 1.0) * float(terreno.get("maciez", 0.0)), 1.0 - exp(-delta * 4.0))
	if passo.length() >= distancia:
		global_position = _alvo_posicao_visual
		_velocidade_visual = Vector2.ZERO
	else:
		global_position += passo
	if _velocidade_visual.length() > 12.0:
		var direcao_alvo := _velocidade_visual.angle() + PI
		rotation = lerp_angle(rotation, direcao_alvo, 1.0 - exp(-delta * (3.2 / sqrt(massa))))
	var giro_realizado := wrapf(rotation - rotacao_anterior, -PI, PI)
	_inclinacao_curva_visual = clampf(giro_realizado / delta * 0.18, -1.0, 1.0)
	var amortecimento := 1.0 - exp(-delta * (2.4 / sqrt(massa)))
	_impulso_arranque_visual = lerpf(_impulso_arranque_visual, 0.0, amortecimento * 0.28)
	_forca_frenagem_visual = lerpf(_forca_frenagem_visual, 0.0, amortecimento * 0.28)
	_inclinacao_curva_visual = lerpf(_inclinacao_curva_visual, 0.0, amortecimento * 0.18)


func definir_comportamento(novo_comportamento: String) -> void:
	comportamento = novo_comportamento
	_atualizar_nome()

func definir_lider(valor: bool, visual: Dictionary = {}) -> void:
	eh_lider = valor
	if not visual.is_empty():
		identidade_visual = visual.duplicate(true)
	aura_lider = eh_lider and bool(identidade_visual.get("auraAtiva", false))
	_atualizar_nome()
	queue_redraw()

func _ready() -> void:
	if _habilitar_interacao:
		_criar_area_interacao()
		_area_interacao.scale = Vector2.ONE / maxf(scale.x, 0.01)
	if _mostrar_rotulo:
		_atualizar_nome()

func _criar_area_interacao() -> void:
	_area_interacao = Area2D.new()
	_area_interacao.name = "AreaInteracao"
	_area_interacao.input_pickable = true
	var forma := CollisionShape2D.new()
	var circulo := CircleShape2D.new()
	circulo.radius = 26.0
	forma.shape = circulo
	_area_interacao.add_child(forma)
	_area_interacao.input_event.connect(_ao_receber_input_area)
	add_child(_area_interacao)

func definir_interacao_habilitada(habilitada: bool) -> void:
	if is_instance_valid(_area_interacao):
		_area_interacao.input_pickable = habilitada

func _ao_receber_input_area(_viewport: Viewport, evento: InputEvent, _indice_forma: int) -> void:
	var acionado := false
	if evento is InputEventMouseButton:
		acionado = evento.button_index == MOUSE_BUTTON_LEFT and evento.pressed
	elif evento is InputEventScreenTouch:
		acionado = evento.pressed
	if acionado and not id_criatura_mundo.is_empty():
		interacao_solicitada.emit(id_criatura_mundo)
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	_tempo_animacao += delta
	# O proxy 2.5D recebe esses estados da origem autoritativa. Não pode
	# avançar os mesmos temporizadores nem consumir pegadas em paralelo.
	if not _estado_visual_controlado_externamente:
		_atualizar_inercia_visual(delta)
		_atualizar_marcas_pisadas_visuais(delta)
		_tempo_reacao_anatomica = maxf(0.0, _tempo_reacao_anatomica - delta)
		_tempo_ataque_autonomo = maxf(0.0, _tempo_ataque_autonomo - delta)
		_tempo_impacto_especial = maxf(0.0, _tempo_impacto_especial - delta)
		_tempo_quebra_visual = maxf(0.0, _tempo_quebra_visual - delta)
	queue_redraw()


## Ativa quando este desenho é um proxy de uma criatura simulada em outro nó.
## A origem continua sendo a única responsável por temporizadores e pegadas.
func definir_controle_visual_externo(ativo: bool) -> void:
	_estado_visual_controlado_externamente = ativo

## Registra pegadas temporárias em coordenadas do mundo para que permaneçam no chão enquanto a criatura anda.
## Seleciona a marca pelo corpo da espécie; serpentes não deixam pegadas falsas.
static func obter_forma_rastro_visual_dados(dados: Dictionary) -> String:
	var especie := str(dados.get("especieId", dados.get("especie", ""))).to_lower()
	var corpo := str(dados.get("tipoCorpo", dados.get("categoriaCorpo", ""))).to_lower()
	var perfil := especie + " " + corpo
	if _perfil_contem_termos(perfil, ["serp", "cobra", "wyrm"]):
		return "serpente"
	if _perfil_contem_termos(perfil, ["aranha", "arac", "spider", "escorp"]):
		return "aracnideo"
	var familia := obter_familia_visual_dados(dados)
	if familia == "ave":
		return "ave"
	if familia == "reptil" and _perfil_contem_termos(perfil, ["drag", "drake", "wyvern"]):
		return "garra"
	return "pata"


## Ajusta a pegada à anatomia atual. A marca nunca inventa um apoio que foi amputado.
static func obter_detalhes_rastro_visual_dados(dados: Dictionary, lado: String) -> Dictionary:
	var forma := obter_forma_rastro_visual_dados(dados)
	var anatomia_bruta: Variant = dados.get("estadoAnatomicoPartes", dados.get("estado_anatomico_partes", {}))
	var anatomia: Dictionary = anatomia_bruta if anatomia_bruta is Dictionary else {}
	var lado_alvo := lado.to_lower()
	var membros_lado := 0
	var membros_indisponiveis := 0
	var membro_ferido := false
	var garra_ferida := false
	var corpo_serpente_ferido := false
	for chave in anatomia:
		var nome := str(chave).to_lower()
		var bruto: Variant = anatomia[chave]
		var parte: Dictionary = bruto if bruto is Dictionary else {}
		var estado := str(parte.get("estado", "integro")).to_lower()
		var indisponivel := estado in ["destruido", "amputado"]
		var ferido := estado in ["ferido", "comprometido", "danificado", "quebrado"]
		var eh_membro := _perfil_contem_termos(nome, ["perna", "pata", "membro", "garra", "claw"])
		var corresponde_lado := (lado_alvo == "esquerda" and _perfil_contem_termos(nome, ["esquerda", "left"])) or (lado_alvo == "direita" and _perfil_contem_termos(nome, ["direita", "right"]))
		if eh_membro and corresponde_lado:
			membros_lado += 1
			if indisponivel:
				membros_indisponiveis += 1
			elif ferido:
				membro_ferido = true
		if _perfil_contem_termos(nome, ["garra", "claw"]) and (indisponivel or ferido):
			garra_ferida = true
		if forma == "serpente" and _perfil_contem_termos(nome, ["corpo", "escama", "dorso", "cauda", "pele"]) and ferido:
			corpo_serpente_ferido = true
	var resultado := {
		"forma":forma,
		"lado":lado_alvo,
		"peso":0.0,
		"irregularidade":0.0,
		"apoios_ausentes":membros_indisponiveis,
		"apoios_conhecidos":membros_lado,
		"emitir":true
	}
	# Só converte o apoio em arrasto quando todos os membros identificados
	# daquele lado foram perdidos; uma amputação isolada não apaga os demais.
	if membros_lado >= 2 and membros_indisponiveis >= membros_lado:
		resultado["forma"] = "arrasto"
		resultado["irregularidade"] = 0.85
	elif membros_indisponiveis > 0:
		resultado["irregularidade"] = 0.35
	elif membro_ferido:
		resultado["irregularidade"] = 0.45
	if forma == "serpente" and corpo_serpente_ferido:
		resultado["irregularidade"] = maxf(float(resultado["irregularidade"]), 0.7)
	if forma == "garra" and garra_ferida:
		resultado["forma"] = "garra_danificada"
		resultado["irregularidade"] = maxf(float(resultado["irregularidade"]), 0.65)
	resultado["peso"] = float(resultado["irregularidade"])
	return resultado

func _atualizar_marcas_pisadas_visuais(delta: float) -> void:
	for i in range(_marcas_pisadas_visuais.size() - 1, -1, -1):
		_marcas_pisadas_visuais[i]["tempo"] = float(_marcas_pisadas_visuais[i].get("tempo", 0.0)) + delta
		if float(_marcas_pisadas_visuais[i]["tempo"]) > 4.0:
			_marcas_pisadas_visuais.remove_at(i)
	var velocidade: float = _velocidade_visual.length()
	var terreno: Dictionary = _obter_perfil_terreno_visual()
	var particulas := str(terreno.get("particulas", "poeira"))
	if _modo_combate_visual or esta_morta or velocidade < 38.0 or particulas not in ["lama", "neve", "areia", "pedra"]:
		_distancia_passo_visual = 0.0
		return
	var passo_minimo := 24.0 if particulas == "neve" else 29.0
	_distancia_passo_visual += velocidade * delta
	while _distancia_passo_visual >= passo_minimo:
		_distancia_passo_visual -= passo_minimo
		var lado := -1.0 if _indice_pata_passo_visual % 2 == 0 else 1.0
		_indice_pata_passo_visual += 1
		var lado_nome := "esquerda" if lado < 0.0 else "direita"
		var detalhes := obter_detalhes_rastro_visual_dados({
			"especieId":especie_id, "tipoCorpo":tipo_corpo, "habitat":habitat, "bioma":bioma,
			"ecossistemaId":ecossistema_id, "estadoAnatomicoPartes":estado_anatomico_partes
		}, lado_nome)
		var recuo := Vector2(-5.5, lado * 5.0).rotated(rotation)
		_marcas_pisadas_visuais.append({
			"posicao":global_position + recuo,
			"tempo":0.0,
			"lado":lado,
			"peso":clampf(float(_obter_perfil_inercia_visual().get("massa", 1.0)) / 2.8, 0.25, 1.0) + float(detalhes.get("peso", 0.0)),
			"forma":str(detalhes.get("forma", "pata")),
			"irregularidade":float(detalhes.get("irregularidade", 0.0)),
			"apoios_ausentes":int(detalhes.get("apoios_ausentes", 0)),
			"terreno":particulas,
			"direcao":_velocidade_visual.angle() - rotation
		})
		if _marcas_pisadas_visuais.size() > 10:
			_marcas_pisadas_visuais.pop_front()


func _desenhar_marcas_pisadas_visuais() -> void:
	if _marcas_pisadas_visuais.is_empty():
		return
	for indice in range(_marcas_pisadas_visuais.size()):
		var marca: Dictionary = _marcas_pisadas_visuais[indice]
		var idade: float = float(marca.get("tempo", 0.0))
		var intensidade := 1.0 - clampf(idade / 4.0, 0.0, 1.0)
		var peso: float = float(marca.get("peso", 0.5))
		var centro := to_local(marca.get("posicao", global_position))
		var forma := str(marca.get("forma", "pata"))
		var irregularidade := clampf(float(marca.get("irregularidade", 0.0)), 0.0, 1.0)
		var apoios_ausentes := maxi(0, int(marca.get("apoios_ausentes", 0)))
		var material := str(marca.get("terreno", "lama"))
		var cor_marca := Color("#51402f", 0.42)
		if material == "neve":
			cor_marca = Color("#dceaf0", 0.62)
		elif material == "areia":
			cor_marca = Color("#b8945e", 0.42)
		elif material == "pedra":
			cor_marca = Color("#55534e", 0.38)
		var cor := Color(cor_marca, cor_marca.a * intensidade)
		var angulo := float(marca.get("direcao", 0.0))
		if forma == "serpente":
			# Ferimentos no ventre/dorso deixam a trilha quebrada e assimétrica.
			if indice > 0:
				var anterior: Dictionary = _marcas_pisadas_visuais[indice - 1]
				if str(anterior.get("forma", "")) == "serpente":
					var ponto_anterior := to_local(anterior.get("posicao", global_position))
					var largura_rastro := 1.5 + peso * 1.6
					if irregularidade < 0.55 or indice % 2 == 0:
						draw_line(ponto_anterior, centro, cor, largura_rastro, true)
			var ondulacao := sin(float(marca.get("tempo", 0.0)) * 3.0 + float(indice) * 0.65) * (1.4 + peso + irregularidade * 2.2)
			var deslocamento := Vector2(0.0, ondulacao + irregularidade * 1.8)
			draw_line(centro + (Vector2(-3.0, -1.0) + deslocamento).rotated(angulo), centro + (Vector2(3.0, 1.0) + deslocamento).rotated(angulo), cor.lightened(0.12), 1.3 + peso, true)
			continue
		draw_set_transform(centro, angulo, Vector2.ONE)
		if forma == "arrasto":
			# O coto toca o solo: deixa um sulco curto, não uma pegada completa.
			draw_line(Vector2(-3.5, 0.0), Vector2(4.5, 1.2 + irregularidade), cor, 1.6 + peso * 0.45, true)
			draw_circle(Vector2(-2.5, 0.0), 1.0 + peso * 0.25, cor)
		elif forma == "ave":
			# Três dedos compridos e um dedo posterior curto.
			draw_circle(Vector2.ZERO, 1.25 + peso * 0.45, cor)
			for dedo in [-1.0, 0.0, 1.0]:
				draw_line(Vector2(0, 0), Vector2(4.0 + peso, dedo * 2.5), cor, 1.25 + peso * 0.35, true)
			draw_line(Vector2(-0.5, 0), Vector2(-2.7, -2.0), cor, 1.0 + peso * 0.25, true)
		elif forma == "aracnideo":
			# Cada marca representa apenas o lado que tocou o solo neste passo.
			# As quatro pernas desse lado mantêm seus contatos; amputações removem
			# somente os pontos correspondentes, sem apagar as patas do lado oposto.
			var lado_pata := -1.0 if float(marca.get("lado", -1.0)) < 0.0 else 1.0
			for contato in range(4):
				if contato < apoios_ausentes:
					continue
				var frente := -1.0 if contato % 2 == 0 else 1.0
				var profundidade := 2.0 + float(contato / 2) * 2.0 + peso
				draw_circle(Vector2(frente * 1.8, lado_pata * profundidade), 1.0 + peso * 0.35, cor)
		elif forma == "garra" or forma == "garra_danificada":
			# Almofada larga; garras quebradas deixam somente os sulcos preservados.
			draw_set_transform(Vector2(-0.5, 0), 0.0, Vector2(2.2 + peso, 1.7 + peso * 0.5))
			draw_circle(Vector2.ZERO, 1.0, cor)
			draw_set_transform(centro, angulo, Vector2.ONE)
			var garras := [-1.0, 0.0, 1.0]
			if forma == "garra_danificada":
				garras = [-1.0, 1.0] if irregularidade > 0.8 else [0.0, 1.0]
			for garra in garras:
				draw_line(Vector2(0.8, garra * 1.25), Vector2(4.0 + peso, garra * 1.9), cor, 1.0 + peso * 0.3, true)
		else:
			if irregularidade >= 0.3:
				# Apoio doloroso ou incompleto: marca estreita e deslocada.
				draw_set_transform(centro + Vector2(0.8, 0.6).rotated(angulo), angulo, Vector2(1.1 + peso, 0.7 + peso * 0.4))
				draw_circle(Vector2.ZERO, 1.0, cor)
				draw_line(Vector2(-1.5, 0.0), Vector2(1.8, 0.8), cor, 0.8 + irregularidade, true)
			else:
				draw_set_transform(centro, 0.0, Vector2(2.0 + peso * 1.8, 1.2 + peso))
				draw_circle(Vector2.ZERO, 1.0, cor)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _atualizar_nome() -> void:
	if not _mostrar_rotulo:
		return
	var rotulo := get_node_or_null("Nome")
	if rotulo == null:
		rotulo = Label.new()
		rotulo.name = "Nome"
		rotulo.position = Vector2(-65, -42)
		rotulo.add_theme_font_size_override("font_size", 10)
		rotulo.add_theme_color_override("font_color", Color("#f5e6c8"))
		rotulo.add_theme_color_override("font_shadow_color", Color("#17120e"))
		rotulo.add_theme_constant_override("shadow_offset_x", 1)
		rotulo.add_theme_constant_override("shadow_offset_y", 1)
		add_child(rotulo)
	var simbolos := {"vagando":"·","fugindo":"!","buscando_habitat":"⌂","defendendo_territorio":"◆"}
	rotulo.text = nome_criatura + (" †" if esta_morta else (" ★" if eh_chefe else (" ♛" if eh_lider else ""))) + (" ✧" if not mutacoes.is_empty() else "") + (" · " + titulo_lider if eh_lider and not titulo_lider.is_empty() else "") + " " + ("morta" if esta_morta else str(simbolos.get(comportamento, "·")) )

func _draw() -> void:
	_desenhar_marcas_pisadas_visuais()
	var perfil_locomocao := _obter_perfil_locomocao_visual()
	var frequencia_passo := float(perfil_locomocao.get("frequencia", 9.0))
	var intensidade_mancar := float(perfil_locomocao.get("mancar", 0.0))
	var apoio_assimetrico := float(perfil_locomocao.get("apoio", 0.0))
	var oscilacao_passo := sin(_tempo_animacao * frequencia_passo) * intensidade_mancar
	var pulsacao := 1.0 + sin(_tempo_animacao * 2.0) * 0.06
	var paleta_especies := [Color("#777c63"), Color("#668da0"), Color("#9b765e"), Color("#8972a8")]
	var indice_paleta := absi(especie_id.hash()) % paleta_especies.size()
	var cor: Color = Color("#514b49") if esta_morta else paleta_especies[indice_paleta]
	if not esta_morta and identidade_visual.has("corBase"):
		cor = Color(str(identidade_visual.get("corBase", "#777c63")))
	elif not esta_morta and identidade_visual.has("corPrimaria"):
		cor = Color(str(identidade_visual.get("corPrimaria", "#777c63")))
	if not esta_morta and eh_chefe:
		cor = Color("#b64c38")
	if not esta_morta and eh_lider:
		cor = Color(str(identidade_visual.get("corLider", identidade_visual.get("corBase", "#d7b45b"))))
	if not esta_morta and not mutacoes.is_empty():
		cor = Color(str(identidade_visual.get("corMutacao", "#9b65bd")))
	if eh_lider and not esta_morta:
		_desenhar_aura_lider(pulsacao)
	# Silhuetas variam conforme a espécie/ecologia, em vez de usar um círculo genérico.
	var progresso_reacao := 0.0
	if _tempo_reacao_anatomica > 0.0 and _duracao_reacao_anatomica > 0.0:
		progresso_reacao = clampf(_tempo_reacao_anatomica / _duracao_reacao_anatomica, 0.0, 1.0)
	var envelope_reacao := sin(progresso_reacao * PI * 0.5) if progresso_reacao > 0.0 else 0.0
	var deslocamento_reacao := Vector2.ZERO
	var rotacao_reacao := 0.0
	match _tipo_reacao_anatomica:
		"desequilibrio":
			deslocamento_reacao = Vector2(_direcao_reacao_anatomica * envelope_reacao * 4.0, envelope_reacao * 1.8)
			rotacao_reacao = _direcao_reacao_anatomica * envelope_reacao * 0.20
		"cambaleio":
			deslocamento_reacao = Vector2(sin(_tempo_animacao * 24.0) * envelope_reacao * 2.5, envelope_reacao * 1.0)
			rotacao_reacao = sin(_tempo_animacao * 20.0) * envelope_reacao * 0.11
		"recuo":
			deslocamento_reacao = Vector2(-_direcao_reacao_anatomica * envelope_reacao * 5.0, 0.0)
			rotacao_reacao = -_direcao_reacao_anatomica * envelope_reacao * 0.07
		_:
			deslocamento_reacao = Vector2(-_direcao_reacao_anatomica * envelope_reacao * 2.5, envelope_reacao * 1.2)
			rotacao_reacao = -_direcao_reacao_anatomica * envelope_reacao * 0.10
	var progresso_impacto := 0.0
	if _tempo_impacto_especial > 0.0 and _duracao_impacto_especial > 0.0:
		progresso_impacto = 1.0 - clampf(_tempo_impacto_especial / _duracao_impacto_especial, 0.0, 1.0)
	var envelope_impacto := sin(progresso_impacto * PI) if progresso_impacto > 0.0 else 0.0
	var deslocamento_impacto := Vector2.ZERO
	var rotacao_impacto := 0.0
	var escala_impacto := 1.0
	match _parte_impacto_especial:
		"cauda":
			deslocamento_impacto = Vector2(-envelope_impacto * 2.5, 0.0)
			rotacao_impacto = -envelope_impacto * 0.045
		"cabeca":
			deslocamento_impacto = Vector2(envelope_impacto * 6.0, 0.0)
			escala_impacto = 1.0 + envelope_impacto * 0.10
		"asas":
			deslocamento_impacto = Vector2(envelope_impacto * 3.0, envelope_impacto * 4.0)
			rotacao_impacto = envelope_impacto * 0.14
		"chifres", "patas":
			deslocamento_impacto = Vector2(envelope_impacto * 7.0, envelope_impacto * 1.0)
			escala_impacto = 1.0 + envelope_impacto * 0.12
	if _estado_voo_visual == "atordoado":
		match _estilo_queda_visual:
			"queda_lateral":
				# O dragão tomba sobre o flanco; o corpo continua pesado e baixo.
				deslocamento_impacto += Vector2(sin(_tempo_animacao * 5.0) * 1.0, 3.2)
				rotacao_impacto += 0.34 + sin(_tempo_animacao * 4.0) * 0.025
			"pouso_forcado":
				# A ave tenta abrir as asas para frear antes de tocar o solo.
				deslocamento_impacto += Vector2(sin(_tempo_animacao * 11.0) * 1.0, 1.2)
				rotacao_impacto += sin(_tempo_animacao * 8.0) * 0.045
			"planeio_emergencial":
				# O planador mantém o corpo quase horizontal e deriva até perder velocidade.
				deslocamento_impacto += Vector2(sin(_tempo_animacao * 3.2) * 2.0, 1.0)
				rotacao_impacto += sin(_tempo_animacao * 3.0) * 0.025
			"impacto_terreno":
				# A massa colossal afunda no pouso, com tremor lento e curto.
				deslocamento_impacto += Vector2(sin(_tempo_animacao * 8.0) * 0.7, 4.0)
				rotacao_impacto += sin(_tempo_animacao * 6.0) * 0.018
			_:
				deslocamento_impacto += Vector2(sin(_tempo_animacao * 17.0) * 1.5, 2.5)
				rotacao_impacto += sin(_tempo_animacao * 13.0) * 0.08
	var progresso_bote := 0.0
	if _tempo_ataque_autonomo > 0.0 and _duracao_ataque_autonomo > 0.0:
		progresso_bote = 1.0 - clampf(_tempo_ataque_autonomo / _duracao_ataque_autonomo, 0.0, 1.0)
	var envelope_bote := sin(progresso_bote * PI) if progresso_bote > 0.0 else 0.0
	var antecipacao_bote := sin(clampf(progresso_bote / 0.28, 0.0, 1.0) * PI) if progresso_bote < 0.28 else 0.0
	var deslocamento_bote := Vector2.ZERO
	var rotacao_bote := 0.0
	var escala_bote := 1.0
	match _perfil_ataque_autonomo:
		"salto_aracnideo":
			# Aracnídeos comprimem as patas e saltam em arco curto.
			deslocamento_bote = Vector2(_direcao_ataque_autonomo * envelope_bote * 5.0, -antecipacao_bote * 2.0 - envelope_bote * 7.0)
			escala_bote = 1.0 - antecipacao_bote * 0.12 + envelope_bote * 0.08
			rotacao_bote = _direcao_ataque_autonomo * envelope_bote * 0.06
		"investida_reptil":
			# Répteis alongam o corpo e projetam a cabeça para a frente.
			deslocamento_bote = Vector2(_direcao_ataque_autonomo * (antecipacao_bote * -2.0 + envelope_bote * 11.0), envelope_bote * 0.8)
			escala_bote = 1.0 + envelope_bote * 0.16
		"mergulho_aereo":
			# Aves inclinam o corpo e descem em diagonal no mergulho.
			deslocamento_bote = Vector2(_direcao_ataque_autonomo * envelope_bote * 7.0, envelope_bote * 6.0 - antecipacao_bote * 1.5)
			rotacao_bote = _direcao_ataque_autonomo * envelope_bote * 0.22
			escala_bote = 1.0 + envelope_bote * 0.05
		"bote_aquatico":
			# Nadadores ondulam o corpo em vez de saltar verticalmente.
			deslocamento_bote = Vector2(_direcao_ataque_autonomo * envelope_bote * 8.0, sin(progresso_bote * PI * 2.0) * 2.2)
			rotacao_bote = sin(progresso_bote * PI * 2.0) * 0.08
		"impacto_pesado":
			# Constructos/minerais recuam e avançam com massa, sem salto leve.
			deslocamento_bote = Vector2(_direcao_ataque_autonomo * (antecipacao_bote * -2.0 + envelope_bote * 5.0), envelope_bote * 1.5)
			escala_bote = 1.0 + envelope_bote * 0.18
			rotacao_bote = -_direcao_ataque_autonomo * envelope_bote * 0.04
		_:
			# Quadrúpedes abaixam o centro de massa e disparam em linha.
			deslocamento_bote = Vector2(_direcao_ataque_autonomo * (antecipacao_bote * -1.5 + envelope_bote * 8.0), envelope_bote * 1.5)
			escala_bote = 1.0 - antecipacao_bote * 0.08 + envelope_bote * 0.06
	if _tipo_ataque_autonomo == "emboscada":
		deslocamento_bote.x += _direcao_ataque_autonomo * envelope_bote * 2.0
		rotacao_bote -= _direcao_ataque_autonomo * envelope_bote * 0.04
	# O corpo sobe em relação à sombra; a sombra permanece no ponto de contato com a arena.
	var elevacao_voo := _altitude_voo_visual * 34.0
	if _estado_voo_visual == "atordoado":
		elevacao_voo = 0.0
	var opacidade_sombra := 0.30 - _altitude_voo_visual * 0.18
	draw_colored_polygon(PackedVector2Array([Vector2(-8.0 - _altitude_voo_visual * 3.0, 7.0), Vector2(-4.0, 4.0), Vector2(7.0 + _altitude_voo_visual * 3.0, 7.0), Vector2(4.0, 10.0)]), Color(0.02, 0.02, 0.02, opacidade_sombra))
	if _tempo_quebra_visual > 0.0:
		var progresso_debate := 1.0 - _tempo_quebra_visual / maxf(0.1, _duracao_quebra_visual)
		var poeira := clampf(1.0 - progresso_debate / 0.24, 0.0, 1.0)
		for indice_poeira in range(5):
			var angulo_poeira := TAU * float(indice_poeira) / 5.0 + _tempo_animacao * 0.6
			var raio_poeira := 12.0 + sin(_tempo_animacao * 8.0 + float(indice_poeira)) * 2.5
			draw_circle(Vector2(cos(angulo_poeira) * raio_poeira, 5.0 + sin(angulo_poeira) * 2.0), 1.2 + poeira * 1.8, Color("#b8a17a", 0.42 * poeira))
	if _estado_voo_visual == "atordoado" and _queda_onda_impacto:
		var pulso_queda := fposmod(_tempo_animacao * 1.4, 1.0)
		draw_arc(Vector2.ZERO, 12.0 + pulso_queda * 18.0, 0.0, TAU, 32, Color(0.78, 0.66, 0.48, (1.0 - pulso_queda) * 0.42), 1.6)
	if _estado_voo_visual == "atordoado" and _queda_impacto_cenario:
		for lasca in range(5):
			var angulo_lasca := TAU * float(lasca) / 5.0 + 0.35
			var alcance_lasca := 11.0 + sin(_tempo_animacao * 2.0 + float(lasca)) * 1.2
			draw_line(Vector2(cos(angulo_lasca) * 4.0, sin(angulo_lasca) * 2.0 + 5.0), Vector2(cos(angulo_lasca) * alcance_lasca, sin(angulo_lasca) * 5.0 + 5.0), Color("#927b5e", 0.72), 1.2)
	var oscilacao_idle := sin(_tempo_animacao * 3.0) * 0.025
	var progresso_corporal := _obter_progresso_corporal_ataque()
	var impulso_investida := 0.0
	if _tempo_impacto_especial > 0.0 and _perfil_contem_termos(_animacao_impacto_especial, ["investida", "charge", "atropelamento", "impacto_pesado"]):
		impulso_investida = sin(progresso_corporal * PI)
	var deslocamento_investida := Vector2(-_direcao_impacto_especial * impulso_investida * 4.5, impulso_investida * 1.6)
	var rotacao_aerea := 0.0
	if _tempo_impacto_especial > 0.0 and _perfil_contem_termos(_animacao_impacto_especial, ["rasante_aereo", "rasante_ave", "retorno_fogo_aereo", "mergulho_aereo", "mergulho_dragao", "mergulho_planador", "impacto_descendente"]):
		var fase_mergulho := sin(progresso_corporal * PI)
		deslocamento_investida += Vector2(-_direcao_impacto_especial * fase_mergulho * 10.0, fase_mergulho * 8.0)
		rotacao_aerea = _direcao_impacto_especial * fase_mergulho * 0.24
	var escala_compressao := 1.0 + impulso_investida * 0.12
	var rotacao_investida := _direcao_impacto_especial * impulso_investida * 0.035
	var deslocamento_quebra := Vector2.ZERO
	var rotacao_quebra := 0.0
	var escala_x_quebra := 1.0
	var escala_y_quebra := 1.0
	if _tempo_quebra_visual > 0.0 and _duracao_quebra_visual > 0.0:
		var progresso_quebra := 1.0 - _tempo_quebra_visual / _duracao_quebra_visual
		var fase_queda := clampf(progresso_quebra / 0.20, 0.0, 1.0)
		var fase_recuperacao := clampf((progresso_quebra - 0.76) / 0.24, 0.0, 1.0)
		var familia_quebra := obter_familia_visual()
		var massa_quebra := _obter_multiplicador_massa_quebra()
		var intensidade_quebra := 1.0 - fase_recuperacao
		var debate := sin(_tempo_animacao * (15.0 / sqrt(massa_quebra))) * 0.11 * intensidade_quebra
		match familia_quebra:
			"reptil", "aquatico":
				# Répteis tombam sobre o flanco; aquáticos mantêm uma ondulação residual.
				rotacao_quebra = _direcao_quebra_visual * (0.82 * sin(fase_queda * PI * 0.5) * intensidade_quebra + debate * 1.4)
				deslocamento_quebra = Vector2(sin(_tempo_animacao * 13.0 / sqrt(massa_quebra)) * 2.4 * massa_quebra, 4.0 * intensidade_quebra)
			"ave":
				# Aves tentam recuperar sustentação com o tronco e as asas.
				rotacao_quebra = _direcao_quebra_visual * (0.72 * sin(fase_queda * PI * 0.5) * intensidade_quebra + debate)
				deslocamento_quebra = Vector2(sin(_tempo_animacao * 19.0) * 3.0, 4.5 * intensidade_quebra)
			"inseto":
				# Aracnídeos e insetos perdem o apoio e agitam várias pernas.
				rotacao_quebra = _direcao_quebra_visual * (1.05 * sin(fase_queda * PI * 0.5) * intensidade_quebra + debate * 1.8)
				deslocamento_quebra = Vector2(sin(_tempo_animacao * 21.0) * 2.0, 5.0 * intensidade_quebra)
			"mineral":
				# Constructos pesados quase não rolam; o impacto comprime a massa.
				rotacao_quebra = _direcao_quebra_visual * (0.55 * sin(fase_queda * PI * 0.5) * intensidade_quebra)
				deslocamento_quebra = Vector2(sin(_tempo_animacao * 8.0 / sqrt(massa_quebra)) * massa_quebra, 3.0 * intensidade_quebra)
			"gelatinoso":
				# Corpos gelatinosos não tombam como ossos: colapsam e oscilam.
				rotacao_quebra = _direcao_quebra_visual * sin(_tempo_animacao * 9.0) * 0.16 * intensidade_quebra
				escala_x_quebra = 1.0 + 0.18 * intensidade_quebra + sin(_tempo_animacao * 12.0) * 0.035 * intensidade_quebra
				escala_y_quebra = 1.0 - 0.34 * intensidade_quebra
				deslocamento_quebra = Vector2(sin(_tempo_animacao * 11.0) * 3.2, 4.0 * intensidade_quebra)
			"vegetal_fungico":
				# Troncos e fungos vergam, vibram e retornam lentamente ao eixo.
				rotacao_quebra = _direcao_quebra_visual * (0.48 * sin(fase_queda * PI * 0.5) + sin(_tempo_animacao * 7.0) * 0.09) * intensidade_quebra
				deslocamento_quebra = Vector2(sin(_tempo_animacao * 8.0) * 1.8, 3.2 * intensidade_quebra)
			"anfibio":
				# Anfíbios tombam com uma compressão e pequenos impulsos das patas.
				rotacao_quebra = _direcao_quebra_visual * (0.66 * sin(fase_queda * PI * 0.5) * intensidade_quebra + debate)
				deslocamento_quebra = Vector2(sin(_tempo_animacao * 17.0) * 2.8, (4.2 + absf(sin(_tempo_animacao * 13.0)) * 1.4) * intensidade_quebra)
			_:
				# Quadrúpedes perdem primeiro os apoios dianteiros e rolam o ombro.
				rotacao_quebra = _direcao_quebra_visual * (0.92 * sin(fase_queda * PI * 0.5) * intensidade_quebra + debate)
				deslocamento_quebra = Vector2(sin(_tempo_animacao * 16.0 / sqrt(massa_quebra)) * 2.2 * massa_quebra, 4.8 * intensidade_quebra)
		if familia_quebra not in ["gelatinoso"]:
			escala_x_quebra = 1.0 + 0.09 * intensidade_quebra
			escala_y_quebra = 1.0 - (0.24 + 0.025 * minf(massa_quebra - 1.0, 2.0)) * intensidade_quebra
	draw_set_transform(Vector2(0.0, -elevacao_voo + sin(_tempo_animacao * 5.0) * 1.4 + oscilacao_passo * 0.55) + Vector2(apoio_assimetrico * 1.1, absf(oscilacao_passo) * 0.35) + deslocamento_reacao * _intensidade_reacao_anatomica + deslocamento_bote + deslocamento_impacto + deslocamento_investida + deslocamento_quebra, oscilacao_idle + rotacao_reacao * _intensidade_reacao_anatomica + rotacao_bote + rotacao_impacto + rotacao_investida + rotacao_aerea + apoio_assimetrico * 0.035 + oscilacao_passo * 0.008 + rotacao_quebra, Vector2(pulsacao * escala_bote * escala_impacto * escala_compressao * escala_x_quebra * (1.0 + _altitude_voo_visual * 0.10), pulsacao * (2.0 - escala_bote) * escala_impacto * escala_y_quebra))
	_desenhar_silhueta_especie(cor)
	_desenhar_danos_anatomicos()
	if _tempo_quebra_visual > 0.0:
		_desenhar_membros_em_quebra()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if eh_lider and not esta_morta:
		_desenhar_marcas_lider(cor)
	if not esta_morta and not mutacoes.is_empty():
		_desenhar_mutacoes()
	if not esta_morta:
		draw_circle(Vector2(-2, -2), 2.0, Color("#f3d8a0"))
	else:
		draw_line(Vector2(-4, -4), Vector2(4, 4), Color("#d8c5b7"), 2.0)
		draw_line(Vector2(4, -4), Vector2(-4, 4), Color("#d8c5b7"), 2.0)
	if deve_exibir_alerta_perseguicao():
		_desenhar_alerta_perseguicao()


## Reações de membros variam por anatomia; não aplicam patas genéricas a todo monstro.
## A animação é procedural nesta camada visual; os atores 3D receberão rigs próprios na migração completa.
func _desenhar_membros_em_quebra() -> void:
	var agitacao := sin(_tempo_animacao * 18.0)
	var detalhe := Color("#d7c4a2", 0.86)
	match obter_familia_visual():
		"inseto":
			for perna in range(3):
				var y_perna := -2.0 + float(perna) * 3.0
				var tremor := agitacao * (2.0 + float(perna))
				draw_line(Vector2(-3.0, y_perna), Vector2(-10.0 - absf(tremor), y_perna + tremor), detalhe, 1.25)
				draw_line(Vector2(3.0, y_perna), Vector2(10.0 + absf(tremor), y_perna - tremor), detalhe, 1.25)
		"ave":
			for pena in range(3):
				var abertura := float(pena) * 2.5
				draw_line(Vector2(-3.0, -1.0), Vector2(-10.0 - abertura, 2.0 + agitacao * 3.0 - abertura), detalhe, 1.5)
				draw_line(Vector2(3.0, -1.0), Vector2(10.0 + abertura, 2.0 - agitacao * 3.0 - abertura), detalhe, 1.5)
		"reptil", "aquatico":
			var ondulacao := agitacao * 3.5
			draw_line(Vector2(-4.0, 1.0), Vector2(-9.0, 2.0 + ondulacao), detalhe, 2.0)
			draw_line(Vector2(-9.0, 2.0 + ondulacao), Vector2(-14.0, 1.0 - ondulacao), detalhe, 1.6)
			draw_line(Vector2(2.0, 3.0), Vector2(7.0, 5.0 + ondulacao * 0.6), detalhe, 1.3)
			if obter_familia_visual() == "aquatico":
				draw_arc(Vector2(-12.0, 2.0), 5.0 + absf(ondulacao), -0.5, 0.8, 12, Color("#9bd5df", 0.55), 1.0)
		"mineral":
			draw_line(Vector2(-4.0, 2.0), Vector2(-9.0, 5.0), detalhe, 2.0)
			draw_line(Vector2(4.0, 2.0), Vector2(9.0, 5.0), detalhe, 2.0)
		"gelatinoso":
			for pulso in range(3):
				var raio := 5.0 + float(pulso) * 3.2 + absf(agitacao) * 1.8
				draw_arc(Vector2(0.0, 4.0), raio, 0.1, PI - 0.1, 16, Color("#bcebdc", 0.48 - float(pulso) * 0.1), 1.1)
		"vegetal_fungico":
			for esporo in range(4):
				var fase_esporo := _tempo_animacao * 2.2 + float(esporo) * PI * 0.5
				var ponto_esporo := Vector2(cos(fase_esporo) * 11.0, sin(fase_esporo * 0.8) * 5.0 - 4.0)
				draw_circle(ponto_esporo, 1.0 + 0.35 * sin(fase_esporo), Color("#c6d68a", 0.55))
				draw_line(Vector2(0.0, 2.0), Vector2(cos(fase_esporo) * 7.0, 2.0 + sin(fase_esporo) * 4.0), detalhe, 1.2)
		"anfibio":
			for lado in [-1.0, 1.0]:
				var flexao := sin(_tempo_animacao * 16.0 + lado) * 3.0
				draw_line(Vector2(lado * 3.0, 1.0), Vector2(lado * 9.0, 5.0 + flexao), detalhe, 1.8)
				draw_line(Vector2(lado * 9.0, 5.0 + flexao), Vector2(lado * 12.0, 3.0 - flexao * 0.4), detalhe, 1.4)
		_:
			for lado in [-1.0, 1.0]:
				var tremor_lado: float = agitacao * float(lado) * 2.8
				draw_line(Vector2(-3.0 * lado, 1.0), Vector2(-8.0 * lado, 5.0 + tremor_lado), detalhe, 1.7)
				draw_line(Vector2(2.0 * lado, 1.0), Vector2(7.0 * lado, 5.0 - tremor_lado), detalhe, 1.7)


## Porte altera inércia: criaturas enormes rolam mais devagar e comprimem mais o solo.
func _obter_multiplicador_massa_quebra() -> float:
	if eh_chefe or porte_visual in ["colossal", "gigante", "enorme"]:
		return 1.85
	if porte_visual in ["grande", "medio_grande"]:
		return 1.35
	if porte_visual in ["pequeno", "miudo", "minúsculo", "minusculo"]:
		return 0.78
	return 1.0


func deve_exibir_alerta_perseguicao() -> bool:
	return not esta_morta and comportamento == "perseguindo_jogador" and not _modo_combate_visual


## Aviso exclusivo de perseguição aberta. Emboscadas e aproximações furtivas
## nunca chamam esta função; o símbolo permanece pequeno e sem animação chamativa.
func _desenhar_alerta_perseguicao() -> void:
	var fonte := ThemeDB.fallback_font
	if fonte == null:
		return
	var ponto := Vector2(-2.0, -17.0)
	draw_string(fonte, ponto + Vector2(0.7, 0.8), "!", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, Color("#210d0d", 0.72))
	draw_string(fonte, ponto, "!", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, Color("#d94343", 0.92))


func obter_familia_visual() -> String:
	return obter_familia_visual_dados({
		"especieId": especie_id, "tipoCorpo": tipo_corpo, "habitat": habitat, "bioma": bioma, "ecossistemaId": ecossistema_id
	})


static func obter_familia_visual_dados(dados: Dictionary) -> String:
	var especie := str(dados.get("especieId", dados.get("especie", dados.get("nome", "")))).to_lower()
	var corpo := str(dados.get("tipoCorpo", dados.get("categoriaCorpo", ""))).to_lower()
	var ambiente := "%s %s %s" % [
		str(dados.get("habitat", "")).to_lower(),
		str(dados.get("bioma", "")).to_lower(),
		str(dados.get("ecossistemaId", "")).to_lower()
	]
	var perfil := especie + " " + corpo
	# A identidade anatômica explícita tem prioridade sobre pistas do ambiente.
	if _perfil_contem_termos(perfil, ["golem", "pedra", "cristal", "mineral", "constructo"]):
		return "mineral"
	if ("serp" in perfil and _perfil_contem_termos(perfil, ["marinha", "aquatica", "oceanica", "aquatico", "marinho", "agua"])):
		return "aquatico"
	if _perfil_contem_termos(perfil, ["aquatico", "marinho", "peixe", "oceano"]):
		return "aquatico"
	if _perfil_contem_termos(perfil, ["drag", "drake", "wyvern", "rept", "serp"]):
		return "reptil"
	if _perfil_contem_termos(perfil, ["inset", "arac", "aranh", "insect"]):
		return "inseto"
	if _perfil_contem_termos(perfil, ["ave", "voador", "alado", "pena", "planador", "glider"]):
		return "ave"
	if _perfil_contem_termos(perfil, ["slime", "limo", "gelatinoso"]):
		return "gelatinoso"
	if _perfil_contem_termos(perfil, ["fung", "micel", "planta", "vegetal"]):
		return "vegetal_fungico"
	if _perfil_contem_termos(perfil, ["sapo", "anfib", "rã"]):
		return "anfibio"
	# O habitat também usa tokens completos/prefixos: "caverna" nunca equivale a "ave".
	if _perfil_contem_termos(ambiente, ["voador", "alado", "ninho", "aereo"]):
		return "ave"
	if _perfil_contem_termos(ambiente, ["aquatico", "subaquatico", "oceano", "rio"]):
		return "aquatico"
	if _perfil_contem_termos(ambiente, ["fung", "micel", "vegetal"]):
		return "vegetal_fungico"
	return "quadrupede"


static func _perfil_contem_termos(perfil: String, termos: Array) -> bool:
	var normalizado := perfil.to_lower().replace("-", "_").replace(" ", "_").replace("/", "_")
	var tokens := normalizado.split("_", false)
	for token in tokens:
		for termo in termos:
			if token == str(termo) or token.begins_with(str(termo)):
				return true
	return false


func _desenhar_silhueta_especie(cor: Color) -> void:
	var perfil_postura := _obter_perfil_postura_inercial_visual()
	var perfil_terreno := _obter_perfil_terreno_visual()
	var tipo_particula := str(perfil_terreno.get("particulas", "poeira"))
	var intensidade_solo: float = float(perfil_postura.get("impactoSolo", 0.0))
	# Efeitos ficam no chão e acompanham o esforço; são leves e não criam nós por pata.
	if intensidade_solo > 0.08 and _velocidade_visual.length() > 24.0:
		var cor_solo := Color("#8b7959", 0.42)
		if tipo_particula == "lama":
			cor_solo = Color("#59412f", 0.55)
		elif tipo_particula == "neve":
			cor_solo = Color("#d9e8ef", 0.62)
		elif tipo_particula == "agua":
			cor_solo = Color("#8fc9d8", 0.5)
		elif tipo_particula == "areia":
			cor_solo = Color("#c9a66d", 0.48)
		elif tipo_particula == "pedra":
			cor_solo = Color("#8b8b82", 0.45)
		for lado_solo in [-1.0, 1.0]:
			var desloc_solo := Vector2(lado_solo * (5.0 + intensidade_solo * 3.0), 8.0)
			draw_circle(desloc_solo, 1.2 + intensidade_solo * 2.2, cor_solo)
			draw_arc(desloc_solo, 2.0 + intensidade_solo * 2.8, PI, TAU, 8, cor_solo.lightened(0.18), 0.8, true)
	var impulso_arranque: float = float(perfil_postura.get("arranque", 0.0))
	var forca_frenagem: float = float(perfil_postura.get("frenagem", 0.0))
	var inclinacao_curva: float = float(perfil_postura.get("curva", 0.0))
	var derrapagem: float = float(perfil_postura.get("derrapagem", 0.0))
	var irregularidade: float = float(perfil_terreno.get("irregularidade", 0.0))
	# Piso irregular gera oscilação pequena; baixa aderência amplia a inclinação da curva.
	var oscilacao_terreno := sin(_tempo_animacao * (7.0 + irregularidade * 5.0)) * irregularidade * 0.7
	# O tronco inclina discretamente: projeta-se ao arrancar, comprime ao frear e contrabalança curvas.
	draw_set_transform(Vector2(forca_frenagem * 1.2 - impulso_arranque * 1.8 + derrapagem * 1.8, forca_frenagem * 0.5 + oscilacao_terreno), clampf((forca_frenagem - impulso_arranque) * 0.055 + inclinacao_curva * 0.11 + derrapagem * 0.08, -0.18, 0.18), Vector2.ONE)
	var perfil_locomocao: Dictionary = _obter_perfil_locomocao_visual()
	var frequencia_passo: float = float(perfil_locomocao.get("frequencia", 9.0))
	var intensidade_mancar: float = float(perfil_locomocao.get("mancar", 0.0))
	var perfil := especie_id + " " + habitat + " " + bioma
	var familia := obter_familia_visual()
	var escala := 1.35 if eh_chefe else (1.12 if eh_lider else 1.0)
	var contorno := Color("#171817", 0.9)
	var corpo := 10.0 * escala
	var fase_especial := _obter_progresso_impacto_especial()
	var pulso_especial := sin(fase_especial * PI) if _tempo_impacto_especial > 0.0 else 0.0
	var animacao_mordida := _parte_impacto_especial in ["cabeca", "head", "mandibula"] or _perfil_contem_termos(_animacao_impacto_especial, ["mordida", "bite"])
	var animacao_investida := _perfil_contem_termos(_animacao_impacto_especial, ["investida", "charge", "atropelamento", "impacto_pesado"])
	# Cauda e membros ajudam a distinguir famílias sem depender de nomes específicos.
	if familia == "reptil":
		# Dragões e wyverns articulam asas independentemente da cauda e da cabeça.
		if _perfil_voo_visual in ["dragao", "wyvern"] or especie_id.to_lower().contains("dragao") or especie_id.to_lower().contains("wyvern"):
			var batida_asa := sin(_tempo_animacao * 7.2) * (5.0 + _altitude_voo_visual * 5.0) if _estado_voo_visual in ["decolando", "fora_da_arena", "retornando", "mergulhando"] else 0.0
			for lado in [-1.0, 1.0]:
				var asa_alias := ["asa_esquerda", "wing_left"] if lado < 0.0 else ["asa_direita", "wing_right"]
				if _parte_indisponivel(asa_alias):
					draw_line(Vector2(lado * 3.0, -1.0), Vector2(lado * 9.0, -4.0), Color("#8f5147"), 2.4)
					continue
				var ponta_asa := Vector2(lado * (17.0 + absf(batida_asa) * 0.35), -12.0 - batida_asa)
				var membrana := PackedVector2Array([Vector2(lado * 2.0, -2.0), Vector2(lado * 7.0, -8.0), ponta_asa, Vector2(lado * 11.0, 2.0), Vector2(lado * 4.0, 4.0)])
				draw_colored_polygon(membrana, cor.darkened(0.32))
				draw_line(Vector2(lado * 3.0, -1.0), ponta_asa, contorno, 1.8)
				draw_line(Vector2(lado * 7.0, -5.0), Vector2(lado * 11.0, 2.0), contorno, 1.1)
		var impulso_cauda := obter_impulso_cauda_visual()
		if _parte_preparacao_ataque == "cauda" and not _parte_indisponivel(["cauda", "tail"]):
			impulso_cauda -= 3.0
		if not _parte_indisponivel(["cauda", "tail"]):
			# A cauda é desenhada em dois segmentos articulados; a ponta acompanha o impulso.
			var base_cauda := Vector2(5, 4)
			var fase_cauda := _obter_progresso_impacto_especial()
			var varredura_cauda := 0.0
			if _tempo_impacto_especial > 0.0 and _parte_impacto_especial in ["cauda", "tail"]:
				varredura_cauda = sin(fase_cauda * PI * 1.35) * 7.5 * _multiplicador_parte_visual(["cauda", "tail"]) * _direcao_impacto_especial
			var junta_cauda := Vector2(12 + varredura_cauda * 0.38, 5 + impulso_cauda * 0.35)
			var ponta_cauda := Vector2(19 + varredura_cauda, 2 + impulso_cauda)
			draw_line(base_cauda, junta_cauda, contorno, 5.0)
			draw_line(base_cauda, junta_cauda, cor.darkened(0.12), 3.2)
			draw_line(junta_cauda, ponta_cauda, contorno, 3.8)
			draw_line(junta_cauda, ponta_cauda, cor.darkened(0.08), 2.2)
		else:
			# O coto permanece visível, mas nunca recebe a animação da cauda perdida.
			draw_line(Vector2(5, 3), Vector2(10, 5), Color("#5a2928"), 3.0)
			draw_line(Vector2(5, 3), Vector2(10, 5), Color("#c36b5d"), 1.2)
		var extensao_pescoco := 0.0
		if _tempo_ataque_autonomo > 0.0 and _perfil_ataque_autonomo == "investida_reptil":
			extensao_pescoco = sin(_obter_progresso_articulacao_ataque() * PI) * 3.0
		elif animacao_mordida and _tempo_impacto_especial > 0.0:
			extensao_pescoco = _obter_curva_corporal_ataque(fase_especial) * 8.0 * _multiplicador_parte_visual(["cabeca", "mandibula", "maxilar"])
		elif _parte_preparacao_ataque == "cabeca":
			extensao_pescoco = 4.0
		var recuo_mordida := _direcao_impacto_especial * extensao_pescoco
		draw_line(Vector2(-2, -2), Vector2(-8 - extensao_pescoco, -5), contorno, 5.0)
		draw_line(Vector2(-2, -2), Vector2(-8 - extensao_pescoco, -5), cor.darkened(0.12), 3.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-7 - extensao_pescoco, -4), Vector2(-13 - extensao_pescoco, -12), Vector2(-2, -9)]), cor.darkened(0.2))
		draw_colored_polygon(PackedVector2Array([Vector2(7, -4), Vector2(13, -12), Vector2(2, -9)]), cor.darkened(0.2))
		if animacao_mordida and _tempo_impacto_especial > 0.0:
			var ponta_focinho := Vector2(-14 - extensao_pescoco, -10 + pulso_especial * 2.5)
			draw_line(ponta_focinho, ponta_focinho + Vector2(-4, 2.0 + pulso_especial * 3.0), contorno, 2.0)
			draw_line(ponta_focinho + Vector2(-1, 1), ponta_focinho + Vector2(-4, 2.0 + pulso_especial * 3.0), Color("#d8b5a2"), 1.0)
	elif familia == "inseto":
		var fase_patas := _obter_progresso_corporal_ataque()
		var salto_aracnideo := _perfil_ataque_autonomo == "salto_aracnideo" and _tempo_ataque_autonomo > 0.0
		var curva_salto := _obter_curva_corporal_ataque(fase_patas) if salto_aracnideo else 0.0
		var patas_esquerda := _contar_patas_inseto_ativas("esquerda")
		var patas_direita := _contar_patas_inseto_ativas("direita")
		var deslocamento_corpo_aranha := Vector2(float(patas_direita - patas_esquerda) * 1.0, absf(float(patas_direita - patas_esquerda)) * 0.45)
		for lado in [-1.0, 1.0]:
			var lado_nome := "esquerda" if lado < 0.0 else "direita"
			# Só os membros do lado oposto compensam a perda; os membros lesionados não ganham impulso artificial.
			var deficit_oposto := 3 - (patas_direita if lado < 0.0 else patas_esquerda)
			var compensacao_apoio := float(maxi(0, deficit_oposto)) * (0.8 if lado > 0.0 else -0.8)
			for i in range(3):
				var indice_perna := i + 1
				var aliases_perna := [
					"pata_%d_%s" % [indice_perna, lado_nome],
					"perna_%d_%s" % [indice_perna, lado_nome],
					"pata_%s_%d" % [lado_nome, indice_perna],
					"perna_%s_%d" % [lado_nome, indice_perna]
				]
				if _parte_indisponivel(aliases_perna):
					continue
				# O trio alterna apoio; as patas preservadas compensam a carga extra.
				var fase_perna := fase_patas * TAU + float(i) * 1.35 + (PI if lado < 0.0 else 0.0)
				var recolhimento := sin(fase_perna) * (3.4 if _tempo_ataque_autonomo > 0.0 else 1.2)
				var impulso_salto := curva_salto * (1.8 + float(i) * 1.15)
				var raiz := Vector2(lado * 4, -3.0 + float(i) * 4.0) + deslocamento_corpo_aranha
				var joelho := Vector2(lado * (7.0 + float(i) * 1.2) + compensacao_apoio, raiz.y + 2.5 + recolhimento * 0.45 - impulso_salto * 0.35)
				var ponta := Vector2(lado * (10.0 + float(i)) + recolhimento + impulso_salto + compensacao_apoio * 1.8, raiz.y + 5.0 - recolhimento - impulso_salto * 0.55)
				draw_line(raiz, joelho, contorno, 3.0)
				draw_line(raiz, joelho, cor.lightened(0.18), 1.5)
				draw_line(joelho, ponta, contorno, 2.6)
				draw_line(joelho, ponta, cor.lightened(0.22), 1.25)
				draw_circle(joelho, 1.1, cor.darkened(0.2))
		# Quelíceras avançam no bote; não dependem de patas e continuam legíveis em miniatura.
		var quelicera := sin(fase_patas * PI) * 2.2 if _tempo_ataque_autonomo > 0.0 else 0.0
		draw_line(Vector2(-3, -5) + deslocamento_corpo_aranha, Vector2(-5 - quelicera, -9) + deslocamento_corpo_aranha, contorno, 2.0)
		draw_line(Vector2(3, -5) + deslocamento_corpo_aranha, Vector2(5 + quelicera, -9) + deslocamento_corpo_aranha, contorno, 2.0)
		draw_circle(deslocamento_corpo_aranha, corpo * 0.72, contorno)
		draw_circle(deslocamento_corpo_aranha, corpo * 0.58, cor)
	elif familia == "ave":
		var abertura_asa := 0.0
		if _estado_voo_visual in ["decolando", "fora_da_arena", "retornando", "mergulhando"]:
			var ritmo_asa := 10.5 if _perfil_voo_visual == "ave" else (3.8 if _perfil_voo_visual == "planador" else 7.0)
			abertura_asa = sin(_tempo_animacao * ritmo_asa) * (0.22 if _perfil_voo_visual == "planador" else 0.42)
		elif _estado_voo_visual == "atordoado" and _estilo_queda_visual == "pouso_forcado":
			abertura_asa = 0.58 + sin(_tempo_animacao * 8.0) * 0.08
		elif _estado_voo_visual == "atordoado" and _estilo_queda_visual == "planeio_emergencial":
			abertura_asa = 0.30 + sin(_tempo_animacao * 2.6) * 0.04
		if _tempo_ataque_autonomo > 0.0 and _perfil_ataque_autonomo == "mergulho_aereo":
			var progresso_asa := _obter_progresso_corporal_ataque()
			abertura_asa += sin(progresso_asa * PI) * 0.38
		elif _parte_preparacao_ataque == "asas":
			abertura_asa = maxf(abertura_asa, 0.42)
		if not _parte_indisponivel(["asa_esquerda", "wing_left"]):
			var asa_esquerda := PackedVector2Array([Vector2(-4, -2), Vector2(-15, -9 - abertura_asa * 9.0), Vector2(-12, 1 + abertura_asa * 2.0), Vector2(-5, 5)])
			draw_colored_polygon(asa_esquerda, cor.darkened(0.2))
		else:
			draw_line(Vector2(-5, -2), Vector2(-10, 1), Color("#8f5147"), 2.4)
		if not _parte_indisponivel(["asa_direita", "wing_right"]):
			var asa_direita := PackedVector2Array([Vector2(4, -2), Vector2(15, -9 - abertura_asa * 9.0), Vector2(12, 1 + abertura_asa * 2.0), Vector2(5, 5)])
			draw_colored_polygon(asa_direita, cor.darkened(0.2))
		else:
			draw_line(Vector2(5, -2), Vector2(10, 1), Color("#8f5147"), 2.4)
		draw_colored_polygon(PackedVector2Array([Vector2(-5, 4), Vector2(0, 12), Vector2(5, 4)]), contorno)
		# Pernas de aves reagem separadamente: a lesionada fica recolhida e não sustenta o pouso.
		var perna_ave_esquerda_indisponivel := _parte_indisponivel(["perna_esquerda", "pata_esquerda", "perna_left", "leg_left"])
		var perna_ave_direita_indisponivel := _parte_indisponivel(["perna_direita", "pata_direita", "perna_right", "leg_right"])
		var ritmo_pouso_ave: float = _tempo_animacao * (frequencia_passo * 0.72)
		for lado_ave in [-1.0, 1.0]:
			var perna_perdida := perna_ave_esquerda_indisponivel if lado_ave < 0.0 else perna_ave_direita_indisponivel
			var oscilacao_perna: float = sin(ritmo_pouso_ave + (PI if lado_ave < 0.0 else 0.0)) * (1.8 - intensidade_mancar)
			var raiz_perna := Vector2(lado_ave * 3.2, 5.0)
			var junta_perna := Vector2(lado_ave * 4.0 + oscilacao_perna, 9.0 + (2.2 if perna_perdida else 0.0))
			var ponta_perna := junta_perna + Vector2(lado_ave * (2.0 if perna_perdida else 3.0), 3.0 if not perna_perdida else 0.8)
			draw_line(raiz_perna, junta_perna, contorno, 2.2)
			draw_line(raiz_perna, junta_perna, Color("#a87950"), 1.1)
			if perna_perdida:
				draw_line(junta_perna, ponta_perna, Color("#8f5147"), 1.6)
			else:
				draw_line(junta_perna, ponta_perna, contorno, 1.8)
				draw_line(ponta_perna, ponta_perna + Vector2(lado_ave * 2.0, 0.8), contorno, 1.2)
		draw_circle(Vector2.ZERO, corpo * 0.72, contorno)
		draw_circle(Vector2.ZERO, corpo * 0.58, cor)
	elif familia == "aquatico":
		draw_colored_polygon(PackedVector2Array([Vector2(6, -3), Vector2(15, -9), Vector2(14, 0), Vector2(15, 9), Vector2(6, 3)]), contorno)
		draw_colored_polygon(PackedVector2Array([Vector2(6, -2), Vector2(13, -7), Vector2(12, 0), Vector2(13, 7), Vector2(6, 2)]), cor.darkened(0.18))
		draw_colored_polygon(PackedVector2Array([Vector2(-2, -6), Vector2(5, -12), Vector2(5, -4)]), cor.lightened(0.2))
		draw_circle(Vector2.ZERO, corpo * 0.78, contorno)
		draw_circle(Vector2.ZERO, corpo * 0.64, cor)
	elif familia == "gelatinoso":
		# Criaturas gelatinosas: massa translúcida, base ondulada e núcleo interno.
		var gel := Color(cor, 0.72)
		draw_colored_polygon(PackedVector2Array([Vector2(-12, 5), Vector2(-11, -3), Vector2(-6, -9), Vector2(2, -11), Vector2(10, -5), Vector2(12, 5), Vector2(7, 9), Vector2(-8, 9)]), contorno)
		draw_colored_polygon(PackedVector2Array([Vector2(-10, 4), Vector2(-9, -3), Vector2(-5, -7), Vector2(2, -9), Vector2(8, -4), Vector2(10, 4), Vector2(6, 7), Vector2(-7, 7)]), gel)
		draw_circle(Vector2(1, 0), 3.2 * escala, cor.lightened(0.45))
		draw_arc(Vector2(-3, -2), 4.0, PI, TAU, 16, Color.WHITE, 1.2, true)
	elif familia == "vegetal_fungico":
		# Espécies vegetais e fúngicas têm caule e copa, sem anatomia quadrúpede.
		draw_line(Vector2(0, 7), Vector2(0, -5), contorno, 5.0)
		draw_line(Vector2(0, 7), Vector2(0, -5), cor.darkened(0.12), 3.0)
		for i in range(3):
			var lado_folha := -1.0 if i % 2 == 0 else 1.0
			var y_folha := -2.0 - float(i) * 3.0
			draw_colored_polygon(PackedVector2Array([Vector2(0, y_folha), Vector2(lado_folha * 12, y_folha - 7), Vector2(lado_folha * 9, y_folha + 2)]), cor.lightened(0.16))
		if "fung" in perfil or "micel" in perfil:
			draw_colored_polygon(PackedVector2Array([Vector2(-11, -6), Vector2(-7, -12), Vector2(7, -12), Vector2(11, -6), Vector2(8, -3), Vector2(-8, -3)]), contorno)
			draw_colored_polygon(PackedVector2Array([Vector2(-9, -7), Vector2(-6, -10), Vector2(6, -10), Vector2(9, -7)]), cor.lightened(0.3))
	elif familia == "mineral":
		# Elementais minerais: placas angulares e fragmentos flutuantes.
		draw_colored_polygon(PackedVector2Array([Vector2(-10, -7), Vector2(-4, -12), Vector2(7, -9), Vector2(11, -2), Vector2(8, 8), Vector2(-7, 9), Vector2(-12, 1)]), contorno)
		draw_colored_polygon(PackedVector2Array([Vector2(-8, -6), Vector2(-3, -10), Vector2(6, -7), Vector2(9, -1), Vector2(6, 6), Vector2(-6, 7), Vector2(-9, 1)]), cor)
		draw_colored_polygon(PackedVector2Array([Vector2(-3, -6), Vector2(1, -13), Vector2(5, -6)]), cor.lightened(0.5))
		draw_colored_polygon(PackedVector2Array([Vector2(7, -2), Vector2(13, -8), Vector2(12, 1)]), cor.lightened(0.28))
	elif familia == "anfibio":
		# Anfíbios: corpo baixo, patas traseiras abertas e olhos altos.
		for lado in [-1.0, 1.0]:
			draw_colored_polygon(PackedVector2Array([Vector2(lado * 4, 2), Vector2(lado * 13, 4), Vector2(lado * 11, 10), Vector2(lado * 3, 7)]), cor.darkened(0.12))
		draw_colored_polygon(PackedVector2Array([Vector2(-11, -1), Vector2(-7, -7), Vector2(7, -7), Vector2(11, -1), Vector2(8, 6), Vector2(-8, 6)]), contorno)
		draw_colored_polygon(PackedVector2Array([Vector2(-9, -1), Vector2(-6, -5), Vector2(6, -5), Vector2(9, -1), Vector2(6, 4), Vector2(-6, 4)]), cor)
		draw_circle(Vector2(-5, -7), 3.0, cor.lightened(0.25))
		draw_circle(Vector2(5, -7), 3.0, cor.lightened(0.25))
	else:
		# Quadrúpedes redistribuem o peso quando perdem um membro; cada pata é independente.
		var fase_arrancada := _obter_progresso_corporal_ataque()
		var desvio_apoio := _obter_desvio_apoio_quadrupede()
		var compressao_tronco := absf(desvio_apoio) * 0.65 + forca_frenagem * 1.25 + impulso_arranque * 0.45
		for lado in [-1.0, 1.0]:
			var lado_nome: String = "esquerda" if lado < 0.0 else "direita"
			var passo_idle: float = sin(_tempo_animacao * frequencia_passo + lado * PI + (0.35 if lado_nome == str(perfil_locomocao.get("ladoFerido", "")) else 0.0)) * (2.0 - intensidade_mancar * 0.55)
			var passo_ataque := sin(fase_arrancada * TAU + (PI if lado < 0.0 else 0.0)) * 4.2
			var passo: float = passo_ataque if _tempo_ataque_autonomo > 0.0 else passo_idle
			for dianteira in [true, false]:
				var segmento := "dianteira" if dianteira else "traseira"
				if _membro_quadrupede_indisponivel(segmento, lado_nome):
					continue
				# As patas preservadas do lado oposto ampliam o passo para compensar o apoio perdido.
				var compensacao: float = absf(desvio_apoio) * (1.8 if dianteira else 2.4)
				var extensao: float = passo + compensacao
				var raiz := Vector2(lado * (5.0 if dianteira else 5.5), -2.0 if dianteira else 2.0)
				var impulso_pata := -forca_frenagem * 2.0 if dianteira else impulso_arranque * 2.8
				var ponta := Vector2(lado * (8.0 if dianteira else 7.0) + extensao + impulso_pata, (5.0 if dianteira else 10.0) + forca_frenagem * (1.4 if dianteira else 0.4))
				draw_line(raiz, ponta, contorno, 3.8 if not dianteira else 3.0)
				draw_line(raiz, ponta, cor.darkened(0.18), 2.0 if not dianteira else 1.8)
		var deslocamento_tronco := Vector2(desvio_apoio * 1.5, compressao_tronco)
		var corpo_externo := PackedVector2Array([Vector2(-8, -3), Vector2(-5, -8), Vector2(5, -8), Vector2(9, -2), Vector2(7, 6), Vector2(-6, 6)])
		var corpo_interno := PackedVector2Array([Vector2(-6, -3), Vector2(-4, -6), Vector2(5, -6), Vector2(7, -2), Vector2(5, 4), Vector2(-5, 4)])
		for i in range(corpo_externo.size()):
			corpo_externo[i] += deslocamento_tronco
			corpo_interno[i] += deslocamento_tronco
		draw_colored_polygon(corpo_externo, contorno)
		draw_colored_polygon(corpo_interno, cor)
		var abaixar_cabeca := 3.0 if _parte_preparacao_ataque == "chifres" else 0.0
		var avancar_cabeca := 0.0
		if animacao_mordida and _tempo_impacto_especial > 0.0:
			avancar_cabeca = _obter_curva_corporal_ataque(fase_especial) * 7.5 * _multiplicador_parte_visual(["cabeca", "mandibula", "maxilar"])
		elif animacao_investida and _tempo_impacto_especial > 0.0:
			avancar_cabeca = _obter_envelope_corporal_ataque(fase_especial) * 4.0 * _multiplicador_parte_visual(["cabeca", "chifres", "mandibula"])
		var cabeca := Vector2(7.0 + avancar_cabeca + deslocamento_tronco.x, -5.0 + abaixar_cabeca + deslocamento_tronco.y)
		draw_line(Vector2(2, -2) + deslocamento_tronco, cabeca + Vector2(-1, 1), contorno, 3.2)
		draw_line(Vector2(2, -2) + deslocamento_tronco, cabeca + Vector2(-1, 1), cor.darkened(0.14), 2.0)
		draw_circle(cabeca, 4.0 * escala, contorno)
		draw_circle(cabeca + Vector2(1, 0), 2.8 * escala, cor.lightened(0.12))
		if animacao_mordida and _tempo_impacto_especial > 0.0:
			draw_line(cabeca + Vector2(2, 1), cabeca + Vector2(5, 3 + pulso_especial * 2.0), contorno, 1.8)
		if _parte_preparacao_ataque == "chifres":
			draw_line(cabeca + Vector2(-2, -3), cabeca + Vector2(-4, -8), contorno, 2.2)
			draw_line(cabeca + Vector2(2, -3), cabeca + Vector2(5, -8), contorno, 2.2)
	# Olhos e brilho variam de posição para manter leitura em miniatura.
	draw_circle(Vector2(8, -6), 1.5 * escala, Color("#f5dfaa"))
	if eh_chefe:
		draw_arc(Vector2.ZERO, 15.0 * escala, PI, TAU, 20, Color("#e7b66a", 0.9), 1.6, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Estado normalizado usado para animar o esforço de arrancada, frenagem e curva.
func _obter_perfil_postura_inercial_visual() -> Dictionary:
	return {
		"arranque":clampf(_impulso_arranque_visual, 0.0, 1.0),
		"frenagem":clampf(_forca_frenagem_visual, 0.0, 1.0),
		"curva":clampf(_inclinacao_curva_visual, -1.0, 1.0),
		"derrapagem":clampf(_deslizamento_visual, 0.0, 1.0),
		"impactoSolo":clampf(_impacto_solo_visual, 0.0, 1.0)
	}

## Converte a anatomia persistida em ritmo e desequilíbrio de marcha.
## A amplitude reduzida representa cautela; a oscilação lateral representa carga desigual.
func _obter_perfil_locomocao_visual() -> Dictionary:
	var pernas_danificadas := 0
	var pernas_inutilizadas := 0
	var lado_ferido := ""
	for id in estado_anatomico_partes:
		var nome := str(id).to_lower()
		if not (nome.contains("perna") or nome.contains("pata")):
			continue
		var bruto: Variant = estado_anatomico_partes[id]
		var dados: Dictionary = bruto if bruto is Dictionary else {}
		var estado := str(dados.get("estado", "integro")).to_lower()
		if estado == "integro":
			continue
		pernas_danificadas += 1
		if lado_ferido.is_empty():
			lado_ferido = "esquerdo" if nome.contains("esquerda") or nome.contains("left") else ("direito" if nome.contains("direita") or nome.contains("right") else "")
		if estado in ["destruido", "amputado"]:
			pernas_inutilizadas += 1
	var apoio := _obter_desvio_apoio_quadrupede()
	var intensidade := clampf(float(pernas_danificadas) * 0.34 + float(pernas_inutilizadas) * 0.48, 0.0, 1.0)
	var terreno: Dictionary = _obter_perfil_terreno_visual()
	var irregularidade: float = float(terreno.get("irregularidade", 0.0))
	var atrito: float = float(terreno.get("atrito", 1.0))
	var frequencia := 9.0 * (1.0 - float(pernas_danificadas) * 0.10 - float(pernas_inutilizadas) * 0.14)
	frequencia *= lerpf(1.0, 0.78, irregularidade)
	if atrito < 0.5:
		frequencia *= 0.88
	if comportamento in ["recuando_ferido", "protegendo_ferimento"]:
		frequencia *= 0.82
	elif comportamento == "flanqueando_ferido":
		frequencia *= 0.92
	return {
		"frequencia":clampf(frequencia, 4.2, 9.0),
		"mancar":intensidade,
		"apoio":apoio,
		"ladoFerido":lado_ferido,
		"pernasDanificadas":pernas_danificadas,
		"pernasInutilizadas":pernas_inutilizadas,
		"terrenoIrregularidade":irregularidade,
		"terrenoAtrito":atrito
	}


## Conta apoios aracnídeos preservados por lado para calcular a compensação de carga.
func _contar_patas_inseto_ativas(lado: String) -> int:
	var total := 0
	for i in range(1, 4):
		var aliases := [
			"pata_%d_%s" % [i, lado],
			"perna_%d_%s" % [i, lado],
			"pata_%s_%d" % [lado, i],
			"perna_%s_%d" % [lado, i]
		]
		if not _parte_indisponivel(aliases):
			total += 1
	return total

## Identifica uma pata específica sem transformar a perda de uma delas em amputação de todas.
func _membro_quadrupede_indisponivel(segmento: String, lado: String) -> bool:
	var aliases := [
		"perna_%s_%s" % [segmento, lado],
		"pata_%s_%s" % [segmento, lado],
		"perna_%s_%s" % [lado, segmento],
		"pata_%s_%s" % [lado, segmento]
	]
	if _parte_indisponivel(aliases):
		return true
	# IDs genéricos só valem quando a chave é exatamente "perna" ou "pata".
	for id in estado_anatomico_partes:
		var nome := str(id).to_lower()
		if nome not in ["perna", "pata"]:
			continue
		var bruto: Variant = estado_anatomico_partes[id]
		var dados: Dictionary = bruto if bruto is Dictionary else {}
		if str(dados.get("estado", "integro")) in ["destruido", "amputado"]:
			return true
	return false

## Valor assinado: desloca o tronco para o lado com maior capacidade de apoio.
func _obter_desvio_apoio_quadrupede() -> float:
	var esquerda := 0
	var direita := 0
	for lado in ["esquerda", "direita"]:
		for segmento in ["dianteira", "traseira"]:
			if not _membro_quadrupede_indisponivel(segmento, lado):
				if lado == "esquerda":
					esquerda += 1
				else:
					direita += 1
	if esquerda == direita:
		return 0.0
	return clampf(float(direita - esquerda) * 0.5, -1.0, 1.0)

## Cauda amputada não recebe impulso, mesmo que o indivíduo ainda tenha um evento de investida ativo.
func obter_impulso_cauda_visual() -> float:
	if _parte_indisponivel(["cauda", "tail"]):
		return 0.0
	if _tempo_impacto_especial > 0.0 and _parte_impacto_especial in ["cauda", "tail"]:
		var progresso_chicotada := _obter_progresso_impacto_especial()
		return sin((0.12 + progresso_chicotada * 0.88) * PI) * 9.0 * _multiplicador_parte_visual(["cauda", "tail"])
	if _tempo_ataque_autonomo <= 0.0 or _perfil_ataque_autonomo != "investida_reptil":
		return 0.0
	return sin(_obter_progresso_articulacao_ataque() * PI) * 5.0 * _direcao_ataque_autonomo

## Fase normalizada da animação especial; usada apenas para apresentação corporal.
func _obter_progresso_impacto_especial() -> float:
	if _tempo_impacto_especial <= 0.0 or _duracao_impacto_especial <= 0.0:
		return 0.0
	return 1.0 - clampf(_tempo_impacto_especial / _duracao_impacto_especial, 0.0, 1.0)

## Curva corporal em três atos: recolhimento, golpe e recuperação.
## Retorna deslocamento assinado para que cada articulação tenha trajetória própria.
func _obter_curva_corporal_ataque(progresso: float) -> float:
	var p := clampf(progresso, 0.0, 1.0)
	if p < 0.24:
		return -smoothstep(0.0, 0.24, p)
	if p < 0.58:
		return lerpf(-1.0, 1.0, smoothstep(0.24, 0.58, p))
	return lerpf(1.0, 0.0, smoothstep(0.58, 1.0, p))

## Envelope positivo para compressão/expansão do tronco, separado da direção do golpe.
func _obter_envelope_corporal_ataque(progresso: float) -> float:
	return absf(_obter_curva_corporal_ataque(progresso))

## Partes feridas continuam funcionais, mas com amplitude reduzida.
## Partes comprometidas têm movimento limitado; destruídas/amputadas não animam.
func _multiplicador_parte_visual(aliases: Array) -> float:
	var multiplicador := 1.0
	for id in estado_anatomico_partes:
		var nome := str(id).to_lower()
		var corresponde := false
		for alias in aliases:
			if nome == str(alias).to_lower() or nome.contains(str(alias).to_lower()):
				corresponde = true
				break
		if not corresponde:
			continue
		var bruto: Variant = estado_anatomico_partes[id]
		var dados: Dictionary = bruto if bruto is Dictionary else {}
		match str(dados.get("estado", "integro")):
			"amputado", "destruido":
				return 0.0
			"comprometido":
				multiplicador = minf(multiplicador, 0.42)
			"ferido":
				multiplicador = minf(multiplicador, 0.72)
	return multiplicador

## Fase normalizada usada para articular patas e asas durante o bote.
func _obter_progresso_articulacao_ataque() -> float:
	if _tempo_ataque_autonomo <= 0.0 or _duracao_ataque_autonomo <= 0.0:
		return 0.0
	return 1.0 - clampf(_tempo_ataque_autonomo / _duracao_ataque_autonomo, 0.0, 1.0)

## Unifica a fase da animação autônoma e da habilidade especial confirmada.
func _obter_progresso_corporal_ataque() -> float:
	if _tempo_impacto_especial > 0.0:
		return _obter_progresso_impacto_especial()
	return _obter_progresso_articulacao_ataque()

## Ferimentos são comunicados pela silhueta e por marcas, nunca por números.
func _parte_indisponivel(aliases: Array) -> bool:
	for id in estado_anatomico_partes:
		var nome := str(id).to_lower()
		var estado_bruto: Variant = estado_anatomico_partes[id]
		var estado_dados: Dictionary = estado_bruto if estado_bruto is Dictionary else {}
		var estado := str(estado_dados.get("estado", "integro"))
		if estado not in ["destruido", "amputado"]:
			continue
		for alias in aliases:
			if nome == str(alias) or nome.contains(str(alias)):
				return true
	return false

func _desenhar_danos_anatomicos() -> void:
	for id in estado_anatomico_partes:
		var dados_brutos: Variant = estado_anatomico_partes[id]
		var dados: Dictionary = dados_brutos if dados_brutos is Dictionary else {}
		var estado := str(dados.get("estado", "integro"))
		if estado == "integro" or estado in ["destruido", "amputado"]:
			continue
		var nome := str(id).to_lower()
		var cor_ferida := Color("#a94e45", 0.92)
		if nome.contains("cauda") or nome.contains("tail"):
			draw_line(Vector2(7, 4), Vector2(12, 7), cor_ferida, 1.8)
		elif nome.contains("asa") or nome.contains("wing"):
			draw_line(Vector2(-5, -2), Vector2(5, 2), cor_ferida, 1.5)
		elif nome.contains("perna") or nome.contains("pata"):
			draw_line(Vector2(-4, 2), Vector2(4, 5), cor_ferida, 1.7)
		elif nome.contains("cabeca") or nome.contains("chifre"):
			draw_line(Vector2(-3, -6), Vector2(3, -3), cor_ferida, 1.5)
		else:
			draw_line(Vector2(-4, -1), Vector2(3, 3), cor_ferida, 1.5)
			draw_line(Vector2(1, -4), Vector2(5, 0), cor_ferida, 1.2)
func _desenhar_aura_lider(pulsacao: float) -> void:
	if not aura_lider:
		return
	var cor_aura := Color(str(identidade_visual.get("auraCor", "#e7c46a")))
	var intensidade := clampf(float(identidade_visual.get("auraIntensidade", 1.0)), 0.5, 2.0)
	var escala := clampf(float(identidade_visual.get("auraEscala", 1.0)), 0.7, 1.8)
	var raio := 17.0 * escala * pulsacao
	var cor_externa := Color(cor_aura, 0.10 * intensidade)
	var cor_interna := Color(cor_aura, 0.22 * intensidade)
	draw_circle(Vector2.ZERO, raio, cor_externa)
	draw_arc(Vector2.ZERO, raio, _tempo_animacao * 0.45, _tempo_animacao * 0.45 + TAU * 0.88, 40, Color(cor_aura, 0.82), 1.8, true)
	draw_arc(Vector2.ZERO, raio * 0.72, -_tempo_animacao * 0.7, -_tempo_animacao * 0.7 + TAU * 0.62, 32, Color(cor_aura, 0.55), 1.2, true)
	for i in range(6):
		var angulo := _tempo_animacao * 0.8 + TAU * float(i) / 6.0
		var distancia := raio + sin(_tempo_animacao * 2.2 + float(i)) * 3.0
		var ponto := Vector2(cos(angulo), sin(angulo)) * distancia
		draw_circle(ponto, 1.5 * intensidade, Color(cor_aura, 0.9))
	if str(identidade_visual.get("auraTipo", "")) == "faíscas":
		for i in range(4):
			var angulo_faisca := -_tempo_animacao * 1.3 + TAU * float(i) / 4.0
			draw_line(Vector2(cos(angulo_faisca), sin(angulo_faisca)) * (raio * 0.55), Vector2(cos(angulo_faisca), sin(angulo_faisca)) * (raio * 0.9), Color(cor_aura, 0.85), 1.4)
	elif str(identidade_visual.get("auraTipo", "")) == "brasa":
		for i in range(3):
			var angulo_brasa := _tempo_animacao + TAU * float(i) / 3.0
			var ponto_brasa := Vector2(cos(angulo_brasa), sin(angulo_brasa)) * (raio * 0.82)
			draw_circle(ponto_brasa + Vector2(0, -sin(_tempo_animacao * 2.0 + i) * 3.0), 1.8, cor_interna)

func _desenhar_marcas_lider(cor_base: Color) -> void:
	var marca := str(identidade_visual.get("marcaDistintiva", ""))
	var padrao := str(identidade_visual.get("padraoCorporal", ""))
	var adereco := str(identidade_visual.get("aderecoNatural", ""))
	var destaque := Color("#f6e4a6")
	# As formas são detalhes sobrepostos à cor original, sem trocar a espécie.
	if "olhos" in padrao or "facial" in marca or "testa" in marca:
		draw_circle(Vector2(0, -4), 2.0, destaque)
	elif "listras" in padrao or "faixa" in padrao:
		draw_line(Vector2(-4, -1), Vector2(4, -1), destaque, 1.5)
	elif "manchas" in padrao or "escamas" in padrao:
		draw_circle(Vector2(-3, 1), 1.5, destaque)
		draw_circle(Vector2(3, 1), 1.5, destaque)
	else:
		draw_arc(Vector2.ZERO, 4.5, 3.4, 5.9, 12, destaque, 1.4, true)
	if "crista" in adereco or "juba" in adereco or "penas" in adereco or "chifres" in adereco:
		draw_colored_polygon(PackedVector2Array([Vector2(-4, -5), Vector2(0, -12), Vector2(4, -5)]), Color(cor_base).lightened(0.55))
	elif "cauda" in adereco:
		draw_line(Vector2(5, 2), Vector2(10, 6), destaque, 2.0)
	elif "pontas" in marca or "brilhantes" in marca:
		draw_circle(Vector2(0, -7), 1.8, destaque)


## As mutações persistentes alteram a silhueta, sem mudar a espécie-base.
func _desenhar_mutacoes() -> void:
	for mutacao in mutacoes:
		var id_mutacao := str(mutacao.get("id", "")) if mutacao is Dictionary else str(mutacao)
		match id_mutacao:
			"carapaca_reforcada":
				var carapaca := Color("#b9a58b")
				draw_arc(Vector2.ZERO, 8.0, PI, TAU, 20, carapaca, 2.2, true)
				for lado in [-1.0, 1.0]:
					draw_colored_polygon(PackedVector2Array([Vector2(lado * 4, -4), Vector2(lado * 9, -10), Vector2(lado * 8, -1)]), carapaca)
			"olhos_arcanos":
				var brilho := Color("#9be7ff")
				draw_circle(Vector2(-5, -3), 2.0, brilho)
				draw_circle(Vector2(5, -3), 2.0, brilho)
				draw_circle(Vector2(0, -7), 1.6, Color("#e9fbff"))
			"membros_predatorios":
				var garra := Color("#e8d6b4")
				for lado in [-1.0, 1.0]:
					draw_line(Vector2(lado * 4, 3), Vector2(lado * 9, 8), garra, 1.8)
					draw_line(Vector2(lado * 9, 8), Vector2(lado * 11, 5), garra, 1.2)
			"chifres_de_guerra":
				var chifre := Color("#e7d0a0")
				draw_line(Vector2(-4, -4), Vector2(-9, -11), chifre, 2.4)
				draw_line(Vector2(4, -4), Vector2(9, -11), chifre, 2.4)
			"coracao_vital":
				var pulso := 0.45 + (sin(_tempo_animacao * 3.0) + 1.0) * 0.18
				draw_arc(Vector2.ZERO, 13.0 + pulso * 2.0, 0.0, TAU, 32, Color("#e76b72", pulso), 1.8, true)
			"nucleo_mistico":
				draw_circle(Vector2.ZERO, 3.0 + sin(_tempo_animacao * 4.0) * 0.7, Color("#83d9ff", 0.85))
				draw_arc(Vector2.ZERO, 11.0, _tempo_animacao, _tempo_animacao + TAU * 0.7, 24, Color("#83d9ff", 0.8), 1.4, true)
