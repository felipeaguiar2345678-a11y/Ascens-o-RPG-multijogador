extends CanvasLayer
## Interface de inventário e equipamentos.
## Toda alteração é solicitada ao servidor; esta tela nunca modifica o perfil localmente.

const SistemaEquipamentos = preload("res://scripts/sistema_equipamentos.gd")
const SistemaMoedas = preload("res://scripts/sistema_moedas.gd")
const TEMA_VISUAL = preload("res://scripts/tema_visual.gd")
const ApresentacaoArma = preload("res://scripts/apresentacao_arma.gd")
const SistemaOficina = preload("res://scripts/sistema_oficina.gd")
const Durabilidade = preload("res://scripts/sistema_durabilidade_equipamentos.gd")
const MolduraRaridade = preload("res://scripts/moldura_raridade_equipamento.gd")

var painel: PanelContainer
var lista_inventario: VBoxContainer
var lista_equipados: VBoxContainer
var lista_habilidades: VBoxContainer
var lista_invocacoes: VBoxContainer
var mensagem: Label
var saldo_moedas: Label
var seletor_moeda: OptionButton
var quantidade_moeda: SpinBox
var botao_converter: Button
var lista_oficina: VBoxContainer
var painel_oficina: PanelContainer
var botao_abrir: Button
var _perfil: Dictionary = {}
var _rede_multiplayer
var _oficina_disponivel := false
var _catalogo_drops_ferraria: Array = []

func _ready() -> void:
	_criar_interface()
	_rede_multiplayer = get_node_or_null("/root/RedeMultiplayer")
	if is_instance_valid(_rede_multiplayer):
		_rede_multiplayer.perfil_personagem_recebido.connect(_ao_receber_perfil)
		_rede_multiplayer.resultado_equipamento.connect(_ao_resultado_equipamento)
		_rede_multiplayer.resultado_conversao_moedas.connect(_ao_resultado_conversao_moedas)
		_rede_multiplayer.resultado_selecao_invocacao.connect(_ao_resultado_selecao_invocacao)
		_rede_multiplayer.resultado_fabricacao.connect(_ao_resultado_fabricacao)
		_rede_multiplayer.catalogo_drops_ferraria_recebido.connect(_ao_receber_catalogo_drops_ferraria)
		_rede_multiplayer.resultado_consumivel.connect(_ao_resultado_consumivel)
		if not _rede_multiplayer.perfil_personagem_atual.is_empty():
			_ao_receber_perfil(_rede_multiplayer.perfil_personagem_atual)

func _criar_interface() -> void:
	botao_abrir = Button.new()
	botao_abrir.text = "▤"
	botao_abrir.tooltip_text = "Mochila"
	TEMA_VISUAL.aplicar(botao_abrir)
	# A mochila fica junto aos controles cartográficos, fora do centro de exploração.
	botao_abrir.custom_minimum_size = Vector2(32, 32)
	botao_abrir.anchor_left = 1.0
	botao_abrir.anchor_right = 1.0
	botao_abrir.anchor_top = 0.0
	botao_abrir.anchor_bottom = 0.0
	botao_abrir.offset_left = -60.0
	botao_abrir.offset_right = -28.0
	botao_abrir.offset_top = 174.0
	botao_abrir.offset_bottom = 206.0
	botao_abrir.add_theme_font_size_override("font_size", 18)
	botao_abrir.alignment = HORIZONTAL_ALIGNMENT_CENTER
	botao_abrir.focus_mode = Control.FOCUS_NONE
	var estilo_mochila := StyleBoxFlat.new()
	estilo_mochila.bg_color = Color("#18231f", 0.96)
	estilo_mochila.border_color = Color("#b99a5b", 0.9)
	estilo_mochila.set_border_width_all(1)
	estilo_mochila.set_corner_radius_all(16)
	estilo_mochila.content_margin_left = 0
	estilo_mochila.content_margin_right = 0
	estilo_mochila.content_margin_top = 0
	estilo_mochila.content_margin_bottom = 0
	botao_abrir.add_theme_stylebox_override("normal", estilo_mochila)
	var estilo_mochila_hover := estilo_mochila.duplicate() as StyleBoxFlat
	estilo_mochila_hover.bg_color = Color("#304737", 0.98)
	botao_abrir.add_theme_stylebox_override("hover", estilo_mochila_hover)
	botao_abrir.pressed.connect(_alternar_painel)
	add_child(botao_abrir)

	painel = PanelContainer.new()
	painel.name = "PainelInventarioEquipamentos"
	TEMA_VISUAL.aplicar(painel)
	painel.anchor_left = 1.0
	painel.anchor_right = 1.0
	painel.anchor_top = 0.0
	painel.anchor_bottom = 0.0
	painel.offset_left = -310.0
	painel.offset_right = -16.0
	painel.offset_top = 70.0
	painel.offset_bottom = 520.0
	painel.visible = false
	add_child(painel)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 7)
	painel.add_child(coluna)

	var titulo := Label.new()
	titulo.text = "INVENTÁRIO E EQUIPAMENTOS"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 15)
	coluna.add_child(titulo)
	var titulo_carteira := Label.new()
	titulo_carteira.text = "Carteira"
	coluna.add_child(titulo_carteira)
	saldo_moedas = Label.new()
	saldo_moedas.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	saldo_moedas.add_theme_font_size_override("font_size", 11)
	coluna.add_child(saldo_moedas)
	var linha_conversao := HBoxContainer.new()
	coluna.add_child(linha_conversao)
	seletor_moeda = OptionButton.new()
	for indice_moeda in range(SistemaMoedas.DENOMINACOES_CONVERSIVEIS.size()):
		var moeda: String = SistemaMoedas.DENOMINACOES_CONVERSIVEIS[indice_moeda]
		seletor_moeda.add_item(SistemaMoedas.nome_com_simbolo(moeda))
		seletor_moeda.set_item_metadata(seletor_moeda.item_count - 1, moeda)
	seletor_moeda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha_conversao.add_child(seletor_moeda)
	quantidade_moeda = SpinBox.new()
	quantidade_moeda.min_value = 100
	quantidade_moeda.max_value = 2000000000
	quantidade_moeda.step = 100
	quantidade_moeda.value = 100
	quantidade_moeda.custom_minimum_size.x = 90
	linha_conversao.add_child(quantidade_moeda)
	botao_converter = Button.new()
	botao_converter.text = "Trocar 100:1"
	botao_converter.pressed.connect(_solicitar_conversao_moedas)
	coluna.add_child(botao_converter)
	var titulo_habilidades := Label.new()
	titulo_habilidades.text = "Habilidades aprendidas"
	coluna.add_child(titulo_habilidades)
	lista_habilidades = VBoxContainer.new()
	lista_habilidades.custom_minimum_size.y = 48
	coluna.add_child(lista_habilidades)

	var subtitulo_companheiros := Label.new()
	subtitulo_companheiros.text = "Coleção de companheiros"
	coluna.add_child(subtitulo_companheiros)
	var rolagem_companheiros := ScrollContainer.new()
	rolagem_companheiros.custom_minimum_size = Vector2(0, 88)
	rolagem_companheiros.size_flags_vertical = Control.SIZE_EXPAND_FILL
	coluna.add_child(rolagem_companheiros)
	lista_invocacoes = VBoxContainer.new()
	lista_invocacoes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem_companheiros.add_child(lista_invocacoes)

	var subtitulo := Label.new()
	subtitulo.text = "Equipamentos usados"
	coluna.add_child(subtitulo)

	var rolagem_equipados := ScrollContainer.new()
	rolagem_equipados.custom_minimum_size = Vector2(0, 145)
	rolagem_equipados.size_flags_vertical = Control.SIZE_EXPAND_FILL
	coluna.add_child(rolagem_equipados)
	lista_equipados = VBoxContainer.new()
	lista_equipados.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem_equipados.add_child(lista_equipados)

	var divisor := HSeparator.new()
	coluna.add_child(divisor)

	var subtitulo_itens := Label.new()
	subtitulo_itens.text = "Sua mochila"
	coluna.add_child(subtitulo_itens)

	var rolagem_itens := ScrollContainer.new()
	rolagem_itens.custom_minimum_size = Vector2(0, 175)
	rolagem_itens.size_flags_vertical = Control.SIZE_EXPAND_FILL
	coluna.add_child(rolagem_itens)
	lista_inventario = VBoxContainer.new()
	lista_inventario.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem_itens.add_child(lista_inventario)

	_criar_painel_oficina()


func _criar_painel_oficina() -> void:
	painel_oficina = PanelContainer.new()
	painel_oficina.name = "PainelFerraria"
	TEMA_VISUAL.aplicar(painel_oficina)
	painel_oficina.anchor_left = 0.5
	painel_oficina.anchor_right = 0.5
	painel_oficina.anchor_top = 0.5
	painel_oficina.anchor_bottom = 0.5
	painel_oficina.offset_left = -150.0
	painel_oficina.offset_right = 150.0
	painel_oficina.offset_top = -190.0
	painel_oficina.offset_bottom = 190.0
	painel_oficina.visible = false
	painel_oficina.z_index = 130
	add_child(painel_oficina)

	var coluna_oficina := VBoxContainer.new()
	coluna_oficina.add_theme_constant_override("separation", 6)
	painel_oficina.add_child(coluna_oficina)
	var titulo := Label.new()
	titulo.text = "FERRARIA DE AURÉLIA"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 15)
	coluna_oficina.add_child(titulo)
	var descricao := Label.new()
	descricao.text = "Bram trabalha na bancada. Escolha uma receita; os materiais serão consumidos somente após a confirmação do servidor."
	descricao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	descricao.add_theme_font_size_override("font_size", 10)
	coluna_oficina.add_child(descricao)
	var rolagem := ScrollContainer.new()
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.custom_minimum_size = Vector2(0.0, 250.0)
	coluna_oficina.add_child(rolagem)
	lista_oficina = VBoxContainer.new()
	lista_oficina.add_theme_constant_override("separation", 5)
	lista_oficina.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.add_child(lista_oficina)
	mensagem = Label.new()
	mensagem.text = "Receitas e materiais serão conferidos no servidor."
	mensagem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mensagem.add_theme_font_size_override("font_size", 10)
	coluna_oficina.add_child(mensagem)
	var fechar := Button.new()
	fechar.text = "Fechar"
	fechar.pressed.connect(func() -> void: painel_oficina.visible = false)
	coluna_oficina.add_child(fechar)

func abrir_oficina() -> bool:
	if not _oficina_disponivel or not is_instance_valid(painel_oficina):
		return false
	_atualizar_oficina()
	painel_oficina.visible = true
	if is_instance_valid(_rede_multiplayer):
		_rede_multiplayer.solicitar_catalogo_drops_ferraria()
	return true

func _ao_receber_catalogo_drops_ferraria(drops: Array) -> void:
	_catalogo_drops_ferraria.clear()
	for entrada in drops:
		if entrada is Dictionary and not str(entrada.get("familiaMaterialId", "")).is_empty():
			_catalogo_drops_ferraria.append(entrada.duplicate(true))
	if is_instance_valid(painel_oficina) and painel_oficina.visible:
		_atualizar_oficina()

func _alternar_painel() -> void:
	painel.visible = not painel.visible
	if painel.visible:
		_atualizar_tela()

func _ao_receber_perfil(dados: Dictionary) -> void:
	_perfil = dados.duplicate(true)
	# A carteira mantém o saldo sincronizado mesmo com a mochila fechada.
	_atualizar_carteira()
	if is_instance_valid(painel) and painel.visible:
		_atualizar_tela()
	elif is_instance_valid(painel_oficina) and painel_oficina.visible:
		_atualizar_oficina()

func definir_oficina_disponivel(disponivel: bool) -> void:
	if _oficina_disponivel == disponivel:
		return
	_oficina_disponivel = disponivel
	if is_instance_valid(lista_oficina):
		_atualizar_oficina()
	if not disponivel and is_instance_valid(painel_oficina):
		painel_oficina.visible = false

func _atualizar_oficina() -> void:
	if not is_instance_valid(lista_oficina):
		return
	_limpar(lista_oficina)
	if not _oficina_disponivel:
		var aviso := Label.new()
		aviso.text = "Entre na Ferraria de Aurélia e aproxime-se da bancada do ferreiro para fabricar."
		aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		aviso.add_theme_font_size_override("font_size", 10)
		lista_oficina.add_child(aviso)
		return
	# Integridade e reparos: custos calculados a partir das peças reais equipadas.
	var equipamentos: Dictionary = _perfil.get("equipamentos", {})
	var durabilidades: Dictionary = Durabilidade.normalizar(_perfil.get("durabilidadeEquipamentos", {}), equipamentos)
	var titulo_integridade := Label.new()
	titulo_integridade.text = "Integridade do equipamento"
	titulo_integridade.add_theme_font_size_override("font_size", 12)
	lista_oficina.add_child(titulo_integridade)
	var custo_total_reparo := 0
	for slot in Durabilidade.SLOTS_DURAVEIS:
		var item_id := str(equipamentos.get(slot, ""))
		if item_id.is_empty():
			continue
		var item := SistemaEquipamentos.obter(item_id)
		if item.is_empty():
			continue
		var estado := Durabilidade.obter_estado(durabilidades, slot, item_id)
		var atual := int(estado.get("atual", 100))
		var custo_item := Durabilidade.calcular_custo_reparo(item, atual)
		custo_total_reparo += custo_item
		var linha_reparo := HBoxContainer.new()
		var detalhe_reparo := Label.new()
		detalhe_reparo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		detalhe_reparo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detalhe_reparo.add_theme_font_size_override("font_size", 9)
		detalhe_reparo.text = "%s • %d%% • %s" % [str(item.get("nome", item_id)), atual, Durabilidade.classificar_estado(atual).replace("_", " ").capitalize()]
		linha_reparo.add_child(detalhe_reparo)
		var reparar := Button.new()
		reparar.text = "Reparar %d" % custo_item if custo_item > 0 else "Íntegro"
		reparar.disabled = custo_item <= 0
		reparar.add_theme_font_size_override("font_size", 9)
		reparar.pressed.connect(_solicitar_reparo_item.bind(slot, custo_item))
		linha_reparo.add_child(reparar)
		lista_oficina.add_child(linha_reparo)
	var reparar_tudo := Button.new()
	reparar_tudo.text = "Reparar conjunto • %d Bronzhar" % custo_total_reparo
	reparar_tudo.disabled = custo_total_reparo <= 0
	reparar_tudo.pressed.connect(_solicitar_reparo_completo.bind(custo_total_reparo))
	lista_oficina.add_child(reparar_tudo)
	var aviso_reparo := Label.new()
	aviso_reparo.text = "A durabilidade reduz dano e defesa; peças críticas podem falhar. Reparos são cobrados em Bronzhar."
	aviso_reparo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aviso_reparo.add_theme_font_size_override("font_size", 9)
	lista_oficina.add_child(aviso_reparo)

	var inventario: Array = _perfil.get("inventario", [])
	for receita in SistemaOficina.listar_receitas():
		var validacao := SistemaOficina.validar_inventario(inventario, str(receita["id"]))
		var fontes_receita := SistemaOficina.listar_fontes_materiais_receita(_catalogo_drops_ferraria, str(receita["id"]))
		var linha := VBoxContainer.new()
		var titulo := Label.new()
		titulo.text = str(receita["nome"])
		titulo.add_theme_font_size_override("font_size", 11)
		linha.add_child(titulo)
		var custo := Label.new()
		var partes: Array[String] = []
		for material in receita.get("materiais", []):
			var familia := str(material.get("familiaMaterialId", "material"))
			var raridade_minima := str(material.get("raridadeMinima", "comum")).capitalize()
			partes.append("%d × %s (%s+)" % [int(material["quantidade"]), familia.replace("_", " ").capitalize(), raridade_minima])
		var detalhes_origem: Array[String] = []
		for material in receita.get("materiais", []):
			var familia := str(material.get("familiaMaterialId", ""))
			var raridade_minima := str(material.get("raridadeMinima", "comum")).to_lower()
			var indice_raridade_minima := SistemaOficina.RARIDADES_ORDEM.find(raridade_minima)
			var origens_catalogo: Array[String] = []
			var quantidade_possuida := 0
			for item in inventario:
				if str(item.get("categoria", "")) != "material" or str(item.get("familiaMaterialId", "")) != familia:
					continue
				var indice_item := SistemaOficina.RARIDADES_ORDEM.find(str(item.get("raridade", "comum")).to_lower())
				if indice_item < 0 or indice_item < indice_raridade_minima:
					continue
				quantidade_possuida += int(item.get("quantidade", 0))
			for fonte in fontes_receita:
				if str(fonte.get("familiaMaterialId", "")) != familia:
					continue
				var detalhe_fonte := "%s — %s / %s" % [
					str(fonte.get("criaturaNome", "Criatura")),
					str(fonte.get("bioma", "bioma desconhecido")),
					str(fonte.get("habitat", "habitat desconhecido"))
				]
				var parte_origem := str(fonte.get("parteCorporal", ""))
				if not parte_origem.is_empty():
					detalhe_fonte += " • origem anatômica: " + parte_origem.replace("_", " ")
				detalhe_fonte += " • %s (%s) • Rank %s Nv %d • %.2f%% base • qtd. %d–%d" % [
					str(fonte.get("itemNome", "Material")),
					str(fonte.get("raridade", "comum")).capitalize(),
					str(fonte.get("rank", "E")),
					int(fonte.get("nivel", 1)),
					float(fonte.get("chanceBasePercentual", 0.0)),
					int(fonte.get("quantidadeMinima", 1)),
					int(fonte.get("quantidadeMaxima", 1))
				]
				if bool(fonte.get("chefe", false)):
					detalhe_fonte += " • CHEFE"
				if not origens_catalogo.has(detalhe_fonte):
					origens_catalogo.append(detalhe_fonte)
			var situacao_catalogo := ", ".join(origens_catalogo) if not origens_catalogo.is_empty() else "nenhum monstro catalogado com esse drop"
			detalhes_origem.append("%s: %d/%d • caçar: %s" % [familia.replace("_", " ").capitalize(), quantidade_possuida, int(material["quantidade"]), situacao_catalogo])
		custo.text = "Drops necessários: " + " • ".join(partes) + "\n" + "\n".join(detalhes_origem)
		custo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		custo.add_theme_font_size_override("font_size", 9)
		linha.add_child(custo)
		var fabricar := Button.new()
		fabricar.text = "Fabricar" if bool(validacao.get("ok", false)) else "Materiais insuficientes"
		fabricar.disabled = not bool(validacao.get("ok", false))
		fabricar.add_theme_font_size_override("font_size", 10)
		fabricar.pressed.connect(_solicitar_fabricacao.bind(str(receita["id"])))
		linha.add_child(fabricar)
		lista_oficina.add_child(linha)

func _solicitar_reparo_item(slot: String, custo: int) -> void:
	if not _oficina_disponivel or not is_instance_valid(_rede_multiplayer):
		mensagem.text = "Aproxime-se da bancada do ferreiro."
		return
	mensagem.text = "Solicitando reparo de %s por %d Bronzhar..." % [slot.replace("_", " "), custo]
	_rede_multiplayer.solicitar_reparo_equipamento(slot)

func _solicitar_reparo_completo(custo: int) -> void:
	if not _oficina_disponivel or not is_instance_valid(_rede_multiplayer):
		mensagem.text = "Aproxime-se da bancada do ferreiro."
		return
	mensagem.text = "Solicitando reparo completo por %d Bronzhar..." % custo
	_rede_multiplayer.solicitar_reparo_todos_equipamentos()

func _solicitar_fabricacao(receita_id: String) -> void:
	if not is_instance_valid(_rede_multiplayer):
		mensagem.text = "Conecte-se ao mundo para fabricar."
		return
	mensagem.text = "Enviando pedido à oficina..."
	_rede_multiplayer.solicitar_fabricacao(receita_id)

func _ao_resultado_fabricacao(sucesso: bool, texto: String) -> void:
	if not is_instance_valid(mensagem):
		return
	mensagem.text = texto
	mensagem.add_theme_color_override("font_color", Color("#9bd69b") if sucesso else Color("#f09b8d"))
	if sucesso:
		_perfil = _rede_multiplayer.perfil_personagem_atual.duplicate(true)
		_atualizar_tela()

func _ao_resultado_equipamento(sucesso: bool, texto: String) -> void:
	if not is_instance_valid(mensagem):
		return
	mensagem.text = texto
	mensagem.add_theme_color_override("font_color", Color("#9bd69b") if sucesso else Color("#f09b8d"))
	if sucesso:
		_perfil = _rede_multiplayer.perfil_personagem_atual.duplicate(true)
		_atualizar_tela()

func _atualizar_tela() -> void:
	if not is_instance_valid(lista_inventario) or not is_instance_valid(lista_equipados):
		return
	_limpar(lista_equipados)
	_limpar(lista_inventario)
	_limpar(lista_habilidades)
	_limpar(lista_invocacoes)
	_atualizar_carteira()
	_atualizar_oficina()
	var habilidades: Array = _perfil.get("habilidades", [])
	if habilidades.is_empty():
		var sem_habilidade := Label.new()
		sem_habilidade.text = "Nenhuma habilidade registrada."
		lista_habilidades.add_child(sem_habilidade)
	else:
		for habilidade in habilidades:
			if not (habilidade is Dictionary):
				continue
			var detalhe := Label.new()
			detalhe.text = "%s — %s, nível %d\n%s\nElemento: %s | Raridade: %s | Custo: %d PM" % [str(habilidade.get("nome", "Habilidade")), str(habilidade.get("categoria", "técnica")), int(habilidade.get("nivel", 1)), str(habilidade.get("descricao", "")), str(habilidade.get("elemento", "arcano")), str(habilidade.get("raridade", "comum")).capitalize(), int(habilidade.get("custoMana", 0))]
			detalhe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			detalhe.add_theme_font_size_override("font_size", 11)
			lista_habilidades.add_child(detalhe)

	var invocacoes: Array = _perfil.get("invocacoes", [])
	var ativa_id := str(_perfil.get("invocacaoAtivaId", ""))
	if invocacoes.is_empty():
		var sem_companheiros := Label.new()
		sem_companheiros.text = "Nenhum companheiro na coleção."
		sem_companheiros.add_theme_font_size_override("font_size", 11)
		lista_invocacoes.add_child(sem_companheiros)
	else:
		for invocacao in invocacoes:
			if not invocacao is Dictionary:
				continue
			var id_invocacao := str(invocacao.get("id", ""))
			var linha_companheiro := HBoxContainer.new()
			linha_companheiro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var dados_companheiro := Label.new()
			dados_companheiro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			dados_companheiro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			dados_companheiro.add_theme_font_size_override("font_size", 11)
			dados_companheiro.text = "%s • %s/%s • Nv. %d%s" % [
				str(invocacao.get("nome", "Companheiro")),
				str(invocacao.get("rank", "E")),
				str(invocacao.get("raridade", "comum")).capitalize(),
				int(invocacao.get("nivel", 1)),
				" • ATIVO" if id_invocacao == ativa_id else ""
			]
			linha_companheiro.add_child(dados_companheiro)
			var selecionar := Button.new()
			selecionar.text = "Ativo" if id_invocacao == ativa_id else "Usar"
			selecionar.disabled = id_invocacao.is_empty() or id_invocacao == ativa_id
			selecionar.custom_minimum_size = Vector2(58, 30)
			selecionar.pressed.connect(_solicitar_selecao_invocacao.bind(id_invocacao))
			linha_companheiro.add_child(selecionar)
			lista_invocacoes.add_child(linha_companheiro)
			var detalhes_companheiro := Label.new()
			detalhes_companheiro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			detalhes_companheiro.add_theme_font_size_override("font_size", 10)
			detalhes_companheiro.text = "%s  •  Vida %d/%d  •  ATQ %d  •  DEF %d  •  AGI %d  •  MAG %d  •  Essências absorvidas: %d" % [
				str(invocacao.get("formaNome", "Forma original")),
				int(invocacao.get("vida", invocacao.get("vidaMaxima", 1))),
				int(invocacao.get("vidaMaxima", 1)),
				int(invocacao.get("ataque", 0)), int(invocacao.get("defesa", 0)),
				int(invocacao.get("agilidade", 0)), int(invocacao.get("poderMagico", 0)),
				int(invocacao.get("monstrosConsumidos", 0))
			]
			lista_invocacoes.add_child(detalhes_companheiro)
			var progresso_xp := ProgressBar.new()
			progresso_xp.custom_minimum_size = Vector2(0, 8)
			progresso_xp.show_percentage = false
			var xp_atual := maxi(0, int(invocacao.get("experiencia", 0)))
			var xp_necessario := maxi(1, int(invocacao.get("experienciaProximoNivel", int(invocacao.get("nivel", 1)) * 100)))
			progresso_xp.max_value = xp_necessario
			progresso_xp.value = mini(xp_atual, xp_necessario)
			lista_invocacoes.add_child(progresso_xp)
			var texto_xp := Label.new()
			texto_xp.text = "Experiência: %d / %d" % [xp_atual, xp_necessario]
			texto_xp.add_theme_font_size_override("font_size", 9)
			texto_xp.add_theme_color_override("font_color", Color("#c9bea5"))
			lista_invocacoes.add_child(texto_xp)

	var equipamentos: Dictionary = _perfil.get("equipamentos", {})
	var durabilidades: Dictionary = Durabilidade.normalizar(_perfil.get("durabilidadeEquipamentos", {}), equipamentos)
	for slot in SistemaEquipamentos.SLOTS:
		var item_id := str(equipamentos.get(slot, ""))
		var linha := HBoxContainer.new()
		linha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var raridade_equipada := _obter_raridade_item(item_id)
		var atual_visual_equipado := 100
		if Durabilidade.SLOTS_DURAVEIS.has(slot) and not item_id.is_empty():
			atual_visual_equipado = int(Durabilidade.obter_estado(durabilidades, slot, item_id).get("atual", 100))
		var miniatura_equipada := _criar_miniatura_com_moldura(item_id, Vector2(38, 38), raridade_equipada, atual_visual_equipado)
		if miniatura_equipada != null:
			linha.add_child(miniatura_equipada)
		var rotulo := Label.new()
		rotulo.text = "%s: %s" % [_nome_slot(slot), _nome_item(item_id)]
		rotulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rotulo.add_theme_font_size_override("font_size", 11)
		linha.add_child(rotulo)
		if not item_id.is_empty():
			var retirar := Button.new()
			retirar.text = "Retirar"
			retirar.custom_minimum_size = Vector2(66, 30)
			retirar.pressed.connect(_solicitar_desequipar.bind(slot))
			linha.add_child(retirar)
		lista_equipados.add_child(linha)
		if Durabilidade.SLOTS_DURAVEIS.has(slot) and not item_id.is_empty():
			var estado_durabilidade := Durabilidade.obter_estado(durabilidades, slot, item_id)
			var atual := int(estado_durabilidade.get("atual", 100))
			var integridade := ProgressBar.new()
			integridade.custom_minimum_size = Vector2(0, 6)
			integridade.max_value = 100
			integridade.value = atual
			integridade.show_percentage = false
			lista_equipados.add_child(integridade)
			var texto_integridade := Label.new()
			texto_integridade.text = "Integridade: %d%% • %s" % [atual, Durabilidade.classificar_estado(atual).replace("_", " ").capitalize()]
			texto_integridade.add_theme_font_size_override("font_size", 9)
			texto_integridade.add_theme_color_override("font_color", Color("#e58b75") if atual <= 25 else (Color("#d9b56d") if atual <= 50 else Color("#a9c6a0")))
			lista_equipados.add_child(texto_integridade)

	var inventario: Array = _perfil.get("inventario", [])
	if inventario.is_empty():
		var vazio := Label.new()
		vazio.text = "Sua mochila está vazia."
		vazio.add_theme_font_size_override("font_size", 11)
		lista_inventario.add_child(vazio)
		return

	for item in inventario:
		if not item is Dictionary:
			continue
		var item_id := str(item.get("itemId", ""))
		var quantidade := int(item.get("quantidade", 0))
		if item_id.is_empty() or quantidade <= 0:
			continue
		var linha_item := HBoxContainer.new()
		linha_item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var categoria_item := str(item.get("categoria", "")).to_lower()
		var raridade_item := str(item.get("raridade", _obter_raridade_item(item_id)))
		var durabilidade_item_visual := 100
		if not SistemaEquipamentos.obter(item_id).is_empty():
			var id_instancia_visual := str(item.get("instanciaId", ""))
			var historico_visual: Dictionary = _perfil.get("durabilidadeInstancias", {})
			durabilidade_item_visual = int(historico_visual.get(id_instancia_visual, {}).get("atual", 100))
		var miniatura_item := _criar_miniatura_com_moldura(item_id, Vector2(44, 44), raridade_item, durabilidade_item_visual)
		if miniatura_item != null:
			linha_item.add_child(miniatura_item)
		var descricao := Label.new()
		if categoria_item == "ovo":
			var modelo_ovo: Dictionary = item.get("modeloCompanheiro", {})
			descricao.text = "🥚 %s ×%d • Rank %s • %s" % [
				str(item.get("nome", _nome_item(item_id))), quantidade,
				str(modelo_ovo.get("rank", "E")),
				str(item.get("raridade", "comum")).capitalize()
			]
		else:
			descricao.text = "%s ×%d • %s" % [
				str(item.get("nome", _nome_item(item_id))), quantidade,
				str(item.get("raridade", "comum")).capitalize()
			]
			if not SistemaEquipamentos.obter(item_id).is_empty():
				var instancia_id := str(item.get("instanciaId", ""))
				var historico_instancias: Dictionary = _perfil.get("durabilidadeInstancias", {})
				var estado_instancia: Dictionary = historico_instancias.get(instancia_id, {"atual":100})
				descricao.text += " • %d%% integridade • Cópia %s" % [int(estado_instancia.get("atual", 100)), instancia_id.substr(maxi(0, instancia_id.length() - 6))]
		descricao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		descricao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		descricao.add_theme_font_size_override("font_size", 11)
		descricao.tooltip_text = "ID para troca: %s" % item_id
		linha_item.add_child(descricao)
		if categoria_item == "consumivel":
			var usar_pocao := Button.new()
			usar_pocao.text = "Usar"
			usar_pocao.custom_minimum_size = Vector2(58, 30)
			usar_pocao.pressed.connect(_solicitar_usar_consumivel.bind(item_id))
			linha_item.add_child(usar_pocao)
		if categoria_item == "ovo" and str(_perfil.get("classeId", "")) != "invocador":
			var chocar := Button.new()
			chocar.text = "Chocar"
			chocar.custom_minimum_size = Vector2(68, 30)
			chocar.pressed.connect(_solicitar_chocar_ovo.bind(item_id))
			linha_item.add_child(chocar)
		if not SistemaEquipamentos.obter(item_id).is_empty():
			var instancia_id := str(item.get("instanciaId", ""))
			var instancias_equipadas: Dictionary = _perfil.get("instanciasEquipamento", {})
			var ja_equipada := not instancia_id.is_empty() and instancias_equipadas.values().has(instancia_id)
			var equipar := Button.new()
			equipar.text = "Equipado" if ja_equipada else "Usar"
			equipar.disabled = ja_equipada
			equipar.custom_minimum_size = Vector2(68, 30)
			equipar.pressed.connect(_solicitar_equipar.bind(item_id, instancia_id))
			linha_item.add_child(equipar)
		lista_inventario.add_child(linha_item)
		if categoria_item == "material":
			var origem_nome := str(item.get("origemCriaturaNome", "")).strip_edges()
			var origem_bioma := str(item.get("origemBioma", "")).strip_edges()
			var origem_parte := str(item.get("parteCorporal", "")).strip_edges()
			var detalhes_origem: Array[String] = []
			if not origem_nome.is_empty():
				detalhes_origem.append(origem_nome)
			if not origem_bioma.is_empty():
				detalhes_origem.append(origem_bioma.replace("_", " "))
			if not origem_parte.is_empty():
				detalhes_origem.append(origem_parte.replace("_", " "))
			if not detalhes_origem.is_empty():
				var linha_origem := Label.new()
				linha_origem.text = "Origem: " + " • ".join(detalhes_origem)
				linha_origem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				linha_origem.add_theme_font_size_override("font_size", 9)
				linha_origem.modulate = Color("#b9c6ad")
				lista_inventario.add_child(linha_origem)

func _atualizar_carteira() -> void:
	if not is_instance_valid(saldo_moedas):
		return
	var moedas: Dictionary = _perfil.get("moedas", {})
	var linhas_carteira: Array[String] = []
	for indice_moeda in range(0, SistemaMoedas.DENOMINACOES.size(), 2):
		var primeira: String = SistemaMoedas.DENOMINACOES[indice_moeda]
		var linha := "%s: %s" % [SistemaMoedas.nome_com_simbolo(primeira), _formatar_numero(int(moedas.get(primeira, 0)))]
		if indice_moeda + 1 < SistemaMoedas.DENOMINACOES.size():
			var segunda: String = SistemaMoedas.DENOMINACOES[indice_moeda + 1]
			linha += "  •  %s: %s" % [SistemaMoedas.nome_com_simbolo(segunda), _formatar_numero(int(moedas.get(segunda, 0)))]
		linhas_carteira.append(linha)
	saldo_moedas.text = "\n".join(linhas_carteira)

func _formatar_numero(valor: int) -> String:
	return str(valor)

func _solicitar_conversao_moedas() -> void:
	if _rede_multiplayer.estado != _rede_multiplayer.EstadoConexao.CONECTADO:
		mensagem.text = "Conecte-se ao mundo para converter moedas."
		return
	var denominacao := str(seletor_moeda.get_selected_metadata())
	var quantidade := int(quantidade_moeda.value)
	if quantidade < 100 or quantidade % 100 != 0:
		mensagem.text = "Escolha uma quantidade em múltiplos de 100."
		return
	botao_converter.disabled = true
	mensagem.text = "O servidor está verificando sua carteira..."
	_rede_multiplayer.solicitar_converter_moedas(denominacao, quantidade)

func _ao_resultado_conversao_moedas(sucesso: bool, texto: String) -> void:
	if not is_instance_valid(mensagem):
		return
	botao_converter.disabled = false
	mensagem.text = texto
	mensagem.add_theme_color_override("font_color", Color("#9bd69b") if sucesso else Color("#f09b8d"))
	if sucesso:
		_perfil = _rede_multiplayer.perfil_personagem_atual.duplicate(true)
		_atualizar_tela()

func _solicitar_usar_consumivel(item_id: String) -> void:
	if not is_instance_valid(_rede_multiplayer) or _rede_multiplayer.estado != _rede_multiplayer.EstadoConexao.CONECTADO:
		mensagem.text = "Conecte-se ao mundo para usar poções."
		return
	mensagem.text = "O servidor está verificando sua poção..."
	_rede_multiplayer.solicitar_usar_consumivel(item_id)

func _ao_resultado_consumivel(sucesso: bool, texto: String) -> void:
	if not is_instance_valid(mensagem):
		return
	mensagem.text = texto
	mensagem.add_theme_color_override("font_color", Color("#9bd69b") if sucesso else Color("#f09b8d"))
	if sucesso:
		_perfil = _rede_multiplayer.perfil_personagem_atual.duplicate(true)
		_atualizar_tela()

func _solicitar_chocar_ovo(item_id: String) -> void:
	if _rede_multiplayer.estado != _rede_multiplayer.EstadoConexao.CONECTADO:
		mensagem.text = "Conecte-se ao mundo para chocar um ovo."
		return
	mensagem.text = "O servidor está verificando o ovo..."
	_rede_multiplayer.solicitar_chocar_ovo(item_id)

func _solicitar_selecao_invocacao(invocacao_id: String) -> void:
	if _rede_multiplayer.estado != _rede_multiplayer.EstadoConexao.CONECTADO:
		mensagem.text = "Conecte-se ao mundo para escolher um companheiro."
		return
	mensagem.text = "Salvando companheiro ativo no servidor..."
	_rede_multiplayer.solicitar_selecionar_invocacao(invocacao_id)

func _ao_resultado_selecao_invocacao(sucesso: bool, texto: String) -> void:
	if not is_instance_valid(mensagem):
		return
	mensagem.text = texto
	mensagem.add_theme_color_override("font_color", Color("#9bd69b") if sucesso else Color("#f09b8d"))
	if sucesso:
		_perfil = _rede_multiplayer.perfil_personagem_atual.duplicate(true)
		_atualizar_tela()

func _solicitar_equipar(item_id: String, instancia_id: String = "") -> void:
	if _rede_multiplayer.estado != _rede_multiplayer.EstadoConexao.CONECTADO:
		mensagem.text = "Conecte-se ao mundo para alterar equipamentos."
		return
	mensagem.text = "Enviando pedido ao servidor..."
	_rede_multiplayer.solicitar_equipar_item(item_id, instancia_id)

func _solicitar_desequipar(slot: String) -> void:
	if _rede_multiplayer.estado != _rede_multiplayer.EstadoConexao.CONECTADO:
		mensagem.text = "Conecte-se ao mundo para alterar equipamentos."
		return
	mensagem.text = "Enviando pedido ao servidor..."
	_rede_multiplayer.solicitar_desequipar_slot(slot)

func _nome_slot(slot: String) -> String:
	var nomes := {
		"mao_principal":"Mão principal", "mao_secundaria":"Mão secundária",
		"cabeca":"Cabeça", "torso":"Torso", "pernas":"Pernas",
		"maos":"Mãos", "pes":"Pés", "costas":"Costas",
		"anel":"Anel", "colar":"Colar", "bracelete":"Bracelete", "cinto":"Cinto"
	}
	return str(nomes.get(slot, slot))

func _nome_item(item_id: String) -> String:
	if item_id.is_empty():
		return "Vazio"
	var definicao := SistemaEquipamentos.obter(item_id)
	return str(definicao.get("nome", item_id)) if not definicao.is_empty() else item_id

func _limpar(container: Node) -> void:
	for filho in container.get_children():
		filho.queue_free()

## Paleta de raridade aplicada à moldura da miniatura, sem tingir a arte do item.
static func cor_moldura_raridade(raridade: String) -> Color:
	return MolduraRaridade.cor_base(raridade)

func _obter_raridade_item(item_id: String) -> String:
	for item in _perfil.get("inventario", []):
		if item is Dictionary and str(item.get("itemId", "")) == item_id:
			return str(item.get("raridade", "comum"))
	var dados := SistemaEquipamentos.obter(item_id)
	return str(dados.get("raridade", "comum"))

## A moldura identifica a raridade; a ilustração original permanece sem alteração.
func _criar_miniatura_com_moldura(item_id: String, tamanho: Vector2, raridade: String, durabilidade: int = 100) -> Control:
	var miniatura := _criar_miniatura_arma(item_id, tamanho)
	if miniatura == null:
		return null
	var moldura := MolduraRaridade.new()
	moldura.configurar(raridade, tamanho)
	moldura.add_child(miniatura)
	_aplicar_desgaste_na_miniatura(moldura, durabilidade)
	return moldura

func _aplicar_desgaste_na_miniatura(moldura: Control, durabilidade: int) -> void:
	var integridade := clampi(durabilidade, 0, 100)
	if integridade > 75:
		return
	var desgaste := 1.0 - float(integridade) / 100.0
	var sombra := ColorRect.new()
	sombra.color = Color(0.20, 0.16, 0.12, 0.10 + desgaste * 0.28)
	sombra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	moldura.add_child(sombra)
	var riscos := Label.new()
	riscos.text = "╱╲" if integridade > 35 else "╱╲╱"
	riscos.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	riscos.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	riscos.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	riscos.add_theme_font_size_override("font_size", 10 if integridade > 35 else 12)
	riscos.add_theme_color_override("font_color", Color(0.13, 0.12, 0.11, 0.38 + desgaste * 0.48))
	riscos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	moldura.add_child(riscos)

## Retorna uma miniatura somente quando há arquivo de arte real registrado.
## Itens sem arte final mantêm a linha textual, sem ícone geométrico substituto.
func _criar_miniatura_arma(item_id: String, tamanho: Vector2) -> TextureRect:
	var caminho := ApresentacaoArma.obter_caminho_miniatura(item_id)
	if caminho.is_empty() or not ResourceLoader.exists(caminho):
		return null
	var textura := load(caminho) as Texture2D
	if textura == null:
		return null
	var miniatura := TextureRect.new()
	miniatura.texture = textura
	miniatura.custom_minimum_size = tamanho
	miniatura.size = tamanho
	miniatura.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	miniatura.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	miniatura.tooltip_text = _nome_item(item_id)
	return miniatura
