extends Node2D

const PLAYER_SCENE: PackedScene = preload("res://scenes/jogador.tscn")
const JOYSTICK_SCENE: PackedScene = preload("res://scenes/controle_joystick.tscn")
const PET_SCENE: PackedScene = preload("res://scenes/companheiro.tscn")
const BOSS_SCENE: PackedScene = preload("res://scenes/guardiao_jormungandr.tscn")
const INTERFACE_EQUIPAMENTOS = preload("res://scripts/interface_inventario_equipamentos.gd")
const CRIATURA_ERRANTE_VISUAL = preload("res://scripts/criatura_errante_visual.gd")
const SISTEMA_DIALOGO_VIAJANTE = preload("res://scripts/sistema_dialogo_viajante.gd")
const INTERFACE_INTERACAO_JOGADOR = preload("res://scripts/interface_interacao_jogador.gd")
const INTERFACE_MAPA_MUNDO = preload("res://scripts/interface_mapa_mundo.gd")
const SISTEMA_COLETA_RECURSOS = preload("res://scripts/sistema_coleta_recursos.gd")
const SISTEMA_OFICINA = preload("res://scripts/sistema_oficina.gd")
const SISTEMA_ACESSO_OFICINA_INTERIOR = preload("res://scripts/sistema_acesso_oficina_estabelecimento.gd")
const RECURSO_ARVORE_COLETA: Texture2D = preload("res://assets/biomas/recurso_arvore_coleta.svg")
const RECURSO_ERVA_COLETA: Texture2D = preload("res://assets/biomas/recurso_erva_coleta.svg")
const RECURSO_FUNGO_COLETA: Texture2D = preload("res://assets/biomas/recurso_fungo_coleta.svg")
const MAPA_TILED_SCRIPT = preload("res://scripts/mapa_tiled_runtime.gd")
const SISTEMA_LOJA_AURELIA = preload("res://scripts/sistema_loja_aurelia.gd")
const SISTEMA_GUARDA_AURELIA = preload("res://scripts/sistema_guarda_aurelia.gd")
const SISTEMA_ESTABELECIMENTOS_AURELIA = preload("res://scripts/sistema_estabelecimentos_aurelia.gd")
const SISTEMA_CONHECIMENTO_BIBLIOTECA = preload("res://scripts/sistema_conhecimento_biblioteca.gd")
const APRESENTACAO_INTERIOR = preload("res://scripts/apresentacao_interior_estabelecimento.gd")
const SISTEMA_TRANSICOES_ESTABELECIMENTOS = preload("res://scripts/sistema_transicoes_estabelecimentos.gd")

const TAMANHO_MUNDO := Vector2(2400.0, 2400.0)
const Geometria = preload("res://scripts/sistema_geometria_mundo.gd")
const MALHAS_GEOGRAFICAS = preload("res://scripts/sistema_malhas_geograficas.gd")
const SISTEMA_SERPENTE_MUNDO = preload("res://scripts/sistema_serpente_mundo.gd")
const COR_TERRA := Color("#526b45")
const COR_CAMINHO := Color("#a9956d")
const ARVORE_ARCANA_01: Texture2D = preload("res://assets/biomas/arvore_arcana_01.svg")
const ARVORE_ARCANA_02: Texture2D = preload("res://assets/biomas/arvore_arcana_02.svg")
const VEGETACAO_ARCANA: Texture2D = preload("res://assets/biomas/vegetacao_arcana.svg")
const ABRIGO_CLAREIRA: Texture2D = preload("res://assets/biomas/abrigo_clareira.svg")
const ABRIGO_CLAREIRA_02: Texture2D = preload("res://assets/biomas/abrigo_clareira_02.svg")
const ABRIGO_CLAREIRA_03: Texture2D = preload("res://assets/biomas/abrigo_clareira_03.svg")
const FOGUEIRA_CLAREIRA: Texture2D = preload("res://assets/biomas/fogueira_clareira.svg")
const CLAREIRA_SOLO: Texture2D = preload("res://assets/biomas/clareira_solo.svg")
const TEXTURA_SOLO_ARCANO: Texture2D = preload("res://assets/biomas/textura_solo_arcano.svg")
const TEXTURA_OCEANO_MAR_ETRNO: Texture2D = preload("res://assets/biomas/oceano_mareterno.svg")
const TEXTURA_MONTANHAS_GELIDAS: Texture2D = preload("res://assets/biomas/terreno_montanhas_gelidas.svg")
const TEXTURA_FLORESTA_ARCANA: Texture2D = preload("res://assets/biomas/terreno_floresta_arcana.svg")
const TEXTURA_AURELIA: Texture2D = preload("res://assets/biomas/terreno_aurelia.svg")
const TEXTURA_SOMBRAS: Texture2D = preload("res://assets/biomas/terreno_sombras.svg")
const TEXTURA_REGIAO_CENTRAL: Texture2D = preload("res://assets/biomas/terreno_regiao_central.svg")
const TEXTURA_DESERTO_ANCESTRAL: Texture2D = preload("res://assets/biomas/terreno_deserto_ancestral.svg")
const CASA_AURELIA_01: Texture2D = preload("res://assets/biomas/casa_aurelia_01.svg")
const CASA_AURELIA_02: Texture2D = preload("res://assets/biomas/casa_aurelia_02.svg")
const TORRE_AURELIA: Texture2D = preload("res://assets/biomas/torre_aurelia.svg")
const CASTELO_AURELIA: Texture2D = preload("res://assets/biomas/castelo_aurelia.svg")
const LAMPIAO_AURELIA: Texture2D = preload("res://assets/biomas/lampiao_aurelia.svg")
const BARRACA_MERCADO_AURELIA: Texture2D = preload("res://assets/biomas/barraca_mercado_aurelia.svg")
const MURALHA_AURELIA: Texture2D = preload("res://assets/biomas/muralha_aurelia.svg")
const PORTAO_AURELIA: Texture2D = preload("res://assets/biomas/portao_aurelia.svg")
const SAMAMBAIA_ARCANA: Texture2D = preload("res://assets/biomas/samambaia_arcana.svg")
const PEDRA_ARCANA: Texture2D = preload("res://assets/biomas/pedra_arcana.svg")
const FLORES_LUNARES: Texture2D = preload("res://assets/biomas/flores_lunares.svg")
const TRONCO_CAIDO_ARCANO: Texture2D = preload("res://assets/biomas/tronco_caido_arcano.svg")
const FUNGOS_ARCANOS: Texture2D = preload("res://assets/biomas/fungos_arcanos.svg")
const ARVORE_SALGUEIRO_ARCANO: Texture2D = preload("res://assets/biomas/arvore_salgueiro_arcano.svg")
const ARVORE_CONIFERA_ARCANA: Texture2D = preload("res://assets/biomas/arvore_conifera_arcana.svg")
const ARVORE_ANCESTRAL_ARCANA: Texture2D = preload("res://assets/biomas/arvore_ancestral_arcana.svg")
const MONOLITO_GELIDO: Texture2D = preload("res://assets/biomas/monolito_gelido.svg")
const RUINA_ANCESTRAL: Texture2D = preload("res://assets/biomas/ruina_ancestral.svg")
const CRISTAL_UMBRAL: Texture2D = preload("res://assets/biomas/cristal_umbral.svg")

func _obter_textura_arvore_arcana(indice: int) -> Texture2D:
	match posmod(indice, 7):
		0, 1:
			return ARVORE_ARCANA_01
		2, 3:
			return ARVORE_ARCANA_02
		4:
			return ARVORE_SALGUEIRO_ARCANO
		5:
			return ARVORE_CONIFERA_ARCANA
		_:
			return ARVORE_ANCESTRAL_ARCANA


@export var companheiro_desbloqueado: bool = false

var mapa_bioma_tiled: Node2D
var jogador: CharacterBody2D
var apresentacao_mundo_25d: CanvasLayer
var camada_erro_mundo_25d: CanvasLayer
var companheiro: CharacterBody2D
var painel_companheiro_hud: Label
var _ultimo_resumo_companheiro := ""
var aviso_guardiao: Label
var painel_evento_celeste: PanelContainer
var titulo_evento_celeste: Label
var mensagem_evento_celeste: Label
var raridade_evento_celeste: Label
var temporizador_evento_celeste: Timer
var ceu_mundo
var iluminacao_ambiente_mundo
var texto_evento_mundo: Label
var painel_indicador_lunar: PanelContainer
var texto_indicador_lunar: Label
var animacao_evento_celeste: Tween
var jogadores_remotos: Dictionary = {}
var vidas_visuais_remotas: Dictionary = {}
var _malhas_geograficas: Dictionary = {}
var interface_interacao_jogador: CanvasLayer
var criaturas_persistentes: Dictionary = {}
var mimicos_mapa: Dictionary = {}
var botao_domesticar: Button
var texto_domesticacao: Label
var painel_domesticacao: PanelContainer
var aguardando_domesticacao := false
var painel_serpente: PanelContainer
var texto_estado_serpente: Label
var texto_vida_serpente: Label
var texto_participantes_serpente: RichTextLabel
var texto_ataque_serpente: Label
var botao_entrar_serpente: Button
var botao_ataque_serpente: Button
var botao_magia_serpente: Button
var botao_defender_serpente: Button
var botao_esquivar_serpente: Button
var botao_filhote_serpente: Button
var estado_serpente_publico: Dictionary = {}
var painel_descanso_clareira: PanelContainer
var texto_descanso_clareira: Label
var botao_descansar_clareira: Button
var aguardando_descanso_clareira := false
var janela_biblioteca_aurelia: Window
var campo_pesquisa_biblioteca: LineEdit
var texto_resultado_biblioteca: RichTextLabel
var dialogo_estalagem_aurelia: ConfirmationDialog
var descanso_estalagem_pendente := false
var painel_placa_clareira: PanelContainer
var texto_placa_clareira: Label
var botao_placa_clareira: Button
var placa_clareira_aberta := false
var estava_perto_placa_clareira := false
var painel_abrigos_clareira: PanelContainer
var texto_abrigos_clareira: Label
var botao_abrigos_clareira: Button
var abrigo_clareira_atual := -1
var abrigo_clareira_expandido := false
var estava_perto_abrigos_clareira := false
var viajante_clareira: Node2D
var painel_viajante_clareira: PanelContainer
var texto_viajante_clareira: Label
var botao_viajante_clareira: Button
var viajante_em_conversa := false
var etapa_conversa_viajante := 0
var estava_perto_viajante_clareira := false
var botao_missoes_viajante: Button
var lista_missoes_viajante: VBoxContainer
var npc_missoes_atual := "iren_viajante"
var aguardando_missoes_viajante := false
var mercador_aurelia: Node2D
var guarda_aurelia: Node2D
var painel_guarda_aurelia: PanelContainer
var texto_guarda_aurelia: Label
var botao_guarda_aurelia: Button
var etapa_conversa_guarda := 0
var estava_perto_guarda_aurelia := false
var painel_loja_aurelia: PanelContainer
var texto_estado_loja_aurelia: Label
var lista_itens_loja_aurelia: VBoxContainer
var botao_alternar_modo_loja_aurelia: Button
var botoes_acao_loja_aurelia: Array[Button] = []
var modo_venda_loja_aurelia := false
var aguardando_transacao_loja_aurelia := false
var servico_loja_aberto := false
var estava_perto_loja_aurelia := false
var painel_clinica: PanelContainer
var texto_estado_clinica: Label
var botao_tratamento_clinica: Button
var tratamento_clinica_pendente := false
var painel_coleta_recursos: PanelContainer
var texto_coleta_recursos: Label
var botao_coletar_recurso: Button
var recurso_proximo_id := ""
var aguardando_coleta_recurso := false
var _transicao_para_ally_em_andamento := false
var botao_entrada_estabelecimento: Button
var estabelecimento_proximo_id := ""
var estabelecimento_atual_id := ""
var apresentacao_interior: CanvasLayer
var snapshot_interior_pendente: Array = []
var aguardando_transicao_estabelecimento := false

var tempo_animacao_agua := 0.0
var acumulador_redesenho_agua := 0.0

func _process(delta: float) -> void:
	_atualizar_profundidade_atores()
	tempo_animacao_agua = fposmod(tempo_animacao_agua + delta, 120.0)
	acumulador_redesenho_agua += delta
	if acumulador_redesenho_agua >= 0.083:
		acumulador_redesenho_agua = 0.0
		queue_redraw()
	_atualizar_proximidade_oficina()
	_atualizar_aviso_guardiao()
	_atualizar_interface_serpente()
	_atualizar_interface_descanso_clareira()
	_atualizar_interface_domesticacao()
	_atualizar_interface_placa_clareira()
	_atualizar_interface_abrigos_clareira()
	_atualizar_interface_viajante_clareira()
	_atualizar_interface_guarda_aurelia()
	_atualizar_interface_loja_aurelia()
	_atualizar_interface_clinica()
	_atualizar_interface_coleta_recursos()
	_atualizar_interacao_estabelecimentos()
	var ataque: Dictionary = estado_serpente_publico.get("ataquePreparando", {})
	var sopro_preparando := str(ataque.get("id", "")) == "sopro_primordial"
	var instante_devastacao := int(estado_serpente_publico.get("ultimaDevastacaoUnix", 0))
	var animando_impacto := instante_devastacao > 0 and int(Time.get_unix_time_from_system()) - instante_devastacao < 5
	var zona_recuperando := _zona_devastada_ativa()
	var marcas_ativas: Array = estado_serpente_publico.get("marcasDestruicao", [])
	var tem_marca_ativa := false
	for marca in marcas_ativas:
		if marca is Dictionary and int(marca.get("expiraUnix", 0)) > int(Time.get_unix_time_from_system()):
			tem_marca_ativa = true
			break
	if sopro_preparando or animando_impacto or zona_recuperando or tem_marca_ativa:
		queue_redraw()

func _ready() -> void:
	print("MUNDO_DIAG 01: inicio de _ready")
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	# Vegetação posicionada em mapa Tiled desenhado à mão; não usa dispersão aleatória.
	mapa_bioma_tiled = MAPA_TILED_SCRIPT.new() as Node2D
	mapa_bioma_tiled.name = "VegetacaoMapaTiled"
	add_child(mapa_bioma_tiled)
	print("MUNDO_DIAG 02: vegetacao Tiled adicionada")
	interface_interacao_jogador = INTERFACE_INTERACAO_JOGADOR.new()
	add_child(interface_interacao_jogador)
	jogador = PLAYER_SCENE.instantiate() as CharacterBody2D
	jogador.position = Vector2(1190, 1400)
	var snapshot: Dictionary = RedeMultiplayer.perfil_personagem_atual
	if not snapshot.is_empty():
		var perfil = PerfilPersonagem.new()
		if perfil.carregar_snapshot(snapshot, RedeMultiplayer.uid_autenticado):
			jogador.position = perfil.posicao_mundo
	add_child(jogador)
	print("MUNDO_DIAG 03: jogador e avatar adicionados")
	estabelecimento_atual_id = str(snapshot.get("estabelecimentoAtual", ""))
	if SISTEMA_ESTABELECIMENTOS_AURELIA.ESTABELECIMENTOS.has(estabelecimento_atual_id):
		jogador.position = Vector2(float(snapshot.get("posicaoInteriorX", 120.0)), float(snapshot.get("posicaoInteriorY", 160.0)))
		jogador.definir_modo_interior(true)
	else:
		estabelecimento_atual_id = ""
	apresentacao_mundo_25d = get_node_or_null("ApresentacaoMundo25D") as CanvasLayer
	if is_instance_valid(apresentacao_mundo_25d) and apresentacao_mundo_25d.has_method("conectar_ator_jogador_2d"):
		if not bool(apresentacao_mundo_25d.call("conectar_ator_jogador_2d", jogador)):
			push_warning("A apresentação 2.5D não conectou o personagem local; o mundo 2D continua como apresentação ativa.")
	_adicionar_serpente_do_mundo()
	print("MUNDO_DIAG 04: serpente do mundo adicionada")

	var camera := jogador.get_node("Camera2D") as Camera2D
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(TAMANHO_MUNDO.x)
	camera.limit_bottom = int(TAMANHO_MUNDO.y)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 7.0

	_configurar_companheiro_ativo(snapshot)
	_criar_hud_companheiro()
	_atualizar_hud_companheiro(snapshot)
	print("MUNDO_DIAG 05: HUD de companheiro configurado")

	RedeMultiplayer.jogador_entrou_com_perfil_visual.connect(_adicionar_jogador_remoto)
	RedeMultiplayer.perfil_personagem_recebido.connect(_ao_receber_perfil_companheiro)
	RedeMultiplayer.jogador_atualizou_perfil_visual.connect(_atualizar_perfil_visual_remoto)
	RedeMultiplayer.jogador_atualizou_posicao.connect(_atualizar_posicao_jogador_remoto)
	RedeMultiplayer.jogador_saiu_do_mundo.connect(_remover_jogador_remoto)
	RedeMultiplayer.estado_inicial_recebido.connect(_carregar_jogadores_remotos)
	RedeMultiplayer.criaturas_persistentes_recebidas.connect(_carregar_criaturas_persistentes)
	RedeMultiplayer.mimicos_recebidos.connect(_carregar_mimicos)
	RedeMultiplayer.posicoes_criaturas_atualizadas.connect(_atualizar_posicoes_criaturas)
	RedeMultiplayer.anuncio_celeste_recebido.connect(_mostrar_anuncio_evento_celeste)
	RedeMultiplayer.estado_serpente_mundo_atualizado.connect(_receber_estado_serpente)
	RedeMultiplayer.aventura_sala_atualizada.connect(_ao_receber_aventura_sala)
	if not RedeMultiplayer.resultado_transicao_estabelecimento.is_connected(_ao_resultado_transicao_estabelecimento):
		RedeMultiplayer.resultado_transicao_estabelecimento.connect(_ao_resultado_transicao_estabelecimento)
	if not RedeMultiplayer.interior_estabelecimento_atualizado.is_connected(_ao_snapshot_interior_estabelecimento):
		RedeMultiplayer.interior_estabelecimento_atualizado.connect(_ao_snapshot_interior_estabelecimento)
	_receber_estado_serpente(RedeMultiplayer.obter_estado_serpente_mundo_publico())
	RedeMultiplayer.grupos_selvagens_recebidos.connect(_carregar_individuos_grupos)
	RedeMultiplayer.posicoes_grupos_selvagens_atualizadas.connect(_atualizar_posicoes_grupos)
	RedeMultiplayer.ataque_autonomo_criatura_recebido.connect(_ao_receber_ataque_autonomo_criatura)
	# A resposta inicial pode chegar antes desta cena conectar os sinais.
	# Reaplica os últimos snapshots em cache para não entrar num mundo sem fauna.
	_carregar_criaturas_persistentes(RedeMultiplayer.obter_criaturas_persistentes_publicas())
	_carregar_individuos_grupos(RedeMultiplayer.obter_grupos_selvagens_publicos())
	_carregar_mimicos(RedeMultiplayer.obter_mimicos_publicos())
	print("MUNDO_DIAG 06: snapshots de criaturas carregados")

	_adicionar_joystick()
	if RedeMultiplayer.esta_em_sala_cooperativa():
		_adicionar_botao_ally()
	_adicionar_interface_combate()
	_adicionar_interface_recompensas()
	_adicionar_interface_domesticacao()
	_adicionar_interface_serpente()
	print("MUNDO_DIAG 07: interfaces de combate, recompensa, domesticacao e serpente adicionadas")
	var interface_equipamentos = INTERFACE_EQUIPAMENTOS.new()
	interface_equipamentos.name = "InterfaceInventarioEquipamentos"
	add_child(interface_equipamentos)
	_criar_aviso_guardiao()
	_criar_interface_evento_celeste()
	_criar_interface_mapa_mundo()
	_criar_ceu_mundo()
	_criar_interface_descanso_clareira()
	RedeMultiplayer.resultado_descanso_clareira.connect(_ao_resultado_descanso_clareira)
	RedeMultiplayer.resultado_missoes_npc.connect(_ao_receber_dados_missoes_npc)
	_criar_interface_placa_clareira()
	_criar_interface_abrigos_clareira()
	_criar_viajante_clareira()
	_criar_interface_viajante_clareira()
	_criar_guarda_aurelia()
	_criar_interface_guarda_aurelia()
	_criar_mercador_aurelia()
	_criar_interface_loja_aurelia()
	_criar_interface_clinica()
	_criar_interface_coleta_recursos()
	_criar_interface_portas_estabelecimentos()
	print("MUNDO_DIAG 08: interfaces de mundo e estabelecimentos adicionadas")
	if not estabelecimento_atual_id.is_empty():
		_abrir_apresentacao_interior(estabelecimento_atual_id)
	RedeMultiplayer.resultado_coleta_recurso.connect(_ao_resultado_coleta_recurso)
	RedeMultiplayer.resultado_compra_loja.connect(_ao_resultado_compra_loja)
	RedeMultiplayer.resultado_venda_loja.connect(_ao_resultado_venda_loja)
	RedeMultiplayer.resultado_tratamento_clinica.connect(_ao_resultado_tratamento_clinica)
	queue_redraw()
	# O mundo externo passa a priorizar a apresentação 2.5D regional.
	# Interiores mantêm sua própria cena; a simulação/rede continua no ator 2D autoritativo.
	if estabelecimento_atual_id.is_empty():
		if definir_apresentacao_25d_ativa(true, true):
			print("MUNDO_DIAG 10: apresentação regional 2.5D ativada")
		else:
			push_warning("MUNDO_DIAG: mundo 2.5D bloqueado até a inicialização; exibindo tela de retentativa, sem revelar o mundo antigo.")
	queue_redraw()
	print("MUNDO_DIAG 09: _ready concluido")


## Ativação explícita e segura da apresentação 2.5D.
## O mundo 2D permanece como autoridade; falhas mantêm a apresentação atual.
func definir_apresentacao_25d_ativa(ativa: bool, usar_mapa_regional: bool = false) -> bool:
	if not is_instance_valid(apresentacao_mundo_25d):
		if ativa:
			_mostrar_erro_mundo_25d()
		return false
	if ativa:
		# Não cobrir interiores: eles possuem apresentação e coordenadas próprias.
		if not estabelecimento_atual_id.is_empty():
			return false
		if not apresentacao_mundo_25d.has_method("definir_apresentacao_ativa"):
			_mostrar_erro_mundo_25d()
			return false
		apresentacao_mundo_25d.call("definir_apresentacao_ativa", true)
		if not apresentacao_mundo_25d.visible:
			_mostrar_erro_mundo_25d()
			return false
		if usar_mapa_regional:
			if not apresentacao_mundo_25d.has_method("definir_mapa_regional_25d"):
				apresentacao_mundo_25d.call("definir_apresentacao_ativa", false)
				_mostrar_erro_mundo_25d()
				return false
			if not bool(apresentacao_mundo_25d.call("definir_mapa_regional_25d", true)):
				# Uma falha regional bloqueia a entrada; o cenário 2D antigo
				# nunca é revelado como fallback visual.
				apresentacao_mundo_25d.call("definir_mapa_regional_25d", false)
				apresentacao_mundo_25d.call("definir_apresentacao_ativa", false)
				_mostrar_erro_mundo_25d()
				return false
		_ocultar_erro_mundo_25d()
		return true
	# Desliga primeiro o terreno regional e suspende o SubViewport.
	if apresentacao_mundo_25d.has_method("definir_mapa_regional_25d"):
		apresentacao_mundo_25d.call("definir_mapa_regional_25d", false)
	if apresentacao_mundo_25d.has_method("definir_apresentacao_ativa"):
		apresentacao_mundo_25d.call("definir_apresentacao_ativa", false)
	return true


func _mostrar_erro_mundo_25d() -> void:
	if is_instance_valid(camada_erro_mundo_25d):
		return
	var camada := CanvasLayer.new()
	camada.name = "ErroInicializacaoMundo25D"
	camada.layer = 100
	var fundo := ColorRect.new()
	fundo.name = "FundoOpaco"
	fundo.color = Color("#101914")
	fundo.mouse_filter = Control.MOUSE_FILTER_STOP
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	camada.add_child(fundo)
	var centralizador := CenterContainer.new()
	centralizador.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.add_child(centralizador)
	var coluna := VBoxContainer.new()
	coluna.custom_minimum_size = Vector2(280.0, 0.0)
	coluna.add_theme_constant_override("separation", 16)
	coluna.alignment = BoxContainer.ALIGNMENT_CENTER
	centralizador.add_child(coluna)
	var titulo := Label.new()
	titulo.text = "Mundo temporariamente indisponível"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	titulo.add_theme_font_size_override("font_size", 21)
	titulo.add_theme_color_override("font_color", Color("#f0dfb8"))
	coluna.add_child(titulo)
	var mensagem := Label.new()
	mensagem.text = "Não foi possível iniciar a região 2.5D. O mundo antigo não será exibido como alternativa."
	mensagem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mensagem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mensagem.add_theme_font_size_override("font_size", 14)
	mensagem.add_theme_color_override("font_color", Color("#d1d8cf"))
	coluna.add_child(mensagem)
	var tentar_novamente := Button.new()
	tentar_novamente.text = "Tentar novamente"
	tentar_novamente.custom_minimum_size = Vector2(0.0, 46.0)
	tentar_novamente.pressed.connect(_tentar_ativar_mundo_25d)
	coluna.add_child(tentar_novamente)
	add_child(camada)
	camada_erro_mundo_25d = camada


func _ocultar_erro_mundo_25d() -> void:
	if is_instance_valid(camada_erro_mundo_25d):
		camada_erro_mundo_25d.queue_free()
	camada_erro_mundo_25d = null


func _tentar_ativar_mundo_25d() -> void:
	definir_apresentacao_25d_ativa(true, true)


func _desenhar_recursos_coletaveis() -> void:
	for no in SISTEMA_COLETA_RECURSOS.listar_nos():
		var posicao := Vector2(float(no["x"]), float(no["y"]) - 400.0)
		var textura: Texture2D
		match str(no.get("tipo", "")):
			"madeira":
				textura = RECURSO_ARVORE_COLETA
			"erva":
				textura = RECURSO_ERVA_COLETA
			_:
				textura = RECURSO_FUNGO_COLETA
		var escala := clampf(float(no.get("escalaVisual", 1.0)), 0.8, 1.2)
		var tamanho := Vector2(50.0, 50.0) * escala
		var deslocamento_vertical := -42.0 * escala
		var variacao := int(no.get("variacaoVisual", 1))
		var tom := Color(0.96 + float(variacao) * 0.02, 0.97 + float(variacao % 2) * 0.015, 0.95 + float((variacao + 1) % 2) * 0.02, 1.0)
		draw_texture_rect(textura, Rect2(posicao + Vector2(-tamanho.x * 0.5, deslocamento_vertical), tamanho), false, tom)



func _criar_guarda_aurelia() -> void:
	guarda_aurelia = Node2D.new()
	guarda_aurelia.name = "GuardaAurelia"
	guarda_aurelia.position = SISTEMA_GUARDA_AURELIA.POSICAO_GUARDA
	guarda_aurelia.z_index = roundi(guarda_aurelia.position.y / 8.0) + 1

	var avatar := preload("res://scripts/avatar_personagem.gd").new() as Node2D
	avatar.name = "AvatarGuarda"
	avatar.configurar({
		"racaId":"humano",
		"sexo":"masculino",
		"aparenciaId":"masc_elmo_leve",
		"anatomiaRacial":{"altura":1.0,"porte":"robusto","orelhas":"humanas"},
		"equipamentos":{
			"torso":"peitoral_placas",
			"cabeca":"elmo_placas",
			"pernas":"grevas_aco",
			"maos":"manoplas_placas",
			"pes":"botas_placas",
			"mao_principal":"espada_madeira",
			"mao_secundaria":"escudo_madeira"
		}
	})
	guarda_aurelia.add_child(avatar)

	var nome := Label.new()
	nome.name = "NomeGuarda"
	nome.text = "Guarda • Aurélia"
	nome.position = Vector2(-42.0, -43.0)
	nome.add_theme_font_size_override("font_size", 9)
	nome.add_theme_color_override("font_color", Color("#f4dfb2"))
	nome.add_theme_color_override("font_shadow_color", Color("#241d18"))
	nome.add_theme_constant_override("shadow_offset_x", 1)
	nome.add_theme_constant_override("shadow_offset_y", 1)
	guarda_aurelia.add_child(nome)
	add_child(guarda_aurelia)


func _criar_interface_guarda_aurelia() -> void:
	var camada := CanvasLayer.new()
	camada.name = "InterfaceGuardaAurelia"
	camada.layer = 21
	add_child(camada)

	painel_guarda_aurelia = PanelContainer.new()
	painel_guarda_aurelia.name = "PainelGuarda"
	painel_guarda_aurelia.anchor_left = 0.5
	painel_guarda_aurelia.anchor_right = 0.5
	painel_guarda_aurelia.anchor_top = 1.0
	painel_guarda_aurelia.anchor_bottom = 1.0
	painel_guarda_aurelia.offset_left = -128.0
	painel_guarda_aurelia.offset_right = 128.0
	painel_guarda_aurelia.offset_top = -148.0
	painel_guarda_aurelia.offset_bottom = -76.0
	painel_guarda_aurelia.visible = false

	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("#18231f", 0.96)
	estilo.border_color = Color("#b99a5b", 0.9)
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(9)
	estilo.content_margin_left = 6
	estilo.content_margin_right = 6
	estilo.content_margin_top = 4
	estilo.content_margin_bottom = 4
	painel_guarda_aurelia.add_theme_stylebox_override("panel", estilo)
	camada.add_child(painel_guarda_aurelia)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 3)
	painel_guarda_aurelia.add_child(coluna)

	texto_guarda_aurelia = Label.new()
	texto_guarda_aurelia.text = "O guarda vigia o portão. Converse para receber orientações."
	texto_guarda_aurelia.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto_guarda_aurelia.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto_guarda_aurelia.add_theme_font_size_override("font_size", 9)
	coluna.add_child(texto_guarda_aurelia)

	botao_guarda_aurelia = Button.new()
	botao_guarda_aurelia.text = "Falar"
	botao_guarda_aurelia.custom_minimum_size = Vector2(0.0, 26.0)
	botao_guarda_aurelia.add_theme_font_size_override("font_size", 9)
	botao_guarda_aurelia.pressed.connect(_conversar_com_guarda_aurelia)
	coluna.add_child(botao_guarda_aurelia)


func _atualizar_interface_guarda_aurelia() -> void:
	if not is_instance_valid(painel_guarda_aurelia) or not is_instance_valid(jogador) or not is_instance_valid(guarda_aurelia):
		return
	var perto := jogador.global_position.distance_to(guarda_aurelia.global_position) <= SISTEMA_GUARDA_AURELIA.DISTANCIA_INTERACAO
	if not perto and estava_perto_guarda_aurelia:
		etapa_conversa_guarda = 0
		texto_guarda_aurelia.text = "O guarda vigia o portão. Converse para receber orientações."
		botao_guarda_aurelia.text = "Falar"
	estava_perto_guarda_aurelia = perto
	painel_guarda_aurelia.visible = perto


func _conversar_com_guarda_aurelia() -> void:
	var fala := SISTEMA_GUARDA_AURELIA.obter_fala(etapa_conversa_guarda)
	texto_guarda_aurelia.text = str(fala.get("texto", ""))
	if bool(fala.get("continuar", false)):
		etapa_conversa_guarda += 1
		botao_guarda_aurelia.text = str(fala.get("botao", "Continuar"))
	else:
		etapa_conversa_guarda = 0
		botao_guarda_aurelia.text = "Falar"

func _criar_mercador_aurelia() -> void:
	mercador_aurelia = Node2D.new()
	mercador_aurelia.name = "MercadorAurelia"
	mercador_aurelia.position = SISTEMA_LOJA_AURELIA.POSICAO_MERCADOR
	mercador_aurelia.visible = false # Os comerciantes agora existem apenas dentro dos estabelecimentos.
	mercador_aurelia.z_index = roundi(mercador_aurelia.position.y / 8.0) + 1

	var avatar := preload("res://scripts/avatar_personagem.gd").new() as Node2D
	avatar.name = "AvatarMercador"
	avatar.configurar({
		"racaId":"humano",
		"sexo":"masculino",
		"aparenciaId":"masc_cabelo_curto",
		"anatomiaRacial":{"altura":1.0,"porte":"medio","orelhas":"humanas"},
		"equipamentos":{
			"torso":"peitoral_couro",
			"pernas":"calcas_couro",
			"pes":"botas_caminhante",
			"costas":"manto_arcano"
		}
	})
	mercador_aurelia.add_child(avatar)

	var nome := Label.new()
	nome.name = "NomeMercador"
	nome.text = "Mercador • Aurélia"
	nome.position = Vector2(-43.0, -43.0)
	nome.add_theme_font_size_override("font_size", 9)
	nome.add_theme_color_override("font_color", Color("#f4dfb2"))
	nome.add_theme_color_override("font_shadow_color", Color("#241d18"))
	nome.add_theme_constant_override("shadow_offset_x", 1)
	nome.add_theme_constant_override("shadow_offset_y", 1)
	mercador_aurelia.add_child(nome)
	add_child(mercador_aurelia)


func _criar_interface_loja_aurelia() -> void:
	var camada := CanvasLayer.new()
	camada.name = "InterfaceLojaAurelia"
	camada.layer = 22
	add_child(camada)

	painel_loja_aurelia = PanelContainer.new()
	painel_loja_aurelia.name = "PainelMercador"
	painel_loja_aurelia.anchor_left = 0.0
	painel_loja_aurelia.anchor_right = 0.0
	painel_loja_aurelia.anchor_top = 0.0
	painel_loja_aurelia.anchor_bottom = 0.0
	painel_loja_aurelia.offset_left = 14.0
	painel_loja_aurelia.offset_right = 214.0
	painel_loja_aurelia.offset_top = 72.0
	painel_loja_aurelia.offset_bottom = 222.0
	painel_loja_aurelia.visible = false

	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("#18231f", 0.97)
	estilo.border_color = Color("#b99a5b", 0.94)
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(10)
	estilo.content_margin_left = 3
	estilo.content_margin_right = 3
	estilo.content_margin_top = 3
	estilo.content_margin_bottom = 3
	painel_loja_aurelia.add_theme_stylebox_override("panel", estilo)
	camada.add_child(painel_loja_aurelia)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 1)
	painel_loja_aurelia.add_child(coluna)

	var titulo := Label.new()
	titulo.text = "MERCADO DE AURÉLIA"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 9)
	titulo.add_theme_color_override("font_color", Color("#e6c47e"))
	coluna.add_child(titulo)

	botao_alternar_modo_loja_aurelia = Button.new()
	botao_alternar_modo_loja_aurelia.name = "AlternarModoLoja"
	botao_alternar_modo_loja_aurelia.text = "Vender materiais"
	botao_alternar_modo_loja_aurelia.custom_minimum_size = Vector2(0.0, 18.0)
	botao_alternar_modo_loja_aurelia.add_theme_font_size_override("font_size", 7)
	botao_alternar_modo_loja_aurelia.pressed.connect(_alternar_modo_loja_aurelia)
	coluna.add_child(botao_alternar_modo_loja_aurelia)

	var rolagem := ScrollContainer.new()
	rolagem.name = "RolagemItensLoja"
	rolagem.custom_minimum_size = Vector2(0.0, 88.0)
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	coluna.add_child(rolagem)

	lista_itens_loja_aurelia = VBoxContainer.new()
	lista_itens_loja_aurelia.name = "ListaItensLoja"
	lista_itens_loja_aurelia.add_theme_constant_override("separation", 1)
	lista_itens_loja_aurelia.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.add_child(lista_itens_loja_aurelia)

	texto_estado_loja_aurelia = Label.new()
	texto_estado_loja_aurelia.text = "Aproxime-se para negociar."
	texto_estado_loja_aurelia.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto_estado_loja_aurelia.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto_estado_loja_aurelia.add_theme_font_size_override("font_size", 7)
	coluna.add_child(texto_estado_loja_aurelia)
	_reconstruir_lista_loja_aurelia()


func _alternar_modo_loja_aurelia() -> void:
	if aguardando_transacao_loja_aurelia:
		return
	modo_venda_loja_aurelia = not modo_venda_loja_aurelia
	botao_alternar_modo_loja_aurelia.text = "Comprar itens" if modo_venda_loja_aurelia else "Vender materiais"
	texto_estado_loja_aurelia.text = "Venda apenas materiais coletados." if modo_venda_loja_aurelia else "Produtos e preços em bronzes."
	_reconstruir_lista_loja_aurelia()


func _reconstruir_lista_loja_aurelia() -> void:
	if not is_instance_valid(lista_itens_loja_aurelia):
		return
	for filho in lista_itens_loja_aurelia.get_children():
		lista_itens_loja_aurelia.remove_child(filho)
		filho.queue_free()
	botoes_acao_loja_aurelia.clear()

	if modo_venda_loja_aurelia:
		var perfil: Dictionary = RedeMultiplayer.perfil_personagem_atual
		var itens_venda := SISTEMA_LOJA_AURELIA.listar_itens_venda(perfil.get("inventario", []))
		if itens_venda.is_empty():
			var vazio := Label.new()
			vazio.text = "Nenhum material coletado para vender."
			vazio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vazio.add_theme_font_size_override("font_size", 7)
			lista_itens_loja_aurelia.add_child(vazio)
			return
		for item in itens_venda:
			var linha := HBoxContainer.new()
			linha.add_theme_constant_override("separation", 2)
			var nome_item := Label.new()
			nome_item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nome_item.add_theme_font_size_override("font_size", 7)
			nome_item.text = "%s ×%d • %d b/un" % [
				str(item.get("nome", "Material")),
				int(item.get("quantidade", 0)),
				int(item.get("precoUnitarioBronze", 0))
			]
			linha.add_child(nome_item)
			var vender := Button.new()
			vender.text = "Vender 1"
			vender.custom_minimum_size = Vector2(54.0, 20.0)
			vender.add_theme_font_size_override("font_size", 7)
			vender.pressed.connect(_solicitar_venda_loja_aurelia.bind(str(item.get("itemId", "")), 1))
			linha.add_child(vender)
			botoes_acao_loja_aurelia.append(vender)
			lista_itens_loja_aurelia.add_child(linha)
		return

	for produto in SISTEMA_LOJA_AURELIA.listar_produtos():
		if not (produto is Dictionary):
			continue
		var categoria := str(produto.get("categoria", ""))
		var categoria_permitida := "arma" if estabelecimento_atual_id == "aurelia_mercado_armas" else ("equipamento" if estabelecimento_atual_id == "aurelia_mercado_armaduras" else "consumivel")
		if categoria != categoria_permitida:
			continue
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 2)
		var nome_produto := Label.new()
		nome_produto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nome_produto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nome_produto.add_theme_font_size_override("font_size", 7)
		nome_produto.text = "%s • %d b" % [
			str(produto.get("nome", "Produto")),
			int(produto.get("precoBronze", 0))
		]
		linha.add_child(nome_produto)
		var comprar := Button.new()
		comprar.text = "Comprar"
		comprar.custom_minimum_size = Vector2(54.0, 20.0)
		comprar.add_theme_font_size_override("font_size", 7)
		comprar.pressed.connect(_solicitar_compra_loja_aurelia.bind(str(produto.get("itemId", ""))))
		linha.add_child(comprar)
		botoes_acao_loja_aurelia.append(comprar)
		lista_itens_loja_aurelia.add_child(linha)


func _atualizar_interface_loja_aurelia() -> void:
	if not is_instance_valid(painel_loja_aurelia) or not is_instance_valid(jogador) or not is_instance_valid(mercador_aurelia):
		return
	var estabelecimento_comercio := estabelecimento_atual_id in ["aurelia_mercado_armas", "aurelia_mercado_armaduras", "aurelia_alquimia"]
	var perto := estabelecimento_comercio and jogador.global_position.distance_to(Vector2(120.0, 78.0)) <= 58.0
	if not perto:
		servico_loja_aberto = false
		if estava_perto_loja_aurelia and is_instance_valid(texto_estado_loja_aurelia):
			texto_estado_loja_aurelia.text = "Aproxime-se do comerciante."
	estava_perto_loja_aurelia = perto
	painel_loja_aurelia.visible = perto and servico_loja_aberto


func _preparar_botoes_loja_aurelia() -> void:
	for botao in botoes_acao_loja_aurelia:
		if is_instance_valid(botao):
			botao.disabled = aguardando_transacao_loja_aurelia
	if is_instance_valid(botao_alternar_modo_loja_aurelia):
		botao_alternar_modo_loja_aurelia.disabled = aguardando_transacao_loja_aurelia


func _solicitar_compra_loja_aurelia(item_id: String) -> void:
	if aguardando_transacao_loja_aurelia or not is_instance_valid(jogador) or not is_instance_valid(mercador_aurelia):
		return
	if estabelecimento_atual_id not in ["aurelia_mercado_armas", "aurelia_mercado_armaduras", "aurelia_alquimia"] or jogador.global_position.distance_to(Vector2(120.0, 78.0)) > 58.0 or item_id.is_empty():
		return
	aguardando_transacao_loja_aurelia = true
	texto_estado_loja_aurelia.text = "Confirmando compra com o mercador..."
	_preparar_botoes_loja_aurelia()
	RedeMultiplayer.solicitar_compra_loja(item_id, 1)


func _solicitar_venda_loja_aurelia(item_id: String, quantidade: int) -> void:
	if aguardando_transacao_loja_aurelia or not is_instance_valid(jogador) or not is_instance_valid(mercador_aurelia):
		return
	if estabelecimento_atual_id not in ["aurelia_mercado_armas", "aurelia_mercado_armaduras"] or jogador.global_position.distance_to(Vector2(120.0, 78.0)) > 58.0 or item_id.is_empty():
		return
	aguardando_transacao_loja_aurelia = true
	texto_estado_loja_aurelia.text = "Confirmando venda com o mercador..."
	_preparar_botoes_loja_aurelia()
	RedeMultiplayer.solicitar_venda_loja(item_id, quantidade)


func _ao_resultado_compra_loja(sucesso: bool, mensagem: String) -> void:
	aguardando_transacao_loja_aurelia = false
	if is_instance_valid(texto_estado_loja_aurelia):
		texto_estado_loja_aurelia.text = mensagem
	_reconstruir_lista_loja_aurelia()
	_preparar_botoes_loja_aurelia()


func _ao_resultado_venda_loja(sucesso: bool, mensagem: String) -> void:
	aguardando_transacao_loja_aurelia = false
	if is_instance_valid(texto_estado_loja_aurelia):
		texto_estado_loja_aurelia.text = mensagem
	_reconstruir_lista_loja_aurelia()
	_preparar_botoes_loja_aurelia()


func _criar_interface_clinica() -> void:
	var camada := get_node_or_null("InterfaceLojaAurelia") as CanvasLayer
	if not is_instance_valid(camada):
		return
	painel_clinica = PanelContainer.new()
	painel_clinica.name = "PainelClinicaMaelis"
	painel_clinica.position = Vector2(14.0, 72.0)
	painel_clinica.custom_minimum_size = Vector2(200.0, 82.0)
	painel_clinica.visible = false
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("#202a32", 0.97)
	estilo.border_color = Color("#8eb8bd", 0.94)
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(10)
	estilo.content_margin_left = 5
	estilo.content_margin_right = 5
	estilo.content_margin_top = 4
	estilo.content_margin_bottom = 4
	painel_clinica.add_theme_stylebox_override("panel", estilo)
	camada.add_child(painel_clinica)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 3)
	painel_clinica.add_child(coluna)
	var titulo := Label.new()
	titulo.text = "CLÍNICA • MAELIS"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 9)
	titulo.add_theme_color_override("font_color", Color("#b9e1df"))
	coluna.add_child(titulo)
	texto_estado_clinica = Label.new()
	texto_estado_clinica.text = "Tratamento completo restaura vida e mana."
	texto_estado_clinica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto_estado_clinica.add_theme_font_size_override("font_size", 7)
	coluna.add_child(texto_estado_clinica)
	botao_tratamento_clinica = Button.new()
	botao_tratamento_clinica.text = "Tratar • 25 Bronzhar"
	botao_tratamento_clinica.custom_minimum_size = Vector2(0.0, 22.0)
	botao_tratamento_clinica.add_theme_font_size_override("font_size", 8)
	botao_tratamento_clinica.pressed.connect(_solicitar_tratamento_clinica)
	coluna.add_child(botao_tratamento_clinica)


func _atualizar_interface_clinica() -> void:
	if not is_instance_valid(painel_clinica) or not is_instance_valid(jogador):
		return
	var perto := estabelecimento_atual_id == "aurelia_clinica" and jogador.global_position.distance_to(Vector2(120.0, 78.0)) <= 58.0
	painel_clinica.visible = perto and painel_clinica.visible
	if not perto:
		tratamento_clinica_pendente = false
		if is_instance_valid(botao_tratamento_clinica):
			botao_tratamento_clinica.disabled = false


func _solicitar_tratamento_clinica() -> void:
	if tratamento_clinica_pendente or estabelecimento_atual_id != "aurelia_clinica" or not is_instance_valid(jogador):
		return
	if jogador.global_position.distance_to(Vector2(120.0, 78.0)) > 58.0:
		return
	tratamento_clinica_pendente = true
	botao_tratamento_clinica.disabled = true
	texto_estado_clinica.text = "Maelis está preparando o tratamento..."
	RedeMultiplayer.solicitar_tratamento_clinica()


func _ao_resultado_tratamento_clinica(sucesso: bool, mensagem: String) -> void:
	tratamento_clinica_pendente = false
	if is_instance_valid(texto_estado_clinica):
		texto_estado_clinica.text = mensagem
	if is_instance_valid(botao_tratamento_clinica):
		botao_tratamento_clinica.disabled = false


func _criar_interface_coleta_recursos() -> void:
	var interface := preload("res://scripts/interface_coleta_recursos.gd")
	var elementos: Dictionary = interface.criar(self, _solicitar_coleta_recurso)
	painel_coleta_recursos = elementos["painel"]
	texto_coleta_recursos = elementos["texto"]
	botao_coletar_recurso = elementos["botao"]

func _atualizar_interface_coleta_recursos() -> void:
	if not is_instance_valid(painel_coleta_recursos) or not is_instance_valid(jogador):
		return
	var melhor: Dictionary = SISTEMA_COLETA_RECURSOS.obter_mais_proximo(jogador.global_position, 130.0)
	if melhor.is_empty():
		recurso_proximo_id = ""
		painel_coleta_recursos.visible = false
		return
	recurso_proximo_id = str(melhor["id"])
	painel_coleta_recursos.visible = true
	var perfil: Dictionary = RedeMultiplayer.perfil_personagem_atual
	var historico: Dictionary = perfil.get("coletaRecursos", {})
	var ultima := int(historico.get(recurso_proximo_id, 0))
	var restante := int(melhor["respawnSegundos"]) - (int(Time.get_unix_time_from_system()) - ultima)
	if ultima > 0 and restante > 0:
		texto_coleta_recursos.text = "%s • recuperando (%s)" % [str(melhor["nome"]), _formatar_tempo_coleta(restante)]
		botao_coletar_recurso.text = "Aguardar"
		botao_coletar_recurso.disabled = true
	else:
		texto_coleta_recursos.text = "%s disponível" % str(melhor["nome"])
		botao_coletar_recurso.text = "Coletar"
		botao_coletar_recurso.disabled = aguardando_coleta_recurso or jogador.global_position.distance_to(Vector2(float(melhor["x"]), float(melhor["y"]))) > SISTEMA_COLETA_RECURSOS.DISTANCIA_COLETA

func _atualizar_profundidade_atores() -> void:
	# O pé do sprite define sua profundidade: árvores ficam atrás ou à frente conforme o Y.
	for ator in get_children():
		if ator is Node2D and ator != mapa_bioma_tiled:
			var ator_2d := ator as Node2D
			ator_2d.z_as_relative = false
			ator_2d.z_index = clampi(roundi(ator_2d.global_position.y / 8.0) + 1, -4096, 4096)


func _formatar_tempo_coleta(segundos: int) -> String:
	var minutos := ceili(float(maxi(0, segundos)) / 60.0)
	return "%d min" % minutos

func _solicitar_coleta_recurso() -> void:
	if aguardando_coleta_recurso or recurso_proximo_id.is_empty():
		return
	aguardando_coleta_recurso = true
	botao_coletar_recurso.disabled = true
	botao_coletar_recurso.text = "..."
	RedeMultiplayer.solicitar_coleta_recurso(recurso_proximo_id)

func _ao_resultado_coleta_recurso(sucesso: bool, mensagem: String) -> void:
	aguardando_coleta_recurso = false
	if is_instance_valid(texto_coleta_recursos):
		texto_coleta_recursos.text = mensagem
	if is_instance_valid(botao_coletar_recurso):
		botao_coletar_recurso.text = "Coletar"
	_atualizar_interface_coleta_recursos()

func _criar_interface_descanso_clareira() -> void:
	var camada := CanvasLayer.new()
	camada.name = "InteracaoClareiraInicial"
	camada.layer = 16
	add_child(camada)
	painel_descanso_clareira = PanelContainer.new()
	painel_descanso_clareira.anchor_left = 0.5
	painel_descanso_clareira.anchor_right = 0.5
	painel_descanso_clareira.anchor_top = 1.0
	painel_descanso_clareira.anchor_bottom = 1.0
	painel_descanso_clareira.anchor_left = 0.0
	painel_descanso_clareira.anchor_right = 0.0
	painel_descanso_clareira.offset_left = 194.0
	painel_descanso_clareira.offset_right = 360.0
	painel_descanso_clareira.offset_top = -92.0
	painel_descanso_clareira.offset_bottom = -24.0
	painel_descanso_clareira.visible = false
	var estilo_descanso := StyleBoxFlat.new()
	estilo_descanso.bg_color = Color("#18231f", 0.94)
	estilo_descanso.border_color = Color("#b99a5b", 0.88)
	estilo_descanso.set_border_width_all(1)
	estilo_descanso.set_corner_radius_all(10)
	estilo_descanso.content_margin_left = 8
	estilo_descanso.content_margin_right = 8
	estilo_descanso.content_margin_top = 5
	estilo_descanso.content_margin_bottom = 5
	painel_descanso_clareira.add_theme_stylebox_override("panel", estilo_descanso)
	camada.add_child(painel_descanso_clareira)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 3)
	painel_descanso_clareira.add_child(coluna)
	texto_descanso_clareira = Label.new()
	texto_descanso_clareira.text = "Recupere forças na fogueira."
	texto_descanso_clareira.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto_descanso_clareira.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto_descanso_clareira.add_theme_font_size_override("font_size", 9)
	coluna.add_child(texto_descanso_clareira)
	botao_descansar_clareira = Button.new()
	botao_descansar_clareira.text = "Descansar"
	botao_descansar_clareira.add_theme_font_size_override("font_size", 10)
	var estilo_botao_descanso := StyleBoxFlat.new()
	estilo_botao_descanso.bg_color = Color("#344b39")
	estilo_botao_descanso.border_color = Color("#a88d58")
	estilo_botao_descanso.set_border_width_all(1)
	estilo_botao_descanso.set_corner_radius_all(8)
	botao_descansar_clareira.add_theme_stylebox_override("normal", estilo_botao_descanso)
	var estilo_botao_descanso_hover := estilo_botao_descanso.duplicate() as StyleBoxFlat
	estilo_botao_descanso_hover.bg_color = Color("#486448")
	botao_descansar_clareira.add_theme_stylebox_override("hover", estilo_botao_descanso_hover)
	botao_descansar_clareira.pressed.connect(_solicitar_descanso_clareira)
	coluna.add_child(botao_descansar_clareira)

func _atualizar_interface_descanso_clareira() -> void:
	if not is_instance_valid(painel_descanso_clareira) or not is_instance_valid(jogador):
		return
	var perto := jogador.global_position.distance_to(Vector2(1190.0, 1543.0)) <= 82.0
	painel_descanso_clareira.visible = perto
	if perto and not aguardando_descanso_clareira:
		botao_descansar_clareira.disabled = RedeMultiplayer.estado != RedeMultiplayer.EstadoConexao.CONECTADO and RedeMultiplayer.estado != RedeMultiplayer.EstadoConexao.SERVIDOR

func _solicitar_descanso_clareira() -> void:
	if aguardando_descanso_clareira:
		return
	aguardando_descanso_clareira = true
	botao_descansar_clareira.disabled = true
	texto_descanso_clareira.text = "A fogueira aquece suas mãos..."
	RedeMultiplayer.solicitar_descanso_clareira()

func _ao_resultado_descanso_clareira(sucesso: bool, mensagem: String) -> void:
	aguardando_descanso_clareira = false
	if is_instance_valid(texto_descanso_clareira):
		texto_descanso_clareira.text = mensagem
	if is_instance_valid(botao_descansar_clareira):
		botao_descansar_clareira.disabled = false
	if abrigo_clareira_atual == 0 and is_instance_valid(texto_abrigos_clareira) and is_instance_valid(botao_abrigos_clareira):
		texto_abrigos_clareira.text = mensagem
		botao_abrigos_clareira.disabled = false
	if descanso_estalagem_pendente and is_instance_valid(dialogo_estalagem_aurelia):
		descanso_estalagem_pendente = false
		dialogo_estalagem_aurelia.dialog_text = mensagem
		dialogo_estalagem_aurelia.popup_centered(Vector2i(440, 200))

func _criar_interface_placa_clareira() -> void:
	var camada := CanvasLayer.new()
	camada.name = "InteracaoPlacaClareira"
	camada.layer = 17
	add_child(camada)
	painel_placa_clareira = PanelContainer.new()
	painel_placa_clareira.anchor_left = 0.5
	painel_placa_clareira.anchor_right = 0.5
	painel_placa_clareira.anchor_top = 1.0
	painel_placa_clareira.anchor_bottom = 1.0
	painel_placa_clareira.offset_left = -148.0
	painel_placa_clareira.offset_right = 148.0
	painel_placa_clareira.offset_top = -190.0
	painel_placa_clareira.offset_bottom = -72.0
	painel_placa_clareira.visible = false
	camada.add_child(painel_placa_clareira)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 5)
	painel_placa_clareira.add_child(coluna)
	texto_placa_clareira = Label.new()
	texto_placa_clareira.text = "Uma placa antiga indica os caminhos desta região."
	texto_placa_clareira.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto_placa_clareira.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto_placa_clareira.add_theme_font_size_override("font_size", 11)
	coluna.add_child(texto_placa_clareira)
	botao_placa_clareira = Button.new()
	botao_placa_clareira.text = "Ler placa"
	botao_placa_clareira.pressed.connect(_alternar_leitura_placa_clareira)
	coluna.add_child(botao_placa_clareira)

func _atualizar_interface_placa_clareira() -> void:
	if not is_instance_valid(painel_placa_clareira) or not is_instance_valid(jogador):
		return
	var perto := jogador.global_position.distance_to(Vector2(1322.0, 1558.0)) <= 82.0
	if not perto and estava_perto_placa_clareira:
		placa_clareira_aberta = false
		texto_placa_clareira.text = "Uma placa antiga indica os caminhos desta região."
		botao_placa_clareira.text = "Ler placa"
	estava_perto_placa_clareira = perto
	painel_placa_clareira.visible = perto

func _alternar_leitura_placa_clareira() -> void:
	placa_clareira_aberta = not placa_clareira_aberta
	if placa_clareira_aberta:
		texto_placa_clareira.text = "CLAREIRA INICIAL\nVocê está na borda da Floresta Arcana.\n\nAO REDOR\nAurélia fica além da mata. Observe o relevo, a água e as formações naturais para descobrir como chegar.\n\nAO REDOR\nA mata se estende pela Floresta Arcana. Explore livremente: não há missão obrigatória nem caminho que você precise seguir."
		botao_placa_clareira.text = "Fechar placa"
	else:
		texto_placa_clareira.text = "Uma placa antiga indica os caminhos desta região."
		botao_placa_clareira.text = "Ler placa"

func _criar_interface_abrigos_clareira() -> void:
	var camada := CanvasLayer.new()
	camada.name = "InteracaoAbrigosClareira"
	camada.layer = 18
	add_child(camada)
	painel_abrigos_clareira = PanelContainer.new()
	painel_abrigos_clareira.anchor_left = 1.0
	painel_abrigos_clareira.anchor_right = 1.0
	painel_abrigos_clareira.anchor_top = 1.0
	painel_abrigos_clareira.anchor_bottom = 1.0
	painel_abrigos_clareira.offset_left = -270.0
	painel_abrigos_clareira.offset_right = -16.0
	painel_abrigos_clareira.offset_top = -148.0
	painel_abrigos_clareira.offset_bottom = -24.0
	painel_abrigos_clareira.visible = false
	var estilo_abrigo := StyleBoxFlat.new()
	estilo_abrigo.bg_color = Color("#18231f", 0.95)
	estilo_abrigo.border_color = Color("#b99a5b", 0.88)
	estilo_abrigo.set_border_width_all(1)
	estilo_abrigo.set_corner_radius_all(10)
	estilo_abrigo.content_margin_left = 8
	estilo_abrigo.content_margin_right = 8
	estilo_abrigo.content_margin_top = 6
	estilo_abrigo.content_margin_bottom = 6
	painel_abrigos_clareira.add_theme_stylebox_override("panel", estilo_abrigo)
	camada.add_child(painel_abrigos_clareira)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 5)
	painel_abrigos_clareira.add_child(coluna)
	texto_abrigos_clareira = Label.new()
	texto_abrigos_clareira.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto_abrigos_clareira.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto_abrigos_clareira.add_theme_font_size_override("font_size", 9)
	coluna.add_child(texto_abrigos_clareira)
	botao_abrigos_clareira = Button.new()
	botao_abrigos_clareira.add_theme_font_size_override("font_size", 10)
	botao_abrigos_clareira.pressed.connect(_usar_abrigo_clareira)
	coluna.add_child(botao_abrigos_clareira)

func _atualizar_interface_abrigos_clareira() -> void:
	if not is_instance_valid(painel_abrigos_clareira) or not is_instance_valid(jogador):
		return
	var posicoes := [Vector2(1096.0, 1485.0), Vector2(1278.0, 1464.0), Vector2(1198.0, 1608.0)]
	var mais_proximo := -1
	var menor_distancia := 82.0
	for indice in range(posicoes.size()):
		var distancia := jogador.global_position.distance_to(posicoes[indice])
		if distancia <= menor_distancia:
			menor_distancia = distancia
			mais_proximo = indice
	if mais_proximo != abrigo_clareira_atual:
		abrigo_clareira_expandido = false
		abrigo_clareira_atual = mais_proximo
		_atualizar_texto_abrigo_clareira()
	if mais_proximo < 0 and estava_perto_abrigos_clareira:
		abrigo_clareira_expandido = false
	estava_perto_abrigos_clareira = mais_proximo >= 0
	painel_abrigos_clareira.visible = mais_proximo >= 0

func _atualizar_texto_abrigo_clareira() -> void:
	if not is_instance_valid(texto_abrigos_clareira) or not is_instance_valid(botao_abrigos_clareira):
		return
	match abrigo_clareira_atual:
		0:
			texto_abrigos_clareira.text = "ABRIGO DO VIAJANTE\nUm teto simples, protegido do vento. Você pode recuperar suas forças aqui."
			botao_abrigos_clareira.text = "Descansar no abrigo"
		1:
			texto_abrigos_clareira.text = "ABRIGO DO VIGIA\nDo alto da pequena elevação, é possível observar as copas da Floresta Arcana e as formações naturais além da mata."
			botao_abrigos_clareira.text = "Observar a floresta"
		2:
			texto_abrigos_clareira.text = "ABRIGO DOS MATERIAIS\nCaixas antigas guardam ferramentas gastas e anotações de viajantes que passaram pela clareira."
			botao_abrigos_clareira.text = "Examinar as anotações"
		_:
			texto_abrigos_clareira.text = ""
			botao_abrigos_clareira.text = "Interagir"
	if abrigo_clareira_expandido:
		match abrigo_clareira_atual:
			1:
				texto_abrigos_clareira.text += "\n\nA mata se abre em várias direções. Nenhuma rota é indicada; cada descoberta depende da sua exploração."
			2:
				texto_abrigos_clareira.text += "\n\nUma anotação quase apagada diz: 'Leve apenas o necessário. A mata muda depois das chuvas, e os rios revelam lugares escondidos.'"
	botao_abrigos_clareira.visible = abrigo_clareira_atual != 0 or not abrigo_clareira_expandido

func _usar_abrigo_clareira() -> void:
	if abrigo_clareira_atual == 0:
		if aguardando_descanso_clareira:
			return
		aguardando_descanso_clareira = true
		texto_abrigos_clareira.text = "Você se acomoda no abrigo..."
		botao_abrigos_clareira.disabled = true
		RedeMultiplayer.solicitar_descanso_clareira()
		return
	abrigo_clareira_expandido = not abrigo_clareira_expandido
	_atualizar_texto_abrigo_clareira()

func _criar_viajante_clareira() -> void:
	viajante_clareira = Node2D.new()
	viajante_clareira.name = "IrenViajante"
	viajante_clareira.position = Vector2(1370.0, 1510.0)
	viajante_clareira.z_index = 4
	var avatar_script = preload("res://scripts/avatar_personagem.gd")
	var avatar = avatar_script.new()
	avatar.name = "AvatarViajante"
	avatar.configurar({
		"racaId":"humano",
		"sexo":"feminino",
		"aparenciaId":"ruivo",
		"anatomiaRacial":{"altura":1.0,"porte":"medio","orelhas":"humanas"},
		"equipamentos":{"torso":"peitoral_couro","pernas":"calcas_couro","pes":"botas_caminhante","costas":"manto_viajante"}
	})
	viajante_clareira.add_child(avatar)
	var nome := Label.new()
	nome.text = "Iren • Viajante"
	nome.position = Vector2(-38.0, -39.0)
	nome.add_theme_font_size_override("font_size", 9)
	nome.add_theme_color_override("font_color", Color("#f2dfb6"))
	nome.add_theme_color_override("font_shadow_color", Color("#241d18"))
	nome.add_theme_constant_override("shadow_offset_x", 1)
	nome.add_theme_constant_override("shadow_offset_y", 1)
	viajante_clareira.add_child(nome)
	add_child(viajante_clareira)


func _criar_interface_viajante_clareira() -> void:
	var camada := CanvasLayer.new()
	camada.name = "InteracaoViajanteClareira"
	camada.layer = 19
	add_child(camada)
	painel_viajante_clareira = PanelContainer.new()
	painel_viajante_clareira.anchor_left = 0.5
	painel_viajante_clareira.anchor_right = 0.5
	painel_viajante_clareira.anchor_top = 1.0
	painel_viajante_clareira.anchor_bottom = 1.0
	painel_viajante_clareira.offset_left = -158.0
	painel_viajante_clareira.offset_right = 158.0
	painel_viajante_clareira.offset_top = -340.0
	painel_viajante_clareira.offset_bottom = -72.0
	painel_viajante_clareira.visible = false
	camada.add_child(painel_viajante_clareira)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 5)
	painel_viajante_clareira.add_child(coluna)
	texto_viajante_clareira = Label.new()
	texto_viajante_clareira.text = "Uma viajante descansa entre as árvores, perto do riacho."
	texto_viajante_clareira.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto_viajante_clareira.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto_viajante_clareira.add_theme_font_size_override("font_size", 11)
	coluna.add_child(texto_viajante_clareira)
	botao_viajante_clareira = Button.new()
	botao_viajante_clareira.text = "Conversar"
	botao_viajante_clareira.pressed.connect(_alternar_conversa_viajante_clareira)
	coluna.add_child(botao_viajante_clareira)
	botao_missoes_viajante = Button.new()
	botao_missoes_viajante.text = "Consultar missões"
	botao_missoes_viajante.pressed.connect(_solicitar_missoes_viajante)
	coluna.add_child(botao_missoes_viajante)
	lista_missoes_viajante = VBoxContainer.new()
	lista_missoes_viajante.add_theme_constant_override("separation", 3)
	coluna.add_child(lista_missoes_viajante)


func _atualizar_interface_viajante_clareira() -> void:
	if not is_instance_valid(painel_viajante_clareira) or not is_instance_valid(jogador):
		return
	if npc_missoes_atual == "orven_guilda":
		var perto_de_orven := estabelecimento_atual_id == "aurelia_guilda" and jogador.global_position.distance_to(Vector2(120.0, 78.0)) <= 58.0
		painel_viajante_clareira.visible = perto_de_orven
		var camada_missoes := get_node_or_null("InteracaoViajanteClareira") as CanvasLayer
		if is_instance_valid(camada_missoes):
			camada_missoes.layer = 115 if perto_de_orven else 19
		if not perto_de_orven:
			npc_missoes_atual = "iren_viajante"
			aguardando_missoes_viajante = false
			botao_missoes_viajante.disabled = false
			for filho in lista_missoes_viajante.get_children():
				filho.queue_free()
		return
	if not is_instance_valid(viajante_clareira):
		return
	var perto := estabelecimento_atual_id.is_empty() and jogador.global_position.distance_to(viajante_clareira.global_position) <= 92.0
	if not perto and estava_perto_viajante_clareira:
		viajante_em_conversa = false
		etapa_conversa_viajante = 0
		texto_viajante_clareira.text = "Uma viajante descansa entre as árvores, perto do riacho."
		botao_viajante_clareira.text = "Conversar"
		aguardando_missoes_viajante = false
		botao_missoes_viajante.disabled = false
		for filho in lista_missoes_viajante.get_children():
			filho.queue_free()
	estava_perto_viajante_clareira = perto
	painel_viajante_clareira.visible = perto


func _alternar_conversa_viajante_clareira() -> void:
	var resultado: Dictionary = SISTEMA_DIALOGO_VIAJANTE.avancar(etapa_conversa_viajante)
	if not bool(resultado.get("continuar", false)):
		viajante_em_conversa = false
		etapa_conversa_viajante = 0
		texto_viajante_clareira.text = "Iren ajeita a mochila e observa a copa das árvores."
		botao_viajante_clareira.text = "Conversar"
		return
	viajante_em_conversa = true
	etapa_conversa_viajante = int(resultado.get("etapa", 0))
	texto_viajante_clareira.text = str(resultado.get("texto", ""))
	botao_viajante_clareira.text = str(resultado.get("botao", "Continuar"))

func _solicitar_missoes_viajante() -> void:
	if aguardando_missoes_viajante:
		return
	aguardando_missoes_viajante = true
	botao_missoes_viajante.disabled = true
	texto_viajante_clareira.text = "Orven consulta os registros da guilda..." if npc_missoes_atual == "orven_guilda" else "Iren procura em suas anotações..."
	RedeMultiplayer.solicitar_dados_missoes_npc(npc_missoes_atual)

func _ao_receber_dados_missoes_npc(dados: Dictionary) -> void:
	aguardando_missoes_viajante = false
	if not is_instance_valid(lista_missoes_viajante) or not is_instance_valid(botao_missoes_viajante):
		return
	botao_missoes_viajante.disabled = false
	for filho in lista_missoes_viajante.get_children():
		filho.queue_free()
	var ofertas: Array = dados.get("ofertas", [])
	var ativas: Array = dados.get("ativas", [])
	var mensagem := str(dados.get("mensagem", ""))
	if not mensagem.is_empty():
		texto_viajante_clareira.text = mensagem
	elif ofertas.is_empty() and ativas.is_empty():
		texto_viajante_clareira.text = "Orven não tem novas propostas para você." if npc_missoes_atual == "orven_guilda" else "Iren folheia suas anotações. No momento, não tem nenhuma proposta para você."
	else:
		texto_viajante_clareira.text = "ORVEN • Contratos da guilda" if npc_missoes_atual == "orven_guilda" else "IREN • Caminhos e compromissos"
	for oferta in ofertas:
		if not (oferta is Dictionary):
			continue
		var bloco := VBoxContainer.new()
		var titulo := Label.new()
		titulo.text = str(oferta.get("titulo", "Proposta"))
		titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bloco.add_child(titulo)
		var descricao := Label.new()
		descricao.text = str(oferta.get("descricao", ""))
		descricao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bloco.add_child(descricao)
		var acoes := HBoxContainer.new()
		var aceitar := Button.new()
		aceitar.text = "Aceitar"
		aceitar.pressed.connect(_executar_acao_missao_viajante.bind(str(oferta.get("id", "")), "aceitar"))
		acoes.add_child(aceitar)
		var recusar := Button.new()
		recusar.text = "Recusar"
		recusar.pressed.connect(_executar_acao_missao_viajante.bind(str(oferta.get("id", "")), "recusar"))
		acoes.add_child(recusar)
		bloco.add_child(acoes)
		lista_missoes_viajante.add_child(bloco)
	for missao in ativas:
		if not (missao is Dictionary):
			continue
		var bloco_ativa := VBoxContainer.new()
		var titulo_ativo := Label.new()
		titulo_ativo.text = "%s • %s" % [str(missao.get("titulo", "Missão")), str(missao.get("status", "")).replace("_", " ").capitalize()]
		titulo_ativo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bloco_ativa.add_child(titulo_ativo)
		var objetivos: Array = missao.get("objetivos", [])
		var progresso: Dictionary = missao.get("progresso", {})
		for objetivo in objetivos:
			if not (objetivo is Dictionary):
				continue
			var id_objetivo := str(objetivo.get("id", ""))
			var tipo_objetivo := str(objetivo.get("tipo", ""))
			var local_objetivo := str(objetivo.get("alvoId", ""))
			var quantidade_objetivo := int(objetivo.get("quantidade", 1))
			var atual_objetivo := int(progresso.get(id_objetivo, 0))
			var nome_objetivo := "Visitar a placa da trilha" if local_objetivo == "placa_clareira" else ("Visitar o abrigo dos viajantes" if local_objetivo == "abrigo_viajante" else ("Visitar o abrigo do vigia" if local_objetivo == "abrigo_vigia" else ("Visitar o abrigo de materiais" if local_objetivo == "abrigo_materiais" else local_objetivo.replace("_", " ").capitalize())))
			if tipo_objetivo == "visitar_local":
				var linha_objetivo := Label.new()
				linha_objetivo.text = "%s  %d/%d" % [("✓" if atual_objetivo >= quantidade_objetivo else "○"), atual_objetivo, quantidade_objetivo]
				linha_objetivo.add_theme_font_size_override("font_size", 9)
				bloco_ativa.add_child(linha_objetivo)
				var descricao_objetivo := Label.new()
				descricao_objetivo.text = nome_objetivo
				descricao_objetivo.add_theme_font_size_override("font_size", 9)
				descricao_objetivo.add_theme_color_override("font_color", Color("#d8c8aa"))
				bloco_ativa.add_child(descricao_objetivo)
		if str(missao.get("status", "")) == "objetivos_concluidos":
			var concluir := Button.new()
			concluir.text = "Concluir e receber recompensa"
			concluir.pressed.connect(_executar_acao_missao_viajante.bind(str(missao.get("id", "")), "concluir"))
			bloco_ativa.add_child(concluir)
		elif str(missao.get("status", "")) == "em_andamento":
			var abandonar := Button.new()
			abandonar.text = "Abandonar missão"
			abandonar.pressed.connect(_executar_acao_missao_viajante.bind(str(missao.get("id", "")), "abandonar"))
			bloco_ativa.add_child(abandonar)
		lista_missoes_viajante.add_child(bloco_ativa)

func _executar_acao_missao_viajante(missao_id: String, acao: String) -> void:
	if aguardando_missoes_viajante or missao_id.is_empty():
		return
	aguardando_missoes_viajante = true
	botao_missoes_viajante.disabled = true
	RedeMultiplayer.solicitar_acao_missao_npc(npc_missoes_atual, missao_id, acao)


func _ao_receber_perfil_companheiro(perfil: Dictionary) -> void:
	_configurar_companheiro_ativo(perfil)
	_atualizar_hud_companheiro(perfil)

func _criar_hud_companheiro() -> void:
	var camada := CanvasLayer.new()
	camada.name = "HUDCompanheiro"
	camada.layer = 8
	add_child(camada)
	painel_companheiro_hud = Label.new()
	painel_companheiro_hud.position = Vector2(18, 198)
	painel_companheiro_hud.custom_minimum_size = Vector2(210, 24)
	painel_companheiro_hud.add_theme_font_size_override("font_size", 10)
	painel_companheiro_hud.visible = false
	painel_companheiro_hud.add_theme_color_override("font_color", Color("#f0dfb9"))
	painel_companheiro_hud.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	camada.add_child(painel_companheiro_hud)

func _atualizar_hud_companheiro(perfil: Dictionary) -> void:
	if not is_instance_valid(painel_companheiro_hud):
		return
	var ativa_id := str(perfil.get("invocacaoAtivaId", ""))
	for invocacao in perfil.get("invocacoes", []):
		if not invocacao is Dictionary or str(invocacao.get("id", "")) != ativa_id:
			continue
		var resumo := "✦ %s  •  Nv.%d  •  Rank %s  •  %s" % [
			str(invocacao.get("nome", "Companheiro")),
			int(invocacao.get("nivel", 1)),
			str(invocacao.get("rank", "E")),
			str(invocacao.get("raridade", "comum")).capitalize()
		]
		painel_companheiro_hud.text = resumo
		painel_companheiro_hud.visible = true
		return
	painel_companheiro_hud.text = ""
	painel_companheiro_hud.visible = false

func _configurar_companheiro_ativo(perfil: Dictionary) -> void:
	var ativa_id := str(perfil.get("invocacaoAtivaId", ""))
	var dados_ativos: Dictionary = {}
	for invocacao in perfil.get("invocacoes", []):
		if invocacao is Dictionary and str(invocacao.get("id", "")) == ativa_id:
			dados_ativos = invocacao.duplicate(true)
			break
	if dados_ativos.is_empty() and not companheiro_desbloqueado:
		if is_instance_valid(companheiro):
			companheiro.queue_free()
			companheiro = null
		return
	if is_instance_valid(companheiro):
		companheiro.queue_free()
	companheiro = PET_SCENE.instantiate() as CharacterBody2D
	companheiro.position = jogador.position + Vector2(-26, 18)
	add_child(companheiro)
	if not dados_ativos.is_empty() and companheiro.has_method("configurar_companheiro"):
		companheiro.configurar_companheiro(dados_ativos)
	companheiro.configurar_alvo(jogador)

func _adicionar_serpente_do_mundo() -> void:
	var serpente = BOSS_SCENE.instantiate()
	serpente.name = "SerpenteDoMundo"
	serpente.position = Vector2.ZERO
	serpente.z_index = 3
	add_child(serpente)

func _adicionar_interface_domesticacao() -> void:
	var camada := CanvasLayer.new()
	camada.name = "InterfaceDomesticacao"
	camada.layer = 15
	add_child(camada)
	painel_domesticacao = PanelContainer.new()
	painel_domesticacao.anchor_left = 1.0
	painel_domesticacao.anchor_right = 1.0
	painel_domesticacao.anchor_top = 1.0
	painel_domesticacao.anchor_bottom = 1.0
	painel_domesticacao.offset_left = -230.0
	painel_domesticacao.offset_right = -16.0
	painel_domesticacao.offset_top = -92.0
	painel_domesticacao.offset_bottom = -24.0
	painel_domesticacao.visible = false
	camada.add_child(painel_domesticacao)
	var coluna := VBoxContainer.new()
	painel_domesticacao.add_child(coluna)
	texto_domesticacao = Label.new()
	texto_domesticacao.text = "Derrote uma criatura e aproxime-se do corpo. Você tem até 3 tentativas por indivíduo."
	texto_domesticacao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto_domesticacao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto_domesticacao.add_theme_font_size_override("font_size", 9)
	coluna.add_child(texto_domesticacao)
	botao_domesticar = Button.new()
	botao_domesticar.text = "Tentar vínculo"
	botao_domesticar.add_theme_font_size_override("font_size", 10)
	botao_domesticar.pressed.connect(_solicitar_domesticacao)
	coluna.add_child(botao_domesticar)
	RedeMultiplayer.resultado_domesticacao.connect(_ao_resultado_domesticacao)

func _atualizar_interface_domesticacao() -> void:
	if not is_instance_valid(painel_domesticacao) or not is_instance_valid(jogador):
		return
	var classe_id := str(RedeMultiplayer.perfil_personagem_atual.get("classeId", "")).to_lower()
	var pode_domesticar := classe_id == "invocador"
	var carcaca_proxima := false
	if pode_domesticar:
		for entidade in criaturas_persistentes.values():
			if not is_instance_valid(entidade) or not bool(entidade.get("esta_morta")):
				continue
			if jogador.global_position.distance_to(entidade.global_position) <= 110.0:
				carcaca_proxima = true
				break
	painel_domesticacao.visible = carcaca_proxima or aguardando_domesticacao
	if carcaca_proxima and not aguardando_domesticacao:
		texto_domesticacao.text = "Criatura abatida. Tente criar vínculo."

func _solicitar_domesticacao() -> void:
	if aguardando_domesticacao:
		return
	aguardando_domesticacao = true
	botao_domesticar.disabled = true
	texto_domesticacao.text = "Procurando criatura próxima..."
	RedeMultiplayer.solicitar_domesticar_criatura_proxima()

func _ao_resultado_domesticacao(sucesso: bool, mensagem: String, invocacao: Dictionary) -> void:
	aguardando_domesticacao = false
	botao_domesticar.disabled = false
	texto_domesticacao.text = mensagem
	if sucesso:
		botao_domesticar.text = "Domesticar outra criatura"
		print("Nova invocação: %s" % str(invocacao.get("nome", "Criatura")))

func _adicionar_interface_combate() -> void:
	var script_interface = preload("res://scripts/interface_combate.gd")
	var interface_combate = script_interface.new()
	interface_combate.name = "InterfaceCombate"
	add_child(interface_combate)

func _adicionar_interface_recompensas() -> void:
	var script_interface = preload("res://scripts/interface_recompensas.gd")
	var interface_recompensas = script_interface.new()
	interface_recompensas.name = "InterfaceRecompensas"
	add_child(interface_recompensas)

func _adicionar_interface_serpente() -> void:
	var camada := CanvasLayer.new()
	camada.name = "InterfaceIncursaoSerpente"
	camada.layer = 18
	add_child(camada)
	painel_serpente = PanelContainer.new()
	painel_serpente.anchor_left = 0.5
	painel_serpente.anchor_right = 0.5
	painel_serpente.anchor_top = 0.0
	painel_serpente.anchor_bottom = 0.0
	painel_serpente.offset_left = -165.0
	painel_serpente.offset_right = 165.0
	painel_serpente.offset_top = 118.0
	painel_serpente.offset_bottom = 366.0
	painel_serpente.visible = false
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("#171b20", 0.94)
	estilo.border_color = Color("#b99a5b")
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(7)
	painel_serpente.add_theme_stylebox_override("panel", estilo)
	camada.add_child(painel_serpente)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 4)
	painel_serpente.add_child(coluna)
	var titulo := Label.new()
	titulo.text = "JÖRMUNGANDR • CHEFE MUNDIAL"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_color_override("font_color", Color("#f0d58a"))
	coluna.add_child(titulo)
	texto_estado_serpente = Label.new()
	texto_estado_serpente.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(texto_estado_serpente)
	texto_vida_serpente = Label.new()
	texto_vida_serpente.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto_vida_serpente.add_theme_color_override("font_color", Color("#ff9b87"))
	coluna.add_child(texto_vida_serpente)
	var titulo_contribuicao := Label.new()
	titulo_contribuicao.text = "CONTRIBUIÇÃO NA INCURSÃO"
	titulo_contribuicao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo_contribuicao.add_theme_font_size_override("font_size", 11)
	coluna.add_child(titulo_contribuicao)
	texto_participantes_serpente = RichTextLabel.new()
	texto_participantes_serpente.bbcode_enabled = true
	texto_participantes_serpente.fit_content = true
	texto_participantes_serpente.scroll_active = false
	texto_participantes_serpente.custom_minimum_size = Vector2(0, 42)
	texto_participantes_serpente.add_theme_font_size_override("normal_font_size", 10)
	coluna.add_child(texto_participantes_serpente)
	texto_ataque_serpente = Label.new()
	texto_ataque_serpente.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto_ataque_serpente.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto_ataque_serpente.add_theme_font_size_override("font_size", 11)
	coluna.add_child(texto_ataque_serpente)
	botao_entrar_serpente = Button.new()
	botao_entrar_serpente.text = "Participar da batalha"
	botao_entrar_serpente.pressed.connect(RedeMultiplayer.solicitar_entrar_incursao_serpente)
	coluna.add_child(botao_entrar_serpente)
	botao_ataque_serpente = Button.new()
	botao_ataque_serpente.text = "Atacar a cabeça"
	botao_ataque_serpente.pressed.connect(RedeMultiplayer.solicitar_ataque_serpente.bind("ataque"))
	coluna.add_child(botao_ataque_serpente)
	botao_magia_serpente = Button.new()
	botao_magia_serpente.text = "Magia (10 de mana)"
	botao_magia_serpente.pressed.connect(RedeMultiplayer.solicitar_ataque_serpente.bind("magia"))
	coluna.add_child(botao_magia_serpente)
	botao_defender_serpente = Button.new()
	botao_defender_serpente.text = "Defender (reduz dano)"
	botao_defender_serpente.pressed.connect(RedeMultiplayer.solicitar_defesa_serpente.bind("defender"))
	coluna.add_child(botao_defender_serpente)
	botao_esquivar_serpente = Button.new()
	botao_esquivar_serpente.text = "Esquivar (reduz mais dano)"
	botao_esquivar_serpente.pressed.connect(RedeMultiplayer.solicitar_defesa_serpente.bind("esquivar"))
	coluna.add_child(botao_esquivar_serpente)
	botao_filhote_serpente = Button.new()
	botao_filhote_serpente.text = "Tentar vínculo com o filhote"
	botao_filhote_serpente.pressed.connect(RedeMultiplayer.solicitar_filhote_serpente)
	botao_filhote_serpente.visible = false
	coluna.add_child(botao_filhote_serpente)
	RedeMultiplayer.resultado_filhote_serpente.connect(_ao_resultado_filhote_serpente)

func _receber_estado_serpente(dados: Dictionary) -> void:
	estado_serpente_publico = dados.duplicate(true)
	_atualizar_interface_serpente()
	queue_redraw()

func _atualizar_interface_serpente() -> void:
	if painel_serpente == null or jogador == null:
		return
	var cabeca := Vector2(1200.0, 80.0)
	var perto := jogador.position.distance_to(cabeca) <= 310.0
	painel_serpente.visible = perto
	if not perto:
		return
	var status := str(estado_serpente_publico.get("status", "disponivel"))
	var vida := int(estado_serpente_publico.get("vida", 2000000))
	var vida_maxima := maxi(1, int(estado_serpente_publico.get("vidaMaxima", 2000000)))
	texto_estado_serpente.text = "Estado: " + ("Em batalha" if status == "em_combate" else ("Derrotada" if status == "derrotada" else "Aguardando desafiantes"))
	texto_vida_serpente.text = "Vida compartilhada: %s / %s" % [str(vida), str(vida_maxima)]
	var ranking_participantes: Array = estado_serpente_publico.get("rankingParticipantes", []) if estado_serpente_publico.get("rankingParticipantes", []) is Array else []
	var linhas_participantes: Array[String] = []
	for registro_var in ranking_participantes:
		if not registro_var is Dictionary:
			continue
		var registro: Dictionary = registro_var
		var nome_participante := str(registro.get("nome", "Aventureiro")).substr(0, 22).replace("[", "(").replace("]", ")")
		var dano_participante := int(registro.get("danoTotal", 0))
		var percentual_participante := float(registro.get("percentualDano", 0.0))
		if bool(registro.get("nomeVerde", false)):
			nome_participante = "[color=#4ade80]%s[/color]" % nome_participante
		linhas_participantes.append("%s — %d dano (%.1f%%)" % [nome_participante, dano_participante, percentual_participante])
	texto_participantes_serpente.text = "\n".join(linhas_participantes) if not linhas_participantes.is_empty() else "Aguardando participantes..."
	var aviso := str(estado_serpente_publico.get("ultimoAtaque", ""))
	if status == "derrotada":
		var renascimento_unix := int(estado_serpente_publico.get("renascimentoUnix", 0))
		var restante := maxi(0, renascimento_unix - int(Time.get_unix_time_from_system()))
		aviso = "A serpente retornará em %d min. %s" % [ceili(float(restante) / 60.0), aviso]
	texto_ataque_serpente.text = aviso
	texto_ataque_serpente.visible = not aviso.is_empty()
	var derrotada := status == "derrotada"
	botao_entrar_serpente.visible = not derrotada
	botao_entrar_serpente.text = "Entrar na incursão" if status == "em_combate" else "Participar da batalha"
	botao_ataque_serpente.visible = status == "em_combate"
	botao_magia_serpente.visible = status == "em_combate"
	var preparando: Dictionary = estado_serpente_publico.get("ataquePreparando", {})
	var ataque_avisado := not preparando.is_empty()
	botao_defender_serpente.visible = status == "em_combate" and ataque_avisado
	botao_esquivar_serpente.visible = status == "em_combate" and ataque_avisado
	botao_defender_serpente.disabled = not ataque_avisado
	botao_esquivar_serpente.disabled = not ataque_avisado
	botao_filhote_serpente.visible = derrotada

func _ao_resultado_filhote_serpente(sucesso: bool, mensagem: String, invocacao: Dictionary) -> void:
	if texto_estado_serpente == null:
		return
	texto_estado_serpente.text = mensagem
	if sucesso:
		botao_filhote_serpente.disabled = true
		botao_filhote_serpente.text = "Filhote obtido!"
		print("Nova invocação mundial: %s" % str(invocacao.get("nome", "Serpente Filhote Primordial")))

func _criar_aviso_guardiao() -> void:
	var camada := CanvasLayer.new()
	camada.name = "AvisoDoGuardiao"
	add_child(camada)
	aviso_guardiao = Label.new()
	aviso_guardiao.name = "MensagemDePerigo"
	aviso_guardiao.text = "ALGO COLOSSAL OBSERVA VOCE..."
	aviso_guardiao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso_guardiao.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	aviso_guardiao.add_theme_color_override("font_color", Color("#f0d58a"))
	aviso_guardiao.add_theme_color_override("font_shadow_color", Color("#171b18"))
	aviso_guardiao.add_theme_constant_override("shadow_offset_x", 2)
	aviso_guardiao.add_theme_constant_override("shadow_offset_y", 2)
	aviso_guardiao.add_theme_font_size_override("font_size", 18)
	aviso_guardiao.anchor_left = 0.1
	aviso_guardiao.anchor_top = 0.06
	aviso_guardiao.anchor_right = 0.9
	aviso_guardiao.anchor_bottom = 0.14
	aviso_guardiao.visible = false
	camada.add_child(aviso_guardiao)



func _criar_ceu_mundo() -> void:
	var camada := CanvasLayer.new()
	camada.name = "CeuCompartilhado"
	camada.layer = 0
	add_child(camada)
	ceu_mundo = preload("res://scripts/ceu_mundo.gd").new()
	ceu_mundo.name = "AtmosferaCeleste"
	ceu_mundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ceu_mundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(ceu_mundo)
	RedeMultiplayer.relogio_mundo_atualizado.connect(ceu_mundo.atualizar_contexto)
	# O cenário 2.5D consome o mesmo relógio global; não cria ciclo local.
	if is_instance_valid(apresentacao_mundo_25d) and apresentacao_mundo_25d.has_method("atualizar_contexto_visual"):
		RedeMultiplayer.relogio_mundo_atualizado.connect(apresentacao_mundo_25d.atualizar_contexto_visual)
	# O céu permanece atrás do cenário; a iluminação fica acima do mundo e abaixo do HUD.
	var camada_luz := CanvasLayer.new()
	camada_luz.name = "IluminacaoAmbienteMundo"
	camada_luz.layer = 5
	add_child(camada_luz)
	iluminacao_ambiente_mundo = preload("res://scripts/iluminacao_ambiente_mundo.gd").new()
	iluminacao_ambiente_mundo.name = "FiltroDeLuzNatural"
	camada_luz.add_child(iluminacao_ambiente_mundo)
	RedeMultiplayer.relogio_mundo_atualizado.connect(iluminacao_ambiente_mundo.atualizar_contexto)
	# Aplica imediatamente o último estado global recebido; não espera o próximo pacote de relógio.
	var contexto_inicial := RedeMultiplayer.obter_contexto_celeste_publico()
	if not contexto_inicial.is_empty():
		ceu_mundo.atualizar_contexto(contexto_inicial)
		iluminacao_ambiente_mundo.atualizar_contexto(contexto_inicial)
		if is_instance_valid(apresentacao_mundo_25d) and apresentacao_mundo_25d.has_method("atualizar_contexto_visual"):
			apresentacao_mundo_25d.atualizar_contexto_visual(contexto_inicial)

func _capturar_contexto_visual(contexto: Dictionary) -> void:
	if is_instance_valid(apresentacao_mundo_25d) and apresentacao_mundo_25d.has_method("atualizar_contexto_visual"):
		apresentacao_mundo_25d.atualizar_contexto_visual(contexto)
	if is_instance_valid(ceu_mundo):
		ceu_mundo.atualizar_contexto(contexto)
	if is_instance_valid(iluminacao_ambiente_mundo):
		iluminacao_ambiente_mundo.atualizar_contexto(contexto)
	var mapa := get_node_or_null("InterfaceMapaMundo/MapaCircular")
	if mapa != null and mapa.has_method("aplicar_contexto_visual_teste"):
		mapa.call("aplicar_contexto_visual_teste", contexto)

func _criar_interface_mapa_mundo() -> void:
	var camada := CanvasLayer.new()
	camada.name = "InterfaceMapaMundo"
	camada.layer = 40
	add_child(camada)
	var mapa = INTERFACE_MAPA_MUNDO.new()
	mapa.name = "MapaCircular"
	camada.add_child(mapa)
	mapa.configurar(jogador, jogadores_remotos)

func _criar_interface_evento_celeste() -> void:
	var camada := CanvasLayer.new()
	camada.name = "AnuncioEventoCeleste"
	camada.layer = 30
	add_child(camada)
	painel_evento_celeste = PanelContainer.new()
	painel_evento_celeste.name = "PainelAnuncio"
	painel_evento_celeste.anchor_left = 0.08
	painel_evento_celeste.anchor_right = 0.92
	painel_evento_celeste.anchor_top = 0.12
	painel_evento_celeste.anchor_bottom = 0.32
	painel_evento_celeste.offset_top = -90
	painel_evento_celeste.offset_bottom = -90
	painel_evento_celeste.modulate.a = 0.0
	painel_evento_celeste.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("#17131b", 0.96)
	estilo.border_color = Color("#c6a45d")
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(8)
	estilo.content_margin_left = 18
	estilo.content_margin_right = 18
	estilo.content_margin_top = 12
	estilo.content_margin_bottom = 12
	painel_evento_celeste.add_theme_stylebox_override("panel", estilo)
	camada.add_child(painel_evento_celeste)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 5)
	painel_evento_celeste.add_child(coluna)
	raridade_evento_celeste = Label.new()
	raridade_evento_celeste.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	raridade_evento_celeste.add_theme_font_size_override("font_size", 11)
	raridade_evento_celeste.add_theme_color_override("font_color", Color("#d6b86f"))
	coluna.add_child(raridade_evento_celeste)
	titulo_evento_celeste = Label.new()
	titulo_evento_celeste.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo_evento_celeste.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	titulo_evento_celeste.add_theme_font_size_override("font_size", 21)
	titulo_evento_celeste.add_theme_color_override("font_color", Color("#fff0c9"))
	coluna.add_child(titulo_evento_celeste)
	mensagem_evento_celeste = Label.new()
	mensagem_evento_celeste.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mensagem_evento_celeste.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mensagem_evento_celeste.add_theme_font_size_override("font_size", 13)
	mensagem_evento_celeste.add_theme_color_override("font_color", Color("#d5c9b4"))
	coluna.add_child(mensagem_evento_celeste)
	temporizador_evento_celeste = Timer.new()
	temporizador_evento_celeste.one_shot = true
	temporizador_evento_celeste.wait_time = 8.0
	temporizador_evento_celeste.timeout.connect(_ocultar_anuncio_evento_celeste)
	add_child(temporizador_evento_celeste)

func _mostrar_anuncio_evento_celeste(anuncio: Dictionary) -> void:
	if painel_evento_celeste == null:
		return
	var raridade := str(anuncio.get("raridade", "comum"))
	var cor := Color("#d6b86f")
	match raridade:
		"rara": cor = Color("#68b8e8")
		"muito_rara": cor = Color("#b28be8")
		"lendaria": cor = Color("#f0a45b")
		"transcendente", "unica": cor = Color("#ff647b")
	raridade_evento_celeste.text = raridade.replace("_", " ").to_upper()
	raridade_evento_celeste.add_theme_color_override("font_color", cor)
	titulo_evento_celeste.text = str(anuncio.get("titulo", "A noite chegou"))
	mensagem_evento_celeste.text = str(anuncio.get("mensagem", "O mundo mergulha na escuridão."))
	var estilo := painel_evento_celeste.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	estilo.border_color = cor
	painel_evento_celeste.add_theme_stylebox_override("panel", estilo)
	if animacao_evento_celeste and animacao_evento_celeste.is_running():
		animacao_evento_celeste.kill()
	painel_evento_celeste.modulate.a = 0.0
	painel_evento_celeste.position.y = -18.0
	animacao_evento_celeste = create_tween()
	animacao_evento_celeste.set_parallel(true)
	animacao_evento_celeste.tween_property(painel_evento_celeste, "modulate:a", 1.0, 0.55)
	animacao_evento_celeste.tween_property(painel_evento_celeste, "position:y", 0.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	temporizador_evento_celeste.start()

func _ocultar_anuncio_evento_celeste() -> void:
	if painel_evento_celeste == null:
		return
	if animacao_evento_celeste and animacao_evento_celeste.is_running():
		animacao_evento_celeste.kill()
	animacao_evento_celeste = create_tween()
	animacao_evento_celeste.tween_property(painel_evento_celeste, "modulate:a", 0.0, 0.65)

func _atualizar_aviso_guardiao() -> void:
	if aviso_guardiao == null or jogador == null:
		return
	var distancia := absf(jogador.position.distance_to(Geometria.CENTRO_MUNDO) - Geometria.RAIO_CORPO_SERPENTE)
	aviso_guardiao.visible = distancia <= 300.0
	if distancia <= 130.0:
		aviso_guardiao.text = "JǪRMUNGANDR BLOQUEIA SEU CAMINHO"
		aviso_guardiao.add_theme_color_override("font_color", Color("#ff987d"))
	else:
		aviso_guardiao.text = "ALGO COLOSSAL OBSERVA VOCE..."
		aviso_guardiao.add_theme_color_override("font_color", Color("#f0d58a"))

func _adicionar_botao_ally() -> void:
	var camada := CanvasLayer.new()
	camada.name = "AcessoAlly"
	camada.layer = 24
	add_child(camada)
	var botao := Button.new()
	botao.text = "ALLY"
	botao.tooltip_text = "Abrir o painel da equipe e do combate cooperativo"
	botao.anchor_left = 1.0
	botao.anchor_right = 1.0
	botao.anchor_top = 0.0
	botao.anchor_bottom = 0.0
	botao.offset_left = -108.0
	botao.offset_right = -16.0
	botao.offset_top = 116.0
	botao.offset_bottom = 150.0
	botao.add_theme_font_size_override("font_size", 10)
	botao.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/aventura_cooperativa.tscn"))
	camada.add_child(botao)

func _adicionar_joystick() -> void:
	var camada := CanvasLayer.new()
	camada.name = "InterfaceMovimento"
	add_child(camada)
	var joystick = JOYSTICK_SCENE.instantiate()
	camada.add_child(joystick)
	joystick.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.offset_left = 24.0
	joystick.offset_top = -186.0
	joystick.offset_right = 186.0
	joystick.offset_bottom = -24.0
	joystick.direcao_alterada.connect(jogador.definir_direcao_virtual)

func _obter_textura_terreno_continente(id: String) -> Texture2D:
	match id:
		"montanhas_gelidas":
			return TEXTURA_MONTANHAS_GELIDAS
		"ocidente":
			return TEXTURA_FLORESTA_ARCANA
		"imperio":
			return TEXTURA_AURELIA
		"sombras":
			return TEXTURA_SOMBRAS
		"regiao_central":
			return TEXTURA_REGIAO_CENTRAL
		_:
			return TEXTURA_SOLO_ARCANO


func _desenhar_poligono_com_textura(pontos: PackedVector2Array, textura: Texture2D, cor_base: Color, opacidade: float, id_malha: String) -> void:
	if pontos.size() < 3:
		return
	if not _malhas_geograficas.has(id_malha):
		_malhas_geograficas[id_malha] = MALHAS_GEOGRAFICAS.criar(pontos, cor_base, opacidade)
	var malhas: Dictionary = _malhas_geograficas[id_malha]
	if malhas.is_empty():
		return
	# O recurso ArrayMesh é retido no nó e mantém os buffers de vértices
	# disponíveis até o renderer processar o comando de desenho.
	draw_mesh(malhas["base"], null)
	if textura != null:
		draw_mesh(malhas["textura"], textura)


func _desenhar_continentes() -> void:
	var continentes: Array = Geometria.obter_continentes_mini_versao()
	for continente in continentes:
		var pontos: PackedVector2Array = continente["pontos"]
		var cor: Color = continente["cor"]
		var id := str(continente.get("id", ""))
		_desenhar_poligono_com_textura(pontos, _obter_textura_terreno_continente(id), cor, 0.86, "continente_" + id)


	var corredor := Geometria.obter_corredor_terrestre_mini_versao()
	_desenhar_poligono_com_textura(corredor, TEXTURA_FLORESTA_ARCANA, Color("#4d7048"), 0.88, "istmo_natural_floresta_aurelia")

	# Camadas de areia, água rasa e espuma acompanham a costa validada pelo servidor.
	for continente in continentes:
		var pontos: PackedVector2Array = continente["pontos"]
		var contorno := pontos.duplicate()
		contorno.append(pontos[0])
		draw_polyline(contorno, Color("#103543", 0.96), 34.0, true)
		draw_polyline(contorno, Color("#b99a6b", 0.98), 23.0, true)
		draw_polyline(contorno, Color("#6fa9a3", 0.83), 12.0, true)
		draw_polyline(contorno, Color("#e6d8b1", 0.68), 3.5, true)


func _draw() -> void:
	# O mapa da mini versão apresenta somente Aurélia e a Floresta Arcana dentro do anel de Jǫrmungandr.
	draw_rect(Rect2(Vector2.ZERO, TAMANHO_MUNDO), Color("#143b4b"), true)
	draw_texture_rect(TEXTURA_OCEANO_MAR_ETRNO, Rect2(Vector2.ZERO, TAMANHO_MUNDO), true, Color.WHITE)
	_desenhar_continentes()
	# Detalhes legados permanecem alinhados às coordenadas migradas do mundo.
	draw_set_transform(Vector2(0.0, 400.0), 0.0, Vector2.ONE)
	_desenhar_terreno()
	# Textura contínua e discreta quebra a aparência de cor chapada do terreno.
	# Árvores e sub-bosque vêm do mapa Tiled, com posicionamento autoral e corredores livres.
	_desenhar_recursos_coletaveis()
	_desenhar_clareira_inicial()
	_desenhar_aurelia()
	_desenhar_rotulos()
	_desenhar_rios_regiao_inicial()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_desenhar_margem_oceano()
	_desenhar_sopro_e_devastacao_serpente()
	_desenhar_marcas_destruicao_mundo()
	_desenhar_luzes_locais_noturnas()



func _desenhar_luzes_locais_noturnas() -> void:
	# A intensidade acompanha o mesmo fade do céu; lanternas e janelas
	# não aparecem de repente na virada do período.
	var intensidade := 0.0
	var evento_id := "nenhum"
	if is_instance_valid(ceu_mundo):
		intensidade = ceu_mundo.intensidade_noturna_visual
		var evento: Dictionary = ceu_mundo.contexto.get("eventoCeleste", {})
		evento_id = str(evento.get("id", "nenhum")).to_lower()
	if intensidade < 0.012:
		return

	var pulsacao := 0.94 + 0.06 * sin(tempo_animacao_agua * 1.7)
	var chama := 0.92 + 0.08 * sin(tempo_animacao_agua * 3.1)
	var cor_luz := Color("#ffc477")
	var cor_brilho := Color("#ffe0a0")
	# O fenômeno celeste colore apenas o halo ambiente; a chama continua quente.
	var cor_ambiente := Color("#e8c58d")
	if "sangue" in evento_id:
		cor_ambiente = Color("#c96c70")
	elif "azul" in evento_id:
		cor_ambiente = Color("#78b9ef")
	elif "eclipse" in evento_id:
		cor_ambiente = Color("#a99acb")
	elif "superlua" in evento_id or "super_lua" in evento_id:
		cor_ambiente = Color("#f2d6a0")
	elif "aurora_arcana" in evento_id:
		cor_ambiente = Color("#78d9b5")

	# Fogueira da Clareira Inicial: núcleo quente e halo amplo, sem estourar a tela.
	var fogueira := Vector2(1190.0, 1520.0)
	draw_circle(fogueira + Vector2(0.0, 10.0), 104.0, Color(cor_luz, 0.045 * intensidade * pulsacao))
	draw_circle(fogueira, 62.0, Color(cor_luz, 0.075 * intensidade * chama))
	draw_circle(fogueira, 29.0, Color(cor_brilho, 0.10 * intensidade * chama))
	draw_circle(fogueira, 78.0, Color(cor_ambiente, 0.018 * intensidade))

	# Quatro lampiões do anel de Aurelia, cada um com variação de chama sutil.
	var centro := Vector2(1260.0, 1010.0)
	for indice in range(4):
		var direcao: Vector2 = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT][indice]
		var pos := centro + direcao * 207.0
		var fase := pulsacao + sin(tempo_animacao_agua * 2.4 + float(indice) * 1.6) * 0.045
		draw_circle(pos, 48.0, Color(cor_luz, 0.028 * intensidade * fase))
		draw_circle(pos, 26.0, Color(cor_luz, 0.052 * intensidade * fase))
		draw_circle(pos, 8.0, Color(cor_brilho, 0.095 * intensidade * fase))
		draw_circle(pos + Vector2(0.0, 3.0), 34.0, Color(cor_ambiente, 0.012 * intensidade))

	# Janelas das casas acendem em âmbar, com brilho suave e não retangular.
	for indice in range(16):
		var angulo := TAU * float(indice) / 16.0
		var casa := centro + Vector2(cos(angulo), sin(angulo)) * (119.0 + float(indice % 3) * 13.0)
		var janela := casa + Vector2(0.0, 8.0)
		var variacao := 0.88 + 0.12 * sin(tempo_animacao_agua * 1.15 + float(indice) * 2.1)
		draw_circle(janela, 15.0, Color(cor_luz, 0.028 * intensidade * variacao))
		draw_circle(janela, 6.0, Color(cor_brilho, 0.105 * intensidade * variacao))
		if indice % 4 == 0:
			draw_circle(janela + Vector2(0.0, 1.0), 22.0, Color(cor_ambiente, 0.012 * intensidade))

func _desenhar_marcas_destruicao_mundo() -> void:
	var agora := int(Time.get_unix_time_from_system())
	var marcas: Array = estado_serpente_publico.get("marcasDestruicao", [])
	for indice in range(marcas.size()):
		var marca = marcas[indice]
		if not (marca is Dictionary):
			continue
		var expira := int(marca.get("expiraUnix", 0))
		var criado := int(marca.get("criadoUnix", 0))
		if expira <= agora or expira <= criado:
			continue
		var restante := expira - agora
		var duracao_total := maxi(1, expira - criado)
		var idade := clampf(float(agora - criado), 0.0, float(duracao_total))
		# Recuperação contínua: a cicatriz perde intensidade durante toda a sua vida útil.
		var progresso_recuperacao := clampf(idade / float(duracao_total), 0.0, 1.0)
		var opacidade := 1.0 - smoothstep(0.0, 1.0, progresso_recuperacao)
		var centro := Vector2(float(marca.get("x", 0.0)), float(marca.get("y", 0.0)))
		var raio := clampf(float(marca.get("raio", 24.0)), 12.0, 900.0)
		var tipo := str(marca.get("tipo", "cratera_elemental"))
		var elemento := str(marca.get("elemento", ""))
		var variacao: int = absi(hash(str(marca.get("id", indice)))) % 17
		var rotacao := float(variacao) * 0.19
		var cor_escura := Color("#252321", 0.82 * opacidade)
		match tipo:
			"fissura_tectonica":
				draw_circle(centro, raio, Color("#332f2a", 0.22 * opacidade))
				for ramo in range(5):
					var angulo := rotacao + TAU * float(ramo) / 5.0
					var direcao := Vector2(cos(angulo), sin(angulo))
					var meio := centro + direcao * raio * 0.48
					var ponta := centro + direcao.rotated(0.22) * raio * (0.78 + float(ramo % 3) * 0.06)
					draw_line(centro - direcao * raio * 0.22, meio, cor_escura, maxf(3.0, raio * 0.055), true)
					draw_line(meio, ponta, cor_escura, maxf(2.0, raio * 0.035), true)
					draw_line(meio, meio + direcao.rotated(-0.72) * raio * 0.24, Color("#9a7654", 0.75 * opacidade), maxf(1.5, raio * 0.012), true)
				draw_arc(centro, raio * 0.92, rotacao, rotacao + PI * 1.35, 36, Color("#88705a", 0.62 * opacidade), maxf(2.0, raio * 0.018), true)
			"cicatriz_alagada":
				draw_circle(centro, raio, Color("#244d59", 0.38 * opacidade))
				draw_circle(centro + Vector2(-raio * 0.12, -raio * 0.08), raio * 0.68, Color("#397987", 0.48 * opacidade))
				for anel in range(3):
					var deslocamento := float(anel) * 0.17
					draw_arc(centro + Vector2(float(anel % 2) * raio * 0.08, 0), raio * (0.38 + deslocamento), rotacao, rotacao + TAU * 0.88, 48, Color("#9bd0cf", (0.62 - float(anel) * 0.12) * opacidade), maxf(1.5, raio * 0.014), true)
				draw_line(centro + Vector2(-raio * 0.48, -raio * 0.12), centro + Vector2(raio * 0.36, -raio * 0.2), Color("#c2e3d7", 0.55 * opacidade), maxf(1.5, raio * 0.012), true)
			"solo_congelado":
				draw_circle(centro, raio, Color("#668eaa", 0.30 * opacidade))
				draw_circle(centro, raio * 0.58, Color("#b4e4ed", 0.24 * opacidade))
				for ponta in range(8):
					var angulo := rotacao + TAU * float(ponta) / 8.0
					var direcao := Vector2(cos(angulo), sin(angulo))
					var lateral := direcao.rotated(PI * 0.5) * raio * 0.10
					var base := centro + direcao * raio * 0.42
					var topo := centro + direcao * raio * (0.88 if ponta % 2 == 0 else 0.70)
					draw_colored_polygon(PackedVector2Array([base - lateral, topo, base + lateral]), Color("#b9e8f2", 0.62 * opacidade))
					draw_line(centro, topo, Color("#e0fbff", 0.76 * opacidade), maxf(1.5, raio * 0.012), true)
				draw_arc(centro, raio * 0.72, rotacao, rotacao + TAU, 56, Color("#d4f5fa", 0.62 * opacidade), maxf(2.0, raio * 0.018), true)
			"solo_eletrificado":
				draw_circle(centro, raio, Color("#403b62", 0.34 * opacidade))
				for ramificacao in range(7):
					var angulo := rotacao + TAU * float(ramificacao) / 7.0
					var direcao := Vector2(cos(angulo), sin(angulo))
					var fim := centro + direcao * raio * (0.72 + float(ramificacao % 2) * 0.12)
					var dobra := centro + direcao * raio * 0.38 + direcao.rotated(0.55) * raio * 0.12
					draw_line(centro, dobra, Color("#e5d76b", 0.92 * opacidade), maxf(2.0, raio * 0.025), true)
					draw_line(dobra, fim, Color("#a99cff", 0.88 * opacidade), maxf(1.5, raio * 0.018), true)
					draw_circle(fim, maxf(2.0, raio * 0.025), Color("#e7e1a0", 0.9 * opacidade))
				draw_circle(centro, raio * 0.16, Color("#b8a6ff", 0.42 * opacidade))
			"cratera_queimada":
				draw_circle(centro, raio, Color("#47302a", 0.40 * opacidade))
				draw_arc(centro, raio * 0.91, rotacao, rotacao + TAU, 72, Color("#1e2020", 0.88 * opacidade), maxf(3.0, raio * 0.045), true)
				draw_circle(centro, raio * 0.58, Color("#17191b", 0.78 * opacidade))
				draw_arc(centro, raio * 0.66, 0.0, TAU, 56, Color("#c45b35", 0.72 * opacidade), maxf(2.0, raio * 0.025), true)
				for brasa in range(9):
					var angulo := rotacao + TAU * float(brasa) / 9.0
					var ponto := centro + Vector2(cos(angulo), sin(angulo)) * raio * (0.35 + float(brasa % 3) * 0.15)
					draw_circle(ponto, maxf(2.0, raio * 0.025), Color("#ff9a4b", 0.82 * opacidade))
			_:
				var cor_base := Color("#55453d")
				if elemento == "fogo":
					cor_base = Color("#643b30")
				elif elemento == "gelo":
					cor_base = Color("#789ba6")
				elif elemento == "raio":
					cor_base = Color("#827b9e")
				draw_circle(centro, raio, Color(cor_base.r, cor_base.g, cor_base.b, 0.38 * opacidade))
				draw_arc(centro, raio * 0.94, 0.0, TAU, 72, Color("#25282a", 0.82 * opacidade), maxf(2.0, raio * 0.025), true)
				draw_arc(centro, raio * 0.62, 0.0, TAU, 56, Color(cor_base.r, cor_base.g, cor_base.b, 0.88 * opacidade), maxf(2.0, raio * 0.018), true)
				draw_circle(centro, raio * 0.28, Color("#1c2022", 0.72 * opacidade))
				for rachadura in range(8):
					var angulo := rotacao + TAU * float(rachadura) / 8.0
					var direcao := Vector2(cos(angulo), sin(angulo))
					draw_line(centro + direcao * raio * 0.30, centro + direcao * raio * (0.72 + float(rachadura % 3) * 0.06), Color("#242729", 0.82 * opacidade), maxf(2.0, raio * 0.018), true)
		_desenhar_vestigios_marca(centro, raio, tipo, rotacao, opacidade, str(marca.get("id", indice)))

func _desenhar_vestigios_marca(centro: Vector2, raio: float, tipo: String, rotacao: float, opacidade: float, identificador: String) -> void:
	# Padrão determinístico: os mesmos vestígios aparecem em todos os redraws e clientes.
	var semente: int = absi(hash(identificador))
	var quantidade_pedras := clampi(int(raio / 18.0), 5, 18)
	var cor_pedra := Color("#625b52", 0.92 * opacidade)
	var cor_luz := Color("#a49a85", 0.78 * opacidade)
	if tipo == "cicatriz_alagada":
		cor_pedra = Color("#526e70", 0.82 * opacidade)
		cor_luz = Color("#9abbb2", 0.68 * opacidade)
	elif tipo == "solo_congelado":
		cor_pedra = Color("#8db7c5", 0.88 * opacidade)
		cor_luz = Color("#e0f7fa", 0.82 * opacidade)
	elif tipo == "solo_eletrificado":
		cor_pedra = Color("#625b83", 0.90 * opacidade)
		cor_luz = Color("#c0b4ff", 0.80 * opacidade)
	elif tipo == "cratera_queimada":
		cor_pedra = Color("#393432", 0.96 * opacidade)
		cor_luz = Color("#80604d", 0.74 * opacidade)
	elif tipo == "fissura_tectonica":
		cor_pedra = Color("#51483f", 0.96 * opacidade)
		cor_luz = Color("#a18a70", 0.78 * opacidade)
	for i in range(quantidade_pedras):
		var angulo := rotacao + float(i) * 2.399963 + float((semente >> (i % 16)) & 7) * 0.11
		var fracao := 0.34 + float((semente + i * 37) % 59) / 100.0
		var distancia := raio * minf(fracao, 0.91)
		var ponto := centro + Vector2(cos(angulo), sin(angulo)) * distancia
		var tamanho := clampf(raio * (0.018 + float((semente + i * 13) % 9) * 0.002), 2.5, 13.0)
		var inclina := Vector2(cos(angulo + 0.8), sin(angulo + 0.8)) * tamanho
		draw_colored_polygon(PackedVector2Array([ponto - inclina + Vector2(-tamanho * 0.35, tamanho * 0.2), ponto + Vector2(0, -tamanho), ponto + inclina, ponto + Vector2(tamanho * 0.35, tamanho * 0.55)]), cor_pedra)
		draw_line(ponto + Vector2(-tamanho * 0.25, -tamanho * 0.35), ponto + Vector2(tamanho * 0.25, tamanho * 0.12), cor_luz, 1.5, true)
	# Troncos tombados surgem em impactos físicos; a orientação também é fixa por marca.
	if tipo == "cratera_queimada" or tipo == "fissura_tectonica" or tipo == "cratera_elemental":
		var troncos := 2 if raio >= 100.0 else 1
		for arvore in range(troncos):
			var angulo_arvore := rotacao + float(arvore) * PI * 0.72 + float((semente >> (arvore * 3)) & 3) * 0.16
			var direcao_arvore := Vector2(cos(angulo_arvore), sin(angulo_arvore))
			var base := centro + direcao_arvore * raio * (0.18 + float(arvore) * 0.16)
			var ponta := base + direcao_arvore.rotated(0.16) * raio * 0.30
			var cor_tronco := Color("#302722", 0.96 * opacidade) if tipo == "cratera_queimada" else Color("#594735", 0.94 * opacidade)
			draw_line(base, ponta, cor_tronco, clampf(raio * 0.035, 3.0, 9.0), true)
			draw_line(ponta, ponta + direcao_arvore.rotated(0.75) * raio * 0.10, cor_tronco, 2.5, true)
			draw_line(ponta - direcao_arvore * raio * 0.08, ponta - direcao_arvore * raio * 0.08 + direcao_arvore.rotated(-0.85) * raio * 0.11, cor_tronco, 2.0, true)
			draw_line(base + direcao_arvore * raio * 0.08, base + direcao_arvore * raio * 0.08 + direcao_arvore.rotated(1.1) * raio * 0.07, cor_tronco, 2.0, true)
	# Sedimento, gelo quebrado e carvão deixam a superfície coerente com o elemento.
	if tipo == "cicatriz_alagada":
		for detrito in range(4):
			var angulo_detrito := rotacao + float(detrito) * TAU / 4.0
			var raiz := centro + Vector2(cos(angulo_detrito), sin(angulo_detrito)) * raio * 0.48
			draw_line(raiz, raiz + Vector2(cos(angulo_detrito + 0.9), sin(angulo_detrito + 0.9)) * raio * 0.10, Color("#9ab6a0", 0.76 * opacidade), 2.0, true)
	elif tipo == "solo_congelado":
		for lasca in range(5):
			var angulo_lasca := rotacao + float(lasca) * TAU / 5.0
			var lasca_base := centro + Vector2(cos(angulo_lasca), sin(angulo_lasca)) * raio * 0.52
			var lasca_ponta := lasca_base + Vector2(cos(angulo_lasca + 0.4), sin(angulo_lasca + 0.4)) * raio * 0.09
			draw_line(lasca_base, lasca_ponta, Color("#d6f6ff", 0.84 * opacidade), 3.0, true)
	elif tipo == "cratera_queimada":
		for carvao in range(6):
			var angulo_carvao := rotacao + float(carvao) * TAU / 6.0
			var carvao_pos := centro + Vector2(cos(angulo_carvao), sin(angulo_carvao)) * raio * 0.72
			draw_circle(carvao_pos, maxf(2.0, raio * 0.018), Color("#211d1b", 0.92 * opacidade))

func _obter_zona_devastada() -> Dictionary:
	var zona = estado_serpente_publico.get("zonaDevastada", {})
	return zona if zona is Dictionary else {}

func _zona_devastada_ativa() -> bool:
	var zona := _obter_zona_devastada()
	if zona.is_empty():
		return false
	var recuperacao_unix := int(zona.get("recuperacaoUnix", 0))
	return recuperacao_unix <= 0 or int(Time.get_unix_time_from_system()) < recuperacao_unix

func _ponto_atingido_pelo_sopro(ponto_visual: Vector2) -> bool:
	var zona := _obter_zona_devastada()
	if zona.is_empty() or not _zona_devastada_ativa():
		return false
	var ponto_mundo := ponto_visual + Vector2(0.0, 400.0)
	var centro := Vector2(float(zona.get("x", 0.0)), float(zona.get("y", 0.0)))
	var raio := clampf(float(zona.get("raio", 0.0)), 0.0, 2000.0)
	if raio <= 0.0 or ponto_mundo.distance_to(centro) > raio:
		return false
	# Aurelia permanece protegida mesmo se uma expansão futura alcançar sua muralha.
	return ponto_mundo.distance_to(Vector2(1260.0, 1010.0)) > 230.0

func _desenhar_sopro_e_devastacao_serpente() -> void:
	var ataque: Dictionary = estado_serpente_publico.get("ataquePreparando", {})
	var cabeca := Vector2(1200.0, 80.0)
	var centro_impacto := Vector2(1200.0, 285.0)
	var agora := int(Time.get_unix_time_from_system())
	var instante_devastacao := int(estado_serpente_publico.get("ultimaDevastacaoUnix", 0))
	var tempo_impacto := float(agora - instante_devastacao) + fposmod(float(Time.get_ticks_msec()), 1000.0) / 1000.0
	var preparando := str(ataque.get("id", "")) == "sopro_primordial"
	if preparando:
		var pulso := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.012)
		var largura := 62.0 + pulso * 48.0
		var cone := PackedVector2Array([cabeca + Vector2(-18, 0), centro_impacto + Vector2(-largura, 0), centro_impacto + Vector2(largura, 0), cabeca + Vector2(18, 0)])
		draw_colored_polygon(cone, Color("#ff4b20", 0.20 + pulso * 0.18))
		draw_polyline(PackedVector2Array([cabeca, centro_impacto + Vector2(-largura, 0)]), Color("#ffd36b", 0.9), 7.0, true)
		draw_polyline(PackedVector2Array([cabeca, centro_impacto + Vector2(largura, 0)]), Color("#ff8b3d", 0.9), 7.0, true)
		draw_circle(cabeca + Vector2(0, 24), 24.0 + pulso * 12.0, Color("#fff0b0", 0.28))
		for i in range(20):
			var fator := float(i) / 20.0
			var pos := cabeca.lerp(centro_impacto, fator)
			pos.x += sin(float(i) * 2.1 + float(Time.get_ticks_msec()) * 0.009) * largura * fator
			draw_circle(pos, 2.5 + pulso * 2.0, Color("#ffe7a1", 0.88))
	if bool(estado_serpente_publico.get("cenarioDevastado", false)) and _zona_devastada_ativa():
		# A zona externa queimada apaga a vegetação; o núcleo mantém crateras e rocha vitrificada.
		draw_circle(centro_impacto, 480.0, Color("#282321", 0.24))
		draw_arc(centro_impacto, 478.0, 0.0, TAU, 120, Color("#6e4030", 0.52), 13.0, true)
		draw_circle(centro_impacto, 205.0, Color("#171b1d", 0.72))
		draw_circle(centro_impacto, 164.0, Color("#4a2923", 0.72))
		draw_circle(centro_impacto, 112.0, Color("#211e20", 0.82))
		draw_arc(centro_impacto, 205.0, 0.0, TAU, 80, Color("#d65b36", 0.82), 8.0, true)
		draw_arc(centro_impacto, 164.0, 0.0, TAU, 72, Color("#f09a4c", 0.55), 4.0, true)
		for i in range(12):
			var angulo := TAU * float(i) / 12.0
			var direcao := Vector2(cos(angulo), sin(angulo))
			var inicio := centro_impacto + direcao * 95.0
			var fim := centro_impacto + direcao * (178.0 + float(i % 4) * 9.0)
			draw_line(inicio, fim, Color("#0e1518", 0.95), 7.0, true)
			draw_circle(fim, 9.0 + float(i % 3) * 3.0, Color("#65534a", 0.96))
		for i in range(26):
			var angulo := float(i) * 2.399963
			var distancia := 58.0 + float((i * 47) % 145)
			var pedra := centro_impacto + Vector2(cos(angulo), sin(angulo)) * distancia
			var tamanho := 5.0 + float(i % 5) * 2.0
			draw_colored_polygon(PackedVector2Array([pedra + Vector2(-tamanho, tamanho * 0.35), pedra + Vector2(-1, -tamanho), pedra + Vector2(tamanho, tamanho * 0.5)]), Color("#51443d", 0.96))
		if tempo_impacto >= 0.0 and tempo_impacto < 4.0:
			var progresso := clampf(tempo_impacto / 4.0, 0.0, 1.0)
			var raio_onda := 35.0 + progresso * 390.0
			var opacidade := 1.0 - progresso
			draw_circle(centro_impacto, 90.0 * (1.0 - progresso) + 8.0, Color(1.0, 0.72, 0.38, 0.16 * opacidade))
			draw_arc(centro_impacto, raio_onda, 0.0, TAU, 96, Color(1.0, 0.68, 0.32, 0.9 * opacidade), 13.0 * (1.0 - progresso) + 2.0, true)
			draw_arc(centro_impacto, raio_onda * 0.82, 0.0, TAU, 96, Color(1.0, 0.91, 0.64, 0.55 * opacidade), 4.0, true)
			for i in range(24):
				var angulo := TAU * float(i) / 24.0
				var direcao := Vector2(cos(angulo), sin(angulo))
				var deslocamento := direcao * (progresso * (150.0 + float((i * 31) % 110)))
				var detrito := centro_impacto + deslocamento
				draw_colored_polygon(PackedVector2Array([detrito + Vector2(-5, 3), detrito + Vector2(0, -10), detrito + Vector2(7, 4)]), Color(0.78, 0.62, 0.45, opacidade))
		if tempo_impacto >= 0.0 and tempo_impacto < 5.0:
			for i in range(10):
				var fase := fposmod(tempo_impacto * 0.7 + float(i) * 0.13, 1.0)
				var fumaca := centro_impacto + Vector2(sin(float(i) * 4.0 + tempo_impacto) * 65.0, -fase * 105.0)
				draw_circle(fumaca, 9.0 + fase * 19.0, Color("#667078", 0.20 * (1.0 - fase)))

 
func _desenhar_rios_regiao_inicial() -> void:
	# Rio sinuoso liga as terras altas ao lago e segue para a costa sul.
	var curva_rio := Curve2D.new()
	curva_rio.bake_interval = 12.0
	var pontos_rio := PackedVector2Array([
		Vector2(1460, 790), Vector2(1510, 850), Vector2(1550, 920),
		Vector2(1590, 1010), Vector2(1610, 1110), Vector2(1595, 1230),
		Vector2(1555, 1350), Vector2(1530, 1450)
	])
	for i in range(pontos_rio.size()):
		var anterior: Vector2 = pontos_rio[maxi(i - 1, 0)]
		var seguinte: Vector2 = pontos_rio[mini(i + 1, pontos_rio.size() - 1)]
		var tangente := (seguinte - anterior) * 0.22
		curva_rio.add_point(pontos_rio[i], -tangente, tangente)
	var rio := curva_rio.get_baked_points()
	# Margens orgânicas em camadas, antes do leito, dão profundidade à água.
	draw_polyline(rio, Color("#344d3e", 0.42), 34.0, true)
	draw_polyline(rio, Color("#8b9b70", 0.68), 27.0, true)
	draw_polyline(rio, Color("#315b60"), 23.0, true)
	draw_polyline(rio, Color("#6da5a0"), 14.0, true)
	draw_polyline(rio, Color("#a5c9b5", 0.55), 3.0, true)
	# Pedrinhas e tufos fixos nas margens, evitando padrão perfeitamente regular.
	for i in range(24):
		var segmento := i % (rio.size() - 1)
		var t_margem := float((i * 37) % 91) / 100.0
		var ponto_margem := rio[segmento].lerp(rio[segmento + 1], t_margem)
		var direcao_margem := (rio[segmento + 1] - rio[segmento]).normalized()
		var normal_margem := Vector2(-direcao_margem.y, direcao_margem.x)
		var lado_margem := 1.0 if i % 2 == 0 else -1.0
		var detalhe_margem := ponto_margem + normal_margem * lado_margem * (18.0 + float(i % 4) * 3.0)
		if i % 3 == 0:
			draw_circle(detalhe_margem, 2.0 + float(i % 3), Color("#b2aa82", 0.82))
		else:
			draw_line(detalhe_margem, detalhe_margem + Vector2(3.0, -5.0), Color("#82945e", 0.78), 2.0, true)
	# Filetes de luz deslocam-se pelo rio para comunicar correnteza.
	for i in range(13):
		var progresso := fposmod(tempo_animacao_agua * 0.075 + float(i) / 13.0, 1.0)
		var indice := mini(int(progresso * float(rio.size() - 1)), rio.size() - 2)
		var ponto_corrente := rio[indice].lerp(rio[indice + 1], fposmod(progresso * float(rio.size() - 1), 1.0))
		var direcao := (rio[indice + 1] - rio[indice]).normalized()
		var lateral := Vector2(-direcao.y, direcao.x) * sin(tempo_animacao_agua * 1.8 + float(i)) * 3.0
		draw_line(ponto_corrente + lateral, ponto_corrente + lateral + direcao * 9.0, Color("#c0ddd0", 0.48), 2.0, true)
	# Reflexos da lua e das luzes próximas aparecem apenas após o pôr do sol.
	var periodo_agua := "dia"
	if is_instance_valid(ceu_mundo):
		periodo_agua = str(ceu_mundo.contexto.get("periodo", "dia"))
	# Usa o mesmo fade contínuo do céu: o reflexo nasce no crepúsculo
	# e enfraquece suavemente na madrugada, sem saltos entre períodos.
	var brilho_noturno := 0.0
	if is_instance_valid(ceu_mundo):
		brilho_noturno = 0.72 * ceu_mundo.intensidade_noturna_visual
	if brilho_noturno > 0.0:
		var fase_lunar := "lua_cheia"
		var evento_lunar_id := "nenhum"
		if is_instance_valid(ceu_mundo):
			fase_lunar = str(ceu_mundo.contexto.get("faseLunar", "lua_cheia"))
			var evento_lunar: Dictionary = ceu_mundo.contexto.get("eventoCeleste", {})
			evento_lunar_id = str(evento_lunar.get("id", "nenhum")).to_lower()
		# A fase controla a força do reflexo; o evento colore a luz refletida.
		var intensidade_fase := 1.0
		match fase_lunar:
			"lua_nova": intensidade_fase = 0.08
			"lua_crescente", "lua_minguante": intensidade_fase = 0.38
			"quarto_crescente", "quarto_minguante": intensidade_fase = 0.52
			"lua_gibosa_crescente", "lua_gibosa_minguante": intensidade_fase = 0.78
			"lua_cheia": intensidade_fase = 1.0
		var cor_lunar := Color("#d9e8ff")
		if periodo_agua == "crepusculo" and evento_lunar_id == "nenhum":
			cor_lunar = Color("#f4ad78")
		if "lua_de_sangue" in evento_lunar_id or "sangue" in evento_lunar_id:
			cor_lunar = Color("#e65b62")
		elif "lua_azul" in evento_lunar_id or "azul" in evento_lunar_id:
			cor_lunar = Color("#78bfff")
		elif "eclipse" in evento_lunar_id:
			cor_lunar = Color("#7771a8")
		elif "superlua" in evento_lunar_id or "super_lua" in evento_lunar_id:
			cor_lunar = Color("#fff0c2")
		if "eclipse" in evento_lunar_id and ("sangue" in evento_lunar_id):
			cor_lunar = cor_lunar.lerp(Color("#a83c59"), 0.52)
		elif "eclipse" in evento_lunar_id and ("azul" in evento_lunar_id):
			cor_lunar = cor_lunar.lerp(Color("#485eaf"), 0.48)
		if "aurora_arcana" in evento_lunar_id:
			cor_lunar = cor_lunar.lerp(Color("#65e0bd"), 0.34)
		var intensidade_evento := 1.0
		if "eclipse" in evento_lunar_id:
			intensidade_evento = 0.58
		elif "superlua" in evento_lunar_id or "super_lua" in evento_lunar_id:
			intensidade_evento = 1.24
		var forca_reflexo := brilho_noturno * intensidade_fase * intensidade_evento
		for reflexo in range(22):
			var progresso_reflexo := fposmod(tempo_animacao_agua * 0.035 + float(reflexo) / 22.0, 1.0)
			var indice_reflexo := mini(int(progresso_reflexo * float(rio.size() - 1)), rio.size() - 2)
			var ponto_reflexo := rio[indice_reflexo].lerp(rio[indice_reflexo + 1], fposmod(progresso_reflexo * float(rio.size() - 1), 1.0))
			var direcao_reflexo := (rio[indice_reflexo + 1] - rio[indice_reflexo]).normalized()
			var normal_reflexo := Vector2(-direcao_reflexo.y, direcao_reflexo.x)
			var largura_reflexo := 2.0 + float(reflexo % 4)
			var cintilacao := 0.55 + 0.45 * sin(tempo_animacao_agua * 1.7 + float(reflexo) * 1.9)
			var cor_reflexo := Color(cor_lunar.r, cor_lunar.g, cor_lunar.b, clampf(forca_reflexo * cintilacao * 0.46, 0.0, 0.82))
			draw_line(ponto_reflexo - normal_reflexo * largura_reflexo, ponto_reflexo + normal_reflexo * largura_reflexo, cor_reflexo, 1.5, true)

func _desenhar_margem_oceano() -> void:
	# A máscara circular continua apenas como limite de segurança para apagar
	# resíduos do terreno legado; ela não deve parecer a costa do continente.
	var centro := Geometria.CENTRO_MUNDO
	var raio_interno := Geometria.RAIO_TERRA + 2.0
	var raio_externo := 1800.0
	for i in range(96):
		var a0 := TAU * float(i) / 96.0
		var a1 := TAU * float(i + 1) / 96.0
		draw_colored_polygon(PackedVector2Array([
			centro + Vector2(cos(a0), sin(a0)) * raio_interno,
			centro + Vector2(cos(a0), sin(a0)) * raio_externo,
			centro + Vector2(cos(a1), sin(a1)) * raio_externo,
			centro + Vector2(cos(a1), sin(a1)) * raio_interno
		]), Color("#173b49"))

	# Recoloca as costas reais por cima da máscara: areia, água rasa e espuma
	# acompanham cada enseada e cada promontório, em vez de formar um círculo.
	for continente in Geometria.obter_continentes_mini_versao():
		var pontos: PackedVector2Array = continente.get("pontos", PackedVector2Array())
		if pontos.size() < 4:
			continue
		var contorno := pontos.duplicate()
		contorno.append(pontos[0])
		draw_polyline(contorno, Color("#0b2934", 0.94), 38.0, true)
		draw_polyline(contorno, Color("#b99a6b", 0.98), 27.0, true)
		draw_polyline(contorno, Color("#6fa9a3", 0.86), 17.0, true)
		draw_polyline(contorno, Color("#e6d8b1", 0.76), 5.0, true)

		# Pequenas cristas de onda ficam sempre no lado marítimo da costa.
		var centro_massa := Vector2.ZERO
		for ponto in pontos:
			centro_massa += ponto
		centro_massa /= float(pontos.size())
		for indice in range(0, pontos.size(), 8):
			var a := pontos[indice]
			var b := pontos[(indice + 1) % pontos.size()]
			var tangente := (b - a).normalized()
			if tangente.length_squared() < 0.001:
				continue
			var normal := Vector2(-tangente.y, tangente.x)
			var meio := (a + b) * 0.5
			if normal.dot(meio - centro_massa) < 0.0:
				normal = -normal
			var fase := 0.5 + 0.5 * sin(tempo_animacao_agua * 1.35 + float(indice) * 0.73)
			var origem_onda := meio + normal * (27.0 + fase * 5.0)
			var comprimento := 8.0 + float(indice % 4) * 2.0
			var crista := tangente * comprimento
			draw_line(origem_onda - crista, origem_onda + crista, Color(0.72, 0.88, 0.86, 0.22 + fase * 0.20), 2.0, true)
			draw_line(origem_onda + normal * 5.0 - crista * 0.55, origem_onda + normal * 5.0 + crista * 0.55, Color(0.78, 0.91, 0.88, 0.12 + fase * 0.12), 1.0, true)


func _desenhar_marcos_visuais_biomas() -> void:
	# Marcos estáticos e autorais dão identidade aos biomas sem gerar entulho aleatório.
	# As posições abaixo estão em coordenadas absolutas do mundo compartilhado.
	var marcos_gelidos := [
		{"posicao": Vector2(1100.0, 455.0), "escala": 0.40, "rotacao": -0.045},
		{"posicao": Vector2(1425.0, 500.0), "escala": 0.48, "rotacao": 0.025},
		{"posicao": Vector2(1550.0, 685.0), "escala": 0.38, "rotacao": 0.055}
	]
	for marco in marcos_gelidos:
		_desenhar_marco_bioma(MONOLITO_GELIDO, marco["posicao"], marco["escala"], marco["rotacao"], Color("#e6f5f4"))

	# Vestígios de uma civilização soterrada: dois conjuntos, com escalas distintas.
	var ruinas_ancestrais := [
		{"posicao": Vector2(510.0, 1570.0), "escala": 0.58, "rotacao": -0.035},
		{"posicao": Vector2(760.0, 1800.0), "escala": 0.44, "rotacao": 0.075}
	]
	for ruina in ruinas_ancestrais:
		_desenhar_marco_bioma(RUINA_ANCESTRAL, ruina["posicao"], ruina["escala"], ruina["rotacao"], Color("#f4dfb7"))

	# Cristais umbrais em pequenos agrupamentos, longe dos corredores principais.
	var cristais_umbrais := [
		{"posicao": Vector2(1790.0, 1340.0), "escala": 0.44, "rotacao": -0.06},
		{"posicao": Vector2(2040.0, 1510.0), "escala": 0.54, "rotacao": 0.035},
		{"posicao": Vector2(1950.0, 1710.0), "escala": 0.40, "rotacao": 0.08}
	]
	for cristal in cristais_umbrais:
		_desenhar_marco_bioma(CRISTAL_UMBRAL, cristal["posicao"], cristal["escala"], cristal["rotacao"], Color("#eee7ff"))


func _desenhar_marco_bioma(textura: Texture2D, posicao_mundo: Vector2, escala: float, rotacao: float, tonalidade: Color) -> void:
	if textura == null or escala <= 0.0:
		return
	var tamanho_textura := Vector2(textura.get_size())
	var tamanho_mundo := tamanho_textura * escala
	# A sombra de contato fica no chão; o sprite conserva a base no ponto cartográfico.
	var ponto_visual := posicao_mundo - Vector2(0.0, 400.0)
	draw_ellipse(ponto_visual + Vector2(0.0, 3.0), tamanho_mundo.x * 0.39, tamanho_mundo.x * 0.105, Color("#17202a", 0.30))
	draw_set_transform(posicao_mundo, rotacao, Vector2.ONE * escala)
	draw_texture_rect(textura, Rect2(Vector2(-tamanho_textura.x * 0.5, -tamanho_textura.y), tamanho_textura), false, tonalidade)
	draw_set_transform(Vector2(0.0, 400.0), 0.0, Vector2.ONE)


func _desenhar_terreno() -> void:
	# O solo usa textura contínua; os detalhes de vegetação ficam nas posições autorais do Tiled.
	# Textura do chão fica abaixo da água, preservando a leitura do lago.
	# A textura do chão já é aplicada dentro dos polígonos de cada continente.
	# Lago ao norte da capital.
	draw_circle(Vector2(1530, 420), 155, Color("#426f78"))
	draw_circle(Vector2(1530, 420), 137, Color("#568894"))
	# Ondulações suaves do lago, animadas localmente sem depender do servidor.
	for i in range(7):
		var fase := fposmod(tempo_animacao_agua * 0.32 + float(i) / 7.0, 1.0)
		var raio_onda := 22.0 + fase * 96.0
		var centro_onda := Vector2(1530.0 + sin(float(i) * 2.1 + tempo_animacao_agua * 0.18) * 43.0, 420.0 + cos(float(i) * 1.7 + tempo_animacao_agua * 0.15) * 35.0)
		var alfa := 0.24 * (1.0 - fase)
		draw_arc(centro_onda, raio_onda, 0.15, 2.55, 32, Color(0.70, 0.88, 0.82, alfa), 2.0, true)
	# Reflexos do lago usam a mesma fase e o mesmo evento lunar do rio.
	var periodo_lago := "dia"
	var fase_lunar_lago := "lua_cheia"
	var evento_lunar_lago := "nenhum"
	if is_instance_valid(ceu_mundo):
		periodo_lago = str(ceu_mundo.contexto.get("periodo", "dia"))
		fase_lunar_lago = str(ceu_mundo.contexto.get("faseLunar", "lua_cheia"))
		var evento_lago: Dictionary = ceu_mundo.contexto.get("eventoCeleste", {})
		evento_lunar_lago = str(evento_lago.get("id", "nenhum")).to_lower()
	# O lago acompanha exatamente a transição luminosa do céu.
	var brilho_lago := 0.0
	if is_instance_valid(ceu_mundo):
		brilho_lago = 0.72 * ceu_mundo.intensidade_noturna_visual
	var cor_lago := Color("#d9e8ff")
	if periodo_lago == "crepusculo" and evento_lunar_lago == "nenhum":
		cor_lago = Color("#f4ad78")
	if "sangue" in evento_lunar_lago:
		cor_lago = Color("#e65b62")
	elif "azul" in evento_lunar_lago:
		cor_lago = Color("#78bfff")
	elif "eclipse" in evento_lunar_lago:
		cor_lago = Color("#7771a8")
	elif "superlua" in evento_lunar_lago or "super_lua" in evento_lunar_lago:
		cor_lago = Color("#fff0c2")
	if "aurora_arcana" in evento_lunar_lago:
		cor_lago = cor_lago.lerp(Color("#65e0bd"), 0.34)
	var forca_lago := brilho_lago
	match fase_lunar_lago:
		"lua_nova": forca_lago *= 0.08
		"lua_crescente", "lua_minguante": forca_lago *= 0.38
		"quarto_crescente", "quarto_minguante": forca_lago *= 0.52
		"lua_gibosa_crescente", "lua_gibosa_minguante": forca_lago *= 0.78
	for i in range(11):
		var x_reflexo := 1450.0 + float((i * 37) % 155)
		var y_reflexo := 365.0 + float((i * 23) % 105) + sin(tempo_animacao_agua * 1.1 + float(i)) * 2.2
		var largura_reflexo := 5.0 + float(i % 4) * 2.0
		var cintilacao_lago := 0.55 + 0.45 * sin(tempo_animacao_agua + float(i))
		var alfa_lago := 0.22 + 0.10 * sin(tempo_animacao_agua + float(i))
		if brilho_lago > 0.0:
			var cor_reflexo_lago := Color(cor_lago.r, cor_lago.g, cor_lago.b, clampf(forca_lago * cintilacao_lago * 0.42, 0.0, 0.78))
			draw_line(Vector2(x_reflexo, y_reflexo), Vector2(x_reflexo + largura_reflexo, y_reflexo - 1.0), cor_reflexo_lago, 1.8, true)
		else:
			draw_line(Vector2(x_reflexo, y_reflexo), Vector2(x_reflexo + largura_reflexo, y_reflexo - 1.0), Color("#c3ded0", alfa_lago), 1.5, true)

func _obter_marca_terreno_no_ponto(ponto_visual: Vector2) -> Dictionary:
	var ponto_mundo := ponto_visual + Vector2(0.0, 400.0)
	var agora := int(Time.get_unix_time_from_system())
	var melhor: Dictionary = {}
	var maior_influencia := 0.0
	var marcas: Array = estado_serpente_publico.get("marcasDestruicao", [])
	for marca in marcas:
		if not (marca is Dictionary):
			continue
		var expira := int(marca.get("expiraUnix", 0))
		var criado := int(marca.get("criadoUnix", 0))
		if expira <= agora or expira <= criado:
			continue
		var centro := Vector2(float(marca.get("x", 0.0)), float(marca.get("y", 0.0)))
		var raio := clampf(float(marca.get("raio", 24.0)), 12.0, 900.0)
		var distancia := ponto_mundo.distance_to(centro)
		if distancia > raio:
			continue
		var duracao_total := maxi(1, expira - criado)
		var progresso_recuperacao := clampf(float(agora - criado) / float(duracao_total), 0.0, 1.0)
		var intensidade_temporal := 1.0 - smoothstep(0.0, 1.0, progresso_recuperacao)
		var influencia := (1.0 - distancia / raio) * intensidade_temporal
		if influencia > maior_influencia:
			maior_influencia = influencia
			melhor = marca.duplicate(false)
			melhor["influenciaVisual"] = influencia
	return melhor


func _desenhar_biomas() -> void:
	# Floresta Arcana: árvores ilustradas em vez de copas geométricas repetidas.
	# A distribuição é determinística para manter o mesmo cenário em todos os clientes.
	for i in range(46):
		var x := 280.0 + float((i * 83) % 500)
		var y := 110.0 + float((i * 137) % 1120)
		var ponto := Vector2(x, y)
		if ponto.distance_to(Vector2(1260, 610)) < 330.0:
			continue
		if _ponto_atingido_pelo_sopro(ponto):
			continue
		var escala := 0.78 + float((i * 7) % 6) * 0.105
		var marca_solo := _obter_marca_terreno_no_ponto(ponto)
		var tipo_marca := str(marca_solo.get("tipo", ""))
		var influencia := float(marca_solo.get("influenciaVisual", 0.0))
		if tipo_marca == "fissura_tectonica" and influencia > 0.52:
			continue
		var textura_arvore: Texture2D = _obter_textura_arvore_arcana(i)
		var tamanho := Vector2(82.0, 82.0) * escala
		# Sombra suave e copa ilustrada dão volume sem recorrer a círculos como árvore.
		draw_set_transform(ponto + Vector2(0.0, 400.0), 0.0, Vector2(1.0, 0.72))
		draw_circle(Vector2(0.0, 12.0), 34.0 * escala, Color("#17271f", 0.24))
		draw_set_transform(Vector2(0.0, 400.0), 0.0, Vector2.ONE)
		var destino := Rect2(ponto - Vector2(tamanho.x * 0.5, tamanho.y * 0.62), tamanho)
		draw_texture_rect(textura_arvore, destino, false)
		if i % 3 == 0:
			draw_texture_rect(VEGETACAO_ARCANA, Rect2(ponto + Vector2(-25.0, 17.0) * escala, Vector2(50.0, 38.0) * escala), false)
		# As cicatrizes elementais alteram a leitura da vegetação sem apagar a arte-base.
		if influencia > 0.08:
			var tom := Color("#d17a4d", 0.30) if tipo_marca == "cratera_queimada" else Color("#b9e8f2", 0.28) if tipo_marca == "solo_congelado" else Color("#a99cff", 0.26) if tipo_marca == "solo_eletrificado" else Color("#72b9b0", 0.24)
			draw_circle(ponto + Vector2(0.0, 2.0), 29.0 * escala, Color(tom.r, tom.g, tom.b, influencia * tom.a))
	# Pedras, samambaias e flores mantêm a escala do chão entre as copas.
	for i in range(58):
		var ponto := Vector2(255.0 + float((i * 113 + 37) % 560), 95.0 + float((i * 173 + 19) % 1160))
		if ponto.distance_to(Vector2(1260, 610)) < 330.0 or _ponto_atingido_pelo_sopro(ponto):
			continue
		var escala_detalhe := 0.52 + float(i % 3) * 0.12
		match i % 4:
			0:
				draw_texture_rect(PEDRA_ARCANA, Rect2(ponto + Vector2(-23.0, -17.0) * escala_detalhe, Vector2(46.0, 36.0) * escala_detalhe), false)
			1:
				draw_texture_rect(SAMAMBAIA_ARCANA, Rect2(ponto + Vector2(-28.0, -39.0) * escala_detalhe, Vector2(56.0, 48.0) * escala_detalhe), false)
			2:
				draw_texture_rect(FLORES_LUNARES, Rect2(ponto + Vector2(-27.0, -33.0) * escala_detalhe, Vector2(54.0, 44.0) * escala_detalhe), false)
			_:
				draw_texture_rect(FUNGOS_ARCANOS, Rect2(ponto + Vector2(-28.0, -37.0) * escala_detalhe, Vector2(56.0, 44.0) * escala_detalhe), false)


func _desenhar_floresta_detalhada() -> void:
	# A iluminação do chão acompanha o mesmo relógio global usado pelo céu e pelo HUD.
	var periodo_luz := "dia"
	if is_instance_valid(ceu_mundo):
		periodo_luz = str(ceu_mundo.contexto.get("periodo", "dia"))
	var cor_dia := Color("#e8e0aa")
	var cor_crepusculo := Color("#f0a16e")
	var cor_noite := Color("#91a9df")
	var cor_madrugada := Color("#a4b7dc")
	var fator_noite := 0.0
	if is_instance_valid(ceu_mundo):
		fator_noite = ceu_mundo.intensidade_noturna_visual
	var cor_luz := cor_dia.lerp(cor_noite, fator_noite)
	var intensidade_luz := lerpf(1.0, 0.24, fator_noite)
	# O crepúsculo adiciona calor sem substituir abruptamente a luz natural.
	if periodo_luz == "crepusculo":
		cor_luz = cor_luz.lerp(cor_crepusculo, 0.42)
	elif periodo_luz == "madrugada":
		cor_luz = cor_luz.lerp(cor_madrugada, 0.24)
	# A folhagem recebe apenas uma tonalidade ambiente sutil: a arte original
	# continua legível, mas as copas não parecem iluminadas pelo sol à meia-noite.
	var cor_folhagem := Color.WHITE.lerp(Color("#9aaecb"), fator_noite * 0.34)
	var cor_subbosque := Color.WHITE.lerp(Color("#8195ad"), fator_noite * 0.24)
	if periodo_luz == "crepusculo":
		cor_folhagem = cor_folhagem.lerp(Color("#e6a16f"), 0.13)
		cor_subbosque = cor_subbosque.lerp(Color("#d49a70"), 0.08)
	var evento_floresta := ""
	if is_instance_valid(ceu_mundo):
		var dados_evento: Dictionary = ceu_mundo.contexto.get("eventoCeleste", {})
		evento_floresta = str(dados_evento.get("id", "")).to_lower()
	if fator_noite > 0.05:
		if "sangue" in evento_floresta:
			cor_folhagem = cor_folhagem.lerp(Color("#b97878"), 0.18)
		elif "azul" in evento_floresta:
			cor_folhagem = cor_folhagem.lerp(Color("#779ed0"), 0.20)
		elif "eclipse" in evento_floresta:
			cor_folhagem = cor_folhagem.lerp(Color("#8b7da9"), 0.18)
		elif "aurora" in evento_floresta:
			cor_folhagem = cor_folhagem.lerp(Color("#75bda0"), 0.16)
	# Luz filtrada pelas copas muda de cor e intensidade conforme manhã, tarde e noite.
	for luz in range(14):
		var centro_luz := Vector2(805.0 + float((luz * 173 + 59) % 650), 755.0 + float((luz * 127 + 43) % 680))
		if centro_luz.distance_to(Vector2(1190.0, 1120.0)) < 245.0 or centro_luz.distance_to(Vector2(1260.0, 610.0)) < 365.0:
			continue
		var fase_luz := tempo_animacao_agua * 0.32 + float(luz) * 1.71
		var pulsacao_luz := 0.78 + 0.22 * sin(fase_luz)
		var largura_luz := 28.0 + float(luz % 4) * 9.0
		draw_set_transform(centro_luz + Vector2(0.0, 400.0), float(luz % 5) * 0.31, Vector2(1.0, 0.38))
		draw_circle(Vector2.ZERO, largura_luz * 1.65, Color(cor_luz, 0.025 * pulsacao_luz * intensidade_luz))
		draw_circle(Vector2(-3.0, -2.0), largura_luz, Color(cor_luz, 0.045 * pulsacao_luz * intensidade_luz))
		draw_circle(Vector2(4.0, 1.0), largura_luz * 0.52, Color(cor_luz.lightened(0.12), 0.035 * pulsacao_luz * intensidade_luz))
		draw_set_transform(Vector2(0.0, 400.0), 0.0, Vector2.ONE)
	# Distribuição em grupos irregulares: maior densidade no interior, corredores livres na clareira.
	for i in range(96):
		var x := 748.0 + float((i * 137 + 29) % 735)
		var y := 672.0 + float((i * 211 + 71) % 790)
		var ponto := Vector2(x, y)
		if ponto.distance_to(Vector2(1190.0, 1120.0)) < 220.0 or ponto.distance_to(Vector2(1260.0, 610.0)) < 355.0:
			continue
		if _ponto_atingido_pelo_sopro(ponto):
			continue
		# Variação mais ampla de porte cria primeiro plano e árvores distantes.
		var escala := 0.68 + float((i * 11) % 9) * 0.105
		var textura_arvore: Texture2D = _obter_textura_arvore_arcana(i)
		var tamanho_arvore := Vector2(88.0, 94.0) * escala
		var destino_arvore := Rect2(Vector2(-tamanho_arvore.x * 0.5, -tamanho_arvore.y * 0.68), tamanho_arvore)
		# Sombra projetada da copa sobre o chão, alongada na direção da luz.
		var deslocamento_sombra := Vector2(18.0, 29.0) * escala
		draw_set_transform(ponto + deslocamento_sombra + Vector2(0.0, 400.0), 0.0, Vector2(1.12, 0.43))
		draw_texture_rect(textura_arvore, destino_arvore, false, Color("#101b17", 0.28))
		draw_set_transform(Vector2(0.0, 400.0), 0.0, Vector2.ONE)
		draw_ellipse(ponto + Vector2(2.0, 20.0) * escala, 39.0 * escala, 17.0 * escala, Color("#14231b", 0.32))
		# A silhueta escura deslocada separa a copa do fundo; a textura iluminada vem por cima.
		draw_set_transform(ponto + Vector2(0.0, 400.0), 0.0, Vector2(1.035, 1.035))
		draw_texture_rect(textura_arvore, destino_arvore.grow(2.0), false, Color("#17271f", 0.52))
		draw_set_transform(Vector2(0.0, 400.0), 0.0, Vector2.ONE)
		# A copa oscila poucos graus; sombra e base permanecem estáveis.
		var fase_vento := tempo_animacao_agua * 0.72 + float(i) * 1.37
		var inclinacao_copa := sin(fase_vento) * 0.018 + sin(fase_vento * 0.47) * 0.008
		draw_set_transform(ponto + Vector2(0.0, 400.0), inclinacao_copa, Vector2.ONE)
		draw_texture_rect(textura_arvore, destino_arvore, false, cor_folhagem)
		draw_set_transform(Vector2(0.0, 400.0), 0.0, Vector2.ONE)
		# Vegetação baixa encobre parte do pé e recebe a mesma luz ambiente.
		if i % 3 == 0:
			draw_texture_rect(VEGETACAO_ARCANA, Rect2(ponto + Vector2(-34.0, 19.0) * escala, Vector2(68.0, 50.0) * escala), false, cor_subbosque)
	for i in range(144):
		var ponto := Vector2(720.0 + float((i * 97 + 13) % 820), 700.0 + float((i * 163 + 41) % 760))
		if ponto.distance_to(Vector2(1190.0, 1120.0)) < 150.0 or ponto.distance_to(Vector2(1260.0, 610.0)) < 345.0:
			continue
		var escala_detalhe := 0.58 + float(i % 5) * 0.085
		match i % 4:
			0:
				draw_texture_rect(VEGETACAO_ARCANA, Rect2(ponto + Vector2(-25.0, -20.0) * escala_detalhe, Vector2(50.0, 42.0) * escala_detalhe), false, cor_subbosque)
			1:
				draw_texture_rect(SAMAMBAIA_ARCANA, Rect2(ponto + Vector2(-30.0, -42.0) * escala_detalhe, Vector2(60.0, 52.0) * escala_detalhe), false, cor_subbosque)
			2:
				draw_texture_rect(FLORES_LUNARES, Rect2(ponto + Vector2(-28.0, -34.0) * escala_detalhe, Vector2(56.0, 46.0) * escala_detalhe), false, cor_subbosque)
			_:
				draw_texture_rect(PEDRA_ARCANA, Rect2(ponto + Vector2(-28.0, -21.0) * escala_detalhe, Vector2(56.0, 42.0) * escala_detalhe), false, cor_subbosque)
	var periodo_bosque := "dia"
	if is_instance_valid(ceu_mundo):
		periodo_bosque = str(ceu_mundo.contexto.get("periodo", "dia"))
	var intensidade_vaga_lumes := 0.0
	if is_instance_valid(ceu_mundo):
		intensidade_vaga_lumes = ceu_mundo.intensidade_noturna_visual
	if periodo_bosque == "crepusculo":
		intensidade_vaga_lumes = maxf(intensidade_vaga_lumes, 0.35)
	for i in range(15):
		var ponto := Vector2(850.0 + float((i * 79) % 560), 760.0 + float((i * 113) % 620))
		if ponto.distance_to(Vector2(1190.0, 1120.0)) < 235.0:
			continue
		# Esporos durante o dia; à noite, pequenos vaga-lumes âmbar e esverdeados.
		var fase_esporo := tempo_animacao_agua * 0.34 + float(i) * 2.1
		var deslocamento_esporo := Vector2(sin(fase_esporo) * 5.0, cos(fase_esporo * 0.7) * 7.0)
		var alfa_esporo := 0.48 + 0.24 * sin(fase_esporo * 1.3)
		if intensidade_vaga_lumes > 0.0:
			var fase_vaga_lume := tempo_animacao_agua * 1.6 + float(i) * 2.37
			var pulso_vaga_lume := 0.35 + 0.65 * (0.5 + 0.5 * sin(fase_vaga_lume))
			var brilho_vaga_lume := intensidade_vaga_lumes * pulso_vaga_lume
			var pos_vaga_lume := ponto + deslocamento_esporo * 1.8 + Vector2(sin(fase_vaga_lume * 0.45) * 9.0, cos(fase_vaga_lume * 0.62) * 11.0)
			var cor_bio_lume := Color("#b9e78a")
			if "sangue" in evento_floresta:
				cor_bio_lume = Color("#e68b83")
			elif "azul" in evento_floresta or "eclipse" in evento_floresta:
				cor_bio_lume = Color("#91b9ed")
			elif "aurora" in evento_floresta:
				cor_bio_lume = Color("#8ce4c0")
			draw_circle(pos_vaga_lume, 8.0, Color(cor_bio_lume, 0.055 * brilho_vaga_lume))
			draw_circle(pos_vaga_lume, 2.1, Color(cor_bio_lume.lightened(0.16), 0.78 * brilho_vaga_lume))
		else:
			draw_circle(ponto + deslocamento_esporo, 2.0 + float(i % 3), Color(0.61, 0.77, 0.54, 0.32 * alfa_esporo))
			draw_circle(ponto + deslocamento_esporo + Vector2(3, -4), 1.2, Color(0.85, 0.91, 0.66, 0.72 * alfa_esporo))


	# Camadas de sub-bosque: samambaias, troncos caídos e fungos em pequenos grupos.
	for i in range(26):
		var base := Vector2(790.0 + float((i * 173 + 47) % 700), 735.0 + float((i * 127 + 89) % 690))
		if base.distance_to(Vector2(1190.0, 1120.0)) < 245.0 or base.distance_to(Vector2(1260.0, 610.0)) < 360.0:
			continue
		var escala_moita := 0.72 + float(i % 5) * 0.12
		draw_texture_rect(SAMAMBAIA_ARCANA, Rect2(base + Vector2(-34.0, -45.0) * escala_moita, Vector2(68.0, 58.0) * escala_moita), false, cor_subbosque)
	for i in range(11):
		var tronco := Vector2(835.0 + float((i * 191 + 63) % 610), 820.0 + float((i * 149 + 17) % 560))
		if tronco.distance_to(Vector2(1190.0, 1120.0)) < 275.0 or tronco.distance_to(Vector2(1260.0, 610.0)) < 370.0:
			continue
		var fim_tronco := tronco + Vector2(22.0 + float(i % 4) * 5.0, -7.0 + float(i % 3) * 4.0)
		var escala_tronco := 0.72 + float(i % 4) * 0.11
		draw_set_transform(tronco + Vector2(0.0, 400.0), (fim_tronco - tronco).angle(), Vector2.ONE * escala_tronco)
		draw_texture_rect(TRONCO_CAIDO_ARCANO, Rect2(-56.0, -31.0, 112.0, 62.0), false, cor_subbosque)
		draw_set_transform(Vector2(0.0, 400.0), 0.0, Vector2.ONE)
	for i in range(17):
		var cogumelo := Vector2(820.0 + float((i * 113 + 31) % 660), 760.0 + float((i * 181 + 53) % 650))
		if cogumelo.distance_to(Vector2(1190.0, 1120.0)) < 255.0 or cogumelo.distance_to(Vector2(1260.0, 610.0)) < 365.0:
			continue
		var escala_fungo := 0.72 + float(i % 4) * 0.14
		draw_texture_rect(FUNGOS_ARCANOS, Rect2(cogumelo + Vector2(-31.0, -44.0) * escala_fungo, Vector2(62.0, 50.0) * escala_fungo), false, cor_subbosque)



func _criar_interface_portas_estabelecimentos() -> void:
	var camada := CanvasLayer.new()
	camada.name = "InterfacePortasEstabelecimentos"
	camada.layer = 25
	add_child(camada)
	botao_entrada_estabelecimento = Button.new()
	botao_entrada_estabelecimento.name = "EntrarEstabelecimento"
	botao_entrada_estabelecimento.anchor_left = 1.0
	botao_entrada_estabelecimento.anchor_right = 1.0
	botao_entrada_estabelecimento.anchor_top = 1.0
	botao_entrada_estabelecimento.anchor_bottom = 1.0
	botao_entrada_estabelecimento.offset_left = -166.0
	botao_entrada_estabelecimento.offset_right = -18.0
	botao_entrada_estabelecimento.offset_top = -74.0
	botao_entrada_estabelecimento.offset_bottom = -24.0
	botao_entrada_estabelecimento.custom_minimum_size = Vector2(148.0, 50.0)
	botao_entrada_estabelecimento.text = "Entrar"
	botao_entrada_estabelecimento.visible = false
	botao_entrada_estabelecimento.add_theme_font_size_override("font_size", 12)
	botao_entrada_estabelecimento.add_theme_color_override("font_color", Color("#f4dfb2"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#18231f", 0.96)
	normal.border_color = Color("#b99a5b", 0.92)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(10)
	normal.content_margin_left = 8
	normal.content_margin_right = 8
	normal.content_margin_top = 5
	normal.content_margin_bottom = 5
	botao_entrada_estabelecimento.add_theme_stylebox_override("normal", normal)
	var pressionado := normal.duplicate() as StyleBoxFlat
	pressionado.bg_color = Color("#30443a", 0.98)
	botao_entrada_estabelecimento.add_theme_stylebox_override("pressed", pressionado)
	botao_entrada_estabelecimento.add_theme_stylebox_override("hover", pressionado)
	botao_entrada_estabelecimento.pressed.connect(_solicitar_entrada_estabelecimento_proximo)
	camada.add_child(botao_entrada_estabelecimento)


func _atualizar_interacao_estabelecimentos() -> void:
	if not is_instance_valid(jogador):
		return
	if not estabelecimento_atual_id.is_empty():
		if is_instance_valid(apresentacao_interior):
			apresentacao_interior.call("atualizar_posicao_local", jogador.global_position)
			if not aguardando_transicao_estabelecimento and bool(apresentacao_interior.call("esta_na_area_de_saida", jogador.global_position)):
				_solicitar_saida_estabelecimento()
		elif is_instance_valid(botao_entrada_estabelecimento):
			# Recuperação visível quando a apresentação do interior falha e a
			# tentativa automática de retorno ao mundo é recusada pelo servidor.
			botao_entrada_estabelecimento.visible = true
			botao_entrada_estabelecimento.disabled = aguardando_transicao_estabelecimento
			botao_entrada_estabelecimento.text = "Retornando ao mundo..." if aguardando_transicao_estabelecimento else "Tentar sair"
			return
		if is_instance_valid(botao_entrada_estabelecimento):
			botao_entrada_estabelecimento.visible = false
		return
	if aguardando_transicao_estabelecimento or not is_instance_valid(botao_entrada_estabelecimento):
		return
	var melhor_id := ""
	var menor_distancia := SISTEMA_TRANSICOES_ESTABELECIMENTOS.DISTANCIA_MAXIMA_PORTA_2D
	for id in SISTEMA_ESTABELECIMENTOS_AURELIA.listar_ids():
		var porta: Vector2 = SISTEMA_ESTABELECIMENTOS_AURELIA.obter_posicao_porta_mundo_2d(id)
		var distancia := jogador.global_position.distance_to(porta)
		if distancia <= menor_distancia:
			menor_distancia = distancia
			melhor_id = id
	estabelecimento_proximo_id = melhor_id
	botao_entrada_estabelecimento.visible = not melhor_id.is_empty()
	if not melhor_id.is_empty():
		var dados := SISTEMA_ESTABELECIMENTOS_AURELIA.obter_estabelecimento(melhor_id)
		botao_entrada_estabelecimento.text = "Entrar · " + str(dados.get("nome", "Estabelecimento"))


func _solicitar_entrada_estabelecimento_proximo() -> void:
	if aguardando_transicao_estabelecimento:
		return
	if not estabelecimento_atual_id.is_empty():
		if not is_instance_valid(apresentacao_interior):
			_solicitar_saida_estabelecimento()
		return
	if estabelecimento_proximo_id.is_empty():
		return
	aguardando_transicao_estabelecimento = true
	botao_entrada_estabelecimento.disabled = true
	jogador.set_physics_process(false)
	RedeMultiplayer.solicitar_entrar_estabelecimento(estabelecimento_proximo_id)


func _solicitar_saida_estabelecimento() -> void:
	if estabelecimento_atual_id.is_empty() or aguardando_transicao_estabelecimento:
		return
	aguardando_transicao_estabelecimento = true
	jogador.set_physics_process(false)
	RedeMultiplayer.solicitar_sair_estabelecimento()


func _ao_resultado_transicao_estabelecimento(sucesso: bool, mensagem: String, id: String, posicao: Vector2) -> void:
	if not aguardando_transicao_estabelecimento:
		return
	aguardando_transicao_estabelecimento = false
	if not sucesso:
		var precisa_recuperar_interior := not estabelecimento_atual_id.is_empty() and not is_instance_valid(apresentacao_interior)
		# Sem interior renderizado, não liberar movimento sobre uma tela sem
		# mundo. Mantém um botão para repetir a saída validada pelo servidor.
		jogador.set_physics_process(not precisa_recuperar_interior)
		if is_instance_valid(botao_entrada_estabelecimento):
			botao_entrada_estabelecimento.disabled = false
			botao_entrada_estabelecimento.text = "Tentar sair" if precisa_recuperar_interior else mensagem
			botao_entrada_estabelecimento.visible = precisa_recuperar_interior or estabelecimento_atual_id.is_empty()
		push_warning("Transição de estabelecimento recusada: " + mensagem)
		return
	if estabelecimento_atual_id.is_empty():
		estabelecimento_atual_id = id
		# Ao entrar, suspende o terreno e o SubViewport regional: o interior
		# passa a ser a única apresentação 3D ativa nesta sessão.
		if not definir_apresentacao_25d_ativa(false):
			push_error("Não foi possível suspender a apresentação regional antes de abrir o interior.")
			jogador.set_physics_process(false)
			aguardando_transicao_estabelecimento = true
			RedeMultiplayer.solicitar_sair_estabelecimento()
			return
		jogador.global_position = posicao
		jogador.definir_modo_interior(true)
		jogador.set_physics_process(true)
		if not _abrir_apresentacao_interior(id):
			push_error("O servidor autorizou a entrada, mas a apresentação 3D não pôde ser criada. Solicitando retorno seguro.")
			jogador.set_physics_process(false)
			aguardando_transicao_estabelecimento = true
			RedeMultiplayer.solicitar_sair_estabelecimento()
			return
		if is_instance_valid(botao_entrada_estabelecimento):
			botao_entrada_estabelecimento.visible = false
	else:
		if id != estabelecimento_atual_id:
			push_warning("O servidor confirmou uma saída de estabelecimento diferente do interior atual.")
			return
		if is_instance_valid(apresentacao_interior):
			apresentacao_interior.call("desmontar")
			apresentacao_interior.queue_free()
		apresentacao_interior = null
		estabelecimento_atual_id = ""
		jogador.definir_modo_interior(false)
		jogador.global_position = posicao
		# Reativa o vínculo visual do mesmo ator/peer no registro exterior
		# antes de revelar novamente a região 2.5D.
		jogador.set_physics_process(true)
		if is_instance_valid(apresentacao_mundo_25d) and apresentacao_mundo_25d.has_method("revalidar_registros_exteriores"):
			apresentacao_mundo_25d.call("revalidar_registros_exteriores")
		if is_instance_valid(apresentacao_mundo_25d) and apresentacao_mundo_25d.has_method("conectar_ator_jogador_2d"):
			if not bool(apresentacao_mundo_25d.call("conectar_ator_jogador_2d", jogador)):
				push_error("Não foi possível restaurar a identidade visual do protagonista no exterior.")
		if not definir_apresentacao_25d_ativa(true, true):
			push_error("O jogador saiu do interior, mas a apresentação regional 2.5D precisa ser retentada.")
		snapshot_interior_pendente.clear()
		if is_instance_valid(botao_entrada_estabelecimento):
			botao_entrada_estabelecimento.disabled = false


func _abrir_apresentacao_interior(id: String) -> bool:
	var nova_apresentacao := APRESENTACAO_INTERIOR.new() as CanvasLayer
	add_child(nova_apresentacao)
	# Exterior e interior compartilham o mesmo registro de identidade visual;
	# a transição muda o ambiente da representação, não a identidade do ator.
	if is_instance_valid(apresentacao_mundo_25d) and apresentacao_mundo_25d.has_method("obter_registro_entidades_visuais_25d"):
		nova_apresentacao.call("definir_registro_entidades_visuais", apresentacao_mundo_25d.call("obter_registro_entidades_visuais_25d"))
	if not bool(nova_apresentacao.call("configurar", id, jogador)):
		nova_apresentacao.queue_free()
		return false
	apresentacao_interior = nova_apresentacao
	if not nova_apresentacao.interacao_servico_solicitada.is_connected(_ao_interacao_servico_interior):
		nova_apresentacao.interacao_servico_solicitada.connect(_ao_interacao_servico_interior)
	var camada_loja := get_node_or_null("InterfaceLojaAurelia") as CanvasLayer
	if is_instance_valid(camada_loja):
		camada_loja.layer = 120
	if not snapshot_interior_pendente.is_empty():
		apresentacao_interior.call("atualizar_snapshot", snapshot_interior_pendente)
	return true



func _ao_interacao_servico_interior(id: String) -> void:
	if id != estabelecimento_atual_id:
		return
	if id != "aurelia_clinica" and is_instance_valid(painel_clinica):
		painel_clinica.visible = false
	if id == "aurelia_clinica":
		painel_clinica.visible = true
		texto_estado_clinica.text = "Restauração completa de vida e mana por 25 Bronzhar."
		botao_tratamento_clinica.disabled = tratamento_clinica_pendente
		return
	if id == "aurelia_ferraria":
		var interface_mochila := get_node_or_null("InterfaceInventarioEquipamentos")
		if interface_mochila == null or not interface_mochila.has_method("abrir_oficina"):
			push_warning("A interface da Ferraria não está disponível.")
			return
		if not bool(interface_mochila.call("abrir_oficina")):
			push_warning("A bancada da Ferraria ainda não está ao alcance.")
		return
	if id == "aurelia_guilda":
		npc_missoes_atual = "orven_guilda"
		var camada_missoes := get_node_or_null("InteracaoViajanteClareira") as CanvasLayer
		if is_instance_valid(camada_missoes):
			camada_missoes.layer = 115
		painel_viajante_clareira.anchor_left = 0.5
		painel_viajante_clareira.anchor_right = 0.5
		painel_viajante_clareira.offset_left = -158.0
		painel_viajante_clareira.offset_right = 158.0
		painel_viajante_clareira.visible = true
		texto_viajante_clareira.text = "Orven organiza os contratos da guilda."
		_solicitar_missoes_viajante()
		return
	if id == "aurelia_biblioteca":
		_abrir_dialogo_biblioteca_aurelia()
		return
	if id == "aurelia_estalagem":
		_abrir_dialogo_estalagem_aurelia()
		return
	if id in ["aurelia_mercado_armas", "aurelia_mercado_armaduras", "aurelia_alquimia"]:
		servico_loja_aberto = true
		modo_venda_loja_aurelia = false
		botao_alternar_modo_loja_aurelia.visible = id in ["aurelia_mercado_armas", "aurelia_mercado_armaduras"]
		botao_alternar_modo_loja_aurelia.text = "Vender materiais"
		texto_estado_loja_aurelia.text = "Comércio de " + str(SISTEMA_ESTABELECIMENTOS_AURELIA.obter_estabelecimento(id).get("nome", "Aurélia"))
		_reconstruir_lista_loja_aurelia()
		_preparar_botoes_loja_aurelia()
		painel_loja_aurelia.visible = true
		return
	push_warning("O NPC está posicionado; os serviços deste estabelecimento ainda aguardam integração funcional: " + id)


func _abrir_dialogo_biblioteca_aurelia() -> void:
	if not is_instance_valid(janela_biblioteca_aurelia):
		janela_biblioteca_aurelia = Window.new()
		janela_biblioteca_aurelia.name = "BibliotecaConhecimentoAurelia"
		janela_biblioteca_aurelia.title = "Biblioteca de Aurélia • Selen"
		janela_biblioteca_aurelia.size = Vector2i(540, 420)
		janela_biblioteca_aurelia.min_size = Vector2i(360, 300)
		var coluna := VBoxContainer.new()
		coluna.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		coluna.add_theme_constant_override("separation", 8)
		janela_biblioteca_aurelia.add_child(coluna)
		var introducao := Label.new()
		introducao.text = "Consulte os volumes ou pesquise assuntos conhecidos."
		introducao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		coluna.add_child(introducao)
		campo_pesquisa_biblioteca = LineEdit.new()
		campo_pesquisa_biblioteca.placeholder_text = "Pesquisar: floresta, colossal, eclipse..."
		campo_pesquisa_biblioteca.text_submitted.connect(func(_texto: String) -> void: _pesquisar_conhecimento_biblioteca())
		coluna.add_child(campo_pesquisa_biblioteca)
		var botao_pesquisar := Button.new()
		botao_pesquisar.text = "Pesquisar conhecimento"
		botao_pesquisar.pressed.connect(_pesquisar_conhecimento_biblioteca)
		coluna.add_child(botao_pesquisar)
		texto_resultado_biblioteca = RichTextLabel.new()
		texto_resultado_biblioteca.size_flags_vertical = Control.SIZE_EXPAND_FILL
		texto_resultado_biblioteca.fit_content = false
		texto_resultado_biblioteca.scroll_active = true
		texto_resultado_biblioteca.bbcode_enabled = true
		coluna.add_child(texto_resultado_biblioteca)
		add_child(janela_biblioteca_aurelia)
	_pesquisar_conhecimento_biblioteca()
	janela_biblioteca_aurelia.popup_centered(Vector2i(540, 420))


func _pesquisar_conhecimento_biblioteca() -> void:
	if not is_instance_valid(texto_resultado_biblioteca):
		return
	var termo := campo_pesquisa_biblioteca.text if is_instance_valid(campo_pesquisa_biblioteca) else ""
	var resultados: Array[Dictionary] = SISTEMA_CONHECIMENTO_BIBLIOTECA.pesquisar(termo)
	if resultados.is_empty():
		texto_resultado_biblioteca.text = "Selen não encontrou um volume com esse assunto. Tente palavras como floresta, criaturas, Aurélia ou eclipse."
		return
	var conteudo := ""
	for livro in resultados:
		conteudo += "[b]" + str(livro.get("titulo", "Volume sem título")) + "[/b]\n"
		conteudo += str(livro.get("conteudo", "")) + "\n\n"
	texto_resultado_biblioteca.text = conteudo


func _abrir_dialogo_estalagem_aurelia() -> void:
	if not is_instance_valid(dialogo_estalagem_aurelia):
		dialogo_estalagem_aurelia = ConfirmationDialog.new()
		dialogo_estalagem_aurelia.name = "DialogoEstalagemAurelia"
		dialogo_estalagem_aurelia.title = "Estalagem de Aurélia"
		dialogo_estalagem_aurelia.get_ok_button().text = "Descansar"
		dialogo_estalagem_aurelia.add_button("Conversar com Mira", false, "socializar")
		dialogo_estalagem_aurelia.confirmed.connect(_solicitar_descanso_estalagem)
		dialogo_estalagem_aurelia.custom_action.connect(_ao_socializar_estalagem)
		add_child(dialogo_estalagem_aurelia)
	dialogo_estalagem_aurelia.dialog_text = "Mira oferece um lugar tranquilo para recuperar as forças.\n\nAo descansar, sua vida e mana serão restauradas. O pedido é validado pelo servidor e respeita o intervalo de descanso."
	dialogo_estalagem_aurelia.popup_centered(Vector2i(440, 240))


func _ao_socializar_estalagem(acao: String) -> void:
	if acao != "socializar" or not is_instance_valid(dialogo_estalagem_aurelia):
		return
	dialogo_estalagem_aurelia.dialog_text = "Mira sorri enquanto organiza as mesas.\n\n\"Aurélia parece tranquila hoje, mas a Floresta Arcana nunca dorme. Já ouvi viajantes dizerem que as criaturas mudam quando a lua se transforma. Se voltar de uma expedição, venha contar o que encontrou.\""
	dialogo_estalagem_aurelia.popup_centered(Vector2i(440, 240))


func _solicitar_descanso_estalagem() -> void:
	if aguardando_descanso_clareira:
		return
	if RedeMultiplayer.estado != RedeMultiplayer.EstadoConexao.CONECTADO and RedeMultiplayer.estado != RedeMultiplayer.EstadoConexao.SERVIDOR:
		dialogo_estalagem_aurelia.dialog_text = "A estalagem só pode registrar seu descanso enquanto você estiver conectado ao mundo compartilhado."
		dialogo_estalagem_aurelia.popup_centered(Vector2i(440, 200))
		return
	aguardando_descanso_clareira = true
	descanso_estalagem_pendente = true
	dialogo_estalagem_aurelia.dialog_text = "Mira prepara o quarto. Aguardando confirmação do servidor..."
	RedeMultiplayer.solicitar_descanso_clareira()


func _ao_snapshot_interior_estabelecimento(estado: Dictionary) -> void:
	var id := str(estado.get("estabelecimento_id", ""))
	if id.is_empty():
		return
	var jogadores_snapshot: Array = estado.get("jogadores", []).duplicate(true)
	# O snapshot de rede contém dados serializáveis; a referência ao ator remoto
	# autoritativo é anexada localmente para o registro visual nunca apontar
	# para um proxy de apresentação como se fosse a origem de jogo.
	for indice in range(jogadores_snapshot.size()):
		if not (jogadores_snapshot[indice] is Dictionary):
			continue
		var peer_snapshot := int(jogadores_snapshot[indice].get("peer_id", 0))
		var ator_remoto: Node2D = jogadores_remotos.get(peer_snapshot) as Node2D
		if is_instance_valid(ator_remoto):
			jogadores_snapshot[indice]["ator_autoritativo"] = ator_remoto
	snapshot_interior_pendente = jogadores_snapshot
	if id == estabelecimento_atual_id and is_instance_valid(apresentacao_interior):
		apresentacao_interior.call("atualizar_snapshot", snapshot_interior_pendente)


func _atualizar_proximidade_oficina() -> void:
	var interface_mochila := get_node_or_null("InterfaceInventarioEquipamentos")
	if interface_mochila == null or not interface_mochila.has_method("definir_oficina_disponivel") or not is_instance_valid(jogador):
		return
	var perto_da_bancada := SISTEMA_ACESSO_OFICINA_INTERIOR.esta_no_alcance(estabelecimento_atual_id, jogador.global_position)
	interface_mochila.definir_oficina_disponivel(perto_da_bancada)

func _desenhar_clareira_inicial() -> void:
	var centro := Vector2(1190.0, 1120.0)
	# A textura vetorial tem a mesma proporção do terreno e bordas irregulares transparentes.
	draw_texture_rect(CLAREIRA_SOLO, Rect2(centro + Vector2(-220.0, -165.0), Vector2(440.0, 330.0)), false)
	# O prado termina em vegetação e terreno natural; não existe trilha marcada.
	# Abrigos, fogueira e bancada mantêm os pontos de interação já utilizados pelo jogo.
	_desenhar_abrigo_clareira(centro + Vector2(-94, -35), 0.9, ABRIGO_CLAREIRA)
	_desenhar_abrigo_clareira(centro + Vector2(88, -56), 0.78, ABRIGO_CLAREIRA_02)
	_desenhar_abrigo_clareira(centro + Vector2(8, 88), 0.72, ABRIGO_CLAREIRA_03)
	draw_texture_rect(FOGUEIRA_CLAREIRA, Rect2(centro + Vector2(-38, -15), Vector2(76, 76)), false)
	var bancada := Vector2(130.0, 390.0)
	draw_rect(Rect2(centro + bancada + Vector2(-34.0, -9.0), Vector2(68.0, 18.0)), Color("#59402c"))
	draw_rect(Rect2(centro + bancada + Vector2(-38.0, -17.0), Vector2(76.0, 10.0)), Color("#a98252"))
	draw_line(centro + bancada + Vector2(-25.0, 7.0), centro + bancada + Vector2(-25.0, 28.0), Color("#493728"), 5.0)
	draw_line(centro + bancada + Vector2(25.0, 7.0), centro + bancada + Vector2(25.0, 28.0), Color("#493728"), 5.0)
	var fonte_bancada := ThemeDB.fallback_font
	if fonte_bancada != null:
		draw_string(fonte_bancada, centro + bancada + Vector2(-64.0, -27.0), "BANCADA DOS VIAJANTES", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#f0dfb6"))


func _desenhar_abrigo_clareira(centro: Vector2, escala: float, textura: Texture2D) -> void:
	if textura == null or escala <= 0.0:
		return
	var tamanho := Vector2(96.0, 80.0) * escala
	var destino := Rect2(centro - Vector2(tamanho.x * 0.5, tamanho.y * 0.62), tamanho)
	# Cada abrigo tem silhueta própria, mantendo o ponto de interação no mesmo lugar.
	draw_texture_rect(textura, destino, false)

func _desenhar_elipse_aurelia(centro_elipse: Vector2, raio_x: float, raio_y: float, cor: Color) -> void:
	# CanvasItem não possui draw_ellipse; desenhamos o canteiro como polígono suave.
	var pontos := PackedVector2Array()
	for indice_ponto in range(20):
		var angulo := TAU * float(indice_ponto) / 20.0
		pontos.append(centro_elipse + Vector2(cos(angulo) * raio_x, sin(angulo) * raio_y))
	draw_colored_polygon(pontos, cor)


func _desenhar_aurelia() -> void:
	var centro := Vector2(1260.0, 610.0)
	draw_circle(centro + Vector2(0, 15), 210.0, Color("#1c3029", 0.42))
	draw_circle(centro, 196.0, Color("#354a3e", 0.62))
	_desenhar_muralha_aurelia(centro)

	# Quatro avenidas principais ligam os portões à praça; ruas secundárias
	# quebram a simetria radial e formam pequenos bairros habitáveis.
	for indice in range(4):
		var angulo := TAU * float(indice) / 4.0
		var direcao := Vector2(cos(angulo), sin(angulo))
		draw_line(centro + direcao * 72.0, centro + direcao * 170.0, Color("#bca77e", 0.9), 13.0, true)
		draw_line(centro + direcao * 74.0, centro + direcao * 170.0, Color("#e1c99b", 0.48), 3.0, true)
	var ruas_bairros: Array[PackedVector2Array] = [
		PackedVector2Array([centro + Vector2(-58, -112), centro + Vector2(-112, -142), centro + Vector2(-154, -112)]),
		PackedVector2Array([centro + Vector2(58, -112), centro + Vector2(112, -142), centro + Vector2(154, -108)]),
		PackedVector2Array([centro + Vector2(-64, 112), centro + Vector2(-118, 142), centro + Vector2(-154, 108)]),
		PackedVector2Array([centro + Vector2(64, 112), centro + Vector2(118, 142), centro + Vector2(154, 112)])
	]
	for rua in ruas_bairros:
		draw_polyline(rua, Color("#bca77e", 0.72), 7.0, true)
		draw_polyline(rua, Color("#e1c99b", 0.34), 1.8, true)

	# Casas em quadras assimétricas, com pequenas diferenças de escala.
	# Os espaços centrais e os quatro acessos permanecem livres para circulação.
	var quadras: Array[Vector2] = [
		Vector2(-126, -132), Vector2(-42, -157), Vector2(54, -151), Vector2(139, -118),
		Vector2(151, -28), Vector2(132, 91), Vector2(58, 151), Vector2(-42, 158),
		Vector2(-132, 119), Vector2(-157, 26), Vector2(-145, -66), Vector2(-76, -82),
		Vector2(78, -78), Vector2(83, 83), Vector2(-78, 84), Vector2(158, 45)
	]
	for i in range(quadras.size()):
		var escala := 0.76 + float((i * 3) % 5) * 0.065
		_desenhar_casa_aurelia(centro + quadras[i], escala, i)

	for i in range(8):
		# Torres ficam entre os quatro portões, reforçando a leitura defensiva.
		var angulo := TAU * (float(i) + 0.5) / 8.0
		var pos := centro + Vector2(cos(angulo), sin(angulo)) * 184.0
		draw_texture_rect(TORRE_AURELIA, Rect2(pos + Vector2(-18, -23), Vector2(36, 48)), false)

	# Praça pavimentada em torno do castelo, com borda de pedra e canteiros baixos.
	draw_circle(centro, 76.0, Color("#283b32", 0.52))
	draw_arc(centro, 77.0, 0.0, TAU, 64, Color("#d2bd91", 0.48), 3.0, true)
	draw_arc(centro, 68.0, 0.0, TAU, 64, Color("#8c9872", 0.34), 1.5, true)
	for indice_canteiro in range(4):
		var angulo_canteiro := TAU * (float(indice_canteiro) + 0.5) / 4.0
		var pos_canteiro := centro + Vector2(cos(angulo_canteiro), sin(angulo_canteiro)) * 91.0
		_desenhar_elipse_aurelia(pos_canteiro, 13.0, 7.0, Color("#263e2d", 0.82))
		_desenhar_elipse_aurelia(pos_canteiro + Vector2(0, -1), 9.0, 4.5, Color("#69814a", 0.92))

	# Praça central: comércio e iluminação em escala menor que as construções.
	draw_texture_rect(BARRACA_MERCADO_AURELIA, Rect2(centro + Vector2(-116, -18), Vector2(62, 48)), false)
	draw_texture_rect(BARRACA_MERCADO_AURELIA, Rect2(centro + Vector2(54, -18), Vector2(62, 48)), false)
	for indice_luz in range(4):
		var direcao: Vector2 = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT][indice_luz]
		var pos_luz: Vector2 = centro + direcao * 207.0
		var pulsacao := 0.88 + 0.12 * sin(tempo_animacao_agua * 2.4 + float(indice_luz) * 1.7)
		# Halo quente e discreto: luz decorativa sem bloom pesado no celular.
		draw_circle(pos_luz, 29.0, Color(1.0, 0.66, 0.30, 0.055 * pulsacao))
		draw_circle(pos_luz, 17.0, Color(1.0, 0.72, 0.39, 0.085 * pulsacao))
		draw_texture_rect(LAMPIAO_AURELIA, Rect2(pos_luz + Vector2(-12, -18), Vector2(24, 35)), false)
	draw_texture_rect(CASTELO_AURELIA, Rect2(centro + Vector2(-58, -58), Vector2(116, 116)), false)


func _desenhar_muralha_aurelia(centro: Vector2) -> void:
	# Segmentos de pedra acompanham o anel da capital, deixando quatro acessos livres.
	var direcoes_portoes: Array[float] = [0.0, PI * 0.5, PI, PI * 1.5]
	for indice in range(64):
		var angulo := TAU * float(indice) / 64.0
		var reservado_para_portao := false
		for direcao in direcoes_portoes:
			if absf(wrapf(angulo - direcao, -PI, PI)) < 0.105:
				reservado_para_portao = true
				break
		if reservado_para_portao:
			continue
		var radial := Vector2(cos(angulo), sin(angulo))
		var posicao := centro + radial * 184.0
		draw_set_transform(posicao + Vector2(0.0, 400.0), angulo + PI * 0.5, Vector2(0.19, 0.34))
		draw_texture_rect(MURALHA_AURELIA, Rect2(-64.0, -32.0, 128.0, 64.0), false)
		draw_set_transform(Vector2(0.0, 400.0), 0.0, Vector2.ONE)
	for direcao in direcoes_portoes:
		var radial := Vector2(cos(direcao), sin(direcao))
		var posicao := centro + radial * 184.0
		draw_set_transform(posicao + Vector2(0.0, 400.0), direcao + PI * 0.5, Vector2(0.39, 0.39))
		draw_texture_rect(PORTAO_AURELIA, Rect2(-64.0, -56.0, 128.0, 112.0), false)
		draw_set_transform(Vector2(0.0, 400.0), 0.0, Vector2.ONE)


func _desenhar_casa_aurelia(centro: Vector2, escala: float, indice: int) -> void:
	var textura: Texture2D = CASA_AURELIA_01 if indice % 2 == 0 else CASA_AURELIA_02
	var tamanho := Vector2(78.0, 72.0) * escala
	# Sombra de contato em duas camadas para separar a casa do solo sem parecer flutuante.
	draw_set_transform(centro + Vector2(0.0, 414.0), 0.0, Vector2(1.34, 0.40))
	draw_circle(Vector2.ZERO, 34.0 * escala, Color("#17251d", 0.22))
	draw_circle(Vector2(0.0, -2.0), 26.0 * escala, Color("#101a16", 0.18))
	draw_set_transform(Vector2(0.0, 400.0), 0.0, Vector2.ONE)
	# Pedras de fundação visíveis apenas nas laterais, integrando paredes e terreno.
	for lado in [-1.0, 1.0]:
		var pedra := centro + Vector2(lado * 25.0, 17.0) * escala
		draw_ellipse(pedra + Vector2(0.0, 414.0), 5.0 * escala, 2.2 * escala, Color("#77735e", 0.66))
		draw_line(pedra + Vector2(-2.0, 413.0), pedra + Vector2(2.0, 413.0), Color("#c2b58e", 0.34), 1.0, true)
	# Base mais larga, beiral, porta e janelas permanecem legíveis na escala de exploração.
	var destino := Rect2(centro - Vector2(tamanho.x * 0.5, tamanho.y * 0.62), tamanho)
	draw_texture_rect(textura, destino, false)
	# Fumaça discreta em algumas chaminés: movimento local, sem custo de física.
	if indice % 5 == 0:
		var fase_fumaca := tempo_animacao_agua * 0.42 + float(indice) * 0.8
		for puff in range(3):
			var progresso := fposmod(fase_fumaca + float(puff) * 0.34, 1.0)
			var origem_fumaca := centro + Vector2(tamanho.x * 0.23, -tamanho.y * 0.67)
			var deslocamento_fumaca := Vector2(sin(fase_fumaca + float(puff)) * 3.0, -progresso * 13.0 * escala)
			var raio_fumaca := (2.0 + progresso * 2.0) * escala
			draw_circle(origem_fumaca + deslocamento_fumaca, raio_fumaca, Color("#d8d2bf", 0.16 * (1.0 - progresso)))


func _desenhar_rotulos() -> void:
	var fonte := ThemeDB.fallback_font
	if fonte == null:
		return
	draw_string(fonte, Vector2(1160, 365), "LAGO DE AURÉLIA", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#e5e7d0"))
	draw_string(fonte, Vector2(1175, 865), "AURÉLIA", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("#fff0cf"))
	draw_string(fonte, Vector2(250, 360), "FLORESTA ARCANA", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#d4e0bd"))
	draw_string(fonte, Vector2(1080, 1120), "CLAREIRA INICIAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#e5efc9"))


func _carregar_jogadores_remotos(lista: Array) -> void:
	for dados in lista:
		if dados is Dictionary and dados.has("id") and dados.has("posicao"):
			_adicionar_jogador_remoto(int(dados["id"]), dados["posicao"], dados.get("perfil", {}))

func _adicionar_jogador_remoto(id_jogador: int, posicao: Vector2, perfil_visual: Dictionary = {}) -> void:
	if jogadores_remotos.has(id_jogador):
		return
	var remoto := Node2D.new()
	remoto.name = "JogadorRemoto_%s" % id_jogador
	remoto.position = posicao
	var avatar_script = preload("res://scripts/avatar_personagem.gd")
	var avatar = avatar_script.new()
	avatar.name = "AvatarPersonagem"
	avatar.configurar(perfil_visual)
	vidas_visuais_remotas[id_jogador] = int(perfil_visual.get("vida", -1))
	remoto.add_child(avatar)
	var identificacao := Label.new()
	identificacao.name = "IdentificacaoSocial"
	identificacao.text = str(perfil_visual.get("nome", "Jogador %s" % id_jogador))
	identificacao.position = Vector2(-35, -28)
	identificacao.add_theme_font_size_override("font_size", 10)
	identificacao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	remoto.add_child(identificacao)

	# Área independente do desenho para toque no celular e clique no computador.
	var area_interacao := Area2D.new()
	area_interacao.name = "AreaInteracaoSocial"
	area_interacao.collision_layer = 2
	area_interacao.collision_mask = 0
	area_interacao.input_pickable = true
	var forma_toque := CollisionShape2D.new()
	var circulo_toque := CircleShape2D.new()
	circulo_toque.radius = 20.0
	forma_toque.shape = circulo_toque
	area_interacao.add_child(forma_toque)
	area_interacao.input_event.connect(_ao_tocar_jogador_remoto.bind(id_jogador))
	remoto.add_child(area_interacao)
	add_child(remoto)
	jogadores_remotos[id_jogador] = remoto
	if is_instance_valid(apresentacao_mundo_25d) and apresentacao_mundo_25d.has_method("registrar_jogador_remoto_2d"):
		if not bool(apresentacao_mundo_25d.call("registrar_jogador_remoto_2d", str(id_jogador), remoto, perfil_visual)):
			push_warning("O jogador remoto %s não foi registrado na apresentação 2.5D." % id_jogador)

func _ao_tocar_jogador_remoto(_viewport: Node, evento: InputEvent, _indice_forma: int, id_jogador: int) -> void:
	var toque_valido := false
	if evento is InputEventMouseButton:
		toque_valido = evento.button_index == MOUSE_BUTTON_LEFT and evento.pressed
	elif evento is InputEventScreenTouch:
		toque_valido = evento.pressed
	if not toque_valido or id_jogador == multiplayer.get_unique_id():
		return
	if is_instance_valid(interface_interacao_jogador):
		var remoto: Node2D = jogadores_remotos.get(id_jogador)
		if is_instance_valid(remoto):
			var identificacao := remoto.get_node_or_null("IdentificacaoSocial")
			var nome := str(identificacao.text) if identificacao is Label else "Jogador %d" % id_jogador
			interface_interacao_jogador.abrir(id_jogador, nome)


func _atualizar_perfil_visual_remoto(id_jogador: int, perfil_visual: Dictionary) -> void:
	if not jogadores_remotos.has(id_jogador):
		return
	var remoto: Node2D = jogadores_remotos[id_jogador]
	var avatar := remoto.get_node_or_null("AvatarPersonagem")
	var vida_anterior := int(vidas_visuais_remotas.get(id_jogador, perfil_visual.get("vida", -1)))
	var vida_atual := int(perfil_visual.get("vida", vida_anterior))
	if avatar != null:
		avatar.configurar(perfil_visual)
		if vida_anterior >= 0 and vida_atual < vida_anterior and avatar.has_method("reagir_a_dano"):
			var intensidade := clampf(float(vida_anterior - vida_atual) / 18.0, 0.35, 3.0)
			avatar.call("reagir_a_dano", intensidade, Vector2(-1.0, -0.35))
	vidas_visuais_remotas[id_jogador] = vida_atual
	if is_instance_valid(apresentacao_mundo_25d) and apresentacao_mundo_25d.has_method("atualizar_perfil_jogador_remoto_2d"):
		apresentacao_mundo_25d.call("atualizar_perfil_jogador_remoto_2d", str(id_jogador), perfil_visual)

func _atualizar_posicao_jogador_remoto(id_jogador: int, posicao: Vector2) -> void:
	if id_jogador == multiplayer.get_unique_id():
		if is_instance_valid(jogador):
			jogador.global_position = posicao
		return
	if jogadores_remotos.has(id_jogador):
		var remoto: Node2D = jogadores_remotos[id_jogador]
		var deslocamento := posicao - remoto.position
		remoto.position = posicao
		var avatar := remoto.get_node_or_null("AvatarPersonagem")
		if avatar != null and avatar.has_method("definir_movimento"):
			var intensidade := clampf(deslocamento.length() / 18.0, 0.0, 1.0)
			avatar.call("definir_movimento", intensidade, deslocamento)
	else:
		_adicionar_jogador_remoto(id_jogador, posicao)

func _remover_jogador_remoto(id_jogador: int) -> void:
	if not jogadores_remotos.has(id_jogador):
		return
	var remoto: Node = jogadores_remotos[id_jogador]
	jogadores_remotos.erase(id_jogador)
	vidas_visuais_remotas.erase(id_jogador)
	if is_instance_valid(apresentacao_mundo_25d) and apresentacao_mundo_25d.has_method("remover_jogador_remoto_2d"):
		apresentacao_mundo_25d.call("remover_jogador_remoto_2d", str(id_jogador))
	if is_instance_valid(remoto):
		remoto.queue_free()

func _carregar_mimicos(lista: Array) -> void:
	var presentes: Dictionary = {}
	for dados in lista:
		if not (dados is Dictionary):
			continue
		var id := str(dados.get("id", ""))
		if id.is_empty():
			continue
		presentes[id] = true
		var entidade: Node2D
		if mimicos_mapa.has(id):
			entidade = mimicos_mapa[id]
		else:
			entidade = preload("res://scripts/mimico_bau_visual.gd").new() as Node2D
			entidade.name = "BauMimico_" + id
			add_child(entidade)
			mimicos_mapa[id] = entidade
			entidade.interacao_solicitada.connect(_ao_interagir_mimico)
		var posicao_dados: Dictionary = dados.get("posicao", {})
		entidade.call("configurar", dados)
		entidade.call("definir_posicao_mundo", Vector2(float(posicao_dados.get("x", 0.0)), float(posicao_dados.get("y", 0.0))))
	for id_antigo in mimicos_mapa.keys():
		if presentes.has(id_antigo):
			continue
		var antigo: Node = mimicos_mapa[id_antigo]
		mimicos_mapa.erase(id_antigo)
		if is_instance_valid(antigo):
			antigo.queue_free()

func _ao_interagir_mimico(bau_id: String) -> void:
	if bau_id.strip_edges().is_empty():
		return
	RedeMultiplayer.solicitar_interacao_mimico(bau_id)

func _carregar_criaturas_persistentes(lista: Array) -> void:
	for dados in lista:
		if dados is Dictionary:
			_adicionar_ou_atualizar_criatura_persistente(dados)

func _atualizar_posicoes_criaturas(atualizacoes: Array) -> void:
	for dados in atualizacoes:
		if not (dados is Dictionary):
			continue
		var id := str(dados.get("id", ""))
		if criaturas_persistentes.has(id):
			var entidade: Node2D = criaturas_persistentes[id]
			entidade.call("definir_posicao_mundo", dados.get("posicao", entidade.global_position))
			entidade.call("definir_comportamento", str(dados.get("comportamento", "vagando")) )
			if is_instance_valid(apresentacao_mundo_25d):
				apresentacao_mundo_25d.call("atualizar_criatura_persistente_2d", id)

func _carregar_individuos_grupos(lista: Array) -> void:
	# Este RPC é um snapshot completo e autoritativo dos indivíduos dos grupos.
	# Reconcilia o conjunto para não deixar fantasmas após remoção de grupos.
	var ids_presentes: Dictionary = {}
	for dados in lista:
		if not (dados is Dictionary):
			continue
		var id_individuo := str(dados.get("id", "")).strip_edges()
		if id_individuo.is_empty():
			continue
		var id_visual := "grupo:" + id_individuo
		ids_presentes[id_visual] = true
		var copia: Dictionary = dados.duplicate(true)
		copia["id"] = id_visual
		_adicionar_ou_atualizar_criatura_persistente(copia)
	var ids_antigos: Array = criaturas_persistentes.keys()
	for id_antigo_var in ids_antigos:
		var id_antigo := str(id_antigo_var)
		if not id_antigo.begins_with("grupo:") or ids_presentes.has(id_antigo):
			continue
		var entidade_antiga: Node2D = criaturas_persistentes.get(id_antigo) as Node2D
		criaturas_persistentes.erase(id_antigo)
		if is_instance_valid(apresentacao_mundo_25d) and apresentacao_mundo_25d.has_method("remover_criatura_persistente_2d"):
			apresentacao_mundo_25d.call("remover_criatura_persistente_2d", id_antigo)
		if is_instance_valid(entidade_antiga):
			entidade_antiga.queue_free()

func _atualizar_posicoes_grupos(atualizacoes: Array) -> void:
	for dados in atualizacoes:
		if not (dados is Dictionary):
			continue
		var id := "grupo:" + str(dados.get("individuoId", ""))
		if not criaturas_persistentes.has(id):
			continue
		var entidade: Node2D = criaturas_persistentes[id]
		entidade.call("definir_posicao_mundo", dados.get("posicao", entidade.global_position))
		entidade.call("definir_comportamento", str(dados.get("comportamento", "acompanhando_grupo")))
		entidade.call("definir_lider", bool(dados.get("lider", false)), dados.get("identidadeVisual", {}))
		if is_instance_valid(apresentacao_mundo_25d):
			apresentacao_mundo_25d.call("atualizar_criatura_persistente_2d", id)

func _ao_receber_ataque_autonomo_criatura(evento: Dictionary) -> void:
	var individuo_id := str(evento.get("individuoId", "")).strip_edges()
	var evento_id := str(evento.get("eventoId", "")).strip_edges()
	if individuo_id.is_empty() or evento_id.is_empty():
		return
	var peer_alvo := int(evento.get("peerAlvo", -1))
	if peer_alvo == multiplayer.get_unique_id():
		var interface_combate := get_node_or_null("InterfaceCombate")
		if is_instance_valid(interface_combate) and interface_combate.has_method("definir_abertura_ataque"):
			interface_combate.call("definir_abertura_ataque", evento)
	var entidade: Node = criaturas_persistentes.get("grupo:" + individuo_id)
	if not is_instance_valid(entidade) or not entidade.has_method("executar_ataque_autonomo"):
		return
	entidade.call("executar_ataque_autonomo", str(evento.get("tipo", "perseguicao")), evento_id, float(evento.get("direcao", 1.0)), float(evento.get("duracao", 0.42)))
	# O evento chega fora do ciclo de snapshots de posição. Atualiza o proxy
	# imediatamente para que a representação 2.5D receba o mesmo telegráfico/
	# bote confirmado pelo servidor, sem esperar a próxima atualização de rede.
	if is_instance_valid(apresentacao_mundo_25d):
		apresentacao_mundo_25d.call("atualizar_criatura_persistente_2d", "grupo:" + individuo_id)

func _ao_interagir_criatura(criatura_id: String) -> void:
	var id := criatura_id.strip_edges()
	if id.is_empty():
		return
	# Os marcadores ecológicos usam prefixo visual para não colidir com criaturas catalogadas.
	# A autoridade do servidor recebe o ID real do indivíduo, sem o prefixo de apresentação.
	if id.begins_with("grupo:"):
		id = id.trim_prefix("grupo:")
	RedeMultiplayer.solicitar_interacao_criatura(id)

func _ao_receber_aventura_sala(dados: Dictionary) -> void:
	if _transicao_para_ally_em_andamento or not bool(dados.get("participanteDoCombate", false)):
		return
	var estado_aventura: Dictionary = dados.get("estado", {})
	var encontro: Dictionary = estado_aventura.get("encontro", {})
	if not bool(encontro.get("ativo", false)):
		return
	_transicao_para_ally_em_andamento = true
	get_tree().change_scene_to_file("res://scenes/aventura_cooperativa.tscn")

func _adicionar_ou_atualizar_criatura_persistente(dados: Dictionary) -> void:
	var id := str(dados.get("id", ""))
	if id.is_empty():
		return
	var entidade: Node2D
	if criaturas_persistentes.has(id):
		entidade = criaturas_persistentes[id]
	else:
		entidade = CRIATURA_ERRANTE_VISUAL.new() as Node2D
		entidade.name = "CriaturaErrante_" + id
		add_child(entidade)
		criaturas_persistentes[id] = entidade
	entidade.call("configurar", dados)
	entidade.call("definir_posicao_mundo", dados.get("posicao", Vector2.ZERO))
	entidade.call("definir_interacao_habilitada", true)
	if is_instance_valid(apresentacao_mundo_25d) and apresentacao_mundo_25d.has_method("registrar_criatura_persistente_2d"):
		if not bool(apresentacao_mundo_25d.call("registrar_criatura_persistente_2d", id, entidade)):
			push_warning("A criatura persistente %s não foi registrada na apresentação 2.5D." % id)
	var sinal_interacao := Callable(self, "_ao_interagir_criatura")
	if not entidade.is_connected("interacao_solicitada", sinal_interacao):
		entidade.connect("interacao_solicitada", sinal_interacao)
