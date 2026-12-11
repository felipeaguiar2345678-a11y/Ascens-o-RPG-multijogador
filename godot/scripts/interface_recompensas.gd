extends CanvasLayer
## Revelações de recompensa e eclosão. O servidor decide o resultado; esta interface apenas o apresenta.

const TEMA_VISUAL = preload("res://scripts/tema_visual.gd")

var fundo: ColorRect
var painel: PanelContainer
var coluna: VBoxContainer
var titulo: Label
var subtitulo: Label
var imagem: TextureRect
var simbolo_revelacao: Label
var nome_resultado: Label
var detalhes: Label
var lista_resultados: VBoxContainer
var botao_fechar: Button
var animacao: Tween
var _rede_multiplayer

func _ready() -> void:
	layer = 30
	_criar_interface()
	_rede_multiplayer = get_node_or_null("/root/RedeMultiplayer")
	if is_instance_valid(_rede_multiplayer):
		_rede_multiplayer.resultado_ovo_chocado.connect(_ao_resultado_ovo)
		_rede_multiplayer.combate_finalizado.connect(_ao_combate_finalizado)

func _criar_interface() -> void:
	fundo = ColorRect.new()
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.color = Color(0.015, 0.02, 0.035, 0.0)
	fundo.mouse_filter = Control.MOUSE_FILTER_STOP
	fundo.visible = false
	add_child(fundo)

	painel = PanelContainer.new()
	TEMA_VISUAL.aplicar(painel)
	painel.anchor_left = 0.5
	painel.anchor_right = 0.5
	painel.anchor_top = 0.5
	painel.anchor_bottom = 0.5
	painel.offset_left = -205.0
	painel.offset_right = 205.0
	painel.offset_top = -158.0
	painel.offset_bottom = 158.0
	painel.custom_minimum_size = Vector2(390, 300)
	painel.pivot_offset = Vector2(205.0, 158.0)
	painel.scale = Vector2(0.94, 0.94)
	painel.visible = false
	fundo.add_child(painel)

	coluna = VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	painel.add_child(coluna)

	titulo = Label.new()
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 17)
	coluna.add_child(titulo)

	subtitulo = Label.new()
	subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitulo.add_theme_font_size_override("font_size", 11)
	subtitulo.add_theme_color_override("font_color", Color("#c9bea5"))
	coluna.add_child(subtitulo)

	imagem = TextureRect.new()
	imagem.custom_minimum_size = Vector2(0, 88)
	imagem.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	imagem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	imagem.visible = false
	coluna.add_child(imagem)

	simbolo_revelacao = Label.new()
	simbolo_revelacao.text = "🥚"
	simbolo_revelacao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	simbolo_revelacao.add_theme_font_size_override("font_size", 34)
	coluna.add_child(simbolo_revelacao)

	nome_resultado = Label.new()
	nome_resultado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome_resultado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nome_resultado.add_theme_font_size_override("font_size", 20)
	coluna.add_child(nome_resultado)

	detalhes = Label.new()
	detalhes.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detalhes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detalhes.add_theme_font_size_override("font_size", 11)
	coluna.add_child(detalhes)

	var rolagem_resultados := ScrollContainer.new()
	rolagem_resultados.custom_minimum_size = Vector2(0, 72)
	rolagem_resultados.size_flags_vertical = Control.SIZE_EXPAND_FILL
	coluna.add_child(rolagem_resultados)
	lista_resultados = VBoxContainer.new()
	lista_resultados.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_resultados.add_theme_constant_override("separation", 5)
	rolagem_resultados.add_child(lista_resultados)

	botao_fechar = Button.new()
	botao_fechar.text = "Continuar"
	botao_fechar.custom_minimum_size.y = 38
	botao_fechar.pressed.connect(_fechar)
	coluna.add_child(botao_fechar)

func _ao_resultado_ovo(sucesso: bool, mensagem: String, invocacao: Dictionary) -> void:
	if not sucesso:
		_mostrar_mensagem("Eclosão não concluída", mensagem, Color("#e99a8c"))
		return
	_mostrar_eclosao(invocacao, mensagem)

func _mostrar_eclosao(invocacao: Dictionary, mensagem: String) -> void:
	_limpar_resultados()
	var raridade := str(invocacao.get("raridade", "comum")).to_lower()
	var cor := _cor_raridade(raridade)
	titulo.text = "✦ O OVO ESTÁ SE PARTINDO ✦"
	titulo.add_theme_color_override("font_color", cor)
	simbolo_revelacao.visible = true
	simbolo_revelacao.text = "🥚"
	simbolo_revelacao.scale = Vector2(0.55, 0.55)
	subtitulo.text = "O ovo se partiu... uma nova vida escolheu caminhar ao seu lado."
	nome_resultado.text = str(invocacao.get("nome", "Novo companheiro"))
	nome_resultado.add_theme_color_override("font_color", cor)
	var rank := str(invocacao.get("rank", "E"))
	detalhes.text = "RANK %s  •  %s\nVida %d/%d   |   Ataque %d   |   Defesa %d\nAgilidade %d   |   Poder mágico %d" % [
		rank, raridade.capitalize(),
		int(invocacao.get("vida", invocacao.get("vidaMaxima", 1))),
		int(invocacao.get("vidaMaxima", 1)),
		int(invocacao.get("ataque", 0)), int(invocacao.get("defesa", 0)),
		int(invocacao.get("agilidade", 0)), int(invocacao.get("poderMagico", 0))
	]
	var habilidades: Array = invocacao.get("habilidades", [])
	if not habilidades.is_empty():
		var nomes: Array[String] = []
		for habilidade in habilidades:
			if habilidade is Dictionary:
				nomes.append(str(habilidade.get("nome", habilidade.get("id", "Habilidade"))))
		_adicionar_linha("Habilidades herdadas: " + ", ".join(nomes), cor)
	else:
		_adicionar_linha("O companheiro ainda não possui habilidades registradas.", Color("#bdb5a5"))
	_configurar_imagem(invocacao)
	_abrir()
	var impacto := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	impacto.tween_property(simbolo_revelacao, "scale", Vector2(1.35, 1.35), 0.28)
	impacto.tween_property(simbolo_revelacao, "scale", Vector2(0.0, 0.0), 0.18)
	impacto.tween_callback(func() -> void:
		if is_instance_valid(simbolo_revelacao):
			simbolo_revelacao.visible = false
			titulo.text = "✦ UM NOVO VÍNCULO DESPERTOU ✦"
			simbolo_revelacao.scale = Vector2.ONE
	)
	if raridade in ["world", "lendario", "mítico", "mitico", "ancestral", "unico", "único", "supremo"]:
		var cor_brilho := Color("#ff536b") if raridade == "world" else Color(1.0, 0.88, 0.58)
		var brilho := create_tween().set_loops(3)
		brilho.tween_property(painel, "modulate", cor_brilho, 0.24)
		brilho.tween_property(painel, "modulate", Color.WHITE, 0.3)

func _ao_combate_finalizado(status: String, drops: Array) -> void:
	if drops.is_empty():
		return
	_mostrar_roleta(drops)

func _mostrar_roleta(drops: Array) -> void:
	_limpar_resultados()
	titulo.text = "✦ RESULTADO DAS RECOMPENSAS ✦"
	titulo.add_theme_color_override("font_color", Color("#e6c77f"))
	subtitulo.text = "O servidor já definiu os resultados. A animação apenas revela cada tentativa."
	nome_resultado.text = "Recompensas da batalha"
	nome_resultado.add_theme_color_override("font_color", Color("#f0dfb9"))
	detalhes.text = "✓ obtido     X não obtido"
	imagem.visible = false
	var linhas: Array[Label] = []
	var dados_validos: Array[Dictionary] = []
	var total_obtidos := 0
	var total_falhas := 0
	var quantidade_total := 0
	for drop in drops:
		if not drop is Dictionary:
			continue
		if bool(drop.get("obtido", false)):
			total_obtidos += 1
			quantidade_total += maxi(0, int(drop.get("quantidade", 0)))
		else:
			total_falhas += 1
	detalhes.text = "✓ %d recompensas obtidas  •  X %d tentativas falhas  •  %d unidades" % [total_obtidos, total_falhas, quantidade_total]
	for drop in drops:
		if not drop is Dictionary:
			continue
		var linha := Label.new()
		linha.text = "◌  A roleta está girando..."
		linha.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		linha.add_theme_font_size_override("font_size", 11)
		lista_resultados.add_child(linha)
		linhas.append(linha)
		dados_validos.append(drop.duplicate(true))
	_abrir()
	_revelar_resultados(linhas, dados_validos)

func _revelar_resultados(linhas: Array[Label], dados: Array[Dictionary]) -> void:
	for indice in range(mini(linhas.size(), dados.size())):
		await get_tree().create_timer(0.42).timeout
		if not is_instance_valid(linhas[indice]):
			continue
		var drop: Dictionary = dados[indice]
		var obtido := bool(drop.get("obtido", false))
		var chance := clampf(float(drop.get("chanceFinal", 0.0)) * 100.0, 0.0, 100.0)
		var raridade := str(drop.get("raridade", "comum")).to_lower()
		var texto := ("✓  " if obtido else "X  ") + str(drop.get("nome", drop.get("itemId", "Recompensa")))
		if obtido and raridade == "world":
			texto = "✦ WORLD ✦  " + texto
		if obtido:
			texto += " ×%d" % int(drop.get("quantidade", 1))
		texto += "   •   chance %.2f%%" % chance
		linhas[indice].text = texto
		linhas[indice].add_theme_color_override("font_color", _cor_raridade(raridade) if obtido else Color("#a49b91"))
		var revelar := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		revelar.tween_property(linhas[indice], "scale", Vector2(1.025, 1.025), 0.12)
		revelar.tween_property(linhas[indice], "scale", Vector2.ONE, 0.12)
		if obtido and raridade == "world":
			var brilho_world := create_tween().set_loops(3)
			brilho_world.tween_property(linhas[indice], "modulate", Color("#ff536b"), 0.18)
			brilho_world.tween_property(linhas[indice], "modulate", Color.WHITE, 0.22)


func _mostrar_mensagem(cabecalho: String, texto: String, cor: Color) -> void:
	_limpar_resultados()
	titulo.text = cabecalho
	titulo.add_theme_color_override("font_color", cor)
	subtitulo.text = texto
	nome_resultado.text = ""
	detalhes.text = ""
	imagem.visible = false
	_abrir()

func _configurar_imagem(invocacao: Dictionary) -> void:
	imagem.texture = null
	imagem.visible = false
	for campo in ["detalhePath", "iconePath"]:
		var caminho := str(invocacao.get(campo, ""))
		if caminho.begins_with("res://") and ResourceLoader.exists(caminho):
			var recurso = load(caminho)
			if recurso is Texture2D:
				imagem.texture = recurso
				imagem.visible = true
				return

func _adicionar_linha(texto: String, cor: Color) -> void:
	var linha := Label.new()
	linha.text = texto
	linha.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	linha.add_theme_font_size_override("font_size", 11)
	linha.add_theme_color_override("font_color", cor)
	lista_resultados.add_child(linha)

func _limpar_resultados() -> void:
	for filho in lista_resultados.get_children():
		lista_resultados.remove_child(filho)
		filho.queue_free()

func _abrir() -> void:
	fundo.visible = true
	painel.visible = true
	fundo.color = Color(0.015, 0.02, 0.035, 0.0)
	painel.scale = Vector2(0.90, 0.90)
	painel.modulate = Color.WHITE
	if animacao != null and animacao.is_running():
		animacao.kill()
	animacao = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	animacao.tween_property(fundo, "color:a", 0.88, 0.22)
	animacao.parallel().tween_property(painel, "scale", Vector2.ONE, 0.38)

func _fechar() -> void:
	if animacao != null and animacao.is_running():
		animacao.kill()
	animacao = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	animacao.tween_property(fundo, "color:a", 0.0, 0.16)
	animacao.parallel().tween_property(painel, "scale", Vector2(0.96, 0.96), 0.16)
	animacao.tween_callback(func() -> void:
		fundo.visible = false
		painel.visible = false
	)

func _cor_raridade(raridade: String) -> Color:
	match raridade.to_lower():
		"comum": return Color("#d1d0c8")
		"incomum": return Color("#8bd49a")
		"raro": return Color("#72b7ed")
		"epico", "épico": return Color("#c39aff")
		"lendario", "lendária": return Color("#f1c56f")
		"mitico", "mítico", "ancestral": return Color("#f18cbd")
		"world": return Color("#ff536b")
		"unico", "único", "supremo": return Color("#ff8b73")
		_: return Color("#e8dfc9")
