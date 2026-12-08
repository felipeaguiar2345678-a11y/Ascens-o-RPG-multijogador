extends CanvasLayer

const SistemaCombate = preload("res://scripts/sistema_combate.gd")
const TEMA_VISUAL = preload("res://scripts/tema_visual.gd")
## Interface de combate por turnos; apenas envia intenções ao servidor autoritativo.

var painel: PanelContainer
var titulo: Label
var texto_maestria_arma: Label
var palco: Control
var barra_vida_jogador: ProgressBar
var texto_vida_jogador: Label
var barra_mana: ProgressBar
var texto_mana: Label
var painel_inimigos: VBoxContainer
var historico: RichTextLabel
var mensagem: Label
var botoes: Array[Button] = []
var aguardando_resposta := false
var _ultima_suprema_visual_chave := ""
var _ultimo_efeito_arma_visual_chave := ""
var _ultima_suprema_classe_visual_chave := ""
var alvo_selecionado_id := ""
var combate_ativo := false
var minha_vez := true
var botao_habilidade: Button
var botao_suprema: Button
var barra_suprema: ProgressBar
var texto_suprema: Label
var texto_suprema_classe: Label
var barra_suprema_classe: ProgressBar
var texto_suprema_avancada: Label
var barra_suprema_avancada: ProgressBar
var botao_suprema_classe: Button
var botao_suprema_avancada: Button
var botao_suprema_combinada: Button
var habilidade_atual_id := ""
var botao_modo_agressivo: Button
var botao_modo_defensivo: Button
var botao_modo_equilibrado: Button
var botao_ordem_atacar: Button
var botao_ordem_proteger: Button
var botao_ordem_habilidade: Button
var texto_combo: Label
var barra_combo: ProgressBar
var botao_pocoes: Button
var menu_pocoes: PopupMenu
var _pocoes_menu_ids: Dictionary = {}
var estado_combate_visual: Dictionary = {}
var _overlay_transicao: ColorRect
var _camera_mundo: Camera2D
var _zoom_camera_original := Vector2.ONE
var _offset_camera_original := Vector2.ZERO
var _combate_visual_iniciado := false
var _transicao_em_andamento := false
var _abertura_ataque_pendente: Dictionary = {}

func _ready() -> void:
	layer = 20
	_construir_interface()
	var rede = _obter_rede_multiplayer()
	if rede != null:
		rede.combate_atualizado.connect(_ao_atualizar_combate)
		rede.combate_finalizado.connect(_ao_finalizar_combate)
		rede.erro_combate.connect(_ao_erro_combate)
		rede.relogio_mundo_atualizado.connect(Callable(palco, "atualizar_contexto_celeste"))
	visible = false

func _obter_rede_multiplayer() -> Node:
	return get_node_or_null("/root/RedeMultiplayer")

func _construir_interface() -> void:
	painel = PanelContainer.new()
	painel.name = "PainelCombate"
	TEMA_VISUAL.aplicar(painel)
	painel.anchor_left = 0.08
	painel.anchor_top = 0.06
	painel.anchor_right = 0.92
	painel.anchor_bottom = 0.94
	painel.offset_left = 0
	painel.offset_top = 0
	painel.offset_right = 0
	painel.offset_bottom = 0
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("#171d25")
	estilo.border_color = Color("#b99a62")
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(8)
	estilo.content_margin_left = 12
	estilo.content_margin_right = 12
	estilo.content_margin_top = 10
	estilo.content_margin_bottom = 10
	painel.add_theme_stylebox_override("panel", estilo)
	add_child(painel)

	_overlay_transicao = ColorRect.new()
	_overlay_transicao.name = "TransicaoCinematograficaCombate"
	_overlay_transicao.anchor_left = 0.0
	_overlay_transicao.anchor_top = 0.0
	_overlay_transicao.anchor_right = 1.0
	_overlay_transicao.anchor_bottom = 1.0
	_overlay_transicao.offset_left = 0.0
	_overlay_transicao.offset_top = 0.0
	_overlay_transicao.offset_right = 0.0
	_overlay_transicao.offset_bottom = 0.0
	_overlay_transicao.color = Color("#080d16", 0.0)
	_overlay_transicao.z_index = 100
	_overlay_transicao.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay_transicao.focus_mode = Control.FOCUS_NONE
	_overlay_transicao.visible = false
	add_child(_overlay_transicao)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 7)
	painel.add_child(coluna)

	titulo = Label.new()
	titulo.text = "COMBATE"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 21)
	titulo.add_theme_color_override("font_color", Color("#f0d39b"))
	coluna.add_child(titulo)
	texto_maestria_arma = Label.new()
	texto_maestria_arma.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto_maestria_arma.add_theme_font_size_override("font_size", 12)
	texto_maestria_arma.add_theme_color_override("font_color", Color("#d9c59e"))
	coluna.add_child(texto_maestria_arma)

	palco = preload("res://scripts/palco_combate.gd").new()
	palco.name = "PalcoVisualCombate"
	coluna.add_child(palco)
	palco.alvo_selecionado.connect(_ao_selecionar_alvo)

	var jogador_linha := HBoxContainer.new()
	coluna.add_child(jogador_linha)
	texto_vida_jogador = Label.new()
	texto_vida_jogador.custom_minimum_size.x = 100
	jogador_linha.add_child(texto_vida_jogador)
	barra_vida_jogador = _criar_barra(Color("#b94c4c"))
	jogador_linha.add_child(barra_vida_jogador)

	var mana_linha := HBoxContainer.new()
	coluna.add_child(mana_linha)
	texto_mana = Label.new()
	texto_mana.custom_minimum_size.x = 100
	mana_linha.add_child(texto_mana)
	barra_mana = _criar_barra(Color("#477fc2"))
	mana_linha.add_child(barra_mana)

	painel_inimigos = VBoxContainer.new()
	painel_inimigos.add_theme_constant_override("separation", 3)
	coluna.add_child(painel_inimigos)

	texto_suprema = Label.new()
	texto_suprema.text = "Carga da Suprema: 0/100"
	texto_suprema.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto_suprema.add_theme_color_override("font_color", Color("#e5c47b"))
	coluna.add_child(texto_suprema)
	barra_suprema = _criar_barra(Color("#d6a64e"))
	barra_suprema.max_value = 100
	coluna.add_child(barra_suprema)
	texto_suprema_classe = Label.new()
	texto_suprema_classe.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto_suprema_classe.add_theme_color_override("font_color", Color("#b7d8f0"))
	coluna.add_child(texto_suprema_classe)
	barra_suprema_classe = _criar_barra(Color("#62a9d7"))
	barra_suprema_classe.max_value = 100
	coluna.add_child(barra_suprema_classe)
	texto_suprema_avancada = Label.new()
	texto_suprema_avancada.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto_suprema_avancada.add_theme_color_override("font_color", Color("#c7a9ec"))
	coluna.add_child(texto_suprema_avancada)
	barra_suprema_avancada = _criar_barra(Color("#9b72d1"))
	barra_suprema_avancada.max_value = 100
	coluna.add_child(barra_suprema_avancada)
	var separador := HSeparator.new()
	coluna.add_child(separador)
	var rotulo_historico := Label.new()
	rotulo_historico.text = "Aconteceu na batalha"
	rotulo_historico.add_theme_color_override("font_color", Color("#d9c59e"))
	coluna.add_child(rotulo_historico)
	historico = RichTextLabel.new()
	historico.bbcode_enabled = false
	historico.scroll_following = true
	historico.size_flags_vertical = Control.SIZE_EXPAND_FILL
	historico.custom_minimum_size.y = 75
	coluna.add_child(historico)

	mensagem = Label.new()
	mensagem.text = "Escolha sua ação."
	mensagem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mensagem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(mensagem)

	var rotulo_acoes_principais := Label.new()
	rotulo_acoes_principais.text = "AÇÕES PRINCIPAIS"
	rotulo_acoes_principais.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo_acoes_principais.add_theme_font_size_override("font_size", 12)
	rotulo_acoes_principais.add_theme_color_override("font_color", Color("#e5c47b"))
	coluna.add_child(rotulo_acoes_principais)

	var acoes_principais := GridContainer.new()
	acoes_principais.name = "AcoesPrincipais"
	acoes_principais.columns = 2
	acoes_principais.add_theme_constant_override("h_separation", 8)
	acoes_principais.add_theme_constant_override("v_separation", 7)
	acoes_principais.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_child(acoes_principais)
	_aplicar_estilo_acao_principal(_adicionar_botao(acoes_principais, "Atacar", SistemaCombate.ACAO_ATAQUE))
	_aplicar_estilo_acao_principal(_adicionar_botao(acoes_principais, "Usar magia (8 PM)", SistemaCombate.ACAO_MAGIA))

	botao_habilidade = Button.new()
	botao_habilidade.text = "Habilidade inicial"
	botao_habilidade.custom_minimum_size = Vector2(0, 44)
	botao_habilidade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_habilidade.pressed.connect(_solicitar_habilidade)
	acoes_principais.add_child(botao_habilidade)
	_aplicar_estilo_acao_principal(botao_habilidade)

	botao_suprema = Button.new()
	botao_suprema.text = "Suprema — 0/100"
	botao_suprema.custom_minimum_size = Vector2(0, 44)
	botao_suprema.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_suprema.pressed.connect(_solicitar_suprema)
	acoes_principais.add_child(botao_suprema)
	_aplicar_estilo_acao_principal(botao_suprema)

	var rotulo_taticas := Label.new()
	rotulo_taticas.text = "TÁTICAS"
	rotulo_taticas.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo_taticas.add_theme_font_size_override("font_size", 11)
	rotulo_taticas.add_theme_color_override("font_color", Color("#c9b994"))
	coluna.add_child(rotulo_taticas)

	var acoes_taticas := HBoxContainer.new()
	acoes_taticas.name = "AcoesTaticas"
	acoes_taticas.add_theme_constant_override("separation", 6)
	acoes_taticas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_child(acoes_taticas)
	_adicionar_botao(acoes_taticas, "Defender", SistemaCombate.ACAO_DEFENDER)
	_adicionar_botao(acoes_taticas, "Esquivar", SistemaCombate.ACAO_ESQUIVAR)
	_adicionar_botao(acoes_taticas, "Fugir", SistemaCombate.ACAO_FUGIR)

	var acoes_especiais := GridContainer.new()
	acoes_especiais.name = "AcoesEspeciais"
	acoes_especiais.columns = 2
	acoes_especiais.add_theme_constant_override("h_separation", 6)
	acoes_especiais.add_theme_constant_override("v_separation", 5)
	acoes_especiais.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_child(acoes_especiais)
	botao_suprema_classe = _criar_botao_suprema_classe(acoes_especiais, "Suprema da classe", SistemaCombate.ACAO_SUPREMA_CLASSE)
	botao_suprema_avancada = _criar_botao_suprema_classe(acoes_especiais, "Suprema avançada", SistemaCombate.ACAO_SUPREMA_AVANCADA)
	botao_suprema_combinada = _criar_botao_suprema_classe(acoes_especiais, "Suprema combinada", SistemaCombate.ACAO_SUPREMA_COMBINADA)
	botao_pocoes = Button.new()
	botao_pocoes.text = "Poções"
	botao_pocoes.custom_minimum_size = Vector2(0, 32)
	botao_pocoes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_pocoes.pressed.connect(_abrir_menu_pocoes)
	acoes_especiais.add_child(botao_pocoes)
	_aplicar_estilo_acao_secundaria(botao_pocoes)

	menu_pocoes = PopupMenu.new()
	menu_pocoes.id_pressed.connect(_ao_selecionar_pocao)
	add_child(menu_pocoes)

	var painel_companheiro := VBoxContainer.new()
	painel_companheiro.name = "PainelCompanheiro"
	painel_companheiro.add_theme_constant_override("separation", 4)
	painel_companheiro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	painel_companheiro.visible = false
	coluna.add_child(painel_companheiro)

	var titulo_pet := Label.new()
	titulo_pet.text = "COMANDOS DO COMPANHEIRO"
	titulo_pet.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo_pet.add_theme_color_override("font_color", Color("#9bd5bd"))
	painel_companheiro.add_child(titulo_pet)
	texto_combo = Label.new()
	texto_combo.text = "Vínculo do combo: 0/3"
	texto_combo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto_combo.add_theme_color_override("font_color", Color("#f0d39b"))
	painel_companheiro.add_child(texto_combo)
	barra_combo = _criar_barra(Color("#c59aef"))
	barra_combo.max_value = 3
	painel_companheiro.add_child(barra_combo)
	var modos_pet := HBoxContainer.new()
	painel_companheiro.add_child(modos_pet)
	botao_modo_agressivo = _criar_botao_pet(modos_pet, "Agressivo", "agressivo", "")
	botao_modo_equilibrado = _criar_botao_pet(modos_pet, "Equilibrado", "equilibrado", "")
	botao_modo_defensivo = _criar_botao_pet(modos_pet, "Defensivo", "defensivo", "")
	var ordens_pet := HBoxContainer.new()
	painel_companheiro.add_child(ordens_pet)
	botao_ordem_atacar = _criar_botao_pet(ordens_pet, "Atacar alvo", "equilibrado", "atacar")
	botao_ordem_proteger = _criar_botao_pet(ordens_pet, "Proteger", "defensivo", "proteger")
	botao_ordem_habilidade = _criar_botao_pet(ordens_pet, "Usar habilidade", "agressivo", "habilidade")

	var fechar := Button.new()
	fechar.text = "Fechar resultado"
	fechar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fechar.pressed.connect(_fechar_resultado)
	coluna.add_child(fechar)
	fechar.visible = false
	fechar.name = "BotaoFecharResultado"
 
func _criar_botao_suprema_classe(conteiner: Container, rotulo: String, acao: String) -> Button:
	var botao := Button.new()
	botao.text = rotulo
	botao.custom_minimum_size = Vector2(0, 32)
	botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao.pressed.connect(_solicitar_acao.bind(acao))
	conteiner.add_child(botao)
	_aplicar_estilo_acao_secundaria(botao)
	return botao

func _aplicar_estilo_acao_principal(botao: Button) -> void:
	botao.custom_minimum_size.y = 44
	botao.add_theme_font_size_override("font_size", 14)
	botao.add_theme_stylebox_override("normal", _criar_estilo_botao_acao(Color("#39343d"), Color("#b99a62"), 2, 10))
	botao.add_theme_stylebox_override("hover", _criar_estilo_botao_acao(Color("#514653"), Color("#e2c47d"), 2, 10))
	botao.add_theme_stylebox_override("pressed", _criar_estilo_botao_acao(Color("#263747"), Color("#d0ad68"), 2, 10))
	botao.add_theme_stylebox_override("disabled", _criar_estilo_botao_acao(Color("#292a30"), Color("#4b4843"), 1, 10))

func _aplicar_estilo_acao_secundaria(botao: Button) -> void:
	botao.custom_minimum_size.y = 32
	botao.add_theme_font_size_override("font_size", 11)
	botao.add_theme_stylebox_override("normal", _criar_estilo_botao_acao(Color("#292d36"), Color("#68583f"), 1, 7))
	botao.add_theme_stylebox_override("hover", _criar_estilo_botao_acao(Color("#3b3b43"), Color("#b99a62"), 1, 7))
	botao.add_theme_stylebox_override("pressed", _criar_estilo_botao_acao(Color("#222f3b"), Color("#a88c59"), 1, 7))
	botao.add_theme_stylebox_override("disabled", _criar_estilo_botao_acao(Color("#24252b"), Color("#45413b"), 1, 7))

func _criar_estilo_botao_acao(fundo: Color, borda: Color, largura_borda: int, raio: int) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = fundo
	estilo.border_color = borda
	estilo.set_border_width_all(largura_borda)
	estilo.set_corner_radius_all(raio)
	estilo.content_margin_left = 7
	estilo.content_margin_right = 7
	estilo.content_margin_top = 5
	estilo.content_margin_bottom = 5
	return estilo

func _criar_botao_pet(conteiner: HBoxContainer, rotulo: String, modo: String, ordem: String) -> Button:
	var botao := Button.new()
	botao.text = rotulo
	botao.toggle_mode = ordem.is_empty()
	botao.custom_minimum_size = Vector2(0, 32)
	botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao.pressed.connect(_solicitar_comando_companheiro.bind(modo, ordem))
	conteiner.add_child(botao)
	return botao

func _solicitar_comando_companheiro(modo: String, ordem: String) -> void:
	if not combate_ativo or aguardando_resposta or not minha_vez:
		return
	var rede := _obter_rede_multiplayer()
	if rede == null:
		mensagem.text = "Conexão multiplayer indisponível."
		return
	rede.solicitar_comando_companheiro(modo, ordem, alvo_selecionado_id)
	mensagem.text = "Ordem enviada ao companheiro. O servidor está atualizando seu comportamento."

func _criar_barra(cor: Color) -> ProgressBar:
	var barra := ProgressBar.new()
	barra.custom_minimum_size = Vector2(100, 18)
	barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.show_percentage = false
	barra.add_theme_stylebox_override("fill", _estilo_barra(cor))
	barra.add_theme_stylebox_override("background", _estilo_barra(Color("#343b46")))
	return barra

func _estilo_barra(cor: Color) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = cor
	estilo.set_corner_radius_all(3)
	return estilo

func _adicionar_botao(conteiner: Container, rotulo: String, acao: String) -> Button:
	var botao := Button.new()
	botao.text = rotulo
	botao.custom_minimum_size = Vector2(0, 32)
	botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao.pressed.connect(_solicitar_acao.bind(acao))
	conteiner.add_child(botao)
	botoes.append(botao)
	_aplicar_estilo_acao_secundaria(botao)
	return botao


func _abrir_menu_pocoes() -> void:
	if not combate_ativo or aguardando_resposta or not minha_vez or not is_instance_valid(menu_pocoes):
		return
	menu_pocoes.clear()
	_pocoes_menu_ids.clear()
	var rede := _obter_rede_multiplayer()
	if rede == null:
		return
	var perfil: Dictionary = rede.get("perfil_personagem_atual")
	var contadores: Dictionary = estado_combate_visual.get("pocoesCombate", {"cura":0,"mana":0})
	# O estado recebido do servidor é a referência visual da contagem desta batalha.
	var inventario: Array = perfil.get("inventario", [])
	var itens_encontrados: Dictionary = {}
	for item in inventario:
		if not item is Dictionary or str(item.get("categoria", "")) != "consumivel" or int(item.get("quantidade", 0)) <= 0:
			continue
		var efeito := str(item.get("efeito", ""))
		if efeito not in ["cura", "mana"]:
			continue
		var item_id := str(item.get("itemId", ""))
		if item_id.is_empty():
			continue
		itens_encontrados[item_id] = item.duplicate(true)
	if itens_encontrados.is_empty():
		menu_pocoes.add_item("Nenhuma poção na mochila", 0)
		menu_pocoes.set_item_disabled(0, true)
	else:
		var proximo_id := 1
		for item_id in itens_encontrados:
			var item_pocao: Dictionary = itens_encontrados[item_id]
			var efeito_pocao := str(item_pocao.get("efeito", ""))
			var usados := int(contadores.get(efeito_pocao, 0))
			var nome_pocao := str(item_pocao.get("nome", "Poção"))
			var restante := int(item_pocao.get("quantidade", 0))
			menu_pocoes.add_item("%s ×%d • %d/2 usadas" % [nome_pocao, restante, usados], proximo_id)
			if usados >= 2:
				menu_pocoes.set_item_disabled(menu_pocoes.get_item_index(proximo_id), true)
			_pocoes_menu_ids[proximo_id] = item_id
			proximo_id += 1
	menu_pocoes.position = Vector2i(botao_pocoes.global_position.x, botao_pocoes.global_position.y + botao_pocoes.size.y)
	menu_pocoes.popup()

func _ao_selecionar_pocao(menu_id: int) -> void:
	if not _pocoes_menu_ids.has(menu_id):
		return
	var rede := _obter_rede_multiplayer()
	if rede == null:
		return
	_solicitar_acao_com_item(SistemaCombate.ACAO_CONSUMIVEL, str(_pocoes_menu_ids[menu_id]))

func _solicitar_acao_com_item(acao: String, item_id: String) -> void:
	if not combate_ativo or aguardando_resposta or not minha_vez:
		return
	aguardando_resposta = true
	_atualizar_botoes()
	mensagem.text = "Confirmando poção com o servidor..."
	var rede := _obter_rede_multiplayer()
	if rede == null:
		aguardando_resposta = false
		mensagem.text = "Conexão multiplayer indisponível."
		_atualizar_botoes()
		return
	rede.solicitar_acao_combate(acao, alvo_selecionado_id, item_id)


func _solicitar_acao(acao: String) -> void:
	if not combate_ativo or aguardando_resposta or not minha_vez:
		return
	aguardando_resposta = true
	_atualizar_botoes()
	mensagem.text = "Aguardando resposta do servidor..."
	var rede := _obter_rede_multiplayer()
	if rede == null:
		aguardando_resposta = false
		mensagem.text = "Conexão multiplayer indisponível."
		_atualizar_botoes()
		return
	rede.solicitar_acao_combate(acao, alvo_selecionado_id)

func _atualizar_visibilidade_painel_companheiro(estado: Dictionary) -> bool:
	var invocacao: Dictionary = estado.get("invocacao", {}) if estado.get("invocacao", {}) is Dictionary else {}
	var companheiro_disponivel := bool(invocacao.get("ativa", false))
	var painel_companheiro: VBoxContainer = null
	if is_instance_valid(painel):
		painel_companheiro = painel.find_child("PainelCompanheiro", true, false) as VBoxContainer
	if is_instance_valid(painel_companheiro):
		painel_companheiro.visible = companheiro_disponivel
	for botao_pet in [botao_modo_agressivo, botao_modo_equilibrado, botao_modo_defensivo, botao_ordem_atacar, botao_ordem_proteger, botao_ordem_habilidade]:
		if is_instance_valid(botao_pet):
			botao_pet.disabled = not combate_ativo or aguardando_resposta or not minha_vez or not companheiro_disponivel
	return companheiro_disponivel

func _obter_camera_mundo() -> Camera2D:
	var mundo := get_parent()
	if mundo == null:
		return null
	var jogador_mundo := mundo.get_node_or_null("Jogador")
	if jogador_mundo == null:
		return null
	return jogador_mundo.get_node_or_null("Camera2D") as Camera2D

func _iniciar_transicao_entrada() -> void:
	if _transicao_em_andamento or not is_instance_valid(_overlay_transicao):
		return
	_transicao_em_andamento = true
	visible = true
	painel.modulate.a = 0.0
	_overlay_transicao.visible = true
	_overlay_transicao.color = Color("#080d16", 0.0)
	_camera_mundo = _obter_camera_mundo()
	if is_instance_valid(_camera_mundo):
		_zoom_camera_original = _camera_mundo.zoom
		_offset_camera_original = _camera_mundo.offset

	var aproximacao := create_tween()
	aproximacao.set_parallel(true)
	aproximacao.tween_property(_overlay_transicao, "color", Color("#080d16", 0.94), 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if is_instance_valid(_camera_mundo):
		aproximacao.tween_property(_camera_mundo, "zoom", _zoom_camera_original * 1.24, 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		aproximacao.tween_property(_camera_mundo, "offset", _offset_camera_original + Vector2(0.0, -12.0), 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await aproximacao.finished

	var revelar_arena := create_tween()
	revelar_arena.set_parallel(true)
	revelar_arena.tween_property(_overlay_transicao, "color", Color("#080d16", 0.0), 0.58).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	revelar_arena.tween_property(painel, "modulate:a", 1.0, 0.46).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await revelar_arena.finished
	_overlay_transicao.visible = false
	_overlay_transicao.color = Color("#080d16", 0.0)
	_transicao_em_andamento = false

func _animar_transicao_saida() -> void:
	if _transicao_em_andamento or not is_instance_valid(_overlay_transicao):
		return
	_transicao_em_andamento = true
	_overlay_transicao.visible = true
	_overlay_transicao.color = Color("#080d16", 0.0)

	var encerrar_cena := create_tween()
	encerrar_cena.set_parallel(true)
	encerrar_cena.tween_property(_overlay_transicao, "color", Color("#080d16", 0.94), 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	encerrar_cena.tween_property(painel, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	if is_instance_valid(_camera_mundo):
		encerrar_cena.tween_property(_camera_mundo, "zoom", _zoom_camera_original, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		encerrar_cena.tween_property(_camera_mundo, "offset", _offset_camera_original, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await encerrar_cena.finished

	visible = false
	var retornar_mundo := create_tween()
	retornar_mundo.tween_property(_overlay_transicao, "color", Color("#080d16", 0.0), 0.48).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await retornar_mundo.finished
	_overlay_transicao.visible = false
	_overlay_transicao.color = Color("#080d16", 0.0)
	painel.modulate = Color.WHITE
	_camera_mundo = null
	_combate_visual_iniciado = false
	_transicao_em_andamento = false

## O evento chega antes do estado inicial do combate. Se a transição já começou,
## aplica-o imediatamente; caso contrário, guarda-o até o palco criar os atores.
func definir_abertura_ataque(evento: Dictionary) -> void:
	if evento.is_empty():
		return
	if _combate_visual_iniciado and is_instance_valid(palco) and palco.has_method("reproduzir_abertura_ataque"):
		palco.call("reproduzir_abertura_ataque", evento)
	else:
		_abertura_ataque_pendente = evento.duplicate(true)

func _ao_atualizar_combate(estado: Dictionary) -> void:
	var primeiro_estado_visual := not _combate_visual_iniciado
	combate_ativo = str(estado.get("status", "")) == "em_andamento"
	minha_vez = str(estado.get("turno", "jogador")) == "jogador"
	aguardando_resposta = false
	if primeiro_estado_visual:
		_combate_visual_iniciado = true
		_iniciar_transicao_entrada()
	else:
		visible = true
	estado_combate_visual = estado.duplicate(true)
	var jogador: Dictionary = estado.get("jogador", {})
	var inimigo: Dictionary = estado.get("inimigo", {})
	var inimigos: Array = estado.get("inimigos", [inimigo])
	if inimigos.is_empty():
		inimigos = [inimigo]
	titulo.text = "DUELO PvP" if bool(estado.get("pvp", false)) else "BATALHA — %d %s" % [inimigos.size(), "criatura" if inimigos.size() == 1 else "criaturas"]
	var maestria_atual: Dictionary = jogador.get("armaMaestria", estado.get("armaMaestria", {}))
	if not maestria_atual.is_empty():
		var marco_maestria: Dictionary = maestria_atual.get("marcoMaestria", {})
		var marco_atual: Dictionary = marco_maestria.get("atual", {})
		var proximo_marco: Dictionary = marco_maestria.get("proximo", {})
		var texto_proximo := " • Próxima técnica: Nv. %d" % int(proximo_marco.get("nivel", 0)) if not proximo_marco.is_empty() else " • Maestria máxima"
		texto_maestria_arma.text = "Maestria: Nv. %d/%d • +%d%% dano • %s%s" % [int(maestria_atual.get("nivel", 1)), int(maestria_atual.get("nivelMaximo", 50)), int(maestria_atual.get("bonusDanoPercentual", 0)), str(marco_atual.get("nome", "Aprendiz")), texto_proximo]
	else:
		texto_maestria_arma.text = "Maestria da arma: aguardando equipamento"
	if alvo_selecionado_id.is_empty() or not _alvo_ainda_vivo(inimigos, alvo_selecionado_id):
		alvo_selecionado_id = str(estado.get("alvoSelecionadoId", ""))
	palco.configurar_grupo(jogador, inimigos, alvo_selecionado_id, estado.get("invocacao", {}))
	if not _abertura_ataque_pendente.is_empty():
		palco.call("reproduzir_abertura_ataque", _abertura_ataque_pendente)
		_abertura_ataque_pendente.clear()
	var companheiro_disponivel := _atualizar_visibilidade_painel_companheiro(estado)
	var modo_pet := str(estado.get("modoCompanheiro", "equilibrado"))
	var carga_combo := clampi(int(estado.get("cargaCombo", 0)), 0, 3)
	barra_combo.value = carga_combo
	texto_combo.text = "Vínculo do combo: %d/3%s" % [carga_combo, " — PRONTO!" if carga_combo >= 3 else ""]
	botao_modo_agressivo.button_pressed = modo_pet == "agressivo"
	botao_modo_equilibrado.button_pressed = modo_pet == "equilibrado"
	botao_modo_defensivo.button_pressed = modo_pet == "defensivo"
	var ataques_visuais: Array = []
	for inimigo_aviso in inimigos:
		var ataque_visual: Dictionary = inimigo_aviso.get("ataqueEspecialPreparando", {})
		if not ataque_visual.is_empty():
			var ataque_com_origem := ataque_visual.duplicate(true)
			ataque_com_origem["origemNome"] = str(inimigo_aviso.get("nome", "Criatura"))
			ataque_com_origem["origemId"] = str(inimigo_aviso.get("id", ""))
			ataques_visuais.append(ataque_com_origem)
	palco.configurar_ataques_telegrafados(ataques_visuais)
	var impactos_especiais: Array = estado.get("ataquesEspeciaisExecutados", []) if estado.get("ataquesEspeciaisExecutados", []) is Array else []
	palco.registrar_ataques_especiais_executados(impactos_especiais)
	_atualizar_botao_habilidade(jogador)
	var efeito_arma_normal: Dictionary = estado.get("efeitoAtaqueArma", {})
	if not efeito_arma_normal.is_empty():
		var maestria_efeito: Dictionary = jogador.get("armaMaestria", estado.get("armaMaestria", {}))
		var chave_efeito_arma := "evento:%d" % int(efeito_arma_normal.get("eventoId", 0))
		if int(efeito_arma_normal.get("eventoId", 0)) <= 0:
			chave_efeito_arma = "%s:%d:%d" % [
				str(efeito_arma_normal.get("armaId", "")),
				int(maestria_efeito.get("nivel", 1)),
				int(maestria_efeito.get("experiencia", 0))
			]
		if chave_efeito_arma != _ultimo_efeito_arma_visual_chave:
			_ultimo_efeito_arma_visual_chave = chave_efeito_arma
			palco.configurar_efeito_ataque_arma(efeito_arma_normal)
	else:
		_ultimo_efeito_arma_visual_chave = ""
	var suprema_executada: Dictionary = estado.get("supremaExecutada", {})
	if not suprema_executada.is_empty():
		var suprema_estado_visual: Dictionary = estado.get("suprema", {})
		var chave_suprema_visual := "%s:%d:%s" % [
			str(suprema_estado_visual.get("armaId", suprema_executada.get("nome", ""))),
			int(suprema_estado_visual.get("usos", 0)),
			str(suprema_executada.get("efeito", ""))
		]
		if chave_suprema_visual != _ultima_suprema_visual_chave:
			_ultima_suprema_visual_chave = chave_suprema_visual
			palco.configurar_efeito_suprema(suprema_executada)
	else:
		_ultima_suprema_visual_chave = ""
	var suprema_classe_executada: Dictionary = estado.get("supremaClasseExecutada", {})
	if not suprema_classe_executada.is_empty():
		var estado_classe_visual: Dictionary = estado.get("supremasClasse", {})
		var habilidade_visual: Dictionary = estado_classe_visual.get("suprema", {})
		var chave_classe_visual := "%s:%d:%s" % [str(habilidade_visual.get("id", "")), int(habilidade_visual.get("usos", 0)), str(suprema_classe_executada.get("efeito", ""))]
		if chave_classe_visual != _ultima_suprema_classe_visual_chave:
			_ultima_suprema_classe_visual_chave = chave_classe_visual
			palco.configurar_efeito_suprema(suprema_classe_executada)
	else:
		_ultima_suprema_classe_visual_chave = ""
	var estado_suprema: Dictionary = estado.get("suprema", {})
	var arma_tem_suprema := not estado_suprema.is_empty()
	var suprema_pronta := bool(estado_suprema.get("pronta", false))
	set_meta("suprema_pronta", suprema_pronta)
	var carga_suprema := clampi(int(estado_suprema.get("carga", 0)), 0, 100)
	barra_suprema.value = carga_suprema
	texto_suprema.text = "Carga da Suprema: %d/100%s" % [carga_suprema, " — PRONTA!" if suprema_pronta else ""] if arma_tem_suprema else "Esta arma não possui Suprema."
	botao_suprema.text = "Suprema — LIBERAR!" if suprema_pronta else "Suprema — %d/100" % carga_suprema if arma_tem_suprema else "Sem Suprema"
	botao_suprema.disabled = not combate_ativo or aguardando_resposta or not minha_vez or not suprema_pronta
	var supremas_classe: Dictionary = estado.get("supremasClasse", {})
	var suprema_classe: Dictionary = supremas_classe.get("suprema", {})
	var suprema_avancada: Dictionary = supremas_classe.get("avancada", {})
	var classe_pronta := bool(suprema_classe.get("pronta", false))
	var avancada_pronta := bool(suprema_avancada.get("pronta", false))
	var dados_combinacao: Dictionary = supremas_classe.get("combinacao", {})
	var combinacao_disponivel: bool = not dados_combinacao.is_empty()
	texto_suprema_classe.text = "%s — %d/100%s" % [str(suprema_classe.get("nome", "Suprema da classe")), int(suprema_classe.get("carga", 0)), " — PRONTA!" if classe_pronta else ""] if not suprema_classe.is_empty() else "Suprema de classe não desbloqueada."
	barra_suprema_classe.value = clampi(int(suprema_classe.get("carga", 0)), 0, 100)
	texto_suprema_avancada.text = "%s — %d/100%s" % [str(suprema_avancada.get("nome", "Suprema avançada")), int(suprema_avancada.get("carga", 0)), " — PRONTA!" if avancada_pronta else ""] if not suprema_avancada.is_empty() and bool(suprema_avancada.get("desbloqueada", false)) else "Suprema avançada — desbloqueio no nível 80."
	barra_suprema_avancada.value = clampi(int(suprema_avancada.get("carga", 0)), 0, 100)
	botao_suprema_classe.text = "Suprema da classe — LIBERAR!" if classe_pronta else "Suprema da classe — %d/100" % int(suprema_classe.get("carga", 0))
	botao_suprema_avancada.text = "Suprema avançada — LIBERAR!" if avancada_pronta else "Suprema avançada — %d/100" % int(suprema_avancada.get("carga", 0))
	botao_suprema_combinada.text = "Suprema combinada — LIBERAR!" if classe_pronta and suprema_pronta and combinacao_disponivel else "Suprema combinada — requer duas cargas"
	botao_suprema_classe.disabled = not combate_ativo or aguardando_resposta or not minha_vez or not classe_pronta
	botao_suprema_avancada.disabled = not combate_ativo or aguardando_resposta or not minha_vez or not avancada_pronta
	botao_suprema_combinada.disabled = not combate_ativo or aguardando_resposta or not minha_vez or not combinacao_disponivel or not classe_pronta or not suprema_pronta
	set_meta("suprema_classe_pronta", classe_pronta)
	set_meta("suprema_avancada_pronta", avancada_pronta)
	set_meta("suprema_combinada_pronta", combinacao_disponivel and classe_pronta and suprema_pronta)
	var efeito_habilidade: Dictionary = estado.get("efeitoHabilidade", {})
	if not efeito_habilidade.is_empty():
		palco.configurar_efeito_habilidade(efeito_habilidade)
	_atualizar_barra(barra_vida_jogador, texto_vida_jogador, "Vida", int(jogador.get("vida", 0)), int(jogador.get("vidaMaxima", 1)))
	_atualizar_barra(barra_mana, texto_mana, "Mana", int(jogador.get("mana", 0)), int(jogador.get("manaMaxima", 1)))
	_atualizar_painel_inimigos(inimigos)
	var eventos: Array = estado.get("historico", [])
	historico.text = "\n".join(PackedStringArray(eventos.map(func(item): return str(item))))
	if not eventos.is_empty():
		var evento_visual := str(eventos.back())
		for indice_evento in range(eventos.size() - 1, maxi(-1, eventos.size() - 2), -1):
			var candidato := str(eventos[indice_evento]).to_lower()
			if "executa" in candidato and ("constrição" in candidato or "constricao" in candidato or "onda" in candidato or "tremor" in candidato or "sopro" in candidato):
				evento_visual = str(eventos[indice_evento])
				break
		palco.registrar_evento(evento_visual)
	if combate_ativo:
		var avisos_ataque: Array[String] = []
		for inimigo_aviso in inimigos:
			var ataque_pendente: Dictionary = inimigo_aviso.get("ataqueEspecialPreparando", {})
			if not ataque_pendente.is_empty():
				avisos_ataque.append("%s: %s" % [inimigo_aviso.get("nome", "Criatura"), ataque_pendente.get("nome", "ataque especial")])
		if not avisos_ataque.is_empty():
			mensagem.text = "⚠ ATAQUE PREPARADO — %s. Escolha DEFENDER ou ESQUIVAR agora!" % " | ".join(avisos_ataque)
		elif minha_vez and bool(estado.get("acaoExtraDisponivel", false)):
			mensagem.text = "AÇÃO ADICIONAL! Escolha sua próxima ação antes dos monstros."
		elif minha_vez:
			mensagem.text = "Sua vez. Escolha uma ação."
		else:
			mensagem.text = "Aguardando a ação do adversário..."
	else:
		mensagem.text = "A batalha terminou. Aguarde o resultado confirmado pelo servidor."
	_atualizar_botoes()
	botao_pocoes.visible = not bool(estado.get("pvp", false))
	botao_pocoes.disabled = not combate_ativo or aguardando_resposta or not minha_vez or bool(estado.get("pvp", false))
	_botao_fechar().visible = false

func _atualizar_botao_habilidade(jogador: Dictionary) -> void:
	var habilidades: Array = jogador.get("habilidades", [])
	if habilidades.is_empty() or not (habilidades[0] is Dictionary):
		habilidade_atual_id = ""
		botao_habilidade.text = "Sem habilidade"
		botao_habilidade.disabled = true
		return
	var habilidade: Dictionary = habilidades[0]
	habilidade_atual_id = str(habilidade.get("id", ""))
	var custo := int(habilidade.get("custoMana", 0))
	var indicador_acao_extra := " ⚡ Ação extra" if bool(habilidade.get("concedeAcaoExtra", false)) else ""
	botao_habilidade.text = "%s%s (%d PM)" % [str(habilidade.get("nome", "Habilidade")), indicador_acao_extra, custo]
	botao_habilidade.disabled = not combate_ativo or aguardando_resposta or not minha_vez or int(jogador.get("mana", 0)) < custo

func _solicitar_habilidade() -> void:
	if not combate_ativo or aguardando_resposta or not minha_vez or habilidade_atual_id.is_empty():
		return
	aguardando_resposta = true
	_atualizar_botoes()
	botao_habilidade.disabled = true
	mensagem.text = "Preparando habilidade..."
	var rede := _obter_rede_multiplayer()
	if rede == null:
		aguardando_resposta = false
		mensagem.text = "Conexão multiplayer indisponível."
		_atualizar_botoes()
		return
	rede.solicitar_acao_combate(SistemaCombate.ACAO_HABILIDADE, alvo_selecionado_id, habilidade_atual_id)

func _solicitar_suprema() -> void:
	if not combate_ativo or aguardando_resposta or not minha_vez:
		return
	aguardando_resposta = true
	_atualizar_botoes()
	mensagem.text = "Aguardando validação da Suprema pelo servidor..."
	var rede := _obter_rede_multiplayer()
	if rede == null:
		aguardando_resposta = false
		mensagem.text = "Conexão multiplayer indisponível."
		_atualizar_botoes()
		return
	rede.solicitar_acao_combate(SistemaCombate.ACAO_SUPREMA, alvo_selecionado_id)

func _ao_selecionar_alvo(individuo_id: String) -> void:
	if aguardando_resposta or not combate_ativo or not minha_vez:
		return
	alvo_selecionado_id = individuo_id
	palco.definir_alvo_selecionado(alvo_selecionado_id)
	mensagem.text = "Alvo selecionado. Escolha sua ação."

func _alvo_ainda_vivo(inimigos: Array, individuo_id: String) -> bool:
	for inimigo in inimigos:
		if str(inimigo.get("id", "")) == individuo_id and int(inimigo.get("vida", 0)) > 0:
			return true
	return false

func _atualizar_painel_inimigos(inimigos: Array) -> void:
	for filho in painel_inimigos.get_children():
		painel_inimigos.remove_child(filho)
		filho.queue_free()
	for indice in range(inimigos.size()):
		var inimigo: Dictionary = inimigos[indice]
		var grupo_inimigo := VBoxContainer.new()
		grupo_inimigo.add_theme_constant_override("separation", 1)
		painel_inimigos.add_child(grupo_inimigo)
		var linha := HBoxContainer.new()
		grupo_inimigo.add_child(linha)
		var rotulo := Label.new()
		rotulo.custom_minimum_size.x = 112
		rotulo.text = str(inimigo.get("nome", "Criatura"))
		linha.add_child(rotulo)
		var barra := _criar_barra(Color("#a34b42"))
		linha.add_child(barra)
		barra.max_value = maxi(1, int(inimigo.get("vidaMaxima", 1)))
		barra.value = clampi(int(inimigo.get("vida", 0)), 0, int(barra.max_value))
		var vida := Label.new()
		vida.custom_minimum_size.x = 58
		vida.text = "%d/%d" % [int(inimigo.get("vida", 0)), int(inimigo.get("vidaMaxima", 1))]
		linha.add_child(vida)
		var ataque_pendente: Dictionary = inimigo.get("ataqueEspecialPreparando", {}) if inimigo.get("ataqueEspecialPreparando", {}) is Dictionary else {}
		if not ataque_pendente.is_empty():
			var linha_quebra := HBoxContainer.new()
			linha_quebra.add_theme_constant_override("separation", 5)
			grupo_inimigo.add_child(linha_quebra)
			var nome_carga := Label.new()
			var turnos_restantes := maxi(1, int(ataque_pendente.get("turnosCargaRestantes", ataque_pendente.get("turnosCarga", 1))))
			nome_carga.text = "⚡ %s · %dT" % [str(ataque_pendente.get("nome", "Golpe carregado")), turnos_restantes]
			nome_carga.custom_minimum_size.x = 112
			nome_carga.add_theme_font_size_override("font_size", 10)
			nome_carga.add_theme_color_override("font_color", Color("#f0c36e"))
			linha_quebra.add_child(nome_carga)
			var quebra_maxima := maxi(0, int(ataque_pendente.get("barraQuebraMaxima", 0)))
			if quebra_maxima > 0:
				var barra_quebra := _criar_barra(Color("#d59a4c"))
				barra_quebra.max_value = quebra_maxima
				barra_quebra.value = clampi(int(ataque_pendente.get("barraQuebraAtual", quebra_maxima)), 0, quebra_maxima)
				linha_quebra.add_child(barra_quebra)
			else:
				var inevitavel := Label.new()
				inevitavel.text = "INEVITÁVEL"
				inevitavel.add_theme_font_size_override("font_size", 9)
				inevitavel.add_theme_color_override("font_color", Color("#d98b83"))
				linha_quebra.add_child(inevitavel)
		var efeitos_status: Array = inimigo.get("efeitosStatus", []) if inimigo.get("efeitosStatus", []) is Array else []
		var efeitos_texto := formatar_efeitos_status(efeitos_status)
		if not efeitos_texto.is_empty():
			var efeitos_label := Label.new()
			efeitos_label.text = efeitos_texto
			efeitos_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			efeitos_label.add_theme_font_size_override("font_size", 11)
			efeitos_label.add_theme_color_override("font_color", Color("#e7bd78"))
			grupo_inimigo.add_child(efeitos_label)

static func formatar_efeitos_status(efeitos: Array) -> String:
	var linhas: Array[String] = []
	var icones := {
		"veneno":"☠", "queimadura":"🔥", "lentidao":"❄",
		"atordoamento":"⚡", "vulnerabilidade":"◈", "sangramento":"🩸"
	}
	for efeito in efeitos:
		if not efeito is Dictionary:
			continue
		var id := str(efeito.get("id", ""))
		var turnos := int(efeito.get("turnos", 0))
		if id.is_empty() or turnos <= 0:
			continue
		var nome := str(efeito.get("nome", id.capitalize()))
		var linha := "%s %s — %d turno(s)" % [str(icones.get(id, "✦")), nome, turnos]
		var dano := int(efeito.get("danoPorTurno", 0))
		if dano > 0:
			linha += " · %d dano/turno" % dano
		linhas.append(linha)
	return "  ".join(PackedStringArray(linhas))

func _atualizar_barra(barra: ProgressBar, rotulo: Label, nome: String, atual: int, maximo: int) -> void:
	barra.max_value = maxi(1, maximo)
	barra.value = clampi(atual, 0, maxi(1, maximo))
	rotulo.text = "%s %d/%d" % [nome, atual, maximo]

func _ao_finalizar_combate(status: String, drops: Array) -> void:
	combate_ativo = false
	aguardando_resposta = false
	_atualizar_botoes()
	if status == "vitoria":
		var obtidos := 0
		for tentativa in drops:
			if tentativa is Dictionary and bool(tentativa.get("obtido", false)):
				obtidos += 1
		mensagem.text = "Vitória! %d recompensa(s) obtida(s) de %d roleta(s)." % [obtidos, drops.size()]
		_animar_resultados_roleta(drops)
	else:
		mensagem.text = "Você foi derrotado. Seus recursos foram restaurados."
	_botao_fechar().visible = true

## A animação só revela o resultado já decidido pelo servidor; nunca sorteia localmente.
func _animar_resultados_roleta(resultados: Array) -> void:
	if resultados.is_empty():
		historico.text += "\n\nNenhuma recompensa disponível nesta batalha."
		return
	historico.text += "\n\nROLETA DE RECOMPENSAS"
	for tentativa in resultados:
		if not (tentativa is Dictionary):
			continue
		var nome := str(tentativa.get("nome", tentativa.get("itemId", "Recompensa")))
		var chance := float(tentativa.get("chanceFinal", 0.0)) * 100.0
		for giro in range(6):
			mensagem.text = "🎰 %s  %s" % [nome, "❌" if giro % 2 == 0 else "✅"]
			await get_tree().create_timer(0.12).timeout
		if bool(tentativa.get("obtido", false)):
			var linha_sucesso := "✅ %s ×%d — chance %.2f%%" % [nome, int(tentativa.get("quantidade", 1)), chance]
			historico.text += "\n" + linha_sucesso
			mensagem.text = "✨ RECOMPENSA CONQUISTADA: %s!" % nome
		else:
			var linha_falha := "❌ %s — chance %.2f%%" % [nome, chance]
			historico.text += "\n" + linha_falha
			mensagem.text = "A roleta não concedeu: %s." % nome
		await get_tree().create_timer(0.28).timeout
	mensagem.text = "Roletas concluídas. Confira os resultados acima."

func _ao_erro_combate(texto: String) -> void:
	aguardando_resposta = false
	mensagem.text = texto
	_atualizar_botoes()

func _atualizar_botoes() -> void:
	for botao in botoes:
		botao.disabled = not combate_ativo or aguardando_resposta or not minha_vez
	if is_instance_valid(botao_pocoes):
		botao_pocoes.disabled = not combate_ativo or aguardando_resposta or not minha_vez
	if is_instance_valid(botao_habilidade):
		botao_habilidade.disabled = not combate_ativo or aguardando_resposta or not minha_vez or habilidade_atual_id.is_empty()
	if is_instance_valid(botao_suprema):
		botao_suprema.disabled = not combate_ativo or aguardando_resposta or not minha_vez or not bool(get_meta("suprema_pronta", false))
	if is_instance_valid(botao_suprema_classe):
		botao_suprema_classe.disabled = not combate_ativo or aguardando_resposta or not minha_vez or not bool(get_meta("suprema_classe_pronta", false))
	if is_instance_valid(botao_suprema_avancada):
		botao_suprema_avancada.disabled = not combate_ativo or aguardando_resposta or not minha_vez or not bool(get_meta("suprema_avancada_pronta", false))
	if is_instance_valid(botao_suprema_combinada):
		botao_suprema_combinada.disabled = not combate_ativo or aguardando_resposta or not minha_vez or not bool(get_meta("suprema_combinada_pronta", false))

func _botao_fechar() -> Button:
	return painel.get_node("VBoxContainer/BotaoFecharResultado") as Button

func _fechar_resultado() -> void:
	if combate_ativo or _transicao_em_andamento:
		return
	await _animar_transicao_saida()
	historico.clear()
	mensagem.text = ""
