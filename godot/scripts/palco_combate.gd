extends Control
## Palco 2D estilizado do combate por turnos. A lógica e o resultado continuam no servidor.
## A aparência do herói é composta exclusivamente pelos slots efetivamente equipados no perfil.

var nome_heroi := "Aventureiro"
var nome_inimigo := "Criatura"
var chefe := false
var invocacao_aliada: Dictionary = {}
var inimigos: Array = []
var ataques_telegrafados: Array = []
var alvo_selecionado_id := ""
signal alvo_selecionado(individuo_id: String)
var _tempo := 0.0
var _impacto := 0.0
var _ultimo_evento := ""
var _tipo_efeito := "impacto"
var _lado_efeito := "inimigo"
var _tempo_efeito := 0.0
var _perfil_impacto_abertura := ""
var _elemento_efeito := "arcano"
var _intensidade_efeito := 1.0
var _estilo_combo_companheiro := "vinculo"
var _suprema_efeito: Dictionary = {}
var _efeito_arma_normal: Dictionary = {}
var _tempo_arma_normal := 99.0
var _tempo_suprema := 99.0
var contexto_celeste: Dictionary = {"periodo":"dia","faseLunar":"lua_crescente","eventoCeleste":{"id":"nenhum"}}
var _marcas_destruicao_cenario: Array[Dictionary] = []
var dados_visuais_jogador: Dictionary = {}
var equipamentos_visuais_jogador: Dictionary = {}
var durabilidades_visuais_jogador: Dictionary = {}
var _apresentacao_arma_batalha: Node2D
var _arma_mao_secundaria_batalha: Node2D
var _arma_boca_santoryu: Node2D
var _santoryu_ativo := false
var _saque_arma_ativo := false
var _tempo_saque_arma := 0.0
const DURACAO_SAQUE_ARMA := 0.92
var _visuais_criaturas_compartilhados: Dictionary = {}
var _eventos_anatomicos_processados: Dictionary = {}
var _efeitos_aereos_visuais: Array[Dictionary] = []
const MAX_EVENTOS_ANATOMICOS_MEMORIA := 128
const MAX_FRAGMENTOS_ANATOMICOS := 12
const APRESENTACAO_ARMA = preload("res://scripts/apresentacao_arma.gd")
const CatalogoArmasOnePiece = preload("res://scripts/catalogo_armas_one_piece.gd")
static func obter_familia_arma_batalha(arma_id: String) -> String:
	var chave := arma_id.strip_edges().to_lower()
	if chave in ["tripla_katana", "wado_ichimonji", "sandai_kitetsu", "enma", "yoru", "shusui", "gryphon", "kikoku"]:
		return "espada"
	var dados := CatalogoArmasOnePiece.obter(chave)
	if not dados.is_empty():
		return str(dados.get("categoria", "espada"))
	match chave:
		"machado_carvalho", "bruiser_axe":
			return "machado"
		"lanca_freixo":
			return "lanca"
		"cajado_raiz", "bastao_lunar", "bastao_monge", "cetro_brotos":
			return "cajado"
		"adagas_galho":
			return "adaga"
		"arco_teixo":
			return "arco"
		"espada_madeira":
			return "espada"
	return "espada"

const VISUAL_CRIATURA_COMPARTILHADO = preload("res://scripts/criatura_errante_visual.gd")
const PALCO_COMBATE_25D = preload("res://scripts/palco_combate_25d.gd")
var _container_combate_25d: SubViewportContainer
var _palco_3d_combate: Node3D

func _ready() -> void:
	custom_minimum_size = Vector2(0, 164)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_apresentacao_arma_batalha = APRESENTACAO_ARMA.new()
	_apresentacao_arma_batalha.name = "ArmaRealEquipadaCostas"
	_apresentacao_arma_batalha.z_index = 5
	add_child(_apresentacao_arma_batalha)
	_apresentacao_arma_batalha.configurar("", "costas")
	_apresentacao_arma_batalha.visible = false
	_arma_mao_secundaria_batalha = APRESENTACAO_ARMA.new()
	_arma_mao_secundaria_batalha.name = "ArmaRealEquipadaMaoSecundaria"
	_arma_mao_secundaria_batalha.z_index = 6
	add_child(_arma_mao_secundaria_batalha)
	_arma_mao_secundaria_batalha.visible = false
	_arma_boca_santoryu = APRESENTACAO_ARMA.new()
	_arma_boca_santoryu.name = "KatanaSantoryuNaBoca"
	_arma_boca_santoryu.z_index = 8
	add_child(_arma_boca_santoryu)
	_arma_boca_santoryu.visible = false
	set_process(true)
	_criar_apresentacao_combate_25d()
	resized.connect(_atualizar_visuais_compartilhados)


func _criar_apresentacao_combate_25d() -> void:
	_container_combate_25d = SubViewportContainer.new()
	_container_combate_25d.name = "ApresentacaoCombate25D"
	_container_combate_25d.anchor_left = 0.36
	_container_combate_25d.anchor_top = 0.0
	_container_combate_25d.anchor_right = 1.0
	_container_combate_25d.anchor_bottom = 1.0
	_container_combate_25d.offset_left = 0.0
	_container_combate_25d.offset_top = 0.0
	_container_combate_25d.offset_right = 0.0
	_container_combate_25d.offset_bottom = 0.0
	_container_combate_25d.stretch = true
	_container_combate_25d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_container_combate_25d.z_index = 20
	_container_combate_25d.clip_contents = true
	var viewport := SubViewport.new()
	viewport.name = "ViewportCombate25D"
	viewport.size = Vector2i(960, 300)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_container_combate_25d.add_child(viewport)
	_palco_3d_combate = PALCO_COMBATE_25D.new()
	_palco_3d_combate.name = "Palco3D"
	viewport.add_child(_palco_3d_combate)
	add_child(_container_combate_25d)


func _possui_modelo_3d_local(dados: Dictionary) -> bool:
	var caminho := str(dados.get("modelo3D", dados.get("modeloVisual3D", ""))).strip_edges()
	return caminho.begins_with("res://assets/criaturas/") and caminho.get_extension().to_lower() in ["glb", "gltf", "tscn"] and ResourceLoader.exists(caminho)


func configurar(jogador: Dictionary, inimigo: Dictionary) -> void:
	configurar_grupo(jogador, [inimigo])

func configurar_grupo(jogador: Dictionary, lista_inimigos: Array, alvo_id: String = "", invocacao: Dictionary = {}) -> void:
	nome_heroi = str(jogador.get("nome", "Aventureiro"))
	dados_visuais_jogador = jogador.duplicate(true)
	equipamentos_visuais_jogador = obter_camadas_equipadas(jogador)
	durabilidades_visuais_jogador = jogador.get("durabilidadeEquipamentos", {}).duplicate(true)
	_carregar_arma_batalha()
	invocacao_aliada = invocacao.duplicate(true) if bool(invocacao.get("ativa", false)) else {}
	inimigos = lista_inimigos.duplicate(true).slice(0, 10)
	alvo_selecionado_id = alvo_id if not alvo_id.is_empty() else str(inimigos[0].get("id", "")) if not inimigos.is_empty() else ""
	var primeiro: Dictionary = inimigos[0] if not inimigos.is_empty() else {}
	nome_inimigo = str(primeiro.get("nome", "Criatura"))
	chefe = bool(primeiro.get("chefe", false))
	_atualizar_visuais_compartilhados()
	queue_redraw()

func definir_alvo_selecionado(individuo_id: String) -> void:
	alvo_selecionado_id = individuo_id
	queue_redraw()

## Consome eventos anatômicos persistidos pelo servidor. O ID estável impede
## que uma atualização repetida do estado replique a mesma peça amputada.
func registrar_eventos_anatomicos(individuo_id: String, eventos: Array, origem: Vector2, escala_ator: float = 1.0) -> void:
	if individuo_id.is_empty():
		return
	for bruto in eventos:
		if not bruto is Dictionary:
			continue
		var evento: Dictionary = bruto
		if str(evento.get("estadoNovo", "")) != "amputado":
			continue
		var evento_id := str(evento.get("eventoId", ""))
		if evento_id.is_empty():
			evento_id = "%s:%s:%s" % [individuo_id, str(evento.get("parteId", "")), str(evento.get("estadoNovo", ""))]
		if _eventos_anatomicos_processados.has(evento_id):
			continue
		_eventos_anatomicos_processados[evento_id] = true
		var ator := _visuais_criaturas_compartilhados.get(individuo_id) as Node
		if is_instance_valid(ator) and ator.has_method("reagir_a_amputacao"):
			var reacao_bruta: Variant = evento.get("reacaoVisual", {})
			var reacao: Dictionary = reacao_bruta if reacao_bruta is Dictionary else {}
			ator.call("reagir_a_amputacao", str(evento.get("parteId", "")), reacao)
		var visual_bruto: Variant = evento.get("visualFragmento", {})
		if not visual_bruto is Dictionary or visual_bruto.is_empty():
			continue
		var visual_fragmento: Dictionary = visual_bruto
		var origem_bruta: Variant = visual_fragmento.get("pontoOrigem", Vector2.ZERO)
		var deslocamento := Vector2.ZERO
		if origem_bruta is Vector2:
			deslocamento = origem_bruta
		elif origem_bruta is Array and origem_bruta.size() >= 2:
			deslocamento = Vector2(float(origem_bruta[0]), float(origem_bruta[1]))
		var fragmento := FragmentoAnatomicoVisual.new()
		fragmento.name = "FragmentoAnatomico_" + evento_id.validate_node_name()
		fragmento.configurar(visual_fragmento, evento_id, escala_ator)
		fragmento.position = origem + deslocamento * escala_ator
		add_child(fragmento)
		var fragmentos := 0
		for filho in get_children():
			if filho is FragmentoAnatomicoVisual:
				fragmentos += 1
		if fragmentos > MAX_FRAGMENTOS_ANATOMICOS:
			for filho in get_children():
				if filho is FragmentoAnatomicoVisual and filho != fragmento:
					filho.queue_free()
					break
	if _eventos_anatomicos_processados.size() > MAX_EVENTOS_ANATOMICOS_MEMORIA:
		var ids_antigos: Array = _eventos_anatomicos_processados.keys()
		for indice in range(ids_antigos.size() - MAX_EVENTOS_ANATOMICOS_MEMORIA):
			_eventos_anatomicos_processados.erase(ids_antigos[indice])

## Reproduz os impactos especiais confirmados no estado de combate do servidor.
func registrar_ataques_especiais_executados(eventos: Array) -> void:
	for bruto in eventos:
		if not bruto is Dictionary:
			continue
		var evento: Dictionary = bruto
		var origem_id := str(evento.get("origemId", ""))
		var evento_id := str(evento.get("eventoId", ""))
		if origem_id.is_empty() or evento_id.is_empty():
			continue
		var ator := _visuais_criaturas_compartilhados.get(origem_id) as Node
		if is_instance_valid(ator) and ator.has_method("executar_ataque_especial"):
			ator.call("executar_ataque_especial", evento)
		var ataque_id := str(evento.get("ataqueId", evento.get("id", "")))
		if bool(evento.get("ataqueAereo", false)) or ataque_id == "rajada_fogo":
			var efeito_id := evento_id + ":visual_aereo"
			var ja_registrado := false
			for efeito in _efeitos_aereos_visuais:
				if str(efeito.get("id", "")) == efeito_id:
					ja_registrado = true
					break
			if not ja_registrado:
				_efeitos_aereos_visuais.append({"id":efeito_id,"origemId":origem_id,"tipo":"fogo" if ataque_id == "rajada_fogo" else "rasante","idade":0.0})

## Reproduz no palco o mesmo bote que iniciou a batalha no mapa.
## O evento já foi validado pelo servidor e é consumido uma única vez por indivíduo.
func reproduzir_abertura_ataque(evento: Dictionary) -> bool:
	var evento_id := str(evento.get("eventoId", "")).strip_edges()
	var individuo_id := str(evento.get("individuoId", "")).strip_edges()
	if evento_id.is_empty() or individuo_id.is_empty():
		return false
	var ator := _visuais_criaturas_compartilhados.get(individuo_id) as Node
	if not is_instance_valid(ator) or not ator.has_method("executar_ataque_autonomo"):
		return false
	var tipo := "emboscada" if str(evento.get("tipo", "")) == "emboscada" else "perseguicao"
	var duracao := clampf(float(evento.get("duracao", 0.42)), 0.18, 0.8)
	var iniciou := bool(ator.call(
		"executar_ataque_autonomo",
		tipo,
		evento_id,
		float(evento.get("direcao", -1.0)),
		duracao,
		str(evento.get("parteAtaque", "")),
		str(evento.get("perfilImpacto", "")),
		str(evento.get("animacaoId", ""))
	))
	if iniciou:
		# A criatura que iniciou o encontro passa a ser o alvo em foco, mesmo
		# quando há outros indivíduos na formação do grupo.
		alvo_selecionado_id = individuo_id
		# A composição da arena coloca o aventureiro no quadrante inferior esquerdo;
		# o primeiro quadro já apresenta a reação ao bote, sem recalcular dano.
		_impacto = 0.72
		_tempo_efeito = 0.0
		# Perfil de impacto é somente visual; a resolução de dano permanece no servidor.
		_perfil_impacto_abertura = str(evento.get("perfilImpacto", ator.get("_perfil_ataque_autonomo"))).to_lower()
		var parte_ataque := str(evento.get("parteAtaque", "")).to_lower()
		if parte_ataque in ["cauda", "tail"]:
			_perfil_impacto_abertura = "golpe_cauda"
		elif parte_ataque in ["cabeca", "mandibula", "mordida", "bite"]:
			_perfil_impacto_abertura = "mordida"
		_lado_efeito = "heroi"
		_tipo_efeito = "fisico"
		_ultimo_evento = evento_id
		queue_redraw()
	return iniciou

## Recebe apenas os ataques já anunciados pelo estado de combate do servidor.
func configurar_ataques_telegrafados(avisos: Array) -> void:
	ataques_telegrafados = avisos.duplicate(true).slice(0, 10)
	var atores_com_aviso: Dictionary = {}
	for aviso in ataques_telegrafados:
		if not aviso is Dictionary:
			continue
		var origem_id := str(aviso.get("origemId", ""))
		if origem_id.is_empty():
			continue
		atores_com_aviso[origem_id] = true
		var ator := _visuais_criaturas_compartilhados.get(origem_id) as Node
		if is_instance_valid(ator) and ator.has_method("definir_ataque_telegrafado"):
			ator.call("definir_ataque_telegrafado", aviso)
	for origem_id in _visuais_criaturas_compartilhados:
		if not atores_com_aviso.has(str(origem_id)):
			var ator_sem_aviso := _visuais_criaturas_compartilhados[origem_id] as Node
			if is_instance_valid(ator_sem_aviso) and ator_sem_aviso.has_method("definir_ataque_telegrafado"):
				ator_sem_aviso.call("definir_ataque_telegrafado", {})
	queue_redraw()

func _atualizar_visuais_compartilhados() -> void:
	var ids_ativos: Array[String] = []
	var posicoes := _obter_posicoes_inimigos()
	for indice in range(mini(10, inimigos.size())):
		var dados: Dictionary = inimigos[indice]
		var id := str(dados.get("id", ""))
		if id.is_empty() or int(dados.get("vida", 0)) <= 0:
			continue
		ids_ativos.append(id)
		var visual := _visuais_criaturas_compartilhados.get(id) as Node2D
		if not is_instance_valid(visual):
			visual = VISUAL_CRIATURA_COMPARTILHADO.new()
			visual.name = "CriaturaCompartilhada_" + id.validate_node_name()
			var escala_grupo := 1.58 if inimigos.size() <= 3 else (1.24 if inimigos.size() <= 6 else 0.98)
			var escala_individual := 1.72 if bool(dados.get("chefe", false)) else (1.35 if bool(dados.get("lider", false)) else escala_grupo)
			visual.call("configurar_visual_combate", dados, escala_individual)
			add_child(visual)
			_visuais_criaturas_compartilhados[id] = visual
		else:
			# O estado do combate pode alterar líder, mutações, cor e condição
			# de morte sem trocar o ID. Atualiza o mesmo ator visual do mapa.
			visual.call("atualizar_visual_combate", dados)
		var quebra_bruta: Variant = dados.get("eventoQuebraVisual", {})
		if quebra_bruta is Dictionary and not quebra_bruta.is_empty() and visual.has_method("reagir_a_quebra"):
			visual.call("reagir_a_quebra", quebra_bruta)
		var posicao: Vector2 = posicoes[indice]
		var escala_base := 1.58 if inimigos.size() <= 3 else (1.24 if inimigos.size() <= 6 else 0.98)
		var escala_ator := 1.72 if bool(dados.get("chefe", false)) else (1.35 if bool(dados.get("lider", false)) else escala_base)
		var estado_voo := str(dados.get("estadoVoo", "solo")).to_lower()
		visual.scale = Vector2.ONE * escala_ator
		if _impacto > 0.05 and _lado_efeito == "heroi" and id == alvo_selecionado_id and _tipo_efeito in ["fisico", "critico"]:
			var progresso := clampf(_tempo_efeito / 0.48, 0.0, 1.0)
			posicao += Vector2(-sin(progresso * PI) * _impacto * 12.0, 0.0)
		visual.position = posicao
		visual.visible = estado_voo != "fora_da_arena" and not _possui_modelo_3d_local(dados)
		visual.modulate.a = 0.78 if estado_voo == "retornando" else 1.0
		registrar_eventos_anatomicos(id, dados.get("eventosAnatomicos", []), visual.position, escala_ator)
	for id_antigo in _visuais_criaturas_compartilhados.keys():
		if not ids_ativos.has(str(id_antigo)):
			var obsoleto := _visuais_criaturas_compartilhados[id_antigo] as Node2D
			if is_instance_valid(obsoleto):
				obsoleto.queue_free()
			_visuais_criaturas_compartilhados.erase(id_antigo)
	if not invocacao_aliada.is_empty() and bool(invocacao_aliada.get("ativa", true)):
		var id_invocacao := "invocacao_compartilhada"
		var visual_invocacao := _visuais_criaturas_compartilhados.get(id_invocacao) as Node2D
		if not is_instance_valid(visual_invocacao):
			visual_invocacao = VISUAL_CRIATURA_COMPARTILHADO.new()
			visual_invocacao.name = "InvocacaoVisualCompartilhada"
			visual_invocacao.call("configurar_visual_combate", invocacao_aliada, 1.25)
			add_child(visual_invocacao)
			_visuais_criaturas_compartilhados[id_invocacao] = visual_invocacao
		else:
			visual_invocacao.call("atualizar_visual_combate", invocacao_aliada)
		visual_invocacao.position = Vector2(size.x * 0.43, size.y * 0.64 + sin(_tempo * 2.5) * 1.5)
		visual_invocacao.visible = true
	else:
		var invocacao_antiga := _visuais_criaturas_compartilhados.get("invocacao_compartilhada") as Node2D
		if is_instance_valid(invocacao_antiga):
			invocacao_antiga.queue_free()
		_visuais_criaturas_compartilhados.erase("invocacao_compartilhada")

	if is_instance_valid(_palco_3d_combate):
		_palco_3d_combate.sincronizar_criaturas(inimigos, alvo_selecionado_id)


func _gui_input(event: InputEvent) -> void:
	var ponto := Vector2(-10000, -10000)
	if event is InputEventScreenTouch and event.pressed:
		ponto = event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		ponto = event.position
	else:
		return
	var posicoes := _obter_posicoes_inimigos()
	for indice in range(mini(10, inimigos.size())):
		if int(inimigos[indice].get("vida", 0)) <= 0:
			continue
		if ponto.distance_to(posicoes[indice]) <= maxf(24.0, 43.0 - float(maxi(0, inimigos.size() - 4)) * 2.0):
			alvo_selecionado_id = str(inimigos[indice].get("id", ""))
			alvo_selecionado.emit(alvo_selecionado_id)
			queue_redraw()
			accept_event()
			return

func _obter_posicoes_inimigos() -> Array:
	var posicoes: Array = []
	var quantidade := mini(10, inimigos.size())
	if quantidade <= 0:
		return posicoes
	var colunas := quantidade if quantidade <= 3 else (3 if quantidade <= 6 else 5)
	var linhas := int(ceil(float(quantidade) / float(colunas)))
	for indice in range(quantidade):
		var coluna := indice % colunas
		var linha := int(indice / colunas)
		var fracao_x := 0.5 if colunas == 1 else float(coluna) / float(colunas - 1)
		var fracao_y := 0.5 if linhas == 1 else float(linha) / float(linhas - 1)
		var x := lerpf(0.55, 0.94, fracao_x)
		var y := lerpf(0.40, 0.70, fracao_y)
		var oscilacao := sin(_tempo * (2.0 + float(indice % 5) * 0.18) + float(indice)) * 1.5
		posicoes.append(Vector2(size.x * x, size.y * y + oscilacao))
	return posicoes

func atualizar_contexto_celeste(contexto: Dictionary) -> void:
	contexto_celeste = contexto.duplicate(true)
	queue_redraw()

## Recebe metadados visuais de uma habilidade já validada pelo servidor.
## Intensidade altera somente a apresentação, nunca o dano real.
func configurar_efeito_habilidade(habilidade: Dictionary, intensidade: float = 1.0) -> void:
	_elemento_efeito = _normalizar_elemento(str(habilidade.get("elemento", habilidade.get("tipo", "arcano"))))
	_intensidade_efeito = clampf(intensidade, 0.35, 3.0)
	_tipo_efeito = "combo_companheiro" if str(habilidade.get("tipoEfeito", "")) == "combo_companheiro" else "magia"
	_estilo_combo_companheiro = obter_estilo_combo_companheiro(habilidade)
	_lado_efeito = "inimigo"
	_impacto = 1.0
	_tempo_efeito = 0.0
	queue_redraw()

static func obter_estilo_combo_companheiro(dados: Dictionary) -> String:
	var estilo := str(dados.get("estiloCombo", "")).to_lower()
	if estilo in ["cacada", "constricao", "mergulho", "investida", "elemental"]:
		return estilo
	var especie := str(dados.get("especie", dados.get("familia", ""))).to_lower()
	var elemento := str(dados.get("elemento", "")).to_lower()
	if "serp" in especie or "cobra" in especie:
		return "constricao"
	if "ave" in especie or "drag" in especie or "asa" in especie:
		return "mergulho"
	if elemento in ["fogo", "gelo", "raio", "agua", "água", "luz", "sombra"]:
		return "elemental"
	if "lobo" in especie or "felino" in especie:
		return "cacada"
	return "investida"

static func _normalizar_elemento(valor: String) -> String:
	var texto := valor.to_lower()
	if "buraco" in texto or "gravidade" in texto or "gravity" in texto: return "gravidade"
	if "gelo" in texto or "ice" in texto or "congel" in texto: return "gelo"
	if "raio" in texto or "eletr" in texto or "lightning" in texto or "trov" in texto: return "raio"
	if "fogo" in texto or "fire" in texto or "chama" in texto or "lava" in texto: return "fogo"
	if "terra" in texto or "pedra" in texto or "rocha" in texto: return "terra"
	if "vento" in texto or "wind" in texto: return "vento"
	if "luz" in texto or "sagrado" in texto or "holy" in texto: return "luz"
	if "sombra" in texto or "trevas" in texto or "shadow" in texto: return "sombra"
	if "agua" in texto or "água" in texto or "water" in texto: return "agua"
	return "arcano"

func registrar_evento(evento: String) -> void:
	if evento == _ultimo_evento:
		return
	_ultimo_evento = evento
	_impacto = 1.0
	_tempo_efeito = 0.0
	var texto := evento.to_lower()
	_lado_efeito = "heroi" if ("recebe" in texto or "atinge o aventureiro" in texto or "jogador sofre" in texto) else "inimigo"
	if "combo de vínculo" in texto:
		_tipo_efeito = "combo_companheiro"
	elif "magia" in texto or "místico" in texto or "mistico" in texto or "feitiço" in texto or "feitico" in texto or "habilidade" in texto or "conjur" in texto:
		_tipo_efeito = "magia"
		_elemento_efeito = _normalizar_elemento(texto)
		_intensidade_efeito = 1.0
	elif "crítico" in texto or "critico" in texto:
		_tipo_efeito = "critico"
	elif "esquiv" in texto:
		_tipo_efeito = "esquiva"
	elif "defend" in texto or "bloque" in texto:
		_tipo_efeito = "defesa"
	elif "executa" in texto and ("constrição" in texto or "constricao" in texto):
		_tipo_efeito = "constricao"
	elif "executa" in texto and "onda" in texto:
		_tipo_efeito = "onda_abissal"
	elif "executa" in texto and "tremor" in texto:
		_tipo_efeito = "tremor_tectonico"
	elif "executa" in texto and "sopro" in texto:
		_tipo_efeito = "sopro_elemental"
		_elemento_efeito = _normalizar_elemento(texto)
	else:
		_tipo_efeito = "fisico"
	if chefe and _tipo_efeito in ["onda_abissal", "tremor_tectonico", "sopro_elemental"]:
		_registrar_destruicao_cenario(_tipo_efeito, _elemento_efeito)
	queue_redraw()

func _process(delta: float) -> void:
	_tempo += delta
	_atualizar_visuais_compartilhados()
	_tempo_efeito += delta
	if _saque_arma_ativo:
		_tempo_saque_arma += delta
		if _tempo_saque_arma >= DURACAO_SAQUE_ARMA:
			_tempo_saque_arma = DURACAO_SAQUE_ARMA
			_saque_arma_ativo = false
	_atualizar_posicao_arma_batalha()
	_tempo_suprema += delta
	_tempo_arma_normal += delta
	for indice in range(_marcas_destruicao_cenario.size() - 1, -1, -1):
		_marcas_destruicao_cenario[indice]["idade"] = float(_marcas_destruicao_cenario[indice].get("idade", 0.0)) + delta
		if float(_marcas_destruicao_cenario[indice]["idade"]) >= 18.0:
			_marcas_destruicao_cenario.remove_at(indice)
	_impacto = move_toward(_impacto, 0.0, delta * 2.6)
	for indice in range(_efeitos_aereos_visuais.size() - 1, -1, -1):
		_efeitos_aereos_visuais[indice]["idade"] = float(_efeitos_aereos_visuais[indice].get("idade", 0.0)) + delta
		if float(_efeitos_aereos_visuais[indice]["idade"]) >= 0.95:
			_efeitos_aereos_visuais.remove_at(indice)
	queue_redraw()

func _draw() -> void:
	var area := Rect2(Vector2.ZERO, size)
	var familia_ataque_visual := obter_familia_arma_batalha(str(equipamentos_visuais_jogador.get("mao_principal", "")))
	_desenhar_cenario_superior(area)
	_desenhar_luz_celeste_superior(area)
	_desenhar_marcas_destruicao_cenario()
	var heroi := Vector2(size.x * 0.25, size.y * 0.66 + sin(_tempo * 3.0) * 1.5)
	var progresso_acao := clampf(_tempo_efeito / 0.48, 0.0, 1.0)
	var impulso := sin(progresso_acao * PI) * _impacto
	if _impacto > 0.05 and _lado_efeito == "heroi" and _tipo_efeito in ["fisico", "critico"]:
		# Reações distintas por biomecânica; nunca alteram vida, defesa ou resultado.
		match _perfil_impacto_abertura:
			"investida_reptil":
				heroi += Vector2(-impulso * 24.0, impulso * 1.5)
			"mergulho_aereo":
				heroi += Vector2(-impulso * 13.0, impulso * 8.0)
			"impacto_pesado":
				heroi += Vector2(-impulso * 19.0, -impulso * 5.0)
			"salto_aracnideo":
				heroi += Vector2(-impulso * 11.0, -impulso * 9.0)
			"bote_aquatico":
				heroi += Vector2(-impulso * 16.0, -impulso * 2.0)
			"mordida":
				heroi += Vector2(-impulso * 17.0, -impulso * 3.0)
			"golpe_cauda":
				heroi += Vector2(-impulso * 21.0, -impulso * 1.0)
			_:
				heroi += Vector2(-impulso * 14.0, -impulso * 3.5)
	elif _impacto > 0.05 and _lado_efeito == "inimigo" and _tipo_efeito in ["fisico", "critico"]:
		heroi += Vector2(impulso * 18.0, -impulso * 3.0)
	elif _impacto > 0.05 and _lado_efeito == "heroi" and _tipo_efeito == "esquiva":
		heroi += Vector2(-impulso * 15.0, -impulso * 4.0)
	_desenhar_heroi(heroi)
	if _santoryu_ativo and not _efeito_arma_normal.is_empty() and _tempo_arma_normal < obter_duracao_golpe_visual(familia_ataque_visual):
		_desenhar_tracos_santoryu(heroi, clampf(_tempo_arma_normal / obter_duracao_golpe_visual(familia_ataque_visual), 0.0, 1.0))

	var posicoes := _obter_posicoes_inimigos()
	# O palco pode receber o primeiro redraw antes de configurar o grupo.
	# Nesse quadro inicial ainda não existe posição de inimigo para indexar.
	var posicao_alvo := Vector2(size.x * 0.75, size.y * 0.52)
	if not posicoes.is_empty():
		posicao_alvo = posicoes[0]
	for indice in range(mini(10, mini(inimigos.size(), posicoes.size()))):
		var inimigo: Dictionary = inimigos[indice]
		var posicao: Vector2 = posicoes[indice]
		var estado_voo := str(inimigo.get("estadoVoo", "solo")).to_lower()
		if estado_voo == "fora_da_arena":
			_desenhar_sinal_voo_fora_da_arena(posicao, indice)
		elif estado_voo in ["retornando", "mergulhando"]:
			_desenhar_rastro_aereo(posicao, indice, estado_voo)
		if str(inimigo.get("id", "")) == alvo_selecionado_id:
			posicao_alvo = posicao
		if _impacto > 0.05 and _lado_efeito == "heroi" and str(inimigo.get("id", "")) == alvo_selecionado_id and _tipo_efeito in ["fisico", "critico"]:
			posicao += Vector2(-impulso * 12.0, 0.0)
		if int(inimigo.get("vida", 0)) > 0:
			if str(inimigo.get("id", "")) == alvo_selecionado_id:
				draw_arc(posicao + Vector2(0, 2), 31.0, 0.0, TAU, 32, Color("#f4d16b"), 2.5)
			_desenhar_indicadores_status(posicao, inimigo.get("efeitosStatus", []))
	_desenhar_avisos_especiais(heroi, posicoes)
	_desenhar_efeitos_aereos(posicoes, heroi)
	if not _efeito_arma_normal.is_empty() and _tempo_arma_normal < obter_duracao_golpe_visual(familia_ataque_visual):
		_desenhar_efeito_arma_normal()
	if not _suprema_efeito.is_empty() and _tempo_suprema < 3.2:
		_desenhar_efeito_suprema()
	if _impacto > 0.05:
		_desenhar_efeito_ataque(heroi, posicao_alvo)
	var fonte := ThemeDB.fallback_font
	if fonte:
		draw_string(fonte, Vector2(8, 14), nome_heroi, HORIZONTAL_ALIGNMENT_LEFT, size.x * 0.35, 10, Color("#e7d5b2"))
		if not invocacao_aliada.is_empty():
			draw_string(fonte, Vector2(size.x * 0.40, 14), str(invocacao_aliada.get("nome", "Invocação")), HORIZONTAL_ALIGNMENT_CENTER, size.x * 0.22, 9, Color("#9bd5bd"))
		for indice in range(mini(10, inimigos.size())):
			if str(inimigos[indice].get("id", "")) == alvo_selecionado_id:
				var posicao_nome: Vector2 = posicoes[indice] + Vector2(0, -28)
				draw_string(fonte, posicao_nome, str(inimigos[indice].get("nome", "Criatura")), HORIZONTAL_ALIGNMENT_CENTER, 110, 9, Color("#f0b3a0"))



## Indica que o monstro está acima da arena, sem revelar sua posição exata como alvo atingível.
func _desenhar_sinal_voo_fora_da_arena(posicao: Vector2, indice: int) -> void:
	var x := clampf(posicao.x + sin(_tempo * 1.7 + indice) * 18.0, size.x * 0.60, size.x * 0.94)
	var y := size.y * 0.16 + sin(_tempo * 2.1 + indice * 0.7) * 3.0
	var centro := Vector2(x, y)
	var pulso := 0.75 + sin(_tempo * 3.2 + indice) * 0.12
	draw_arc(centro, 8.0 * pulso, PI * 0.12, PI * 0.88, 18, Color("#d6dce4", 0.62), 1.5)
	draw_arc(centro, 8.0 * pulso, PI * 1.12, PI * 1.88, 18, Color("#d6dce4", 0.62), 1.5)
	draw_circle(centro + Vector2(0, 1), 1.5, Color("#f2d9a0", 0.7))

## O retorno ganha velocidade visual e trilhas diagonais; o dano continua no servidor.
func _desenhar_rastro_aereo(posicao: Vector2, indice: int, estado: String) -> void:
	var direcao := -1.0
	var intensidade := 1.0 if estado == "mergulhando" else 0.55
	for linha in range(3):
		var deslocamento := Vector2(10.0 + linha * 4.0, -5.0 + linha * 3.0)
		var inicio := posicao + deslocamento * direcao
		var fim := inicio + Vector2(10.0, -8.0) * intensidade
		draw_line(inicio, fim, Color(0.82, 0.88, 0.94, 0.30 - linha * 0.06), 1.2)

## Rajada de fogo e rasante são desenhados a partir dos eventos confirmados.
func _desenhar_efeitos_aereos(posicoes: Array, heroi: Vector2) -> void:
	for efeito in _efeitos_aereos_visuais:
		var origem := Vector2(size.x * 0.75, size.y * 0.45)
		var origem_id := str(efeito.get("origemId", ""))
		for indice in range(mini(inimigos.size(), posicoes.size())):
			if str(inimigos[indice].get("id", "")) == origem_id:
				origem = posicoes[indice] + Vector2(0, -8)
				break
		var progresso := clampf(float(efeito.get("idade", 0.0)) / 0.95, 0.0, 1.0)
		if str(efeito.get("tipo", "")) == "fogo":
			var ponta := heroi + Vector2(-5, -5)
			var vetor := ponta - origem
			var perpendicular := Vector2(-vetor.y, vetor.x).normalized()
			var pontos: PackedVector2Array = []
			for passo in range(9):
				var t := float(passo) / 8.0
				var ondulacao := sin(_tempo * 19.0 + float(passo) * 1.7) * (2.0 + 5.0 * t)
				pontos.append(origem + vetor * t + perpendicular * ondulacao)
			for passo in range(pontos.size() - 1):
				var largura := lerpf(10.0, 2.0, float(passo) / 8.0) * (1.0 - progresso * 0.35)
				draw_line(pontos[passo], pontos[passo + 1], Color(0.88, 0.24, 0.08, 0.78 * (1.0 - progresso)), largura)
				draw_line(pontos[passo], pontos[passo + 1], Color(1.0, 0.76, 0.28, 0.88 * (1.0 - progresso)), maxf(1.0, largura * 0.38))
			for centelha in range(7):
				var t := fmod(float(centelha) * 0.137 + progresso * 0.7, 1.0)
				var ponto := origem + vetor * t + perpendicular * sin(_tempo * 13.0 + centelha) * 6.0
				draw_circle(ponto, 1.0 + (centelha % 3), Color(1.0, 0.48, 0.12, 0.75 * (1.0 - progresso)))
		else:
			var meio := origem.lerp(heroi, progresso)
			draw_line(origem, meio, Color("#e7edf5", 0.48 * (1.0 - progresso)), 3.0)
			draw_arc(meio, 9.0 + progresso * 8.0, 0.0, TAU, 24, Color("#f3d49a", 0.55 * (1.0 - progresso)), 1.5)

func _desenhar_cenario_arena(area: Rect2) -> void:
	var dados_cenario: Dictionary = inimigos[0] if not inimigos.is_empty() and inimigos[0] is Dictionary else {}
	match obter_ecossistema_arena(dados_cenario):
		"floresta_arcana":
			_desenhar_cenario_floresta(area)
		"montanhas_gelidas":
			_desenhar_cenario_montanhas(area)
		"imperio":
			_desenhar_cenario_imperio(area)
		"sombras":
			_desenhar_cenario_sombras(area)
		"deserto_ancestral":
			_desenhar_cenario_deserto(area)
		"mar_eternal":
			_desenhar_cenario_mar(area)
		_:
			_desenhar_cenario_central(area)

## A identidade do campo vem dos dados reais da criatura, nunca do nome sorteado.
static func obter_ecossistema_arena(dados_inimigo: Dictionary) -> String:
	var ecossistema := str(dados_inimigo.get("ecossistemaId", "")).strip_edges().to_lower()
	var permitidos := ["montanhas_gelidas", "floresta_arcana", "imperio", "central", "sombras", "deserto_ancestral", "mar_eternal"]
	if permitidos.has(ecossistema):
		return ecossistema
	var contexto := "%s %s %s" % [
		str(dados_inimigo.get("bioma", "")).to_lower(),
		str(dados_inimigo.get("habitat", "")).to_lower(),
		str(dados_inimigo.get("ecossistema", "")).to_lower()
	]
	if "montanha" in contexto or "neve" in contexto or "gelad" in contexto or "glacial" in contexto:
		return "montanhas_gelidas"
	if "floresta" in contexto or "bosque" in contexto or "mata arcana" in contexto:
		return "floresta_arcana"
	if "deserto" in contexto or "duna" in contexto or "oasis" in contexto or "oásis" in contexto:
		return "deserto_ancestral"
	if "mar" in contexto or "oceano" in contexto or "recife" in contexto or "costeiro" in contexto:
		return "mar_eternal"
	if "sombra" in contexto or "abismo" in contexto or "corrompid" in contexto:
		return "sombras"
	if "imperio" in contexto or "império" in contexto or "cidade" in contexto or "muralha" in contexto:
		return "imperio"
	return "central"

## Arena vista de cima: o chão ocupa todo o quadro e os elementos são vistos em planta,
## mantendo a mesma leitura espacial do mapa de exploração.
func _desenhar_luz_celeste_superior(area: Rect2) -> void:
	var periodo := str(contexto_celeste.get("periodo", "dia"))
	var evento: Dictionary = contexto_celeste.get("eventoCeleste", {})
	var evento_id := str(evento.get("id", "nenhum"))
	var centro := Vector2(area.size.x * 0.91, area.size.y * 0.12)
	if periodo in ["noite", "madrugada", "crepusculo"]:
		for i in range(12):
			var x := fposmod(float(i * 71 + 17), maxf(1.0, area.size.x))
			var y := fposmod(float(i * 29 + 11), maxf(1.0, area.size.y * 0.42))
			draw_circle(Vector2(x, y), 0.7 + float(i % 2) * 0.45, Color("#e4eaff", 0.42 + absf(sin(_tempo + float(i))) * 0.3))
	if periodo == "dia":
		draw_circle(centro, 19.0, Color("#ffe7a1", 0.12))
		draw_circle(centro, 8.0, Color("#fff0b5", 0.82))
	else:
		var cor_lua := Color("#e7e6d6")
		if "lua_de_sangue" in evento_id:
			cor_lua = Color("#d94d55")
		elif "lua_azul" in evento_id:
			cor_lua = Color("#83c7ff")
		elif "lua_negra" in evento_id or "eclipse" in evento_id:
			cor_lua = Color("#6d7182")
		draw_circle(centro, 16.0, Color(cor_lua, 0.12))
		draw_circle(centro, 7.0, cor_lua)
		if "eclipse" in evento_id:
			draw_circle(centro + Vector2(5, -2), 7.0, Color("#171827"))
			draw_arc(centro, 11.0, 0.0, TAU, 32, Color("#d5a95e", 0.9), 1.5)
	if "aurora_arcana" in evento_id:
		for faixa in range(2):
			var y := 8.0 + float(faixa) * 7.0 + sin(_tempo * 0.7 + float(faixa)) * 2.0
			draw_arc(Vector2(area.size.x * 0.45, y), area.size.x * (0.25 + float(faixa) * 0.06), 0.1, PI - 0.1, 36, Color("#72e0c4", 0.34), 2.0)


func _desenhar_cenario_superior(area: Rect2) -> void:
	var ecossistema := obter_ecossistema_arena(inimigos[0] if not inimigos.is_empty() and inimigos[0] is Dictionary else {})
	var noite := str(contexto_celeste.get("periodo", "dia")) in ["noite", "madrugada"]
	var base := Color("#405b3d")
	var claro := Color("#71885a")
	var escuro := Color("#263b2d")
	match ecossistema:
		"floresta_arcana":
			base = Color("#263f32") if noite else Color("#405b3d")
			claro = Color("#456d49") if noite else Color("#78945b")
			escuro = Color("#172c25") if noite else Color("#2c4932")
		"montanhas_gelidas":
			base = Color("#526b79") if noite else Color("#a8c0c4")
			claro = Color("#a9c3c8") if noite else Color("#e0e8df")
			escuro = Color("#344b5b") if noite else Color("#718c98")
		"imperio":
			base = Color("#625c51") if noite else Color("#a49a82")
			claro = Color("#928875") if noite else Color("#d0c19e")
			escuro = Color("#373d42") if noite else Color("#716a5e")
		"sombras":
			base = Color("#28283b") if noite else Color("#45435a")
			claro = Color("#51496e") if noite else Color("#77718e")
			escuro = Color("#171827")
		"deserto_ancestral":
			base = Color("#796044") if noite else Color("#b99a62")
			claro = Color("#b18c55") if noite else Color("#e0c181")
			escuro = Color("#514332") if noite else Color("#927348")
		"mar_eternal":
			base = Color("#244d58") if noite else Color("#4b8a8d")
			claro = Color("#36727a") if noite else Color("#82b7a9")
			escuro = Color("#183944") if noite else Color("#32636b")
	draw_rect(area, base, true)
	var largura := area.size.x
	var altura := area.size.y
	# Variação de solo em padrão irregular, sem linhas de horizonte ou perspectiva lateral.
	for linha in range(7):
		for coluna in range(12):
			var x := largura * (float(coluna) + (0.5 if linha % 2 == 0 else 0.0)) / 12.0
			var y := altura * (float(linha) + 0.5) / 7.0
			var deslocamento := float((linha * 17 + coluna * 11) % 9) - 4.0
			var centro := Vector2(x + deslocamento, y - deslocamento * 0.55)
			var raio := 5.0 + float((linha * 3 + coluna * 5) % 7)
			draw_circle(centro, raio, Color(claro, 0.13 if noite else 0.20))
			draw_arc(centro + Vector2(-1.0, -1.0), raio * 0.72, 0.0, TAU * 0.78, 12, Color(escuro, 0.22), 1.0)
	# Elementos do bioma vistos de cima: copas, pedras, ruínas, dunas ou recifes.
	for indice in range(9):
		var x := largura * (0.06 + float((indice * 7) % 9) * 0.105)
		var y := altura * (0.10 + float((indice * 5) % 8) * 0.105)
		var centro := Vector2(x, y)
		match ecossistema:
			"floresta_arcana":
				draw_circle(centro + Vector2(2, 3), 13.0, Color("#101e19", 0.42))
				draw_circle(centro, 11.0 + float(indice % 3) * 2.0, escuro)
				draw_arc(centro + Vector2(-2, -2), 8.0, PI, TAU, 16, Color(claro, 0.75), 2.0)
			"montanhas_gelidas":
				draw_colored_polygon(PackedVector2Array([centro + Vector2(-13, 4), centro + Vector2(-5, -12), centro + Vector2(10, -8), centro + Vector2(14, 7), centro + Vector2(-3, 12)]), escuro)
				draw_line(centro + Vector2(-5, -7), centro + Vector2(4, -2), claro, 2.0)
			"imperio":
				draw_rect(Rect2(centro - Vector2(11, 9), Vector2(22, 18)), escuro, true)
				draw_rect(Rect2(centro - Vector2(8, 6), Vector2(16, 12)), claro, true)
			"sombras":
				draw_circle(centro, 14.0, Color("#171525", 0.75))
				draw_arc(centro, 11.0, _tempo * 0.12, _tempo * 0.12 + TAU * 0.8, 20, Color("#8d6cc4", 0.42), 1.5)
			"deserto_ancestral":
				draw_arc(centro, 17.0, 0.2, PI + 0.7, 20, Color("#e5c17b", 0.55), 3.0)
				draw_arc(centro + Vector2(4, 3), 12.0, PI, TAU, 16, Color(escuro, 0.35), 2.0)
			"mar_eternal":
				draw_arc(centro, 13.0, _tempo * 0.1, _tempo * 0.1 + TAU * 0.8, 20, Color("#a6e4d7", 0.52), 2.0)
				draw_circle(centro, 4.0, Color("#d0e5c4", 0.35))
			_:
				draw_circle(centro, 8.0, escuro)
				draw_arc(centro, 8.0, PI, TAU, 16, Color(claro, 0.6), 1.5)
	# A arena recebe marcas circulares discretas, não um horizonte de paisagem.
	draw_arc(area.get_center(), minf(largura, altura) * 0.30, 0.0, TAU, 48, Color(claro, 0.16), 2.0)
	draw_arc(area.get_center(), minf(largura, altura) * 0.18, 0.0, TAU, 48, Color(escuro, 0.20), 1.5)


func _desenhar_cenario_floresta(area: Rect2) -> void:
	var largura := area.size.x
	var altura := area.size.y
	var horizonte := altura * 0.57
	var noite := str(contexto_celeste.get("periodo", "dia")) in ["noite", "madrugada"]
	var fundo := Color("#18372f") if noite else Color("#668767")
	var copa_escura := Color("#102a26") if noite else Color("#345b3b")
	var copa_luz := Color("#315b45") if noite else Color("#78955d")
	var tronco := Color("#352c27") if noite else Color("#624b35")
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, horizonte + 12), Vector2(largura * 0.14, horizonte - 23),
		Vector2(largura * 0.30, horizonte + 2), Vector2(largura * 0.48, horizonte - 17),
		Vector2(largura * 0.68, horizonte + 3), Vector2(largura * 0.86, horizonte - 25),
		Vector2(largura, horizonte + 10), Vector2(largura, altura), Vector2(0, altura)
	]), fundo)
	for arvore in range(8):
		var x := largura * (0.025 + float(arvore) * 0.137)
		var base_y := horizonte + float(arvore % 3) * 5.0
		var escala := 0.72 + float((arvore * 3) % 5) * 0.11
		var topo := base_y - (37.0 + float(arvore % 4) * 9.0) * escala
		draw_rect(Rect2(Vector2(x - 3.0 * escala, topo + 13.0 * escala), Vector2(6.0 * escala, base_y - topo)), tronco, true)
		for copa in range(3):
			var deslocamento := float(copa - 1) * 10.0 * escala
			var centro := Vector2(x + deslocamento, topo + float(copa % 2) * 8.0 * escala)
			draw_circle(centro, (14.0 - float(copa) * 1.5) * escala, copa_escura)
			draw_arc(centro + Vector2(-2, -2), 11.0 * escala, PI, TAU - 0.25, 18, Color(copa_luz, 0.52), 1.5)
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, horizonte + 23), Vector2(largura * 0.20, horizonte + 13),
		Vector2(largura * 0.42, horizonte + 25), Vector2(largura * 0.68, horizonte + 12),
		Vector2(largura, horizonte + 21), Vector2(largura, altura), Vector2(0, altura)
	]), Color("#1d3027") if noite else Color("#465b36"))
	for raiz in range(9):
		var x := largura * (0.06 + float(raiz) * 0.11)
		var y := altura * (0.75 + float(raiz % 3) * 0.06)
		draw_line(Vector2(x - 10, y + 4), Vector2(x + 7, y - 5), Color("#8b7849", 0.44), 2.0)
		draw_line(Vector2(largura * 0.5, horizonte + 18), Vector2(x, altura), Color("#a9a06a", 0.17), 1.0)
	for vaga_lume in range(7):
		var p := Vector2(largura * (0.12 + float(vaga_lume) * 0.12), horizonte - 18.0 - float(vaga_lume % 3) * 12.0)
		draw_circle(p, 2.0, Color("#c7ef9a", 0.16 if noite else 0.08))
		draw_circle(p, 0.8, Color("#dfffb2", 0.8 if noite else 0.38))

func _desenhar_cenario_montanhas(area: Rect2) -> void:
	var largura := area.size.x
	var altura := area.size.y
	var horizonte := altura * 0.58
	var noite := str(contexto_celeste.get("periodo", "dia")) in ["noite", "madrugada"]
	var montanha_fundo := Color("#34485d") if noite else Color("#91a7b3")
	var montanha_perto := Color("#24394d") if noite else Color("#718995")
	var neve := Color("#d7e5e9") if noite else Color("#f0f5ed")
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, horizonte + 8), Vector2(largura * 0.17, horizonte - 49),
		Vector2(largura * 0.31, horizonte - 4), Vector2(largura * 0.52, horizonte - 65),
		Vector2(largura * 0.73, horizonte + 1), Vector2(largura * 0.88, horizonte - 42),
		Vector2(largura, horizonte + 6), Vector2(largura, altura), Vector2(0, altura)
	]), montanha_fundo)
	for pico in [Vector2(largura * 0.17, horizonte - 49), Vector2(largura * 0.52, horizonte - 65), Vector2(largura * 0.88, horizonte - 42)]:
		draw_colored_polygon(PackedVector2Array([
			pico, pico + Vector2(-13, 20), pico + Vector2(-3, 13),
			pico + Vector2(4, 22), pico + Vector2(14, 20)
		]), neve)
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, horizonte + 17), Vector2(largura * 0.22, horizonte - 10),
		Vector2(largura * 0.43, horizonte + 12), Vector2(largura * 0.67, horizonte - 17),
		Vector2(largura, horizonte + 13), Vector2(largura, altura), Vector2(0, altura)
	]), montanha_perto)
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, horizonte + 31), Vector2(largura * 0.5, horizonte + 19),
		Vector2(largura, horizonte + 29), Vector2(largura, altura), Vector2(0, altura)
	]), Color("#526b7a") if noite else Color("#c4d4d2"))
	for pinheiro in range(7):
		var x := largura * (0.04 + float(pinheiro) * 0.15)
		var base_y := horizonte + 19.0 + float(pinheiro % 2) * 7.0
		var h := 16.0 + float(pinheiro % 3) * 4.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(x, base_y - h), Vector2(x - 8, base_y - h * 0.48),
			Vector2(x - 4, base_y - h * 0.48), Vector2(x - 11, base_y - 2),
			Vector2(x + 11, base_y - 2), Vector2(x + 4, base_y - h * 0.48),
			Vector2(x + 8, base_y - h * 0.48)
		]), Color("#1d3840") if noite else Color("#355b50"))
	for trilha in range(6):
		var x := largura * (0.12 + float(trilha) * 0.15)
		draw_line(Vector2(largura * 0.5, horizonte + 26), Vector2(x, altura), Color("#e7f0f1", 0.22), 1.2)
		draw_line(Vector2(x, altura * 0.84), Vector2(x + 7, altura * 0.82), Color("#ffffff", 0.5), 1.0)

func _desenhar_cenario_imperio(area: Rect2) -> void:
	var largura := area.size.x
	var altura := area.size.y
	var horizonte := altura * 0.57
	var noite := str(contexto_celeste.get("periodo", "dia")) in ["noite", "madrugada"]
	var pedra := Color("#313d4b") if noite else Color("#9a927f")
	var luz := Color("#7e8b98") if noite else Color("#d3c19a")
	var sombra := Color("#1c2835") if noite else Color("#625d55")
	draw_rect(Rect2(Vector2(0, horizonte - 38), Vector2(largura, 55)), sombra, true)
	for torre in [0, 1]:
		var x := largura * (0.10 if torre == 0 else 0.78)
		draw_rect(Rect2(Vector2(x, horizonte - 82), Vector2(largura * 0.12, 95)), pedra, true)
		draw_rect(Rect2(Vector2(x - 5, horizonte - 87), Vector2(largura * 0.13, 9)), luz, true)
		for ameia in range(3):
			draw_rect(Rect2(Vector2(x + 5 + float(ameia) * largura * 0.035, horizonte - 93), Vector2(8, 12)), pedra, true)
		draw_rect(Rect2(Vector2(x + 12, horizonte - 58), Vector2(6, 15)), Color("#d7b879", 0.8), true)
		draw_line(Vector2(x + largura * 0.06, horizonte - 80), Vector2(x + largura * 0.06, horizonte - 105), luz, 1.5)
		draw_colored_polygon(PackedVector2Array([
			Vector2(x + largura * 0.06, horizonte - 105),
			Vector2(x + largura * 0.06 + 15, horizonte - 99),
			Vector2(x + largura * 0.06, horizonte - 93)
		]), Color("#a74e47"))
	draw_arc(Vector2(largura * 0.5, horizonte + 12), 38.0, PI, TAU, 32, luz, 4.0)
	draw_rect(Rect2(Vector2(0, horizonte + 15), Vector2(largura, altura - horizonte)), sombra, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, horizonte + 16), Vector2(largura * 0.5, horizonte + 5),
		Vector2(largura, horizonte + 16), Vector2(largura, altura), Vector2(0, altura)
	]), pedra)
	for linha in range(1, 7):
		var progresso := float(linha) / 7.0
		var y := lerpf(horizonte + 22.0, altura, progresso)
		draw_line(Vector2(0, y), Vector2(largura, y - 2), Color(luz, 0.3), 1.0 + progresso)
	for coluna in range(9):
		var x := float(coluna) * largura / 8.0
		draw_line(Vector2(largura * 0.5, horizonte + 18), Vector2(x, altura), Color(luz, 0.25), 1.0)

func _desenhar_cenario_sombras(area: Rect2) -> void:
	var largura := area.size.x
	var altura := area.size.y
	var horizonte := altura * 0.57
	var noite := str(contexto_celeste.get("periodo", "dia")) in ["noite", "madrugada"]
	var rocha := Color("#211c32") if noite else Color("#4c405d")
	var cristal := Color("#63427e") if noite else Color("#79618c")
	var brilho := Color("#a46be8", 0.42) if noite else Color("#c49be5", 0.32)
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, horizonte + 14), Vector2(largura * 0.12, horizonte - 56),
		Vector2(largura * 0.22, horizonte - 4), Vector2(largura * 0.36, horizonte - 73),
		Vector2(largura * 0.49, horizonte + 2), Vector2(largura * 0.66, horizonte - 51),
		Vector2(largura * 0.82, horizonte - 7), Vector2(largura, horizonte - 48),
		Vector2(largura, altura), Vector2(0, altura)
	]), rocha)
	for espinho in range(6):
		var x := largura * (0.08 + float(espinho) * 0.17)
		var h := 24.0 + float((espinho * 3) % 5) * 9.0
		var base_y := horizonte + 15.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - 10, base_y), Vector2(x - 3, base_y - h * 0.68),
			Vector2(x, base_y - h), Vector2(x + 7, base_y - h * 0.55),
			Vector2(x + 12, base_y)
		]), cristal)
		draw_line(Vector2(x, base_y - h + 5), Vector2(x + 4, base_y - 7), brilho, 1.4)
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, horizonte + 22), Vector2(largura * 0.5, horizonte + 13),
		Vector2(largura, horizonte + 24), Vector2(largura, altura), Vector2(0, altura)
	]), Color("#151321") if noite else Color("#30283a"))
	for fissura in range(8):
		var x := largura * (0.08 + float(fissura) * 0.12)
		draw_line(Vector2(x, altura * 0.76), Vector2(x + 9, altura * 0.88), brilho, 1.3)
		draw_line(Vector2(x + 9, altura * 0.88), Vector2(x + 4, altura * 0.98), brilho, 1.0)
	draw_arc(Vector2(largura * 0.5, altura * 0.79), largura * 0.22, PI + 0.2, TAU - 0.2, 36, Color("#8555aa", 0.16), 3.0)

func _desenhar_cenario_deserto(area: Rect2) -> void:
	var largura := area.size.x
	var altura := area.size.y
	var horizonte := altura * 0.58
	var noite := str(contexto_celeste.get("periodo", "dia")) in ["noite", "madrugada"]
	var duna_distante := Color("#8c6b63") if noite else Color("#d1a36f")
	var duna_perto := Color("#5e4a4c") if noite else Color("#b98251")
	var areia := Color("#4a4143") if noite else Color("#d6aa72")
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, horizonte + 9), Vector2(largura * 0.17, horizonte - 25),
		Vector2(largura * 0.37, horizonte + 6), Vector2(largura * 0.58, horizonte - 20),
		Vector2(largura * 0.79, horizonte + 7), Vector2(largura, horizonte - 14),
		Vector2(largura, altura), Vector2(0, altura)
	]), duna_distante)
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, horizonte + 24), Vector2(largura * 0.22, horizonte + 8),
		Vector2(largura * 0.48, horizonte + 27), Vector2(largura * 0.75, horizonte + 5),
		Vector2(largura, horizonte + 25), Vector2(largura, altura), Vector2(0, altura)
	]), duna_perto)
	for monolito in [0, 1]:
		var x := largura * (0.18 if monolito == 0 else 0.79)
		var topo := horizonte - (44.0 if monolito == 0 else 33.0)
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - 9, horizonte + 17), Vector2(x - 6, topo + 5),
			Vector2(x, topo), Vector2(x + 8, topo + 7), Vector2(x + 11, horizonte + 17)
		]), areia.darkened(0.35))
		draw_line(Vector2(x - 3, topo + 9), Vector2(x - 5, horizonte + 12), Color("#edc18a", 0.48), 1.5)
	for ondulacao in range(6):
		var y := horizonte + 29.0 + float(ondulacao) * 10.0
		draw_arc(Vector2(largura * 0.53, y), largura * (0.2 + float(ondulacao) * 0.04), PI + 0.1, TAU - 0.1, 40, Color("#f2d1a0", 0.18 + float(ondulacao) * 0.025), 1.2)
	for trilha in range(7):
		var x := largura * (0.08 + float(trilha) * 0.14)
		draw_line(Vector2(largura * 0.5, horizonte + 24), Vector2(x, altura), Color("#f5d6a5", 0.23), 1.0)

func _desenhar_cenario_mar(area: Rect2) -> void:
	var largura := area.size.x
	var altura := area.size.y
	var horizonte := altura * 0.53
	var noite := str(contexto_celeste.get("periodo", "dia")) in ["noite", "madrugada"]
	var mar_fundo := Color("#193c58") if noite else Color("#3d91a7")
	var mar_claro := Color("#387b91") if noite else Color("#78c2c0")
	var areia := Color("#4a5051") if noite else Color("#c5ae83")
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, horizonte + 6), Vector2(largura * 0.15, horizonte - 25),
		Vector2(largura * 0.31, horizonte - 2), Vector2(largura * 0.49, horizonte + 5),
		Vector2(largura * 0.67, horizonte - 18), Vector2(largura * 0.83, horizonte + 4),
		Vector2(largura, horizonte - 16), Vector2(largura, altura), Vector2(0, altura)
	]), mar_fundo)
	draw_rect(Rect2(Vector2(0, horizonte + 8), Vector2(largura, altura - horizonte)), mar_fundo, true)
	for ondulacao in range(8):
		var y := horizonte + 9.0 + float(ondulacao) * 8.0
		var inicio := largura * (0.06 + float(ondulacao % 3) * 0.13)
		draw_arc(Vector2(inicio, y), largura * (0.12 + float(ondulacao % 4) * 0.025), 0.05, PI - 0.05, 36, Color(mar_claro, 0.32 - float(ondulacao) * 0.018), 1.5)
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, horizonte + 31), Vector2(largura * 0.18, horizonte + 24),
		Vector2(largura * 0.38, horizonte + 35), Vector2(largura * 0.64, horizonte + 25),
		Vector2(largura * 0.82, horizonte + 37), Vector2(largura, horizonte + 26),
		Vector2(largura, altura), Vector2(0, altura)
	]), areia)
	for espuma in range(7):
		var x := largura * (0.08 + float(espuma) * 0.14)
		var y := horizonte + 32.0 + float(espuma % 3) * 2.0
		draw_arc(Vector2(x, y), 13.0, PI + 0.1, TAU - 0.1, 20, Color("#c8ecdf", 0.46), 1.4)
	for reflexo in range(6):
		var x := largura * (0.22 + float(reflexo) * 0.11)
		draw_line(Vector2(x, altura * 0.73), Vector2(x + 5, altura * 0.75), Color("#b8e4e5", 0.18), 1.0)

func _desenhar_cenario_central(area: Rect2) -> void:
	var largura := area.size.x
	var altura := area.size.y
	var horizonte := altura * 0.57
	var noite := str(contexto_celeste.get("periodo", "dia")) in ["noite", "madrugada"]
	var pedra_distante := Color("#273341") if noite else Color("#68706b")
	var pedra_sombra := Color("#17232f") if noite else Color("#454b4a")
	var pedra_luz := Color("#756a5a") if noite else Color("#9c8a70")

	# Silhuetas de muralhas, pináculos e montanhas dão profundidade à arena.
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, horizonte + 10), Vector2(largura * 0.10, horizonte - 34),
		Vector2(largura * 0.20, horizonte - 5), Vector2(largura * 0.31, horizonte - 46),
		Vector2(largura * 0.43, horizonte + 2), Vector2(largura * 0.58, horizonte - 30),
		Vector2(largura * 0.70, horizonte + 1), Vector2(largura * 0.84, horizonte - 39),
		Vector2(largura, horizonte + 8), Vector2(largura, altura), Vector2(0, altura)
	]), pedra_distante)
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, horizonte + 12), Vector2(largura * 0.18, horizonte + 4),
		Vector2(largura * 0.34, horizonte + 16), Vector2(largura * 0.50, horizonte + 2),
		Vector2(largura * 0.69, horizonte + 17), Vector2(largura * 0.84, horizonte + 5),
		Vector2(largura, horizonte + 14), Vector2(largura, altura), Vector2(0, altura)
	]), pedra_sombra)

	# Colunas antigas, com capitéis partidos e fendas esculpidas.
	for lado in [-1, 1]:
		var x := largura * 0.075 if lado < 0 else largura * 0.865
		var topo := horizonte - altura * 0.34
		draw_rect(Rect2(Vector2(x, topo), Vector2(largura * 0.045, altura * 0.42)), pedra_sombra, true)
		draw_rect(Rect2(Vector2(x + 4, topo + 3), Vector2(3, altura * 0.38)), pedra_luz.darkened(0.38), true)
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - 5, topo + 2), Vector2(x + 7, topo - 7),
			Vector2(x + largura * 0.05, topo + 1), Vector2(x + largura * 0.045, topo + 8),
			Vector2(x - 2, topo + 8)
		]), pedra_luz)
		draw_line(Vector2(x + largura * 0.022, topo + altura * 0.19), Vector2(x + largura * 0.014, topo + altura * 0.27), pedra_distante.lightened(0.3), 1.2)

	# Piso em perspectiva: juntas convergindo ao horizonte e placas irregulares.
	for linha in range(1, 6):
		var progresso := float(linha) / 6.0
		var y := lerpf(horizonte + 5.0, altura + 8.0, progresso)
		draw_line(Vector2(0, y), Vector2(largura, y - 3.0), Color(pedra_luz, 0.20 + progresso * 0.12), 1.0)
	for coluna in range(9):
		var x := float(coluna) * largura / 8.0
		draw_line(Vector2(largura * 0.5, horizonte + 8), Vector2(x, altura), Color(pedra_luz, 0.18), 1.0)
	for lasca in range(7):
		var x_lasca := largura * (0.12 + float(lasca) * 0.125)
		var y_lasca := altura * (0.77 + float(lasca % 3) * 0.055)
		draw_line(Vector2(x_lasca, y_lasca), Vector2(x_lasca + 13, y_lasca - 2), Color("#c5ae86", 0.22), 1.0)

	# Brasas nas laterais dão escala e profundidade sem encobrir os combatentes.
	for lado in [-1, 1]:
		var x_brasa := largura * 0.15 if lado < 0 else largura * 0.82
		var y_brasa := horizonte - 7
		draw_circle(Vector2(x_brasa, y_brasa), 9.0, Color("#d99a55", 0.12))
		draw_circle(Vector2(x_brasa, y_brasa), 3.0, Color("#ffc77a", 0.88))
		draw_colored_polygon(PackedVector2Array([
			Vector2(x_brasa, y_brasa - 11), Vector2(x_brasa + 3, y_brasa - 5),
			Vector2(x_brasa + 1, y_brasa), Vector2(x_brasa - 3, y_brasa - 4)
		]), Color("#f2b45f", 0.88))

func _desenhar_ceu_da_arena(area: Rect2) -> void:
	var periodo := str(contexto_celeste.get("periodo", "dia"))
	var evento: Dictionary = contexto_celeste.get("eventoCeleste", {})
	var evento_id := str(evento.get("id", "nenhum"))
	var base := Color("#5b91bd")
	match periodo:
		"crepusculo": base = Color("#bd795e")
		"noite": base = Color("#111b35")
		"madrugada": base = Color("#293957")
	draw_rect(area, base, true)
	var faixa := Color("#f4bd79", 0.22) if periodo == "crepusculo" else Color("#8bb9dc", 0.12) if periodo == "dia" else Color("#7288bd", 0.12)
	for i in range(5):
		draw_rect(Rect2(0, float(i) * area.size.y * 0.13, area.size.x, area.size.y * 0.13), Color(faixa, 1.0 - float(i) * 0.17), true)
	if periodo in ["noite", "madrugada", "crepusculo"]:
		for i in range(24):
			var px := fposmod(float(i * 67 + 23), maxf(1.0, area.size.x))
			var py := fposmod(float(i * 31 + 9), maxf(1.0, area.size.y * 0.52))
			var brilho := 0.45 + 0.35 * absf(sin(_tempo * 1.7 + float(i)))
			draw_circle(Vector2(px, py), 0.8 + float(i % 3) * 0.35, Color("#e4eaff", brilho))
	if periodo == "dia":
		draw_circle(Vector2(area.size.x * 0.82, area.size.y * 0.2), 15.0, Color("#ffe7a1", 0.18))
		draw_circle(Vector2(area.size.x * 0.82, area.size.y * 0.2), 8.0, Color("#fff0b5"))
	else:
		var lua := Vector2(area.size.x * 0.82, area.size.y * 0.2)
		var cor_lua := Color("#e7e6d6")
		if "lua_de_sangue" in evento_id:
			cor_lua = Color("#d94d55")
		elif "lua_azul" in evento_id:
			cor_lua = Color("#83c7ff")
		elif "lua_negra" in evento_id or "eclipse" in evento_id:
			cor_lua = Color("#6d7182")
		draw_circle(lua, 12.0, Color(cor_lua, 0.2))
		draw_circle(lua, 7.0, cor_lua)
		if "eclipse" in evento_id:
			draw_circle(lua + Vector2(5, -2), 7.0, Color("#111522"))
			draw_arc(lua, 11.0, 0.0, TAU, 32, Color("#d5a95e", 0.9), 1.5)
	if "aurora_arcana" in evento_id:
		for faixa_aurora in range(3):
			var y := 12.0 + float(faixa_aurora) * 8.0 + sin(_tempo * 0.7 + float(faixa_aurora)) * 3.0
			draw_arc(Vector2(area.size.x * 0.45, y), area.size.x * (0.3 + float(faixa_aurora) * 0.06), 0.1, PI - 0.1, 36, Color("#72e0c4", 0.42 - float(faixa_aurora) * 0.08), 3.0)
	if "chuva_de_estrelas" in evento_id:
		for estrela in range(5):
			var x := fposmod(float(estrela * 83) + _tempo * 24.0, maxf(1.0, area.size.x))
			var y := 12.0 + float(estrela * 11)
			draw_line(Vector2(x, y), Vector2(x - 9, y + 5), Color("#fff0c4", 0.85), 1.2)


## Pré-visualizações animadas dos especiais: não alteram alcance, dano ou regras.
func _desenhar_avisos_especiais(heroi: Vector2, posicoes: Array) -> void:
	if ataques_telegrafados.is_empty():
		return
	var pulso := 0.55 + 0.45 * sin(_tempo * 7.0)
	for aviso in ataques_telegrafados:
		if not aviso is Dictionary:
			continue
		var efeito := str(aviso.get("efeito", aviso.get("id", ""))).to_lower()
		var cor_aviso := Color("#ffe08a", 0.72 + pulso * 0.22)
		match efeito:
			"imobilizacao", "constricao":
				# Anéis incompletos antecipam as voltas da serpente ao redor do herói.
				for volta in range(3):
					var raio := 17.0 + float(volta) * 8.0 + sin(_tempo * 5.0 + float(volta)) * 2.0
					draw_arc(heroi + Vector2(0, 1), raio, _tempo * 1.8 + float(volta) * 1.7, _tempo * 1.8 + float(volta) * 1.7 + PI * 1.45, 28, Color("#d8a64e", cor_aviso.a), 3.0)
				draw_line(heroi + Vector2(-20, 13), heroi + Vector2(-27, 21), Color("#f2cb78", cor_aviso.a), 2.0)
			"onda_area", "onda_abissal", "onda_marinha":
				# Crista azul crescente avançando do lado dos inimigos.
				var base := Vector2(size.x * 0.53, size.y * 0.69)
				var avanco := fposmod(_tempo * 0.16, 1.0)
				var crista := base + Vector2(-avanco * size.x * 0.18, -18.0 - pulso * 7.0)
				var agua := PackedVector2Array([base, crista + Vector2(-13, -10), crista + Vector2(0, -25), crista + Vector2(13, -9), base + Vector2(28, 0)])
				draw_colored_polygon(agua, Color("#2c9ed0", 0.24 + pulso * 0.13))
				draw_arc(crista, 23.0 + pulso * 5.0, PI, TAU, 24, Color("#b9f2ff", 0.9), 2.2)
				for faixa in range(2):
					draw_arc(base + Vector2(0, -float(faixa) * 5.0), 34.0 + float(faixa) * 10.0, PI + 0.2, TAU - 0.2, 24, Color("#62c9ed", 0.48), 1.5)
			"tremor_area", "tremor_tectonico", "tremor_corporal":
				# Fissuras luminosas no piso e pequenos fragmentos levantados.
				var chao := Vector2(size.x * 0.48, size.y * 0.78)
				for fissura in range(4):
					var inicio := chao + Vector2(float(fissura) * 15.0 - 22.0, 0)
					draw_line(inicio, inicio + Vector2(5, -8 - pulso * 4.0), Color("#e8b36e", 0.95), 2.0)
					draw_line(inicio + Vector2(5, -8 - pulso * 4.0), inicio + Vector2(12, -4), Color("#d18b56", 0.9), 1.8)
				for pedra in range(5):
					var x := chao.x + float(pedra) * 12.0 - 25.0
					var altura := 5.0 + fposmod(float(pedra) * 3.0 + _tempo * 8.0, 7.0)
					draw_colored_polygon(PackedVector2Array([Vector2(x - 3, chao.y), Vector2(x, chao.y - altura), Vector2(x + 4, chao.y)]), Color("#b69a78", 0.9))
			"sopro_area", "sopro_elemental", "sopro_primordial":
				# O elemento do aviso colore a carga; o cone delimita a área antes do impacto.
				var elemento := _normalizar_elemento(str(aviso.get("elemento", "fogo")))
				var cor_sopro := _cor_elemento(elemento)
				var origem := Vector2(size.x * 0.64, size.y * 0.48)
				var destino := heroi + Vector2(0, -8)
				var direcao := (destino - origem).normalized()
				var lateral := Vector2(-direcao.y, direcao.x)
				var abertura := 11.0 + pulso * 10.0
				var cone_externo := PackedVector2Array([origem, destino + lateral * abertura, destino - lateral * abertura])
				var cone_interno := PackedVector2Array([origem.lerp(destino, 0.18), destino + lateral * abertura * 0.42, destino - lateral * abertura * 0.42])
				draw_colored_polygon(cone_externo, Color(cor_sopro, 0.13 + pulso * 0.12))
				draw_colored_polygon(cone_interno, Color(cor_sopro.lightened(0.35), 0.10 + pulso * 0.12))
				draw_line(origem, destino + lateral * abertura, Color(cor_sopro, 0.9), 2.2)
				draw_line(origem, destino - lateral * abertura, Color(cor_sopro.lightened(0.4), 0.9), 2.2)
				draw_arc(origem, 7.0 + pulso * 4.0, 0.0, TAU, 24, Color(cor_sopro.lightened(0.55), 0.95), 2.0)
				for particula in range(7):
					var t := fposmod(float(particula) * 0.15 + _tempo * 0.18, 1.0)
					var desvio := sin(_tempo * 9.0 + float(particula)) * abertura * t
					var ponto := origem.lerp(destino, t) + lateral * desvio
					draw_circle(ponto, 1.4 + pulso * 1.2, Color(cor_sopro.lightened(0.5), 0.92))
			_:
				# Ataques especiais sem arte específica recebem um aviso visual neutro.
				draw_arc(heroi, 28.0 + pulso * 4.0, 0.0, TAU, 28, cor_aviso, 2.0)

## Recebe o pacote visual confirmado pelo servidor; não calcula dano.
func configurar_efeito_suprema(dados: Dictionary) -> void:
	if dados.is_empty():
		return
	_suprema_efeito = dados.duplicate(true)
	_tempo_suprema = 0.0
	_impacto = 1.0
	_registrar_destruicao_cenario("tremor_tectonico", "gravidade")
	queue_redraw()

## Metadados enviados pelo servidor após um ataque normal validado.
func configurar_efeito_ataque_arma(dados: Dictionary) -> void:
	if dados.is_empty():
		return
	_efeito_arma_normal = dados.duplicate(true)
	_tempo_arma_normal = 0.0
	_impacto = 0.72
	_tempo_efeito = 0.0
	_lado_efeito = "inimigo"
	queue_redraw()

## Três rastros separados deixam legível a sequência de cortes da Santoryu.
## A geometria é visual e não participa da resolução do ataque no servidor.
func _desenhar_tracos_santoryu(centro: Vector2, progresso: float) -> void:
	var escala := obter_escala_corporal_batalha(str(dados_visuais_jogador.get("racaId", "humano"))).x
	var tracos := obter_geometria_tracos_santoryu(centro, progresso, escala)
	for traco in tracos:
		var cor: Color = traco["cor"]
		var inicio: Vector2 = traco["inicio"]
		var fim: Vector2 = traco["fim"]
		var espessura := float(traco["espessura"])
		draw_line(inicio, fim, Color(cor, cor.a * 0.22), espessura * 2.8, true)
		draw_line(inicio, fim, cor, espessura, true)
		draw_circle(fim, espessura * 0.62, Color(cor, cor.a * 0.72))

static func obter_geometria_tracos_santoryu(centro: Vector2, progresso: float, escala: float = 1.0) -> Array[Dictionary]:
	var t := clampf(progresso, 0.0, 1.0)
	var pulso := sin(t * PI)
	var deslocamento := (t - 0.5) * 18.0 * escala
	var alcance := (22.0 + pulso * 17.0) * escala
	return [
		{
			"inicio":centro + Vector2(-alcance * 0.72, 13.0 * escala + deslocamento),
			"fim":centro + Vector2(alcance * 0.78, -alcance * 0.52 + deslocamento),
			"cor":Color(0.91, 0.78, 0.55, 0.88 * (1.0 - t)),
			"espessura":2.5 * escala
		},
		{
			"inicio":centro + Vector2(-alcance * 0.82, 4.0 * escala + deslocamento),
			"fim":centro + Vector2(alcance * 0.68, -alcance * 0.78 + deslocamento),
			"cor":Color(0.80, 0.88, 0.96, 0.82 * (1.0 - t)),
			"espessura":2.0 * escala
		},
		{
			"inicio":centro + Vector2(-alcance * 0.58, -7.0 * escala + deslocamento),
			"fim":centro + Vector2(alcance * 0.92, -alcance * 0.34 + deslocamento),
			"cor":Color(0.73, 0.56, 0.91, 0.78 * (1.0 - t)),
			"espessura":1.7 * escala
		}
	]

## Efeitos curtos com silhueta própria para as armas One Piece.
## Retorna true quando o efeito foi tratado aqui.
func _desenhar_efeito_assinatura_arma(centro: Vector2, progresso: float, tipo: String, opacidade: float, cor_assinatura: Color = Color("#d8e4ee")) -> bool:
	var fade := 1.0 - progresso
	var assinatura := Color(cor_assinatura, opacidade * fade)
	var azul := assinatura
	var prata := Color("#e8f0f5", opacidade * fade)
	var rubi := assinatura
	var ouro := assinatura
	var violeta := assinatura
	match tipo:
		"corte_aquatico", "corte_chuva":
			for i in range(3):
				var raio := 12.0 + float(i) * 10.0 + progresso * 16.0
				draw_arc(centro + Vector2(0, float(i) * 2.0), raio, -0.95, 0.85, 28, Color(azul, azul.a * (1.0 - float(i) * 0.18)), 2.0)
			return true
		"corte_duplo", "corte_giratorio":
			for i in range(2):
				var deslocamento := float(i) * 9.0 - 4.5
				draw_line(centro + Vector2(-25, 14 + deslocamento), centro + Vector2(26, -16 + deslocamento), Color(prata, prata.a * (1.0 - float(i) * 0.15)), 2.5)
			return true
		"corte_rapido", "corte_fino", "corte_puro":
			for i in range(4):
				var y := centro.y - 17.0 + float(i) * 11.0
				draw_line(Vector2(centro.x - 28.0, y + 5.0), Vector2(centro.x + 24.0, y - 5.0), Color(prata, prata.a * (1.0 - float(i) * 0.16)), 1.2 + float(i % 2) * 0.5)
			return true
		"corte_azul", "corte_onda", "vento_cortante":
			for i in range(3):
				var deslocamento := float(i) * 8.0
				draw_arc(centro + Vector2(-4.0, deslocamento), 18.0 + progresso * 15.0, -0.7, 1.5, 32, azul, 2.0)
			return true
		"corte_pesado", "impacto_pesado", "impacto_metalico", "impacto_mecanico":
			for i in range(3):
				draw_arc(centro, 9.0 + float(i) * 11.0 + progresso * 12.0, 0.0, TAU, 32, Color(ouro, ouro.a * (1.0 - float(i) * 0.18)), 2.2)
			for i in range(5):
				var angulo := float(i) * TAU / 5.0
				var fim := centro + Vector2(cos(angulo), sin(angulo)) * (18.0 + progresso * 18.0)
				draw_line(centro, fim, ouro, 1.4)
			return true
		"corte_sombrio", "corte_sangrento":
			var cor := violeta if tipo == "corte_sombrio" else rubi
			draw_line(centro + Vector2(-29, 20), centro + Vector2(28, -20), Color(cor, cor.a * 0.45), 6.0)
			draw_line(centro + Vector2(-27, 18), centro + Vector2(26, -18), cor, 2.0)
			return true
		"corte_celestial", "corte_luminoso", "corte_forjado":
			draw_line(centro + Vector2(-26, 18), centro + Vector2(27, -18), ouro, 3.0)
			draw_arc(centro, 22.0 + progresso * 12.0, -0.9, 0.9, 24, Color(ouro, ouro.a * 0.7), 1.5)
			return true
		"raio_dourado", "raio_sombrio":
			for i in range(4):
				var x := centro.x - 18.0 + float(i) * 12.0
				var cor_raio := ouro if tipo == "raio_dourado" else violeta
				draw_line(Vector2(x, centro.y - 23), Vector2(x + 5, centro.y - 7), cor_raio, 2.0)
				draw_line(Vector2(x + 5, centro.y - 7), Vector2(x - 2, centro.y + 10), cor_raio, 1.5)
			return true
		"corte_petalas", "corte_crocante":
			for i in range(7):
				var angulo := float(i) * TAU / 7.0 + progresso * 2.0
				var ponto := centro + Vector2(cos(angulo), sin(angulo)) * (12.0 + progresso * 20.0)
				draw_colored_polygon(PackedVector2Array([ponto, ponto + Vector2(3, -6), ponto + Vector2(7, 1)]), Color(violeta if tipo == "corte_petalas" else ouro, opacidade * fade))
			return true
		"geada_espiritual", "impacto_gelado":
			for i in range(6):
				var angulo := float(i) * TAU / 6.0
				var fim := centro + Vector2(cos(angulo), sin(angulo)) * (20.0 + progresso * 16.0)
				draw_line(centro, fim, azul, 1.8)
				draw_circle(fim, 2.0, prata)
			return true
		"corte_aereo":
			for i in range(3):
				var deslocamento := Vector2(-20.0 + float(i) * 7.0, 12.0 - float(i) * 8.0)
				draw_line(centro + deslocamento, centro + deslocamento + Vector2(43, -27), violeta, 2.0)
			return true
		"onda_mochi", "chicote_energia", "aura_homonculus":
			for i in range(3):
				draw_arc(centro + Vector2(0, 4), 11.0 + float(i) * 9.0 + progresso * 16.0, -0.4, PI + 0.4, 32, Color(violeta, violeta.a * (1.0 - float(i) * 0.18)), 2.0)
			return true
		"impacto_zou":
			for i in range(3):
				draw_arc(centro, 10.0 + float(i) * 12.0 + progresso * 15.0, -0.5, PI + 0.5, 32, ouro, 2.4)
			return true
	return false

func _desenhar_efeito_arma_normal() -> void:
	var familia := obter_familia_arma_batalha(str(equipamentos_visuais_jogador.get("mao_principal", "")))
	var duracao := obter_duracao_golpe_visual(familia)
	var progresso := clampf(_tempo_arma_normal / duracao, 0.0, 1.0)
	var opacidade := 0.78 * (1.0 - progresso) * clampf(float(_efeito_arma_normal.get("intensidadeVisual", 0.14)), 0.05, 1.15)
	var centro := Vector2(size.x * 0.66, size.y * 0.55)
	var tipo := str(_efeito_arma_normal.get("efeito", "corte"))
	if _desenhar_efeito_assinatura_arma(centro, progresso, tipo, opacidade, Color(str(_efeito_arma_normal.get("corAssinatura", "#d8e4ee")))):
		return
	match tipo:
		"haki_do_rei":
			for i in range(3):
				var raio := 12.0 + float(i) * 9.0 + progresso * 18.0
				draw_arc(centro, raio, -0.9, PI + 0.9, 32, Color("#211b2b", opacidade), 2.2)
			for i in range(5):
				var x := centro.x - 18.0 + float(i) * 9.0
				var ponta := Vector2(x + sin(_tempo_arma_normal * 32.0 + float(i)) * 5.0, centro.y - 20.0 - float(i % 2) * 8.0)
				draw_line(Vector2(x, centro.y + 12.0), ponta, Color("#d34c65", opacidade * 0.85), 1.8)
		"tremor":
			for i in range(3):
				var raio := 10.0 + float(i) * 12.0 + progresso * 20.0
				draw_arc(centro, raio, -0.35, PI + 0.35, 40, Color("#d9f4ff", opacidade * (1.0 - float(i) * 0.16)), 2.0)
			for i in range(4):
				var x := size.x * (0.53 + float(i) * 0.065)
				draw_line(Vector2(x, size.y * 0.26), Vector2(x + sin(_tempo_arma_normal * 25.0 + float(i)) * 4.0, size.y * 0.79), Color("#b9e8f8", opacidade * 0.75), 1.5)
		"corte_negro":
			draw_line(centro + Vector2(-28.0, 19.0), centro + Vector2(28.0, -19.0), Color("#11151e", opacidade), 5.0)
			draw_line(centro + Vector2(-25.0, 21.0), centro + Vector2(25.0, -17.0), Color("#d7e3f0", opacidade * 0.8), 1.5)
		"energia_espacial":
			for i in range(2):
				draw_arc(centro, 15.0 + float(i) * 12.0 + progresso * 12.0, 0.0, TAU, 36, Color("#69c9ef", opacidade * (1.0 - float(i) * 0.25)), 2.0)
		"haki_roxo":
			draw_arc(centro, 18.0 + progresso * 16.0, 0.0, TAU, 32, Color("#a77be8", opacidade), 2.4)
		"energia_carmesim":
			draw_arc(centro, 16.0 + progresso * 14.0, -0.7, PI + 0.7, 32, Color("#d94d59", opacidade), 2.4)
		"corte_dourado":
			draw_line(centro + Vector2(-26.0, 18.0), centro + Vector2(26.0, -18.0), Color("#e9c66f", opacidade), 3.2)
			draw_arc(centro, 20.0 + progresso * 12.0, -0.8, PI + 0.8, 32, Color("#fff0b8", opacidade * 0.7), 1.4)
		"aura_negra":
			for i in range(3):
				draw_arc(centro, 12.0 + float(i) * 8.0 + progresso * 10.0, 0.0, TAU, 32, Color("#34394b", opacidade * (1.0 - float(i) * 0.18)), 2.4)
		"vento_celeste", "vento_cortante":
			for i in range(4):
				var y := centro.y - 18.0 + float(i) * 10.0
				draw_line(Vector2(centro.x - 28.0, y + 8.0), Vector2(centro.x + 25.0, y - 8.0), Color("#a9e4df", opacidade * (1.0 - float(i) * 0.12)), 1.8)
		"raio_sombrio":
			for i in range(4):
				var x := centro.x - 18.0 + float(i) * 12.0
				draw_line(Vector2(x, centro.y - 22.0), Vector2(x + 5.0, centro.y - 8.0), Color("#9b80ed", opacidade), 2.0)
				draw_line(Vector2(x + 5.0, centro.y - 8.0), Vector2(x - 2.0, centro.y + 8.0), Color("#d8c7ff", opacidade), 1.5)
		"chama_azul":
			for i in range(3):
				draw_arc(centro + Vector2(0, 4.0), 10.0 + float(i) * 8.0, PI, TAU, 24, Color("#70c9f5", opacidade * (1.0 - float(i) * 0.18)), 2.5)
		"corte_doce":
			draw_line(centro + Vector2(-25.0, 15.0), centro + Vector2(25.0, -15.0), Color("#ef9fc8", opacidade), 3.0)
			draw_circle(centro + Vector2(20.0, -13.0), 3.0, Color("#ffe0ed", opacidade))
		"corte_fino":
			draw_line(centro + Vector2(-30.0, 0.0), centro + Vector2(30.0, 0.0), Color("#dce7f0", opacidade), 1.4)
		"onda_sonica":
			for i in range(4):
				draw_arc(centro, 8.0 + float(i) * 8.0 + progresso * 12.0, -0.7, 0.7, 24, Color("#c8e8f3", opacidade * (1.0 - float(i) * 0.15)), 1.8)
		"gravidade", "energia_ancestral":
			for i in range(3):
				draw_arc(centro, 12.0 + float(i) * 9.0 + progresso * 9.0, 0.0, TAU, 32, Color("#b59ae8" if tipo == "gravidade" else "#e4c17c", opacidade * (1.0 - float(i) * 0.15)), 2.0)
		"haki_dourado":
			draw_arc(centro, 17.0 + progresso * 14.0, -0.6, PI + 0.6, 32, Color("#edcf82", opacidade), 2.8)
		"impacto_zou":
			for i in range(3):
				draw_arc(centro, 9.0 + float(i) * 11.0 + progresso * 12.0, -0.3, PI + 0.3, 32, Color("#b7c6b1", opacidade), 2.0)
		"corte_triplo":
			for i in range(3):
				var deslocamento := float(i - 1) * 7.0
				draw_line(centro + Vector2(-22.0, 13.0 + deslocamento), centro + Vector2(22.0, -13.0 + deslocamento), Color("#e8e1d4", opacidade * (1.0 - float(i) * 0.12)), 2.0)
		_:
			draw_line(centro + Vector2(-18.0, 12.0), centro + Vector2(18.0, -12.0), Color("#f2dfb7", opacidade), 2.0)
	# Marcos de maestria acrescentam técnica visual sem alterar dano ou raridade.
	var nivel_maestria := clampi(int(_efeito_arma_normal.get("nivelMaestria", 1)), 1, 50)
	var brilho_marco := clampf(opacidade * 1.8, 0.08, 0.72)
	if nivel_maestria >= 5:
		draw_line(centro + Vector2(-34.0, 22.0), centro + Vector2(34.0, -22.0), Color("#fff0c2", brilho_marco * 0.8), 1.4)
	if nivel_maestria >= 10:
		draw_line(centro + Vector2(-29.0, 27.0), centro + Vector2(29.0, -27.0), Color("#f2d58d", brilho_marco * 0.72), 1.2)
		draw_arc(centro, 25.0 + progresso * 7.0, -0.9, 0.9, 24, Color("#fff0c2", brilho_marco * 0.75), 1.3)
	if nivel_maestria >= 20:
		for anel in range(2):
			draw_arc(centro, 31.0 + float(anel) * 8.0 + progresso * 8.0, 0.0, TAU, 36, Color("#e8d6a8", brilho_marco * (0.58 - float(anel) * 0.12)), 1.2)
	if nivel_maestria >= 35:
		for particula in range(4):
			var angulo := float(particula) * TAU / 4.0 + _tempo_arma_normal * 4.0
			var ponto := centro + Vector2(cos(angulo), sin(angulo)) * (29.0 + progresso * 5.0)
			draw_circle(ponto, 2.0, Color("#fff1c8", brilho_marco * 0.85))
	if nivel_maestria >= 50:
		draw_arc(centro, 43.0 + sin(_tempo_arma_normal * 12.0) * 2.0, 0.0, TAU, 48, Color("#f7d98c", brilho_marco), 2.0)
		draw_arc(centro, 48.0, -0.8, 0.8, 24, Color("#fff4d2", brilho_marco * 0.8), 1.4)

func _desenhar_efeito_suprema() -> void:
	var progresso := clampf(_tempo_suprema / 3.2, 0.0, 1.0)
	var pulso := sin(progresso * PI)
	var centro := Vector2(size.x * 0.61, size.y * 0.57)
	var tipo := str(_suprema_efeito.get("efeito", ""))
	var cor_assinatura := Color(str(_suprema_efeito.get("corAssinatura", "#d8e4ee")))
	if tipo == "asura_triplo":
		for lamina in range(3):
			var deslocamento := float(lamina - 1) * (12.0 + progresso * 10.0)
			var inicio := centro + Vector2(-size.x * 0.28, 24.0 + deslocamento)
			var fim := centro + Vector2(size.x * 0.30, -30.0 + deslocamento)
			draw_line(inicio, fim, Color(cor_assinatura, 0.25 * (1.0 - progresso)), 9.0 - float(lamina) * 1.5)
			draw_line(inicio, fim, Color("#f4ecff", 0.92 * (1.0 - progresso)), 2.8 - float(lamina) * 0.45)
		for aura in range(3):
			draw_arc(centro, 24.0 + float(aura) * 19.0 + progresso * 35.0, -0.8, PI + 0.8, 48, Color(cor_assinatura, 0.72 * (1.0 - progresso)), 2.4)
		return
	elif tipo in ["liberacao_enma", "corte_maldito"]:
		for onda in range(5):
			var raio := 12.0 + float(onda) * 12.0 + progresso * 28.0
			draw_arc(centro, raio, -0.85, PI + 0.85, 40, Color(cor_assinatura, 0.82 * (1.0 - progresso)), 2.4)
		for estilhaço in range(9):
			var angulo := float(estilhaço) * TAU / 9.0 + progresso
			var ponta := centro + Vector2(cos(angulo), sin(angulo)) * (32.0 + progresso * 42.0)
			draw_line(centro, ponta, Color(cor_assinatura, 0.72 * (1.0 - progresso)), 1.7)
		return
	elif tipo == "sala_espacial":
		for anel in range(4):
			var raio := 18.0 + float(anel) * 17.0 + progresso * 24.0
			draw_arc(centro, raio, progresso * 2.0 + float(anel), progresso * 2.0 + float(anel) + PI * 1.55, 48, Color(cor_assinatura, 0.8 * (1.0 - progresso)), 2.0)
		draw_line(centro + Vector2(-size.x * 0.24, 0), centro + Vector2(size.x * 0.24, 0), Color("#d9f5ff", 0.7 * (1.0 - progresso)), 1.8)
		return
	elif tipo in ["corte_aquatico", "corte_chuva", "corte_duplo", "corte_giratorio", "corte_rapido", "corte_fino", "corte_puro", "corte_azul", "corte_onda", "vento_cortante", "corte_pesado", "impacto_pesado", "impacto_metalico", "impacto_mecanico", "corte_sombrio", "corte_sangrento", "corte_celestial", "corte_luminoso", "corte_forjado", "raio_dourado", "raio_sombrio", "corte_petalas", "corte_crocante", "geada_espiritual", "impacto_gelado", "corte_aereo", "onda_mochi", "chicote_energia", "aura_homonculus", "impacto_zou"]:
		_desenhar_efeito_assinatura_arma(centro, progresso, tipo, 0.9 * (1.0 - progresso), cor_assinatura)
		return
	if tipo == "terremoto_dimensional":
		# A Gura Gura distorce o espaço em camadas, como uma onda sísmica.
		for camada in range(5):
			var fase := fposmod(progresso * 1.7 + float(camada) * 0.19, 1.0)
			var raio := 14.0 + fase * size.x * 0.68
			var alpha := (1.0 - fase) * (0.48 + pulso * 0.3)
			draw_arc(centro, raio, -0.28, PI + 0.28, 64, Color("#dff8ff", alpha), 3.0 + pulso * 2.0)
			draw_arc(centro, raio * 0.78, PI + 0.5, TAU - 0.5, 48, Color("#9bd9f2", alpha * 0.55), 1.6)
		for fissura in range(9):
			var x := size.x * (0.12 + float(fissura) * 0.095)
			var deslocamento := sin(_tempo_suprema * 18.0 + float(fissura)) * (5.0 + pulso * 7.0)
			var inicio := Vector2(x, size.y * 0.16)
			var meio := Vector2(x + deslocamento, size.y * 0.48)
			var fim := Vector2(x - deslocamento * 0.7, size.y * 0.86)
			draw_line(inicio, meio, Color("#e7f8ff", 0.82 * (1.0 - progresso * 0.55)), 2.2)
			draw_line(meio, fim, Color("#a8d9ee", 0.72 * (1.0 - progresso * 0.55)), 1.8)
		for fragmento in range(14):
			var angulo := float(fragmento) * TAU / 14.0 + _tempo_suprema * 1.4
			var distancia := 22.0 + fposmod(_tempo_suprema * 95.0 + float(fragmento) * 17.0, 100.0)
			var ponto := centro + Vector2(cos(angulo), sin(angulo)) * distancia
			draw_colored_polygon(PackedVector2Array([ponto, ponto + Vector2(4, -7), ponto + Vector2(9, 2)]), Color("#c8eaff", 0.62 * (1.0 - progresso)))
	elif tipo == "golpe_do_rei" or tipo == "corte_haki":
		var cor := Color("#17131f") if tipo == "corte_haki" else Color("#b52d42")
		for raio_indice in range(4):
			draw_arc(centro, 18.0 + float(raio_indice) * 19.0 + progresso * 30.0, -0.8, PI + 0.8, 48, Color(cor, 0.85 * (1.0 - progresso)), 3.0)
		for raio in range(8):
			var angulo := float(raio) * TAU / 8.0
			var fim := centro + Vector2(cos(angulo), sin(angulo)) * (40.0 + progresso * size.x * 0.35)
			draw_line(centro, fim, Color("#f0d9ff", 0.8 * (1.0 - progresso)), 2.0)
	elif tipo == "corte_colossal":
		var inicio := Vector2(size.x * 0.2, size.y * 0.8)
		var fim := Vector2(size.x * 0.9, size.y * 0.16)
		var abertura := 12.0 + progresso * 35.0
		draw_line(inicio + Vector2(0, -abertura), fim + Vector2(0, -abertura), Color("#10151e", 0.9 * (1.0 - progresso)), 7.0)
		draw_line(inicio + Vector2(0, abertura), fim + Vector2(0, abertura), Color("#c9d8e8", 0.9 * (1.0 - progresso)), 3.0)
	else:
		for anel in range(4):
			draw_arc(centro, 16.0 + float(anel) * 16.0 + progresso * 42.0, 0.0, TAU, 40, Color("#8edcf4", 0.75 * (1.0 - progresso)), 2.0)

func _desenhar_efeito_ataque(heroi: Vector2, inimigo: Vector2) -> void:
	var alvo := heroi if _lado_efeito == "heroi" else inimigo
	var origem := inimigo if _lado_efeito == "heroi" else heroi
	var progresso := clampf(_tempo_efeito / 0.48, 0.0, 1.0)
	var opacidade := _impacto
	if _tipo_efeito == "esquiva":
		var deslocamento := Vector2(-12 if _lado_efeito == "heroi" else 12, -5)
		draw_arc(alvo + deslocamento, 12.0 + progresso * 5.0, -1.2, 1.2, 18, Color("#9bd9e8", opacidade), 2.0)
		draw_line(alvo + deslocamento + Vector2(-5, -8), alvo + deslocamento + Vector2(5, 8), Color("#d7f4ff", opacidade), 2.0)
		return
	if _tipo_efeito == "defesa":
		draw_arc(alvo + Vector2(0, -5), 18.0, PI, TAU, 24, Color("#8fb9cf", opacidade), 3.0)
		draw_line(alvo + Vector2(-12, -5), alvo + Vector2(0, -18), Color("#d7e8f0", opacidade), 2.0)
		draw_line(alvo + Vector2(0, -18), alvo + Vector2(12, -5), Color("#d7e8f0", opacidade), 2.0)
		return
	if _tipo_efeito == "magia":
		_desenhar_efeito_elemental(origem, alvo, progresso, opacidade)
		return
	if _tipo_efeito == "combo_companheiro":
		_desenhar_combo_companheiro(alvo, progresso, opacidade)
		return
	if _tipo_efeito in ["constricao", "onda_abissal", "tremor_tectonico", "sopro_elemental"]:
		_desenhar_impacto_especial(alvo, origem, progresso, opacidade)
		return
	var cor_corte := Color("#ffe2a1") if _tipo_efeito == "critico" else Color("#e9d3b2")
	var direcao := (alvo - origem).normalized()
	var centro := alvo + Vector2(0, -8)
	var abertura := 12.0 + (1.0 - progresso) * 10.0
	var corte_inicio := centro + Vector2(-abertura, -8 + progresso * 5.0)
	var corte_fim := centro + Vector2(abertura, 8 - progresso * 5.0)
	draw_line(corte_inicio, corte_fim, cor_corte * Color(1, 1, 1, opacidade), 2.5 if _tipo_efeito == "critico" else 1.8)
	draw_line(centro + Vector2(-abertura, 8), centro + Vector2(abertura, -8), Color("#fff4d5", opacidade * 0.8), 1.2)
	if _tipo_efeito == "critico":
		draw_arc(centro, 10.0 + progresso * 13.0, 0.0, TAU, 24, Color("#ffcf6b", opacidade * 0.9), 2.0)
	if _tipo_efeito == "critico":
		for i in range(4):
			var angulo := float(i) * TAU / 4.0 + _tempo_efeito * 5.0
			var raio := 13.0 + progresso * 8.0
			draw_circle(centro + Vector2(cos(angulo), sin(angulo)) * raio, 1.8, Color("#ffd36f", opacidade))

## Efeitos procedurais distintos. Elementos desconhecidos usam o efeito arcano.

## Padrão visual de dano ao cenário. Não altera atributos nem regras do combate.
static func obter_configuracao_destruicao(tipo: String, elemento: String = "arcano") -> Dictionary:
	var paleta := {"fogo":Color("#f06a35"),"gelo":Color("#9deaff"),"raio":Color("#b7a5ff"),"agua":Color("#55bde8"),"terra":Color("#c39a69"),"vento":Color("#b8eadb"),"luz":Color("#ffe69a"),"sombra":Color("#9165bd"),"gravidade":Color("#8058b7"),"arcano":Color("#a98bdf")}
	var forma := "cratera"
	if tipo == "onda_abissal":
		forma = "erosao"
	elif tipo == "tremor_tectonico":
		forma = "fissura"
	elif tipo == "sopro_elemental":
		forma = "queimadura"
	return {"forma":forma,"cor":paleta.get(elemento, paleta["arcano"])}

func _registrar_destruicao_cenario(tipo: String, elemento: String) -> void:
	var indice := _marcas_destruicao_cenario.size()
	var configuracao := obter_configuracao_destruicao(tipo, elemento)
	var x := 0.48 + float(posmod(indice * 17 + int(_tempo * 3.0), 31)) / 100.0
	var y := 0.78 + float(posmod(indice * 7, 5)) * 0.012
	_marcas_destruicao_cenario.append({"x":x,"y":y,"tipo":tipo,"cor":configuracao.cor,"idade":0.0})
	while _marcas_destruicao_cenario.size() > 8:
		_marcas_destruicao_cenario.pop_front()

func _desenhar_marcas_destruicao_cenario() -> void:
	for marca in _marcas_destruicao_cenario:
		var idade := float(marca.get("idade", 0.0))
		var visibilidade := clampf(1.0 - idade / 18.0, 0.0, 1.0)
		var centro := Vector2(size.x * float(marca.get("x", 0.6)), size.y * float(marca.get("y", 0.78)))
		var tipo := str(marca.get("tipo", "tremor_tectonico"))
		var cor: Color = marca.get("cor", Color("#a98bdf"))
		draw_arc(centro, 10.0 + minf(idade, 5.0), 0.0, TAU, 28, Color("#171719", 0.62 * visibilidade), 3.0)
		draw_arc(centro, 7.0, 0.0, TAU, 24, Color(cor, 0.22 * visibilidade), 1.0)
		if tipo == "tremor_tectonico":
			for ramo in range(4):
				var inicio := centro + Vector2(float(ramo - 2) * 3.0, 0)
				var ponta := inicio + Vector2(float(ramo - 1) * 4.0, 7.0 + float(ramo % 2) * 4.0)
				draw_line(inicio, ponta, Color("#171719", 0.78 * visibilidade), 2.0)
		elif tipo == "onda_abissal":
			draw_arc(centro + Vector2(2, 1), 14.0, PI + 0.2, TAU - 0.2, 24, Color("#243b45", 0.65 * visibilidade), 2.0)
		else:
			for fragmento in range(5):
				var angulo := float(fragmento) * TAU / 5.0
				var fim := centro + Vector2(cos(angulo), sin(angulo)) * (12.0 + float(fragmento % 2) * 4.0)
				draw_line(centro, fim, Color("#211d1b", 0.72 * visibilidade), 2.0)
		if visibilidade > 0.15:
			draw_circle(centro, 2.0, Color(cor, 0.28 * visibilidade))

## Impacto final dos quatro especiais; a direção segue o lado atingido.
func _desenhar_impacto_especial(alvo: Vector2, origem: Vector2, progresso: float, opacidade: float) -> void:
	var centro := alvo + Vector2(0, -9)
	var pulso := sin(progresso * PI)
	match _tipo_efeito:
		"constricao":
			# As voltas se fecham no alvo e desaparecem após o aperto.
			for volta in range(3):
				var raio := (31.0 - progresso * 19.0) + float(volta) * 5.0
				var inicio := _tempo_efeito * 3.0 + float(volta) * 1.8
				draw_arc(centro, raio, inicio, inicio + PI * 1.55, 32, Color("#d7a24c", opacidade), 4.0 - progresso * 1.5)
				draw_arc(centro, raio - 3.0, inicio + PI, inicio + PI * 2.2, 24, Color("#f3d18a", opacidade * 0.8), 1.8)
		"onda_abissal":
			# Parede d'água sobe e cai sobre o alvo.
			var altura := 38.0 * sin(progresso * PI * 0.85)
			var frente := centro + Vector2(-18.0 + progresso * 12.0, -altura)
			var onda := PackedVector2Array([centro + Vector2(-29, 7), frente + Vector2(-18, -9), frente + Vector2(0, -22), frente + Vector2(17, -7), centro + Vector2(28, 7)])
			draw_colored_polygon(onda, Color("#238fc5", opacidade * 0.72))
			draw_arc(frente, 19.0 + pulso * 8.0, PI, TAU, 24, Color("#c4f5ff", opacidade), 3.0)
			for gota in range(7):
				var x := centro.x - 24.0 + float(gota) * 8.0
				var y := centro.y - altura * 0.45 - fposmod(_tempo_efeito * 48.0 + float(gota) * 9.0, 18.0)
				draw_circle(Vector2(x, y), 1.4, Color("#a8eaff", opacidade))
		"tremor_tectonico":
			# Fendas se abrem sob os pés, com estilhaços lançados para cima.
			var base := centro + Vector2(0, 22)
			for fenda in range(5):
				var x := base.x + float(fenda - 2) * 9.0
				var ponta := base + Vector2(float(fenda - 2) * 4.0, -9.0 - pulso * 13.0)
				draw_line(Vector2(x, base.y), ponta, Color("#f2a45f", opacidade), 2.5)
				draw_line(ponta, ponta + Vector2(4.0, 7.0), Color("#8f6c53", opacidade), 2.0)
			for pedra in range(6):
				var px := base.x + float(pedra - 3) * 10.0
				var py := base.y - fposmod(_tempo_efeito * 54.0 + float(pedra) * 7.0, 17.0)
				draw_colored_polygon(PackedVector2Array([Vector2(px - 3, py), Vector2(px, py - 6), Vector2(px + 4, py)]), Color("#c3a17d", opacidade))
		"sopro_elemental":
			# A explosão conserva a assinatura elemental anunciada no turno anterior.
			var cor_sopro := _cor_elemento(_elemento_efeito)
			var direcao := (alvo - origem).normalized()
			var lateral := Vector2(-direcao.y, direcao.x)
			var raio := 13.0 + progresso * 27.0
			var ponto_partida := origem.lerp(alvo, 0.72)
			var chama := PackedVector2Array([ponto_partida, centro + lateral * raio, centro - lateral * raio])
			draw_colored_polygon(chama, Color(cor_sopro, opacidade * 0.68))
			draw_colored_polygon(PackedVector2Array([ponto_partida, centro + lateral * raio * 0.42, centro - lateral * raio * 0.42]), Color(cor_sopro.lightened(0.45), opacidade * 0.42))
			draw_arc(centro, raio * 0.62, 0.0, TAU, 28, Color(cor_sopro.lightened(0.5), opacidade), 2.5)
			for particula in range(8):
				var angulo := float(particula) * TAU / 8.0 + _tempo_efeito * 7.0
				var pos := centro + Vector2(cos(angulo), sin(angulo)) * raio * 0.72
				draw_circle(pos, 1.5 + pulso, Color(cor_sopro.lightened(0.55), opacidade))

static func _cor_elemento(elemento: String) -> Color:
	match _normalizar_elemento(elemento):
		"fogo": return Color("#ff7847")
		"gelo": return Color("#8bd9f0")
		"raio": return Color("#ffe16b")
		"agua": return Color("#55bce8")
		"terra": return Color("#b68a5a")
		"vento": return Color("#a8e8d0")
		"luz": return Color("#fff0a1")
		"sombra": return Color("#a46be8")
		"gravidade": return Color("#8b7bd8")
		_: return Color("#a8dfff")

func _desenhar_combo_companheiro(alvo: Vector2, progresso: float, opacidade: float) -> void:
	var centro := alvo + Vector2(0, -12)
	var pulso := sin(progresso * PI)
	match _estilo_combo_companheiro:
		"cacada":
			for corte in range(3):
				var deslocamento := float(corte - 1) * 7.0
				draw_line(centro + Vector2(-17, -12 + deslocamento), centro + Vector2(17, 12 + deslocamento), Color("#f2d08a", opacidade), 2.5)
		"constricao":
			for volta in range(3):
				draw_arc(centro, 24.0 - progresso * 8.0 + float(volta) * 5.0, _tempo_efeito * 2.0 + float(volta), _tempo_efeito * 2.0 + float(volta) + PI * 1.55, 28, Color("#d7a24c", opacidade), 3.0)
		"mergulho":
			draw_line(centro + Vector2(-18, -23), centro, Color("#b9eaff", opacidade), 3.0)
			draw_line(centro + Vector2(18, -23), centro, Color("#b9eaff", opacidade), 3.0)
		"elemental":
			var cor: Color = _cor_elemento(_elemento_efeito)
			draw_circle(centro, 13.0 + pulso * 10.0, Color(cor, opacidade * 0.3))
			draw_arc(centro, 22.0 + pulso * 8.0, 0.0, TAU, 28, cor, 2.5)
		_:
			draw_arc(centro, 20.0 + pulso * 8.0, 0.0, TAU, 28, Color("#d9b8ff", opacidade), 2.5)
			draw_line(centro + Vector2(-15, 0), centro + Vector2(15, 0), Color("#fff0c2", opacidade), 2.0)

func _desenhar_efeito_elemental(origem: Vector2, alvo: Vector2, progresso: float, opacidade: float) -> void:
	var escala := 0.75 + _intensidade_efeito * 0.42
	var ponto := origem.lerp(alvo, clampf(progresso * 1.18, 0.0, 1.0))
	var centro := alvo + Vector2(0, -12)
	var pulso := 0.5 + 0.5 * sin(_tempo_efeito * 19.0)
	var tremor := Vector2.ZERO
	if _intensidade_efeito >= 1.35:
		tremor = Vector2(sin(_tempo_efeito * 83.0), cos(_tempo_efeito * 71.0)) * minf(3.5, _intensidade_efeito * 1.2) * opacidade
	draw_set_transform(tremor, 0.0, Vector2.ONE)
	match _elemento_efeito:
		"gravidade":
			var raio := (7.0 + progresso * 17.0) * escala
			draw_circle(centro, raio + 8.0 * escala, Color("#6d43a8", opacidade * 0.16))
			draw_circle(centro, raio, Color("#080711", opacidade * 0.96))
			draw_arc(centro, raio + 5.0 * escala, _tempo_efeito * 3.0, _tempo_efeito * 3.0 + TAU * 0.82, 48, Color("#b78aff", opacidade), 2.0 * escala)
			draw_arc(centro, raio + 10.0 * escala, -_tempo_efeito * 2.2, -_tempo_efeito * 2.2 + TAU * 0.68, 48, Color("#65d8ef", opacidade * 0.8), 1.5 * escala)
			for i in range(8):
				var angulo := float(i) * TAU / 8.0 + _tempo_efeito * (2.0 + _intensidade_efeito)
				var particula := centro + Vector2(cos(angulo), sin(angulo)) * (raio + 13.0 * escala)
				draw_line(particula, centro + (particula - centro) * 0.35, Color("#a98bdf", opacidade * 0.65), 1.5 * escala)
		"gelo":
			draw_line(origem, ponto, Color("#3c9bd8", opacidade * 0.45), 8.0 * escala)
			draw_line(origem, ponto, Color("#8eeaff", opacidade), 2.2 * escala)
			for i in range(6):
				var angulo := float(i) * TAU / 6.0
				var ponta := centro + Vector2(cos(angulo), sin(angulo)) * (10.0 + 8.0 * pulso) * escala
				draw_line(centro, ponta, Color("#d8fbff", opacidade), 2.0 * escala)
			for i in range(5):
				var t := fposmod(float(i) * 0.21 + progresso, 1.0)
				var cristal := origem.lerp(alvo, t)
				draw_colored_polygon(PackedVector2Array([cristal + Vector2(0, -5), cristal + Vector2(3, 0), cristal + Vector2(0, 6), cristal + Vector2(-3, 0)]), Color("#d8fbff", opacidade))
		"raio":
			var anterior := origem
			for i in range(1, 9):
				var base := origem.lerp(ponto, float(i) / 8.0)
				var atual := base + Vector2(0, sin(_tempo_efeito * 43.0 + float(i) * 2.1) * 7.0 * escala)
				draw_line(anterior, atual, Color("#4c79ff", opacidade * 0.8), 5.0 * escala)
				draw_line(anterior, atual, Color("#e3f8ff", opacidade), 1.8 * escala)
				anterior = atual
			draw_circle(centro, 7.0 * escala + pulso * 5.0, Color("#a8dfff", opacidade * 0.45))
		"fogo":
			draw_line(origem, ponto, Color("#c52d22", opacidade * 0.55), 10.0 * escala)
			draw_line(origem, ponto, Color("#ff9b36", opacidade), 5.0 * escala)
			draw_line(origem, ponto, Color("#fff0a8", opacidade * 0.9), 1.8 * escala)
			for i in range(9):
				var t := fposmod(float(i) * 0.13 + progresso, 1.0)
				var chama := origem.lerp(alvo, t) + Vector2(sin(_tempo_efeito * 18.0 + float(i)) * 5.0, cos(_tempo_efeito * 21.0 + float(i)) * 4.0)
				draw_circle(chama, (2.0 + pulso * 2.0) * escala, Color("#ffd36b", opacidade))
			draw_circle(centro, (8.0 + pulso * 8.0) * escala, Color("#ff6a32", opacidade * 0.35))
		"terra":
			for i in range(5):
				var x := centro.x + (float(i) - 2.0) * 7.0 * escala
				var altura := (9.0 + float((i * 7) % 11) + progresso * 9.0) * escala
				draw_colored_polygon(PackedVector2Array([Vector2(x - 4, centro.y + 5), Vector2(x, centro.y - altura), Vector2(x + 5, centro.y + 5)]), Color("#a58a62", opacidade))
			draw_arc(centro, 17.0 * escala, PI, TAU, 24, Color("#d8b77e", opacidade), 2.0 * escala)
		"vento":
			for i in range(5):
				var y := centro.y + (float(i) - 2.0) * 5.0 * escala
				var curva := sin(_tempo_efeito * 11.0 + float(i)) * 8.0 * escala
				draw_line(origem + Vector2(0, y - centro.y), ponto + Vector2(curva, y - centro.y), Color("#c8f4e7", opacidade * (0.45 + pulso * 0.45)), 1.4 * escala)
		"luz":
			draw_circle(centro, (10.0 + pulso * 12.0) * escala, Color("#fff2ad", opacidade * 0.22))
			draw_arc(centro, 15.0 * escala, _tempo_efeito * 1.5, _tempo_efeito * 1.5 + TAU, 32, Color("#fff6d2", opacidade), 2.0 * escala)
			for i in range(8):
				var angulo := float(i) * TAU / 8.0
				draw_line(centro, centro + Vector2(cos(angulo), sin(angulo)) * 22.0 * escala, Color("#fff0a1", opacidade * 0.8), 1.5 * escala)
		"sombra":
			draw_circle(centro, (13.0 + pulso * 9.0) * escala, Color("#160d28", opacidade * 0.82))
			draw_arc(centro, 19.0 * escala, _tempo_efeito * 2.5, _tempo_efeito * 2.5 + TAU * 0.72, 36, Color("#a46be8", opacidade), 2.0 * escala)
			for i in range(6):
				var angulo := float(i) * TAU / 6.0 - _tempo_efeito * 2.0
				var fim := centro + Vector2(cos(angulo), sin(angulo)) * 25.0 * escala
				draw_line(fim, centro, Color("#5c3a87", opacidade * 0.8), 2.0 * escala)
		"agua":
			draw_line(origem, ponto, Color("#277fca", opacidade * 0.45), 8.0 * escala)
			draw_line(origem, ponto, Color("#9deaff", opacidade), 2.0 * escala)
			for i in range(4):
				var onda := 8.0 + float(i) * 5.0 + pulso * 3.0
				draw_arc(centro, onda * escala, 0.1, PI - 0.1, 24, Color("#8adfff", opacidade * 0.75), 1.5 * escala)
		_:
			draw_line(origem, ponto, Color("#8069d8", opacidade * 0.6), 4.0 * escala)
			draw_circle(ponto, (5.0 + pulso * 3.0) * escala, Color("#a8dfff", opacidade))
			draw_arc(ponto, (10.0 + progresso * 8.0) * escala, _tempo_efeito, _tempo_efeito + TAU, 28, Color("#d9b8ff", opacidade), 2.0 * escala)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Sinais animados dos estados persistentes; não interferem na simulação.
func _desenhar_indicadores_status(posicao: Vector2, efeitos: Array) -> void:
	var ativos := obter_indicadores_status(efeitos)
	if ativos.is_empty():
		return
	var fonte := ThemeDB.fallback_font
	var largura_total := float(ativos.size()) * 20.0
	var inicio_x := -largura_total * 0.5 + 10.0
	for indice in range(ativos.size()):
		var efeito: Dictionary = ativos[indice]
		var centro := posicao + Vector2(inicio_x + float(indice) * 20.0, -43.0 + sin(_tempo * 4.0 + float(indice)) * 2.0)
		var cor: Color = efeito.get("cor", Color("#e7d5b2"))
		var pulso := 0.82 + 0.18 * sin(_tempo * 6.0 + float(indice) * 1.4)
		draw_circle(centro, 8.5, Color("#10151d", 0.88))
		draw_arc(centro, 8.5, 0.0, TAU, 20, Color(cor, pulso), 1.5)
		if fonte:
			draw_string(fonte, centro + Vector2(-5.5, 3.5), str(efeito.get("icone", "✦")), HORIZONTAL_ALIGNMENT_CENTER, 11.0, 9, cor)
			draw_string(fonte, centro + Vector2(5.0, -7.0), str(efeito.get("turnos", 0)), HORIZONTAL_ALIGNMENT_CENTER, 10.0, 8, Color("#fff4d5"))

static func obter_indicadores_status(efeitos: Array) -> Array:
	var configuracao := {
		"veneno":{"icone":"☠","cor":Color("#8bd36c")},
		"queimadura":{"icone":"🔥","cor":Color("#ff8b45")},
		"lentidao":{"icone":"❄","cor":Color("#8bd9f0")},
		"atordoamento":{"icone":"⚡","cor":Color("#ffe16b")},
		"vulnerabilidade":{"icone":"◈","cor":Color("#c39cff")},
		"sangramento":{"icone":"🩸","cor":Color("#ef6674")}
	}
	var ativos: Array = []
	for efeito in efeitos:
		if not efeito is Dictionary:
			continue
		var id := str(efeito.get("id", ""))
		var turnos := int(efeito.get("turnos", 0))
		if turnos <= 0:
			continue
		var visual: Dictionary = configuracao.get(id, {"icone":"✦","cor":Color("#e7d5b2")})
		ativos.append({"id":id,"icone":visual.icone,"cor":visual.cor,"turnos":turnos})
	return ativos

static func obter_camadas_equipadas(dados_jogador: Dictionary) -> Dictionary:
	var bruto: Variant = dados_jogador.get("equipamentos", {})
	if not bruto is Dictionary:
		return {}
	var camadas: Dictionary = {}
	for slot in ["torso", "cabeca", "pernas", "maos", "pes", "costas", "mao_principal", "mao_secundaria", "colar", "bracelete", "anel", "cinto"]:
		var item_id := str(bruto.get(slot, "")).strip_edges()
		if not item_id.is_empty():
			camadas[slot] = item_id
	return camadas

static func obter_tracos_raciais(dados_jogador: Dictionary) -> Dictionary:
	var bruto: Variant = dados_jogador.get("anatomiaRacial", {})
	if bruto is Dictionary:
		return bruto.duplicate(true)
	return {}

func _carregar_arma_batalha() -> void:
	if not is_instance_valid(_apresentacao_arma_batalha):
		return
	var arma_id := str(equipamentos_visuais_jogador.get("mao_principal", ""))
	var configuracao_santoryu := APRESENTACAO_ARMA.obter_configuracao_santoryu(arma_id)
	var estado_durabilidade_principal: Dictionary = durabilidades_visuais_jogador.get("mao_principal", {})
	_apresentacao_arma_batalha.definir_durabilidade(int(estado_durabilidade_principal.get("atual", 100)), int(estado_durabilidade_principal.get("maxima", 100)))
	_santoryu_ativo = not configuracao_santoryu.is_empty()
	if _santoryu_ativo:
		_apresentacao_arma_batalha.configurar(str(configuracao_santoryu.mao_principal), "direita")
		_arma_mao_secundaria_batalha.configurar(str(configuracao_santoryu.mao_secundaria), "esquerda")
		_arma_boca_santoryu.configurar(str(configuracao_santoryu.boca), "direita")
		_arma_mao_secundaria_batalha.definir_durabilidade(int(estado_durabilidade_principal.get("atual", 100)), int(estado_durabilidade_principal.get("maxima", 100)))
		_arma_boca_santoryu.definir_durabilidade(int(estado_durabilidade_principal.get("atual", 100)), int(estado_durabilidade_principal.get("maxima", 100)))
		_arma_mao_secundaria_batalha.visible = true
		_arma_boca_santoryu.visible = true
	else:
		_apresentacao_arma_batalha.configurar(arma_id, "direita")
		var secundaria_id := str(equipamentos_visuais_jogador.get("mao_secundaria", "")).strip_edges()
		var secundaria_eh_arma := not secundaria_id.is_empty() and not secundaria_id.begins_with("escudo_")
		if secundaria_eh_arma:
			_arma_mao_secundaria_batalha.configurar(secundaria_id, "esquerda")
			var estado_durabilidade_secundaria: Dictionary = durabilidades_visuais_jogador.get("mao_secundaria", {})
			_arma_mao_secundaria_batalha.definir_durabilidade(int(estado_durabilidade_secundaria.get("atual", 100)), int(estado_durabilidade_secundaria.get("maxima", 100)))
			_arma_mao_secundaria_batalha.visible = true
		else:
			_arma_mao_secundaria_batalha.visible = false
		_arma_boca_santoryu.visible = false
	_apresentacao_arma_batalha.visible = not arma_id.is_empty()
	_tempo_saque_arma = 0.0
	_saque_arma_ativo = not arma_id.is_empty()

static func obter_trajetoria_santoryu_visual(tempo: float, lamina: String) -> Dictionary:
	# As três lâminas compartilham o mesmo pulso de ataque, mas não o mesmo arco.
	# Enma conduz, Sandai cruza em apoio e Wado faz um movimento curto junto à cabeça.
	var deslocamento_tempo := 0.0
	var fator_rotacao := 1.0
	var fator_deslocamento := 1.0
	var inclinacao_base := 0.0
	match lamina:
		"sandai":
			deslocamento_tempo = 0.035
			fator_rotacao = -0.72
			fator_deslocamento = 0.78
			inclinacao_base = -0.10
		"wado":
			deslocamento_tempo = -0.025
			fator_rotacao = 0.34
			fator_deslocamento = 0.30
			inclinacao_base = 0.16
	var base := obter_trajetoria_arma_visual(tempo + deslocamento_tempo, "espada")
	var deslocamento: Vector2 = base.get("deslocamento", Vector2.ZERO)
	if lamina == "sandai":
		deslocamento = Vector2(-deslocamento.x * 0.78, deslocamento.y * 0.52)
	elif lamina == "wado":
		deslocamento = Vector2(1.8, -1.2) * float(base.get("intensidade", 0.0)) + deslocamento * fator_deslocamento
	else:
		deslocamento *= fator_deslocamento
	return {
		"fase":str(base.get("fase", "repouso")),
		"intensidade":float(base.get("intensidade", 0.0)),
		"rotacao":float(base.get("rotacao", 0.0)) * fator_rotacao + inclinacao_base * float(base.get("intensidade", 0.0)),
		"deslocamento":deslocamento,
		"arrasto":float(base.get("arrasto", 0.0)) * absf(fator_rotacao)
	}

func _atualizar_posicao_arma_batalha() -> void:
	if not is_instance_valid(_apresentacao_arma_batalha):
		return
	var secundaria_id_presente := str(equipamentos_visuais_jogador.get("mao_secundaria", "")).strip_edges()
	var secundaria_eh_arma := not secundaria_id_presente.is_empty() and not secundaria_id_presente.begins_with("escudo_")
	var principal_visivel := _apresentacao_arma_batalha.visible
	if not principal_visivel and not secundaria_eh_arma:
		return
	var posicao_heroi := Vector2(size.x * 0.25, size.y * 0.66 + sin(_tempo * 3.0) * 1.5)
	var escala_corpo := obter_escala_corporal_batalha(str(dados_visuais_jogador.get("racaId", "humano"))).x
	var progresso_saque := clampf(_tempo_saque_arma / DURACAO_SAQUE_ARMA, 0.0, 1.0)
	var curva_saque := progresso_saque * progresso_saque * (3.0 - 2.0 * progresso_saque)
	var arma_id := str(equipamentos_visuais_jogador.get("mao_principal", ""))
	var familia := obter_familia_arma_batalha(arma_id)
	var membros := obter_pose_membros_batalha(_tempo, _tempo_arma_normal, _tempo_suprema, _impacto, _tipo_efeito, _santoryu_ativo, familia)
	var impulso_saque := sin(progresso_saque * PI)
	if principal_visivel:
		var angulo_base_direito := float(membros.get("braco_direito", 0.12))
		var angulo_braco_direito := angulo_base_direito - impulso_saque * 0.92
		var geometria_mao_direita := obter_geometria_membro_articulado(Vector2(8, -7), angulo_braco_direito, 17.0)
		var posicao_mao_direita: Vector2 = geometria_mao_direita["extremidade"]
		var ponto_mao_direita := posicao_heroi + posicao_mao_direita * escala_corpo
		var bainha_costas := posicao_heroi + Vector2(-9, -17) * escala_corpo
		var trajetoria := obter_trajetoria_arma_visual(_tempo_arma_normal, familia)
		var deslocamento_lamina: Vector2 = trajetoria.get("deslocamento", Vector2.ZERO) * escala_corpo
		var rotacao_lamina := float(trajetoria.get("rotacao", 0.0))
		_apresentacao_arma_batalha.scale = Vector2.ONE * escala_corpo
		_apresentacao_arma_batalha.ancorar_na_mao(ponto_mao_direita + deslocamento_lamina, angulo_braco_direito + rotacao_lamina, 0.12, progresso_saque)
		if _saque_arma_ativo:
			_apresentacao_arma_batalha.position = bainha_costas.lerp(ponto_mao_direita, curva_saque)
	if _santoryu_ativo and is_instance_valid(_arma_mao_secundaria_batalha) and is_instance_valid(_arma_boca_santoryu):
		var angulo_base_esquerdo := float(membros.get("braco_esquerdo", -0.12))
		var angulo_braco_esquerdo := angulo_base_esquerdo + impulso_saque * 0.86
		var geometria_mao_esquerda := obter_geometria_membro_articulado(Vector2(-8, -7), angulo_braco_esquerdo, 17.0)
		var extremidade_mao_esquerda: Vector2 = geometria_mao_esquerda["extremidade"]
		var ponto_mao_esquerda := posicao_heroi + extremidade_mao_esquerda * escala_corpo
		_arma_mao_secundaria_batalha.scale = Vector2.ONE * escala_corpo
		var trajetoria_sandai := obter_trajetoria_santoryu_visual(_tempo_arma_normal, "sandai")
		var rotacao_apoio := float(trajetoria_sandai.get("rotacao", 0.0))
		var deslocamento_apoio: Vector2 = trajetoria_sandai.get("deslocamento", Vector2.ZERO) * escala_corpo
		_arma_mao_secundaria_batalha.ancorar_na_mao(ponto_mao_esquerda + deslocamento_apoio, angulo_braco_esquerdo + rotacao_apoio, -0.12, progresso_saque)
		if _saque_arma_ativo:
			_arma_mao_secundaria_batalha.position = (posicao_heroi + Vector2(-7, -17) * escala_corpo).lerp(ponto_mao_esquerda, curva_saque)
		var pose_costas_santoryu := obter_pose_costas_batalha(_tempo, _impacto, _lado_efeito, _tipo_efeito, _tempo_arma_normal, _tempo_suprema, familia)
		var deslocamento_cabeca: Vector2 = pose_costas_santoryu.get("cabeca", Vector2.ZERO)
		var ponto_boca := obter_ponto_boca_santoryu(posicao_heroi, escala_corpo) + deslocamento_cabeca * escala_corpo
		var bainha_boca := posicao_heroi + Vector2(3, -7) * escala_corpo
		var trajetoria_wado := obter_trajetoria_santoryu_visual(_tempo_arma_normal, "wado")
		var deslocamento_wado: Vector2 = trajetoria_wado.get("deslocamento", Vector2.ZERO) * escala_corpo
		var rotacao_wado := float(trajetoria_wado.get("rotacao", 0.0))
		_arma_boca_santoryu.scale = Vector2.ONE * escala_corpo
		_arma_boca_santoryu.ancorar_na_mao(ponto_boca + deslocamento_wado, 1.0 + rotacao_wado * 0.22, 0.12, progresso_saque)
		if _saque_arma_ativo:
			_arma_boca_santoryu.position = bainha_boca.lerp(ponto_boca, curva_saque)
	elif is_instance_valid(_arma_mao_secundaria_batalha) and _arma_mao_secundaria_batalha.visible:
		# A arma de apoio não copia a trajetória principal: massa e atraso próprios.
		var secundaria_id := str(equipamentos_visuais_jogador.get("mao_secundaria", ""))
		var familia_secundaria := obter_familia_arma_batalha(secundaria_id)
		var angulo_base_esquerdo := float(membros.get("braco_esquerdo", -0.12))
		var angulo_braco_esquerdo := angulo_base_esquerdo + impulso_saque * 0.48
		var geometria_mao_esquerda := obter_geometria_membro_articulado(Vector2(-8, -7), angulo_braco_esquerdo, 17.0)
		var extremidade_mao_esquerda: Vector2 = geometria_mao_esquerda["extremidade"]
		var ponto_mao_esquerda := posicao_heroi + extremidade_mao_esquerda * escala_corpo
		var trajetoria_secundaria := obter_trajetoria_arma_secundaria_batalha(_tempo_arma_normal, familia_secundaria, secundaria_id)
		var deslocamento_secundario: Vector2 = trajetoria_secundaria.get("deslocamento", Vector2.ZERO) * escala_corpo
		var rotacao_secundaria := float(trajetoria_secundaria.get("rotacao", 0.0))
		_arma_mao_secundaria_batalha.scale = Vector2.ONE * escala_corpo
		_arma_mao_secundaria_batalha.ancorar_na_mao(ponto_mao_esquerda + deslocamento_secundario, angulo_braco_esquerdo + rotacao_secundaria, -0.12, progresso_saque)
		if _saque_arma_ativo:
			_arma_mao_secundaria_batalha.position = (posicao_heroi + Vector2(-7, -17) * escala_corpo).lerp(ponto_mao_esquerda, curva_saque)

func _desenhar_perfil_boca_santoryu(pele: Color) -> void:
	var cor_sombra := pele.darkened(0.28)
	var cor_luz := pele.lightened(0.10)
	draw_colored_polygon(PackedVector2Array([
		Vector2(2.0, -25.0), Vector2(6.0, -23.0), Vector2(8.0, -21.0),
		Vector2(10.0, -19.5), Vector2(8.0, -18.0), Vector2(8.0, -16.0),
		Vector2(5.0, -14.5), Vector2(1.0, -15.0)
	]), cor_luz)
	draw_line(Vector2(6.5, -19.0), Vector2(9.0, -19.5), cor_sombra, 1.0, true)
	draw_line(Vector2(5.0, -16.5), Vector2(8.0, -16.8), cor_sombra, 0.8, true)
	draw_circle(Vector2(5.5, -21.5), 0.65, cor_sombra)

func _obter_cor_pele_batalha() -> Color:
	match str(dados_visuais_jogador.get("racaId", "humano")):
		"elfo":
			return Color("#d5b58e")
		"anao":
			return Color("#b98561")
		"orc":
			return Color("#668b55")
		"fera":
			return Color("#c18b68")
		"draconiano":
			return Color("#8d7866")
		"silvestre":
			return Color("#c6c99a")
		"umbral":
			return Color("#75658e")
		"gigante":
			return Color("#b58b68")
	return Color("#d8a879")

func _cor_equipamento_batalha(item_id: String) -> Color:
	if "placas" in item_id or "aco" in item_id or "malha" in item_id:
		return Color("#8798a7")
	if "couro" in item_id or "caminhante" in item_id:
		return Color("#80583d")
	if "casca" in item_id or "raiz" in item_id or "carvalho" in item_id:
		return Color("#80512f")
	if "folhas" in item_id or "cipo" in item_id or "fibra" in item_id:
		return Color("#557b43")
	if "arcano" in item_id or "lunar" in item_id or "runico" in item_id:
		return Color("#66517e")
	return Color("#78634c")

## Proporções da arena acompanham a silhueta racial usada na exploração.
## A escala é visual e não interfere em hitboxes, alcance ou atributos.
## Ângulos dos membros em repouso, ataque e esquiva. O relógio da animação
## usa somente eventos visuais confirmados; não participa da lógica de turnos.
static func obter_ponto_boca_santoryu(posicao_heroi: Vector2, escala_corpo: float) -> Vector2:
	return posicao_heroi + Vector2(7.0, -22.0) * escala_corpo

## O ciclo visual tem quatro etapas; a duração muda conforme o peso e a velocidade da arma.
## É somente apresentação: não controla janela de acerto, turnos ou dano.
static func obter_duracao_golpe_visual(familia_arma: String) -> float:
	match familia_arma:
		"bisento", "machado", "kanabo": return 0.76
		"bastao", "tridente", "lanca", "chicote": return 0.60
		"arco", "cajado", "orbe": return 0.54
		"garras", "adaga", "foices": return 0.36
	return 0.48

## Deslocamento angular da lâmina em relação ao antebraço: a mão conduz,
## enquanto a massa da arma atrasa e ultrapassa ligeiramente o pulso.
static func obter_trajetoria_arma_visual(tempo: float, familia_arma: String = "espada") -> Dictionary:
	var fase := obter_fase_ataque_visual(tempo, familia_arma)
	var nome_fase := str(fase.get("fase", "repouso"))
	var progresso := float(fase.get("progresso", 1.0))
	var intensidade := float(fase.get("intensidade", 0.0))
	var peso := 1.0
	var alcance := 1.0
	match familia_arma:
		"bisento", "machado", "kanabo":
			peso = 1.55
			alcance = 1.28
		"bastao", "tridente", "lanca":
			peso = 1.22
			alcance = 1.16
		"garras", "adaga", "foices":
			peso = 0.62
			alcance = 0.72
		"arco", "cajado", "orbe":
			peso = 0.78
			alcance = 0.68
		"chicote":
			peso = 0.48
			alcance = 1.42
	var rotacao := 0.0
	var deslocamento := Vector2.ZERO
	var arrasto := 0.0
	if nome_fase == "antecipacao":
		var carga := sin((progresso / 0.22) * PI * 0.5)
		rotacao = -0.30 * peso * carga
		deslocamento = Vector2(-2.0, 1.2) * alcance * carga
		arrasto = 0.12 * peso * carga
	elif nome_fase == "execucao":
		var curso := clampf((progresso - 0.22) / 0.30, 0.0, 1.0)
		var curva := curso * curso * (3.0 - 2.0 * curso)
		rotacao = lerpf(-0.30, 0.78, curva) * peso
		deslocamento = Vector2(4.0, -3.0) * alcance * sin(curso * PI * 0.5)
		arrasto = 0.22 * peso * sin(curso * PI)
	elif nome_fase == "contato":
		rotacao = 0.78 * peso + 0.10 * peso * sin((progresso - 0.52) / 0.16 * PI)
		deslocamento = Vector2(4.0, -3.0) * alcance + Vector2(1.4, 1.0) * peso
		arrasto = 0.24 * peso
	elif nome_fase == "recuperacao":
		var retorno := clampf((progresso - 0.68) / 0.32, 0.0, 1.0)
		var amortecimento := (1.0 - retorno) * exp(-retorno * 3.2)
		rotacao = 0.78 * peso * (1.0 - retorno) - sin(retorno * PI * 2.2) * 0.12 * peso * amortecimento
		deslocamento = Vector2(4.0, -3.0) * alcance * (1.0 - retorno) + Vector2(0.0, 1.5) * sin(retorno * PI) * peso
		arrasto = 0.18 * peso * amortecimento
	return {"rotacao":rotacao, "deslocamento":deslocamento, "arrasto":arrasto, "intensidade":intensidade, "fase":nome_fase}

static func obter_fase_ataque_visual(tempo: float, familia_arma: String = "espada") -> Dictionary:
	var duracao := obter_duracao_golpe_visual(familia_arma)
	if tempo < 0.0 or tempo >= duracao:
		return {"fase":"repouso", "progresso":1.0, "intensidade":0.0, "duracao":duracao}
	var progresso := clampf(tempo / duracao, 0.0, 1.0)
	var fase := "recuperacao"
	var intensidade := 0.0
	if progresso < 0.22:
		fase = "antecipacao"
		intensidade = sin((progresso / 0.22) * PI * 0.5)
	elif progresso < 0.52:
		fase = "execucao"
		intensidade = 0.72 + 0.28 * sin(((progresso - 0.22) / 0.30) * PI * 0.5)
	elif progresso < 0.68:
		fase = "contato"
		intensidade = 1.0
	else:
		fase = "recuperacao"
		intensidade = 1.0 - ((progresso - 0.68) / 0.32) ** 1.35
	return {"fase":fase, "progresso":progresso, "intensidade":clampf(intensidade, 0.0, 1.0), "duracao":duracao}

static func obter_pose_membros_batalha(tempo: float, tempo_ataque: float, tempo_suprema: float, impacto: float, tipo: String, santoryu: bool = false, familia_arma: String = "espada") -> Dictionary:
	var passada := sin(tempo * 2.4) * 0.055
	var braco_esquerdo := -0.12 + sin(tempo * 2.1) * 0.035
	var braco_direito := 0.12 - sin(tempo * 2.1) * 0.035
	var perna_esquerda := passada
	var perna_direita := -passada
	# O golpe normal percorre antecipação, execução, contato e recuperação.
	# A curva é normalizada pela família: armas pesadas assentam mais devagar,
	# adagas/garras retornam mais depressa à guarda.
	var fase_golpe := obter_fase_ataque_visual(tempo_ataque, familia_arma)
	var progresso_suprema := clampf(tempo_suprema / 0.84, 0.0, 1.0)
	var ataque := float(fase_golpe.get("intensidade", 0.0))
	var suprema := sin(progresso_suprema * PI)
	var amplitude_golpe := 1.0
	var abertura_guarda := 1.0
	match familia_arma:
		"bisento", "machado", "kanabo":
			amplitude_golpe = 1.42
			abertura_guarda = 1.28
		"bastao", "tridente", "lanca":
			amplitude_golpe = 1.18
		"arco", "cajado", "orbe":
			amplitude_golpe = 0.72
		"garras", "adaga", "foices":
			amplitude_golpe = 0.84
		"chicote":
			amplitude_golpe = 1.12
	if str(fase_golpe.get("fase", "repouso")) != "repouso":
		var fase_nome := str(fase_golpe.get("fase", ""))
		var antecipacao := 1.0 - clampf(float(fase_golpe.get("progresso", 0.0)) / 0.22, 0.0, 1.0) if fase_nome == "antecipacao" else 0.0
		var recuperacao := 1.0 - ataque if fase_nome == "recuperacao" else 0.0
		# A preparação puxa a arma para trás; a execução cruza o eixo do tronco;
		# o contato segura a pose por um instante e a recuperação fecha a guarda.
		braco_direito -= ataque * 1.08 * amplitude_golpe
		braco_direito += antecipacao * 0.42 * amplitude_golpe + recuperacao * 0.18
		braco_esquerdo += ataque * 0.28 * abertura_guarda - antecipacao * 0.18
		perna_esquerda -= ataque * (0.13 if familia_arma not in ["bisento", "machado", "kanabo"] else 0.22)
		perna_direita += antecipacao * (0.08 if familia_arma in ["bisento", "machado", "kanabo"] else 0.035)
		if santoryu:
			# A Sandai acompanha o golpe com um corte de apoio da mão esquerda.
			braco_esquerdo -= ataque * 0.82
	if tempo_suprema >= 0.0 and tempo_suprema < 0.84:
		braco_esquerdo -= suprema * 0.82 * amplitude_golpe
		braco_direito += suprema * 0.82 * amplitude_golpe
		perna_esquerda -= suprema * 0.18
		perna_direita += suprema * 0.18
	if tipo == "esquiva":
		perna_esquerda -= 0.62
		perna_direita += 0.62
		braco_esquerdo -= 0.38
		braco_direito += 0.38
	elif tipo == "defesa":
		braco_esquerdo -= 0.48
		braco_direito += 0.16
	elif tipo == "impacto_lateral":
		braco_esquerdo += 0.28
		braco_direito -= 0.18
		perna_esquerda += 0.12
		perna_direita -= 0.08
	var recuo := clampf(impacto, 0.0, 1.0) * (1.22 if tipo == "critico" else 0.82)
	# No impacto, os cotovelos abrem para proteger o tronco; o crítico
	# amplia a guarda e desloca o peso para trás de forma assimétrica.
	braco_esquerdo += recuo * 0.34 + (0.16 if tipo == "critico" else 0.0)
	braco_direito += recuo * 0.34 - (0.10 if tipo == "critico" else 0.0)
	if tipo == "esquiva":
		braco_esquerdo -= 0.12
		braco_direito += 0.18
		perna_esquerda += 0.10
		perna_direita -= 0.10
	return {"braco_esquerdo":braco_esquerdo, "braco_direito":braco_direito, "perna_esquerda":perna_esquerda, "perna_direita":perna_direita}

static func obter_geometria_membro_articulado(raiz: Vector2, angulo: float, comprimento: float) -> Dictionary:
	var direcao := Vector2(0.0, 1.0).rotated(angulo)
	var cotovelo := raiz + direcao * comprimento * 0.53 + Vector2(0.0, 1.0).rotated(angulo + 0.48) * comprimento * 0.12
	return {
		"raiz":raiz,
		"cotovelo":cotovelo,
		"pulso":raiz + direcao * comprimento * 0.78,
		"extremidade":raiz + direcao * comprimento
	}

static func _desenhar_membro_articulado(canvas: CanvasItem, raiz: Vector2, angulo: float, comprimento: float, largura: float, cor: Color) -> void:
	var geometria := obter_geometria_membro_articulado(raiz, angulo, comprimento)
	var cotovelo: Vector2 = geometria["cotovelo"]
	var mao_ou_pe: Vector2 = geometria["extremidade"]
	canvas.draw_line(raiz, cotovelo, cor.darkened(0.30), largura + 2.0, true)
	canvas.draw_line(cotovelo, mao_ou_pe, cor.darkened(0.30), largura + 2.0, true)
	canvas.draw_line(raiz, cotovelo, cor, largura, true)
	canvas.draw_line(cotovelo, mao_ou_pe, cor.lightened(0.06), largura * 0.88, true)
	canvas.draw_circle(cotovelo, largura * 0.48, cor)
	canvas.draw_circle(mao_ou_pe, largura * 0.43, cor.lightened(0.04))

static func _desenhar_pulseira_articulada(canvas: CanvasItem, geometria: Dictionary, angulo: float, cor: Color, largura: float = 2.0) -> void:
	var centro: Vector2 = geometria["pulso"]
	var transversal := Vector2(1.0, 0.0).rotated(angulo) * 2.7
	canvas.draw_line(centro - transversal, centro + transversal, cor.darkened(0.2), largura + 0.8, true)
	canvas.draw_line(centro - transversal * 0.72, centro + transversal * 0.72, cor.lightened(0.24), 0.8, true)

static func _desenhar_caneleira_articulada(canvas: CanvasItem, geometria: Dictionary, cor: Color, largura: float = 4.8, resposta: Dictionary = {}) -> void:
	var joelho: Vector2 = geometria["cotovelo"]
	var pe: Vector2 = geometria["extremidade"]
	var inicio := joelho.lerp(pe, 0.20)
	var fim := joelho.lerp(pe, 0.88)
	var centro := inicio.lerp(fim, 0.5)
	var deslocamento_rigido: Vector2 = resposta.get("deslocamento", Vector2.ZERO)
	var transformacao := Transform2D(float(resposta.get("angulo", 0.0)), deslocamento_rigido)
	inicio = centro + transformacao * (inicio - centro)
	fim = centro + transformacao * (fim - centro)
	var lateral := (fim - inicio).normalized().orthogonal() * largura * 0.72
	var pontos := PackedVector2Array([inicio - lateral, inicio + lateral, fim + lateral * 0.78, fim - lateral * 0.78])
	canvas.draw_colored_polygon(pontos, cor)
	for indice in range(pontos.size()):
		canvas.draw_line(pontos[indice], pontos[(indice + 1) % pontos.size()], cor.darkened(0.38), 1.0, true)
	canvas.draw_line(inicio - lateral * 0.78, inicio + lateral * 0.78, cor.lightened(0.3), 1.0, true)
	canvas.draw_line(inicio - lateral * 0.62, inicio + lateral * 0.62, cor.lightened(0.42), 1.15, true)
	canvas.draw_circle(centro + deslocamento_rigido * 0.15, 0.8, cor.lightened(0.5))

static func _desenhar_calcado_articulado(canvas: CanvasItem, geometria: Dictionary, angulo: float, cor: Color) -> void:
	var pe: Vector2 = geometria["extremidade"]
	var direcao := Vector2(1.0, 0.0).rotated(angulo + PI * 0.5)
	var frente := pe + direcao * 3.2
	var tras := pe - direcao * 2.2
	var lateral := Vector2(0.0, 1.0).rotated(angulo) * 2.2
	var pontos := PackedVector2Array([tras - lateral, frente - lateral * 0.8, frente + lateral * 0.8, tras + lateral])
	canvas.draw_colored_polygon(pontos, cor)
	canvas.draw_line(tras, frente, cor.lightened(0.22), 0.8, true)

## Pose de espera e reação do herói na arena. A animação é puramente visual:
## não altera posição lógica, seleção de alvo, alcance ou resolução de dano.
## Linguagem corporal traseira: o jogador lê o peso do golpe pelo eixo da coluna,
## inclinação dos ombros e recuo da cabeça, sem depender de expressões faciais.
static func obter_pose_costas_batalha(tempo: float, impacto: float, lado: String, tipo: String, tempo_ataque: float = 99.0, tempo_suprema: float = 99.0, familia_arma: String = "espada") -> Dictionary:
	var intensidade := clampf(impacto, 0.0, 1.0) if lado == "heroi" else 0.0
	var critico := 1.35 if tipo == "critico" else 1.0
	var fase_golpe := obter_fase_ataque_visual(tempo_ataque, familia_arma)
	var ataque_ativo := str(fase_golpe.get("fase", "repouso")) != "repouso"
	var suprema_ativa := tempo_suprema >= 0.0 and tempo_suprema < 0.84
	var fase_ataque := float(fase_golpe.get("intensidade", 0.0)) if ataque_ativo else 0.0
	var fase_suprema := sin(clampf(tempo_suprema / 0.84, 0.0, 1.0) * PI) if suprema_ativa else 0.0
	var esquiva := 1.0 if tipo == "esquiva" else 0.0
	var respiracao := sin(tempo * 2.15)
	var recuo := intensidade * critico
	var antecipacao := 1.0 - clampf(float(fase_golpe.get("progresso", 0.0)) / 0.22, 0.0, 1.0) if str(fase_golpe.get("fase", "")) == "antecipacao" else 0.0
	var inclinacao := -recuo * 0.19 + fase_ataque * 0.055 - antecipacao * 0.035 + fase_suprema * 0.12 + esquiva * 0.10
	var ombros := Vector2(-recuo * 1.8 - fase_ataque * 0.6 + antecipacao * 0.9, recuo * 1.8 + fase_ataque * 0.6 - antecipacao * 0.9)
	var cabeca := Vector2(-recuo * 1.1 - fase_ataque * 0.24, recuo * 1.3 - fase_suprema * 1.0 + antecipacao * 0.42)
	var altura_ombros := Vector2(-fase_ataque * 0.42 + antecipacao * 0.58 + recuo * 0.18, fase_ataque * 0.42 - antecipacao * 0.58 + recuo * 0.18)
	var rotacao_cabeca := -inclinacao * 0.16 + fase_suprema * 0.035
	return {
		"inclinacao_tronco":inclinacao,
		"ombros":ombros,
		"altura_ombros":altura_ombros,
		"cabeca":cabeca,
		"rotacao_cabeca":rotacao_cabeca,
		"recuo":recuo,
		"compressao":1.0 - recuo * 0.035 + fase_suprema * 0.018 + respiracao * 0.002
	}

static func obter_pose_corporal_batalha(tempo: float, impacto: float, lado: String, tipo: String, tempo_ataque: float = 99.0, tempo_suprema: float = 99.0, familia_arma: String = "espada") -> Dictionary:
	var respiracao := sin(tempo * 2.15)
	var balanco := sin(tempo * 1.35 + 0.4)
	var intensidade := clampf(impacto, 0.0, 1.0) if lado == "heroi" else 0.0
	var multiplicador := 1.28 if tipo == "critico" else 1.0
	var costas := obter_pose_costas_batalha(tempo, impacto, lado, tipo, tempo_ataque, tempo_suprema, familia_arma)
	return {
		"deslocamento": Vector2(intensidade * 1.8 * multiplicador, sin(tempo * 2.6) * 0.65 - intensidade * 1.2 * multiplicador),
		"rotacao": balanco * 0.018 - intensidade * 0.095 * multiplicador + float(costas.get("inclinacao_tronco", 0.0)),
		"escala": Vector2(1.0 + respiracao * 0.006, 1.0 - respiracao * 0.008) * float(costas.get("compressao", 1.0)),
		"ombros":costas.get("ombros", Vector2.ZERO),
		"cabeca":costas.get("cabeca", Vector2.ZERO),
		"rotacao_cabeca":float(costas.get("rotacao_cabeca", 0.0))
	}

static func obter_escala_corporal_batalha(raca_id: String) -> Vector2:
	match raca_id:
		"elfo":
			return Vector2(0.94, 1.10)
		"anao":
			return Vector2(0.98, 0.88)
		"orc":
			return Vector2(1.14, 1.04)
		"fera":
			return Vector2(1.02, 1.08)
		"draconiano":
			return Vector2(1.08, 1.06)
		"silvestre":
			return Vector2(0.94, 1.04)
		"umbral":
			return Vector2(0.98, 1.02)
		"gigante":
			return Vector2(1.28, 1.35)
	return Vector2.ONE


func _desenhar_heroi(p: Vector2) -> void:
	# Corpo-base sem roupas: cada peça aparece somente se o slot correspondente estiver equipado.
	var raca := str(dados_visuais_jogador.get("racaId", "humano"))
	var sexo_jogador := str(dados_visuais_jogador.get("sexo", "masculino"))
	var aparencia := str(dados_visuais_jogador.get("aparenciaId", ""))
	var anatomia := obter_tracos_raciais(dados_visuais_jogador)
	var pele := _obter_cor_pele_batalha()
	var sombra_pele := pele.darkened(0.24)
	var luz_pele := pele.lightened(0.16)
	var escala := obter_escala_corporal_batalha(raca)
	var arma_equipada_id := str(equipamentos_visuais_jogador.get("mao_principal", ""))
	var familia_arma := obter_familia_arma_batalha(arma_equipada_id)
	var pose := obter_pose_corporal_batalha(_tempo, _impacto, _lado_efeito, _tipo_efeito, _tempo_arma_normal, _tempo_suprema, familia_arma)
	var deslocamento_pose: Vector2 = pose.get("deslocamento", Vector2.ZERO)
	var escala_pose: Vector2 = pose.get("escala", Vector2.ONE)
	var rotacao_pose := float(pose.get("rotacao", 0.0))
	var pose_costas := obter_pose_costas_batalha(_tempo, _impacto, _lado_efeito, _tipo_efeito, _tempo_arma_normal, _tempo_suprema, familia_arma)
	draw_set_transform(p + deslocamento_pose, rotacao_pose, escala * escala_pose)
	draw_circle(Vector2(0, 18), 18.0, Color("#070b10", 0.52))

	# Asas e cauda vêm da anatomia racial salva, não são equipamento cosmético genérico.
	var asas_id := str(anatomia.get("asas", "nenhuma"))
	if asas_id != "nenhuma" and not asas_id.is_empty():
		var cor_asas := Color("#4b3d52") if "sombria" in asas_id else pele.darkened(0.38)
		if "dracon" in asas_id:
			draw_colored_polygon(PackedVector2Array([
				Vector2(-5, -8), Vector2(-23, -18), Vector2(-20, -2),
				Vector2(-15, 7), Vector2(-7, 2)
			]), cor_asas)
			draw_colored_polygon(PackedVector2Array([
				Vector2(5, -8), Vector2(23, -18), Vector2(20, -2),
				Vector2(15, 7), Vector2(7, 2)
			]), cor_asas)
			draw_line(Vector2(-7, -5), Vector2(-20, -17), cor_asas.lightened(0.25), 1.2)
			draw_line(Vector2(7, -5), Vector2(20, -17), cor_asas.lightened(0.25), 1.2)
		else:
			draw_colored_polygon(PackedVector2Array([
				Vector2(-6, -7), Vector2(-23, -15), Vector2(-19, 1),
				Vector2(-12, 7), Vector2(-6, 2)
			]), cor_asas)
			draw_colored_polygon(PackedVector2Array([
				Vector2(6, -7), Vector2(23, -15), Vector2(19, 1),
				Vector2(12, 7), Vector2(6, 2)
			]), cor_asas)
	var cauda_id := str(anatomia.get("cauda", "nenhuma"))
	if cauda_id != "nenhuma" and not cauda_id.is_empty():
		var ponta_cauda := Vector2(13, 27) if "dracon" in cauda_id else Vector2(17, 20)
		var meio_cauda := Vector2(10, 17) if "dracon" in cauda_id else Vector2(15, 13)
		draw_colored_polygon(PackedVector2Array([
			Vector2(4, 9), Vector2(10, 12), meio_cauda,
			ponta_cauda, Vector2(13, 29), Vector2(8, 24), Vector2(1, 16)
		]), pele.darkened(0.08))
		if "dracon" in cauda_id:
			draw_colored_polygon(PackedVector2Array([
				ponta_cauda, Vector2(15, 25), Vector2(22, 29), Vector2(13, 31)
			]), pele.darkened(0.28))

	# Costas só recebem capa/manto quando existe uma peça no slot costas.
	var costas_id := str(equipamentos_visuais_jogador.get("costas", ""))
	if not costas_id.is_empty():
		var cor_capa := _cor_equipamento_batalha(costas_id)
		var movimento_capa := obter_movimento_capa_batalha(_tempo, _tempo_arma_normal, familia_arma)
		var onda_capa := float(movimento_capa.get("onda", 0.0))
		var deslocamento_capa := float(movimento_capa.get("deslocamento", 0.0))
		draw_colored_polygon(PackedVector2Array([
			Vector2(-9, -7), Vector2(-13, -3), Vector2(-12 + onda_capa * 0.45, 16),
			Vector2(-6 + deslocamento_capa * 0.55, 23 + onda_capa),
			Vector2(0, 18 + onda_capa * 0.65),
			Vector2(7 + deslocamento_capa, 23 - onda_capa * 0.7),
			Vector2(13 + onda_capa * 0.4, 16), Vector2(12, -3), Vector2(8, -7)
		]), cor_capa)
		draw_colored_polygon(PackedVector2Array([
			Vector2(-7, -3), Vector2(0, 1), Vector2(7, -3),
			Vector2(7 + deslocamento_capa * 0.45, 17 + onda_capa * 0.5),
			Vector2(0, 20 + onda_capa * 0.6),
			Vector2(-7 + deslocamento_capa * 0.35, 17 - onda_capa * 0.35)
		]), cor_capa.lightened(0.16))

	# Anatomia racial e corporal é sempre desenhada, independente de armadura.
	var largura_torso := 7.0 if sexo_jogador == "masculino" else 6.2
	draw_colored_polygon(PackedVector2Array([
		Vector2(-largura_torso, -8), Vector2(-5, -12), Vector2(5, -12),
		Vector2(largura_torso, -8), Vector2(6, 8), Vector2(4, 13),
		Vector2(-4, 13), Vector2(-6, 8)
	]), pele)
	# Braços e pernas articulam a partir dos ombros e quadris, em vez de
	# permanecerem como silhuetas rígidas durante golpes e esquivas.
	var membros := obter_pose_membros_batalha(_tempo, _tempo_arma_normal, _tempo_suprema, _impacto if _lado_efeito == "heroi" else 0.0, _tipo_efeito if _lado_efeito == "heroi" else "neutro", _santoryu_ativo, familia_arma)
	var deslocamento_ombros: Vector2 = pose_costas.get("ombros", Vector2.ZERO)
	var altura_ombros: Vector2 = pose_costas.get("altura_ombros", Vector2.ZERO)
	var raiz_braco_esquerdo := Vector2(-8, -7) + Vector2(deslocamento_ombros.x, altura_ombros.x)
	var raiz_braco_direito := Vector2(8, -7) + Vector2(deslocamento_ombros.y, altura_ombros.y)
	var angulo_braco_esquerdo := float(membros.get("braco_esquerdo", -0.12))
	var angulo_braco_direito := float(membros.get("braco_direito", 0.12))
	var geometria_braco_esquerdo := obter_geometria_membro_articulado(raiz_braco_esquerdo, angulo_braco_esquerdo, 17.0)
	var geometria_braco_direito := obter_geometria_membro_articulado(raiz_braco_direito, angulo_braco_direito, 17.0)
	_desenhar_membro_articulado(self, raiz_braco_esquerdo, angulo_braco_esquerdo, 17.0, 4.1, pele)
	_desenhar_membro_articulado(self, raiz_braco_direito, angulo_braco_direito, 17.0, 4.1, pele)
	var maos_id := str(equipamentos_visuais_jogador.get("maos", ""))
	if not maos_id.is_empty():
		var cor_maos := _cor_equipamento_batalha(maos_id)
		draw_circle(geometria_braco_esquerdo["extremidade"], 3.1, cor_maos)
		draw_circle(geometria_braco_direito["extremidade"], 3.1, cor_maos.lightened(0.08))
	var bracelete_id := str(equipamentos_visuais_jogador.get("bracelete", ""))
	if not bracelete_id.is_empty():
		var cor_bracelete := Color("#d7b65f")
		var inercia_pulso := obter_inercia_acessorio_batalha(_tempo, _tempo_arma_normal, familia_arma, 1.35, "pulso")
		var angulo_pulso := float(inercia_pulso.get("angulo", 0.0))
		_desenhar_pulseira_articulada(self, geometria_braco_esquerdo, angulo_braco_esquerdo + angulo_pulso, cor_bracelete)
		_desenhar_pulseira_articulada(self, geometria_braco_direito, angulo_braco_direito - angulo_pulso * 0.72, cor_bracelete)
	# Pernas usam a mesma geometria para pele, grevas e calçados.
	var raiz_perna_esquerda := Vector2(-3, 10)
	var raiz_perna_direita := Vector2(3, 10)
	var angulo_perna_esquerda := float(membros.get("perna_esquerda", 0.0))
	var angulo_perna_direita := float(membros.get("perna_direita", 0.0))
	var geometria_perna_esquerda := obter_geometria_membro_articulado(raiz_perna_esquerda, angulo_perna_esquerda, 18.0)
	var geometria_perna_direita := obter_geometria_membro_articulado(raiz_perna_direita, angulo_perna_direita, 18.0)
	_desenhar_membro_articulado(self, raiz_perna_esquerda, angulo_perna_esquerda, 18.0, 4.8, pele)
	_desenhar_membro_articulado(self, raiz_perna_direita, angulo_perna_direita, 18.0, 4.8, pele)
	var pernas_id := str(equipamentos_visuais_jogador.get("pernas", ""))
	if not pernas_id.is_empty():
		var cor_pernas := _cor_equipamento_batalha(pernas_id)
		var impacto_greva := _impacto if _lado_efeito == "heroi" else 0.0
		var evento_greva := _tipo_efeito if _lado_efeito == "heroi" else "neutro"
		var rigidez_esquerda := obter_resposta_armadura_rigida_batalha(_tempo, impacto_greva, "greva", evento_greva, familia_arma)
		var rigidez_direita := obter_resposta_armadura_rigida_batalha(_tempo + 0.16, impacto_greva, "greva", evento_greva, familia_arma)
		_desenhar_caneleira_articulada(self, geometria_perna_esquerda, cor_pernas, 4.8, rigidez_esquerda)
		_desenhar_caneleira_articulada(self, geometria_perna_direita, cor_pernas.darkened(0.08), 4.8, rigidez_direita)
	var pes_id := str(equipamentos_visuais_jogador.get("pes", ""))
	if not pes_id.is_empty():
		var cor_pes := _cor_equipamento_batalha(pes_id).darkened(0.16)
		_desenhar_calcado_articulado(self, geometria_perna_esquerda, angulo_perna_esquerda, cor_pes)
		_desenhar_calcado_articulado(self, geometria_perna_direita, angulo_perna_direita, cor_pes.darkened(0.08))
	draw_line(Vector2(-4, -5), Vector2(0, -2), luz_pele, 1.0)
	draw_line(Vector2(4, -5), Vector2(0, -2), sombra_pele, 1.0)

	# A apresentação de batalha mantém a mesma condição inicial da exploração:
	# roupa íntima simples e discreta, sem inventar armadura ou roupa extra.
	var cor_roupa_intima := Color("#344b62") if sexo_jogador == "masculino" else Color("#493c5b")
	if sexo_jogador == "feminino":
		draw_colored_polygon(PackedVector2Array([
			Vector2(-5, -7), Vector2(-3, -9), Vector2(-1, -7),
			Vector2(-1, -2), Vector2(-6, -2)
		]), cor_roupa_intima)
		draw_colored_polygon(PackedVector2Array([
			Vector2(5, -7), Vector2(3, -9), Vector2(1, -7),
			Vector2(1, -2), Vector2(6, -2)
		]), cor_roupa_intima)
		draw_colored_polygon(PackedVector2Array([
			Vector2(-5, -8), Vector2(-3, -10), Vector2(-1, -8),
			Vector2(-1, -5), Vector2(-5, -5)
		]), cor_roupa_intima.lightened(0.1))
		draw_colored_polygon(PackedVector2Array([
			Vector2(5, -8), Vector2(3, -10), Vector2(1, -8),
			Vector2(1, -5), Vector2(5, -5)
		]), cor_roupa_intima.lightened(0.1))
	else:
		draw_colored_polygon(PackedVector2Array([
			Vector2(-5, 10), Vector2(5, 10), Vector2(5, 17),
			Vector2(1, 19), Vector2(-1, 19), Vector2(-5, 17)
		]), cor_roupa_intima)
	draw_line(Vector2(-5, 11), Vector2(5, 11), cor_roupa_intima.lightened(0.2), 1.0)

	# Cabeça e cabelo têm um pivô próprio: a nuca acompanha o tronco,
	# mas compensa suavemente a linha das três lâminas sem virar a câmera para a frente.
	var deslocamento_cabeca_pose: Vector2 = pose_costas.get("cabeca", Vector2.ZERO)
	var rotacao_cabeca_pose := float(pose_costas.get("rotacao_cabeca", 0.0))
	draw_set_transform(
		p + deslocamento_pose + deslocamento_cabeca_pose * escala * escala_pose,
		rotacao_pose + rotacao_cabeca_pose,
		escala * escala_pose
	)
	# Cabeça e cabelo seguem raça e aparência do perfil; rosto não aparece na vista traseira.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-7, -19), Vector2(-6, -26), Vector2(0, -29),
		Vector2(6, -26), Vector2(7, -19), Vector2(5, -13),
		Vector2(-5, -13)
	]), pele)
	var cabelo := Color("#382b27")
	if "prateado" in aparencia or "cor_de_lua" in aparencia:
		cabelo = Color("#d5d7df")
	elif "ruivo" in aparencia:
		cabelo = Color("#a94e2f")
	elif "trancas" in aparencia:
		cabelo = Color("#5a3929")
	elif raca == "umbral":
		cabelo = Color("#211d35")
	elif raca == "draconiano":
		cabelo = Color("#403f4a")
	if not "careca" in aparencia:
		draw_colored_polygon(PackedVector2Array([
			Vector2(-7, -23), Vector2(-5, -29), Vector2(1, -31),
			Vector2(7, -26), Vector2(6, -18), Vector2(3, -15),
			Vector2(-4, -15), Vector2(-7, -18)
		]), cabelo)
	# Mechas independentes recebem balanço e impulso visual no impacto.
	# A opção careca não desenha cabelo nem recebe mechas artificiais.
	if not "careca" in aparencia:
		var intensidade_impacto_cabelo := _impacto if _lado_efeito == "heroi" else 0.0
		var perfil_cabelo := _perfil_impacto_abertura if intensidade_impacto_cabelo > 0.0 else ""
		var tipo_impacto_cabelo := _tipo_efeito if intensidade_impacto_cabelo > 0.0 else "neutro"
		var cor_mecha := cabelo.darkened(0.08)
		var longo := "cabelo_longo" in aparencia or "cabelo_ondulado" in aparencia
		var trancado := "trancas" in aparencia
		var rabo := "rabo_cavalo" in aparencia
		var quantidade_mechas := 4 if (longo or trancado or rabo) else 2
		for indice_mecha in range(quantidade_mechas):
			var fracao_mecha := float(indice_mecha) / maxf(1.0, float(quantidade_mechas - 1))
			var x_mecha := -8.0 if indice_mecha % 2 == 0 else 8.0
			if indice_mecha >= 2:
				x_mecha = -5.0 if indice_mecha % 2 == 0 else 5.0
			var raiz_mecha := Vector2(x_mecha, -23.0)
			if rabo:
				raiz_mecha = Vector2(lerpf(5.0, 8.0, fracao_mecha), -25.0)
			var comprimento_mecha := 7.0
			if longo:
				comprimento_mecha = 12.0 + float(indice_mecha % 2) * 2.0
			elif trancado or rabo:
				comprimento_mecha = 14.0
			# O mesmo cálculo testado alimenta diretamente os três segmentos
			# desenhados: raiz, meio e ponta têm inércia e resposta próprias.
			var angulos_segmentos: Array[float] = obter_angulos_mecha_batalha(
				_tempo, intensidade_impacto_cabelo, tipo_impacto_cabelo,
				perfil_cabelo, indice_mecha, trancado, _tempo_arma_normal, familia_arma
			)
			_desenhar_mecha_batalha(raiz_mecha, comprimento_mecha, angulos_segmentos, cor_mecha.darkened(0.025 * indice_mecha))

	# A Santoryu exige uma leitura de três quartos: o rosto vira para a lâmina
	# presa entre os dentes, sem trocar a perspectiva geral da arena.
	if _santoryu_ativo:
		_desenhar_perfil_boca_santoryu(pele)

	# Orelhas e chifres seguem os campos anatômicos salvos no perfil.
	var orelhas_id := str(anatomia.get("orelhas", "humanas"))
	if orelhas_id in ["elficas_pontudas", "alongadas", "pontudas_sutis", "bestiais", "orc", "draconicas"]:
		var ponta_orelha := Vector2(-13, -22) if orelhas_id == "elficas_pontudas" else Vector2(-11, -24)
		draw_colored_polygon(PackedVector2Array([
			Vector2(-5, -22), ponta_orelha, Vector2(-5, -17)
		]), pele.darkened(0.05))
		draw_colored_polygon(PackedVector2Array([
			Vector2(5, -22), Vector2(-ponta_orelha.x, ponta_orelha.y), Vector2(5, -17)
		]), pele.darkened(0.05))
	var chifres_id := str(anatomia.get("chifres", "nenhum"))
	if chifres_id != "nenhum" and not chifres_id.is_empty():
		var cor_chifre := Color("#51483f") if "dracon" in chifres_id else Color("#45384c") if "sombr" in chifres_id else Color("#715b43")
		draw_colored_polygon(PackedVector2Array([
			Vector2(-4, -26), Vector2(-8, -34), Vector2(-1, -29)
		]), cor_chifre)
		draw_colored_polygon(PackedVector2Array([
			Vector2(4, -26), Vector2(8, -34), Vector2(1, -29)
		]), cor_chifre)

	# Restaura o pivô do tronco antes de desenhar armaduras, acessórios e escudos.
	draw_set_transform(p + deslocamento_pose, rotacao_pose, escala * escala_pose)
	# Os slots de pernas e pés já foram desenhados presos às articulações acima.
	var torso_id := str(equipamentos_visuais_jogador.get("torso", ""))
	if not torso_id.is_empty():
		var cor_torso := _cor_equipamento_batalha(torso_id)
		draw_colored_polygon(PackedVector2Array([
			Vector2(-10, -8), Vector2(-7, -12), Vector2(0, -14),
			Vector2(7, -12), Vector2(10, -8), Vector2(8, 8),
			Vector2(0, 11), Vector2(-8, 8)
		]), cor_torso)
		# Placas/costuras nas costas variam com o tipo real da peça equipada.
		if "placas" in torso_id or "aco" in torso_id:
			draw_line(Vector2(-6, -7), Vector2(6, -7), Color("#d4dce1"), 1.5)
			draw_line(Vector2(0, -10), Vector2(0, 8), Color("#c2cbd1"), 1.2)
			var impacto_placa := _impacto if _lado_efeito == "heroi" else 0.0
			var evento_placa := _tipo_efeito if _lado_efeito == "heroi" else "neutro"
			var placa_esquerda := obter_resposta_armadura_rigida_batalha(_tempo, impacto_placa, "ombro", evento_placa, familia_arma)
			var placa_direita := obter_resposta_armadura_rigida_batalha(_tempo + 0.12, impacto_placa, "ombro", evento_placa, familia_arma)
			var deslocamento_placa_esquerda: Vector2 = placa_esquerda.get("deslocamento", Vector2.ZERO)
			var deslocamento_placa_direita: Vector2 = placa_direita.get("deslocamento", Vector2.ZERO)
			var ancora_ombro_esquerdo := obter_ancora_placa_ombro_batalha(raiz_braco_esquerdo, angulo_braco_esquerdo, placa_esquerda, "esquerdo")
			var ancora_ombro_direito := obter_ancora_placa_ombro_batalha(raiz_braco_direito, angulo_braco_direito, placa_direita, "direito")
			_desenhar_placa_rigida(self, ancora_ombro_esquerdo.get("posicao", raiz_braco_esquerdo), Vector2(6.0, 4.0), cor_torso.lightened(0.24), float(ancora_ombro_esquerdo.get("rotacao", 0.0)))
			_desenhar_placa_rigida(self, ancora_ombro_direito.get("posicao", raiz_braco_direito), Vector2(6.0, 4.0), cor_torso.lightened(0.12), float(ancora_ombro_direito.get("rotacao", 0.0)))
		elif "malha" in torso_id:
			for y in range(-7, 7, 3):
				draw_line(Vector2(-5, y), Vector2(5, y), Color("#b0bac1", 0.72), 1.0)
		else:
			draw_line(Vector2(-6, -4), Vector2(6, 5), cor_torso.lightened(0.2), 1.2)
	var cabeca_id := str(equipamentos_visuais_jogador.get("cabeca", ""))
	if not cabeca_id.is_empty():
		var cor_cabeca := _cor_equipamento_batalha(cabeca_id)
		if "capuz" in cabeca_id:
			# Capuz de tecido envolve a nuca sem virar um elmo metálico.
			draw_colored_polygon(PackedVector2Array([
				Vector2(-8, -21), Vector2(-6, -29), Vector2(0, -32),
				Vector2(6, -29), Vector2(8, -21), Vector2(5, -16),
				Vector2(-5, -16)
			]), cor_cabeca)
			draw_line(Vector2(-6, -19), Vector2(6, -19), cor_cabeca.lightened(0.3), 1.0)
		else:
			draw_colored_polygon(PackedVector2Array([
				Vector2(-8, -23), Vector2(-6, -30), Vector2(0, -32),
				Vector2(6, -30), Vector2(8, -23), Vector2(5, -17),
				Vector2(-5, -17)
			]), cor_cabeca)
			if "placas" in cabeca_id:
				draw_line(Vector2(-5, -25), Vector2(5, -25), Color("#d7dfe4"), 1.4)
	var colar_id := str(equipamentos_visuais_jogador.get("colar", ""))
	if not colar_id.is_empty():
		var inercia_colar := obter_inercia_acessorio_batalha(_tempo, _tempo_arma_normal, familia_arma, 0.72, "pescoco")
		var pingente: Vector2 = Vector2(0, -3) + inercia_colar.get("deslocamento", Vector2.ZERO)
		draw_line(Vector2(-3, -9), pingente, Color("#e4c66d"), 1.7)
		draw_circle(pingente, 2.0, Color("#e4c66d"))
	var anel_id := str(equipamentos_visuais_jogador.get("anel", ""))
	if not anel_id.is_empty():
		var inercia_anel := obter_inercia_acessorio_batalha(_tempo, _tempo_arma_normal, familia_arma, 0.35, "mao")
		draw_circle(Vector2(12, 10) + inercia_anel.get("deslocamento", Vector2.ZERO) * 0.45, 1.5, Color("#e7d17a"))
	var cinto_id := str(equipamentos_visuais_jogador.get("cinto", ""))
	if not cinto_id.is_empty():
		var cor_cinto := _cor_equipamento_batalha(cinto_id).darkened(0.12)
		var inercia_cinto := obter_inercia_acessorio_batalha(_tempo, _tempo_arma_normal, familia_arma, 1.15, "cintura")
		var deslocamento_cinto: Vector2 = inercia_cinto.get("deslocamento", Vector2.ZERO)
		draw_line(Vector2(-6, 10), Vector2(6, 10), cor_cinto, 3.0)
		draw_rect(Rect2(Vector2(-1.5, 8.5) + deslocamento_cinto * 0.18, Vector2(3, 3)), Color("#d9ba70"), true)
		if "viajante" in cinto_id:
			var bolsa := Vector2(6, 9) + deslocamento_cinto
			draw_rect(Rect2(bolsa, Vector2(3, 4)), cor_cinto.lightened(0.16), true)

	# Escudo aparece somente se o slot secundário contiver um escudo real.
	var secundaria_id := str(equipamentos_visuais_jogador.get("mao_secundaria", ""))
	if secundaria_id.begins_with("escudo_"):
		var cor_escudo := _cor_equipamento_batalha(secundaria_id)
		var impacto_escudo := _impacto if _lado_efeito == "heroi" else 0.0
		var evento_escudo := _tipo_efeito if _lado_efeito == "heroi" else "neutro"
		var rigidez_escudo := obter_resposta_escudo_batalha(_tempo, _tempo_arma_normal, impacto_escudo, 2.0, evento_escudo, familia_arma)
		var ancora_escudo := obter_ancora_escudo_batalha(geometria_braco_esquerdo, angulo_braco_esquerdo, rigidez_escudo)
		var centro_escudo: Vector2 = ancora_escudo.get("posicao", Vector2(-13, 3))
		var transformacao_escudo := Transform2D(float(ancora_escudo.get("rotacao", 0.0)), centro_escudo)
		var contorno_escudo := PackedVector2Array([Vector2(-4,-8),Vector2(3,-11),Vector2(6,-6),Vector2(5,8),Vector2(0,12),Vector2(-5,6)])
		var pontos_escudo := PackedVector2Array()
		for ponto in contorno_escudo:
			pontos_escudo.append(transformacao_escudo * ponto)
		draw_colored_polygon(pontos_escudo, cor_escudo)
		for indice in range(pontos_escudo.size()):
			draw_line(pontos_escudo[indice], pontos_escudo[(indice+1)%pontos_escudo.size()], cor_escudo.darkened(0.42), 1.1, true)
		draw_line(transformacao_escudo * Vector2(0,-7), transformacao_escudo * Vector2(0,8), Color("#e1c37c"), 1.5, true)
		draw_circle(transformacao_escudo * Vector2.ZERO, 1.5, Color("#f0d99b"))

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func obter_familia_visual_inimigo(dados: Dictionary) -> String:
	return VISUAL_CRIATURA_COMPARTILHADO.obter_familia_visual_dados(dados)


## Fragmento temporário do membro amputado. É apenas apresentação: física,
## dano e persistência continuam sob autoridade do servidor.
class FragmentoAnatomicoVisual extends Node2D:
	var _configuracao: Dictionary = {}
	var _tempo := 0.0
	var _duracao := 4.2
	var _velocidade := Vector2.ZERO
	var _rotacao := 0.0
	var _escala_fragmento := 1.0

	func configurar(configuracao: Dictionary, evento_id: String, escala_ator: float) -> void:
		_configuracao = configuracao.duplicate(true)
		_escala_fragmento = clampf(escala_ator, 0.65, 1.9)
		var semente := absi(evento_id.hash())
		_velocidade = Vector2(-24.0 - float(semente % 23), -38.0 - float((semente / 7) % 19))
		_rotacao = -0.65 + float(semente % 130) / 100.0
		rotation = _rotacao
		scale = Vector2.ONE * _escala_fragmento
		z_index = 8
		set_process(true)
		queue_redraw()

	func _process(delta: float) -> void:
		_tempo += delta
		_velocidade.y += 115.0 * delta
		position += _velocidade * delta
		rotation += delta * 0.9
		if _tempo > 2.4:
			modulate.a = clampf(1.0 - (_tempo - 2.4) / maxf(0.1, _duracao - 2.4), 0.0, 1.0)
		if _tempo >= _duracao:
			queue_free()

	func _draw() -> void:
		var forma := str(_configuracao.get("forma", "organica")).to_lower()
		var cor_base := Color("#80604b")
		var cor_bruta: Variant = _configuracao.get("cor", Color("#80604b"))
		if cor_bruta is Color:
			cor_base = cor_bruta
		elif cor_bruta is String:
			cor_base = Color(str(cor_bruta))
		var contorno := Color("#211b19", 0.95)
		draw_circle(Vector2(2, 8), 4.0, Color(0, 0, 0, 0.24))
		if forma in ["alongada", "cauda", "membro"]:
			var poligono := PackedVector2Array([Vector2(-17, -3), Vector2(-9, -7), Vector2(10, -4), Vector2(19, 0), Vector2(9, 5), Vector2(-12, 4)])
			draw_colored_polygon(poligono, contorno)
			draw_colored_polygon(PackedVector2Array([Vector2(-14, -2), Vector2(-8, -5), Vector2(9, -2), Vector2(15, 0), Vector2(8, 3), Vector2(-10, 2)]), cor_base)
			draw_line(Vector2(-9, -2), Vector2(10, 0), cor_base.lightened(0.35), 1.4)
		elif forma in ["placa", "escama", "carapaca"]:
			var placa := PackedVector2Array([Vector2(-11, 0), Vector2(-5, -8), Vector2(6, -7), Vector2(12, 1), Vector2(3, 8), Vector2(-8, 6)])
			draw_colored_polygon(placa, contorno)
			draw_colored_polygon(PackedVector2Array([Vector2(-8, 0), Vector2(-4, -5), Vector2(5, -5), Vector2(9, 1), Vector2(2, 5), Vector2(-6, 4)]), cor_base)
			draw_line(Vector2(-3, -4), Vector2(3, 3), cor_base.lightened(0.38), 1.2)
		else:
			draw_colored_polygon(PackedVector2Array([Vector2(-10, -4), Vector2(-4, -8), Vector2(8, -5), Vector2(11, 3), Vector2(2, 7), Vector2(-9, 4)]), contorno)
			draw_colored_polygon(PackedVector2Array([Vector2(-7, -3), Vector2(-3, -6), Vector2(6, -3), Vector2(8, 2), Vector2(1, 5), Vector2(-6, 3)]), cor_base)
		draw_circle(Vector2(-5, -1), 1.2, Color("#d58b78", 0.85))


static func obter_resposta_escudo_batalha(tempo: float, tempo_ataque: float, impacto: float, massa: float = 1.8, tipo_acao: String = "neutro", familia_arma: String = "espada") -> Dictionary:
	# Bloqueio trava o antebraço; impacto lateral torce a borda; golpes pesados
	# transferem mais impulso sem transformar a peça rígida em tecido.
	var movimento := obter_trajetoria_arma_visual(tempo_ataque, familia_arma)
	var peso := clampf(massa, 1.0, 3.0)
	var intensidade := float(movimento.get("intensidade", 0.0))
	var recuo := clampf(impacto, 0.0, 1.0)
	var bloqueio := 1.0 if tipo_acao == "defesa" else 0.0
	var lateral := 1.0 if tipo_acao == "impacto_lateral" else 0.0
	var peso_golpe := 1.25 if familia_arma in ["bisento", "machado", "kanabo"] else 1.0
	var oscilacao := sin(tempo * 2.1) * 0.006 / peso
	var angulo := clampf(-intensidade * 0.035 / peso + recuo * (0.075 + lateral * 0.055) * peso_golpe + oscilacao - bloqueio * 0.025, -0.16, 0.16)
	var deslocamento := Vector2(-intensidade * 0.32 / peso - lateral * recuo * 0.7, recuo * (1.15 + lateral * 0.8) / peso - bloqueio * 0.35)
	var travamento := clampf(1.0 - recuo * 0.18 * peso_golpe + bloqueio * 0.16, 0.72, 1.0)
	return {"angulo":angulo,"deslocamento":deslocamento,"travamento":travamento,"fase":str(movimento.get("fase","repouso")),"massa":peso,"bloqueio":bloqueio > 0.0,"impactoLateral":lateral > 0.0,"transferencia":recuo * peso_golpe}

static func obter_ancora_escudo_batalha(geometria_braco: Dictionary, angulo_braco: float, resposta: Dictionary = {}) -> Dictionary:
	# O escudo permanece ligado à mão, mas recebe afastamento controlado do tronco.
	var mao: Vector2 = geometria_braco.get("extremidade", Vector2.ZERO)
	var direcao := Vector2(-1.0, 0.0).rotated(angulo_braco)
	var deslocamento: Vector2 = resposta.get("deslocamento", Vector2.ZERO)
	var posicao := mao + direcao * 3.0 + deslocamento
	return {"posicao":posicao,"rotacao":angulo_braco + float(resposta.get("angulo", 0.0)),"mao":mao,"folga":posicao.distance_to(mao)}

static func obter_ancora_placa_ombro_batalha(raiz_braco: Vector2, angulo_braco: float, resposta: Dictionary = {}, lado: String = "esquerdo") -> Dictionary:
	# Ombreira acompanha a raiz do braço, desloca-se para fora do pescoço
	# e só vibra dentro da folga mínima das correias rígidas.
	var sinal_lado := -1.0 if lado == "esquerdo" else 1.0
	var folga_lateral := Vector2(sinal_lado * 2.0, -0.8).rotated(angulo_braco * 0.34)
	var deslocamento: Vector2 = resposta.get("deslocamento", Vector2.ZERO)
	var centro := raiz_braco + folga_lateral + deslocamento
	var centro_pescoco := Vector2(0.0, -15.0)
	var vetor_folga := centro - centro_pescoco
	var distancia := vetor_folga.length()
	if distancia < 7.5:
		centro = centro_pescoco + vetor_folga.normalized() * 7.5 if distancia > 0.001 else centro_pescoco + Vector2(sinal_lado * 7.5, 0.0)
	return {"posicao":centro,"rotacao":angulo_braco * 0.34 + float(resposta.get("angulo", 0.0)),"folga_pescoco":centro.distance_to(centro_pescoco),"lado":lado}

static func obter_resposta_armadura_rigida_batalha(tempo: float, impacto: float, tipo_peca: String = "placa", tipo_evento: String = "neutro", familia_arma: String = "espada") -> Dictionary:
	# Metal e couro reforçado não ondulam: só vibração mínima e folga de correias.
	var massa := 1.0
	var amplitude := 0.012
	match tipo_peca:
		"ombro":
			massa = 1.45
			amplitude = 0.008
		"greva":
			massa = 1.8
			amplitude = 0.006
		"peitoral":
			massa = 2.2
			amplitude = 0.004
	var forca := clampf(impacto, 0.0, 1.0)
	var lateral := 1.0 if tipo_evento == "impacto_lateral" else 0.0
	var bloqueio := 1.0 if tipo_evento == "defesa" else 0.0
	var multiplicador_golpe := 1.3 if familia_arma in ["bisento", "machado", "kanabo"] else 1.0
	var vibracao := sin(tempo * (8.0 / massa)) * amplitude
	var angulo := clampf(vibracao + forca * (0.018 + lateral * 0.025) * multiplicador_golpe / massa - bloqueio * 0.006, -0.045, 0.045)
	var deslocamento := Vector2(sin(tempo * 5.0 / massa) * amplitude * 0.35 + lateral * forca * 0.12, forca * (0.22 + lateral * 0.16) / massa)
	return {"angulo":angulo,"deslocamento":deslocamento,"compressao":1.0 - forca * 0.012 / massa,"massa":massa,"impactoLateral":lateral > 0.0,"bloqueio":bloqueio > 0.0}

static func obter_trajetoria_arma_secundaria_batalha(tempo: float, familia_arma: String, arma_id: String = "") -> Dictionary:
	# A arma de apoio tem atraso e arco próprios; armas leves respondem mais rápido.
	var fator := 0.58
	var atraso := 0.045
	if familia_arma in ["adaga", "garras", "foices"]:
		fator = 0.78
		atraso = 0.018
	elif familia_arma in ["bisento", "machado", "kanabo"]:
		fator = 0.42
		atraso = 0.075
	var base := obter_trajetoria_arma_visual(tempo, familia_arma)
	var ajustada := obter_trajetoria_arma_visual(tempo + atraso, familia_arma)
	var deslocamento_ajustado: Vector2 = ajustada.get("deslocamento", Vector2.ZERO)
	return {"fase":str(base.get("fase","repouso")),"rotacao":float(ajustada.get("rotacao",0.0))*fator,"deslocamento":deslocamento_ajustado*fator,"arrasto":float(ajustada.get("arrasto",0.0))*fator,"massa":1.0/fator,"armaId":arma_id}

static func _desenhar_placa_rigida(canvas: CanvasItem, centro: Vector2, tamanho: Vector2, cor: Color, angulo: float = 0.0) -> void:
	var transformacao := Transform2D(angulo, centro)
	var metade := tamanho * 0.5
	var base := PackedVector2Array([Vector2(-metade.x,-metade.y*0.55),Vector2(-metade.x*0.55,-metade.y),Vector2(metade.x*0.72,-metade.y*0.85),Vector2(metade.x,0.0),Vector2(metade.x*0.58,metade.y),Vector2(-metade.x*0.72,metade.y*0.72)])
	var pontos := PackedVector2Array()
	for ponto in base:
		pontos.append(transformacao * ponto)
	canvas.draw_colored_polygon(pontos, cor)
	for indice in range(pontos.size()):
		canvas.draw_line(pontos[indice], pontos[(indice+1)%pontos.size()], cor.darkened(0.42), 0.9, true)
	canvas.draw_line(transformacao * Vector2(-metade.x*0.42,0.0), transformacao * Vector2(metade.x*0.48,0.0), cor.lightened(0.42), 0.8, true)
	canvas.draw_circle(transformacao * Vector2.ZERO, 0.65, cor.lightened(0.55))

## Cada mecha é composta por três trechos com atraso angular: a raiz acompanha
## o crânio, o meio absorve o movimento e a ponta reage por último ao impacto.
static func obter_inercia_acessorio_batalha(tempo: float, tempo_ataque: float, familia_arma: String, massa: float, ponto: String = "corpo") -> Dictionary:
	var movimento := obter_trajetoria_arma_visual(tempo_ataque, familia_arma)
	var intensidade := float(movimento.get("intensidade", 0.0))
	var arrasto := float(movimento.get("arrasto", 0.0))
	var rotacao_golpe := float(movimento.get("rotacao", 0.0))
	var atraso := clampf(massa, 0.25, 2.4)
	var fator_ponto := 1.0
	match ponto:
		"pulso":
			fator_ponto = 0.42
		"cintura":
			fator_ponto = 0.68
		"pescoco":
			fator_ponto = 0.30
		"mao":
			fator_ponto = 0.58
	var direcao := -signf(rotacao_golpe)
	var oscilacao := sin(tempo * (3.2 / atraso) + atraso) * 0.012 * atraso
	var angulo := direcao * intensidade * (0.035 + atraso * 0.045) * fator_ponto + arrasto * 0.035 * atraso + oscilacao
	var deslocamento := Vector2(direcao * intensidade * atraso * 0.72, arrasto * atraso * 0.28)
	return {"angulo":clampf(angulo,-0.32,0.32),"deslocamento":deslocamento,"arrasto":arrasto,"fase":str(movimento.get("fase","repouso"))}

static func obter_movimento_capa_batalha(tempo: float, tempo_ataque: float, familia_arma: String = "espada") -> Dictionary:
	var movimento := obter_trajetoria_arma_visual(tempo_ataque, familia_arma)
	var arrasto := float(movimento.get("arrasto", 0.0))
	var intensidade := float(movimento.get("intensidade", 0.0))
	var onda := sin(tempo * 4.2) * 0.8 + arrasto * 2.8
	var deslocamento := -signf(float(movimento.get("rotacao", 0.0))) * intensidade * 2.2
	return {"onda":onda,"deslocamento":deslocamento,"arrasto":arrasto,"fase":str(movimento.get("fase","repouso"))}

static func obter_angulos_mecha_batalha(tempo: float, intensidade_impacto: float, tipo: String, perfil: String, indice: int, trancado: bool = false, tempo_ataque: float = 99.0, familia_arma: String = "espada") -> Array[float]:
	var fase := float(indice) * 1.25
	var oscilacao := sin(tempo * 5.8 + fase) * 0.07
	var forca := clampf(intensidade_impacto, 0.0, 1.0)
	var direcao := -1.0
	if perfil in ["mergulho_aereo", "salto_aracnideo"]:
		direcao = 0.72
	elif perfil in ["golpe_cauda", "impacto_pesado"]:
		direcao = -1.25
	var escala_critico := 1.35 if tipo == "critico" else 1.0
	var trajetoria_golpe := obter_trajetoria_arma_visual(tempo_ataque, familia_arma)
	var impulso_ataque := float(trajetoria_golpe.get("intensidade", 0.0))
	var arrasto_ataque := float(trajetoria_golpe.get("arrasto", 0.0))
	var sinal_golpe := signf(float(trajetoria_golpe.get("rotacao", 0.0)))
	var resultado: Array[float] = []
	for segmento in range(3):
		var fracao := float(segmento + 1) / 3.0
		var atraso := sin(tempo * (5.0 - float(segmento) * 0.8) + fase + float(segmento) * 0.72) * 0.035
		var reacao := forca * direcao * escala_critico * (0.18 + fracao * 0.42)
		# A ponta do cabelo responde por último ao arrasto do golpe; tranças
		# conservam massa maior e amortecem a aceleração sem ficarem rígidas.
		var inercia_golpe := -sinal_golpe * impulso_ataque * (0.035 + fracao * 0.12) - arrasto_ataque * fracao * 0.045
		var angulo := (oscilacao + atraso + reacao + inercia_golpe) * (0.72 if trancado else 1.0)
		resultado.append(clampf(angulo, -0.68, 0.68))
	return resultado

func _desenhar_mecha_batalha(raiz: Vector2, comprimento: float, angulos: Array[float], cor: Color) -> void:
	var segmentos := 3
	var passo := comprimento / float(segmentos)
	var ponto := raiz
	var angulo_acumulado := 0.0
	for indice in range(segmentos):
		var angulo_local := float(angulos[indice]) if indice < angulos.size() else 0.0
		angulo_acumulado += angulo_local
		var eixo := Vector2(0.0, passo).rotated(angulo_acumulado)
		var perpendicular := Vector2(1.28 - float(indice) * 0.22, 0.0).rotated(angulo_acumulado)
		var meio := ponto + eixo * 0.52
		var ponta := ponto + eixo
		var forma := PackedVector2Array([
			ponto - perpendicular,
			meio - perpendicular * 0.72,
			ponta,
			meio + perpendicular * 0.72,
			ponto + perpendicular
		])
		draw_colored_polygon(forma, cor.darkened(float(indice) * 0.035))
		draw_line(ponto - perpendicular * 0.42, meio - perpendicular * 0.24, cor.lightened(0.24), 0.7, true)
		ponto = ponta
