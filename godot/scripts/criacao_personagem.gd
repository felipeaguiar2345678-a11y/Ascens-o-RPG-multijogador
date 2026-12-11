extends Control

const TEMA_VISUAL = preload("res://scripts/tema_visual.gd")

const CATALOGO = preload("res://scripts/catalogo_criacao_personagem.gd")
const AVATAR_3D = preload("res://scripts/3d/avatar_personagem_3d.gd")
var campo_nome: LineEdit
var escolha_sexo: OptionButton
var escolha_aparencia: OptionButton
var escolha_raca: OptionButton
var escolha_classe: OptionButton
var texto_detalhes: Label
var texto_atributos: Label
var texto_afinidades: Label
var texto_estado: Label
var botao_criar: Button
var _preview_pivot: Node3D
var _preview_avatar: Node3D
var _transicao_para_mundo_em_andamento := false

func _ready() -> void:
	var rede := get_node_or_null("/root/RedeMultiplayer")
	if rede != null:
		rede.perfil_personagem_recebido.connect(_ao_receber_perfil)
		rede.erro_conexao.connect(_ao_erro)
	_montar_interface()
	if rede != null:
		var perfil: Dictionary = rede.get("perfil_personagem_atual")
		if not perfil.is_empty():
			_ao_receber_perfil(perfil)

func _montar_interface() -> void:
	TEMA_VISUAL.aplicar(self)
	var fundo := ColorRect.new()
	fundo.color = Color("#101b20")
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var rolagem := ScrollContainer.new()
	rolagem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rolagem.offset_left = 14
	rolagem.offset_top = 10
	rolagem.offset_right = -14
	rolagem.offset_bottom = -10
	add_child(rolagem)
	var coluna := VBoxContainer.new()
	coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_theme_constant_override("separation", 8)
	rolagem.add_child(coluna)
	var titulo := Label.new()
	titulo.text = "CRIE SEU PERSONAGEM"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 23)
	coluna.add_child(titulo)
	var subtitulo := Label.new()
	subtitulo.text = "Sua origem molda seus talentos. Suas escolhas serão salvas no mundo compartilhado."
	subtitulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(subtitulo)
	_criar_previa_3d(coluna)
	_adicionar_rotulo(coluna, "Nome (3 a 20 caracteres)")
	campo_nome = LineEdit.new()
	campo_nome.placeholder_text = "Nome do aventureiro"
	coluna.add_child(campo_nome)
	_adicionar_rotulo(coluna, "Sexo")
	escolha_sexo = OptionButton.new()
	escolha_sexo.add_item("Masculino")
	escolha_sexo.set_item_metadata(0, "masculino")
	escolha_sexo.add_item("Feminino")
	escolha_sexo.set_item_metadata(1, "feminino")
	escolha_sexo.item_selected.connect(_ao_mudar_sexo)
	coluna.add_child(escolha_sexo)
	_adicionar_rotulo(coluna, "Aparência")
	escolha_aparencia = OptionButton.new()
	escolha_aparencia.item_selected.connect(_atualizar_previa)
	coluna.add_child(escolha_aparencia)
	_adicionar_rotulo(coluna, "Raça")
	escolha_raca = OptionButton.new()
	_adicionar_opcoes_catalogo(escolha_raca, CATALOGO.RACAS)
	escolha_raca.item_selected.connect(_atualizar_previa)
	coluna.add_child(escolha_raca)
	_adicionar_rotulo(coluna, "Classe inicial")
	escolha_classe = OptionButton.new()
	_adicionar_opcoes_catalogo(escolha_classe, CATALOGO.CLASSES)
	escolha_classe.item_selected.connect(_atualizar_previa)
	coluna.add_child(escolha_classe)
	texto_detalhes = Label.new()
	texto_detalhes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(texto_detalhes)
	texto_atributos = Label.new()
	texto_atributos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(texto_atributos)
	texto_afinidades = Label.new()
	texto_afinidades.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(texto_afinidades)
	texto_estado = Label.new()
	texto_estado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto_estado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(texto_estado)
	botao_criar = Button.new()
	botao_criar.text = "CRIAR PERSONAGEM E ENTRAR NO MUNDO"
	botao_criar.custom_minimum_size.y = 48
	botao_criar.pressed.connect(_criar_personagem)
	coluna.add_child(botao_criar)
	_atualizar_aparencias()
	_atualizar_previa()


func _criar_previa_3d(pai: VBoxContainer) -> void:
	var moldura := PanelContainer.new()
	moldura.custom_minimum_size = Vector2(0, 250)
	pai.add_child(moldura)
	var recipiente := SubViewportContainer.new()
	recipiente.stretch = true
	recipiente.custom_minimum_size = Vector2(0, 250)
	moldura.add_child(recipiente)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(480, 420)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.transparent_bg = false
	recipiente.add_child(viewport)

	var mundo_previa := Node3D.new()
	mundo_previa.name = "MundoPreviaPersonagem3D"
	viewport.add_child(mundo_previa)
	var ambiente := WorldEnvironment.new()
	var configuracao := Environment.new()
	configuracao.background_mode = Environment.BG_COLOR
	configuracao.background_color = Color("#18272c")
	configuracao.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	configuracao.ambient_light_color = Color("#aab9c0")
	configuracao.ambient_light_energy = 0.85
	ambiente.environment = configuracao
	mundo_previa.add_child(ambiente)

	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-32, -25, 0)
	luz.light_energy = 1.35
	luz.shadow_enabled = true
	mundo_previa.add_child(luz)

	var camera := Camera3D.new()
	camera.position = Vector3(0, 1.08, -4.6)
	camera.fov = 35.0
	camera.current = true
	mundo_previa.add_child(camera)
	camera.look_at(Vector3(0, 1.0, 0), Vector3.UP)

	var piso := MeshInstance3D.new()
	var malha_piso := PlaneMesh.new()
	malha_piso.size = Vector2(5, 5)
	piso.mesh = malha_piso
	piso.position.y = -0.035
	var material_piso := StandardMaterial3D.new()
	material_piso.albedo_color = Color("#263b32")
	material_piso.roughness = 1.0
	piso.material_override = material_piso
	mundo_previa.add_child(piso)

	_preview_pivot = Node3D.new()
	_preview_pivot.name = "RotacaoAvatarPrevia"
	mundo_previa.add_child(_preview_pivot)


func _atualizar_previa_3d(perfil: Dictionary) -> void:
	if not is_instance_valid(_preview_pivot):
		return
	if is_instance_valid(_preview_avatar):
		_preview_pivot.remove_child(_preview_avatar)
		_preview_avatar.free()
	_preview_avatar = AVATAR_3D.new() as Node3D
	_preview_avatar.name = "AvatarPrevia3D"
	_preview_pivot.add_child(_preview_avatar)
	_preview_avatar.call("configurar", perfil)

func _adicionar_rotulo(pai: VBoxContainer, texto: String) -> void:
	var label := Label.new()
	label.text = texto
	pai.add_child(label)

func _adicionar_opcoes_catalogo(botao: OptionButton, catalogo: Dictionary) -> void:
	for id in catalogo:
		botao.add_item(str(catalogo[id]["nome"]))
		botao.set_item_metadata(botao.item_count - 1, id)

func _ao_mudar_sexo(_indice: int) -> void:
	_atualizar_aparencias()
	_atualizar_previa()

func _atualizar_aparencias() -> void:
	if escolha_aparencia == null or escolha_sexo == null:
		return
	escolha_aparencia.clear()
	var sexo := str(escolha_sexo.get_item_metadata(escolha_sexo.selected))
	for id in CATALOGO.opcoes_aparencia(sexo):
		escolha_aparencia.add_item(_nome_aparencia(id))
		escolha_aparencia.set_item_metadata(escolha_aparencia.item_count - 1, id)

func _nome_aparencia(id: String) -> String:
	var nomes := {
		"masc_cabelo_curto":"Cabelo curto","masc_cabelo_longo":"Cabelo longo","masc_trancas":"Tranças",
		"masc_careca":"Careca","masc_cabelo_prateado":"Cabelo prateado","masc_cabelo_ruivo":"Cabelo ruivo",
		"masc_cicatriz":"Cicatriz","masc_elmo_leve":"Elmo leve","fem_cabelo_longo":"Cabelo longo",
		"fem_cabelo_curto":"Cabelo curto","fem_trancas":"Tranças","fem_rabo_cavalo":"Rabo de cavalo",
		"fem_cabelo_prateado":"Cabelo prateado","fem_cabelo_ruivo":"Cabelo ruivo","fem_cicatriz":"Cicatriz",
		"fem_cor_de_lua":"Cabelos cor de lua"
	}
	return str(nomes.get(id, id))

func _id_selecionado(botao: OptionButton) -> String:
	if botao.item_count == 0 or botao.selected < 0:
		return ""
	return str(botao.get_item_metadata(botao.selected))

func _atualizar_previa(_indice: int = 0) -> void:
	if texto_detalhes == null or escolha_raca == null or escolha_classe == null:
		return
	var raca_id := _id_selecionado(escolha_raca)
	var classe_id := _id_selecionado(escolha_classe)
	if not CATALOGO.RACAS.has(raca_id) or not CATALOGO.CLASSES.has(classe_id):
		return
	var raca: Dictionary = CATALOGO.RACAS[raca_id]
	var classe: Dictionary = CATALOGO.CLASSES[classe_id]
	texto_detalhes.text = "RAÇA — %s\n%s\n\nCLASSE — %s\n%s" % [raca["nome"], raca["descricao"], classe["nome"], classe["descricao"]]
	var perfil := CATALOGO.montar_perfil(str(escolha_sexo.get_item_metadata(escolha_sexo.selected)), _id_selecionado(escolha_aparencia), raca_id, classe_id)
	texto_atributos.text = "ATRIBUTOS INICIAIS\nForça: %d   Inteligência: %d   Agilidade: %d\nVitalidade: %d   Espírito: %d\nVida máxima: %d   Mana máxima: %d" % [perfil["forca"], perfil["inteligencia"], perfil["agilidade"], perfil["vitalidade"], perfil["espirito"], perfil["vidaMaxima"], perfil["manaMaxima"]]
	texto_afinidades.text = "AFINIDADES FÍSICAS\n%s\n\nAFINIDADES MÁGICAS\n%s" % [", ".join(PackedStringArray(perfil["afinidadesFisicas"])), ", ".join(PackedStringArray(perfil["afinidadesMagicas"]))]
	_atualizar_previa_3d(perfil)

func _criar_personagem() -> void:
	var nome := campo_nome.text.strip_edges()
	if nome.length() < 3 or nome.length() > 20:
		texto_estado.text = "O nome precisa ter entre 3 e 20 caracteres."
		return
	var sexo := str(escolha_sexo.get_item_metadata(escolha_sexo.selected))
	var aparencia := _id_selecionado(escolha_aparencia)
	var raca := _id_selecionado(escolha_raca)
	var classe := _id_selecionado(escolha_classe)
	if not CATALOGO.validar(sexo, aparencia, raca, classe):
		texto_estado.text = "Confira as opções selecionadas."
		return
	botao_criar.disabled = true
	texto_estado.text = "Enviando escolhas para validação do servidor..."
	var rede := get_node_or_null("/root/RedeMultiplayer")
	if rede == null:
		botao_criar.disabled = false
		texto_estado.text = "A conexão com o servidor não está disponível."
		return
	rede.call("solicitar_criacao_personagem", nome, sexo, aparencia, raca, classe)

func _ao_receber_perfil(dados: Dictionary) -> void:
	if bool(dados.get("personagemCriado", false)):
		_entrar_no_mundo_principal()


func _entrar_no_mundo_principal() -> void:
	if _transicao_para_mundo_em_andamento:
		return
	_transicao_para_mundo_em_andamento = true
	botao_criar.disabled = true
	texto_estado.text = "Personagem confirmado. Preparando a Clareira Inicial..."

	var caminho := "res://scenes/mundo_principal.tscn"
	var recurso := ResourceLoader.load(caminho) as PackedScene
	if recurso == null:
		_falhar_abertura_do_mundo("A cena principal não pôde ser carregada.")
		return
	var previa := recurso.instantiate()
	if previa == null or not previa is Node2D:
		if previa != null:
			previa.free()
		_falhar_abertura_do_mundo("A cena principal não possui uma raiz de mundo válida.")
		return
	previa.free()

	var erro := get_tree().change_scene_to_packed(recurso)
	if erro != OK:
		_falhar_abertura_do_mundo("Falha ao abrir o mundo (erro %d)." % erro)


func _falhar_abertura_do_mundo(mensagem: String) -> void:
	_transicao_para_mundo_em_andamento = false
	texto_estado.text = "Seu personagem foi salvo, mas o mundo não abriu. %s" % mensagem
	botao_criar.disabled = false
	push_error("ENTRADA NO MUNDO: " + mensagem)

func _ao_erro(mensagem: String) -> void:
	if is_instance_valid(texto_estado):
		texto_estado.text = mensagem
	if is_instance_valid(botao_criar):
		botao_criar.disabled = false
