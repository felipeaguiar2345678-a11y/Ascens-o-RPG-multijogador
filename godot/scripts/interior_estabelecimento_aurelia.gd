extends Node3D
## Interior físico compartilhável. A cena é instanciada uma vez por ID de
## estabelecimento no espaço de mundo; ocupantes não recebem cópias privadas.
@export var estabelecimento_id := ""
const CATALOGO = preload("res://scripts/sistema_estabelecimentos_aurelia.gd")
const PAISAGEM_SONORA = preload("res://scripts/paisagem_sonora_estabelecimento.gd")
const TAMANHO := Vector2(12.0, 10.0)

var ponto_saida: Marker3D
var ponto_npc: Marker3D
var ponto_servico: Marker3D
var eixo_porta: Node3D
var animacao_porta: Tween
var porta_aberta := false


func _ready() -> void:
	var dados: Dictionary = CATALOGO.obter_estabelecimento(estabelecimento_id)
	if dados.is_empty():
		push_error("Interior de Aurélia recebeu um ID de estabelecimento inválido: " + estabelecimento_id)
		return
	name = "Interior_" + estabelecimento_id
	set_meta("estabelecimento_id", estabelecimento_id)
	set_meta("interior_compartilhavel", true)
	_criar_estrutura()
	_criar_decoracao(str(dados.get("distrito", "")))
	_criar_detalhes_arquitetonicos()
	_criar_pontos_de_interacao()
	_adicionar_paisagem_sonora()


func _criar_estrutura() -> void:
	_adicionar_bloco("Piso", Vector3(0, -0.15, 0), Vector3(TAMANHO.x, 0.3, TAMANHO.y), Color("#756b5c"))
	_adicionar_bloco("Parede_Fundo", Vector3(0, 1.5, -TAMANHO.y * 0.5), Vector3(TAMANHO.x, 3.0, 0.25), Color("#c9b99b"))
	_adicionar_bloco("Parede_Esquerda", Vector3(-TAMANHO.x * 0.5, 1.5, 0), Vector3(0.25, 3.0, TAMANHO.y), Color("#c4b394"))
	_adicionar_bloco("Parede_Direita", Vector3(TAMANHO.x * 0.5, 1.5, 0), Vector3(0.25, 3.0, TAMANHO.y), Color("#c4b394"))
	_adicionar_bloco("Parede_Frente_Esquerda", Vector3(-3.9, 1.5, TAMANHO.y * 0.5), Vector3(4.2, 3.0, 0.25), Color("#c9b99b"))
	_adicionar_bloco("Parede_Frente_Direita", Vector3(3.9, 1.5, TAMANHO.y * 0.5), Vector3(4.2, 3.0, 0.25), Color("#c9b99b"))
	_adicionar_bloco("Viga_Frontal", Vector3(0, 2.85, TAMANHO.y * 0.5), Vector3(3.6, 0.3, 0.25), Color("#79543b"))
	_adicionar_bloco("Batente_Esquerdo", Vector3(-0.95, 1.25, 4.88), Vector3(0.18, 2.5, 0.22), Color("#5b3e2c"))
	_adicionar_bloco("Batente_Direito", Vector3(0.95, 1.25, 4.88), Vector3(0.18, 2.5, 0.22), Color("#5b3e2c"))
	_adicionar_bloco("Batente_Superior", Vector3(0, 2.5, 4.88), Vector3(2.0, 0.18, 0.22), Color("#5b3e2c"))
	_criar_porta_animada()
	var area_saida := Area3D.new()
	area_saida.name = "AreaSaida"
	area_saida.position = Vector3(0, 0.9, 4.55)
	area_saida.collision_layer = 0
	area_saida.collision_mask = 1
	area_saida.set_meta("tipo_interacao", "sair_estabelecimento")
	area_saida.set_meta("estabelecimento_id", estabelecimento_id)
	var volume_saida := CollisionShape3D.new()
	var forma_saida := BoxShape3D.new()
	forma_saida.size = Vector3(2.0, 2.0, 1.4)
	volume_saida.shape = forma_saida
	area_saida.add_child(volume_saida)
	add_child(area_saida)


func _criar_decoracao(distrito: String) -> void:
	match estabelecimento_id:
		"aurelia_ferraria":
			_adicionar_bloco("Bigorna", Vector3(-2.8, 0.55, -1.8), Vector3(1.2, 0.75, 0.8), Color("#555b60"))
			_adicionar_bloco("Forja", Vector3(2.5, 0.7, -3.0), Vector3(1.7, 1.3, 1.2), Color("#703e2d"))
			_adicionar_bloco("Bancada_Ferramentas", Vector3(0, 0.55, -3.7), Vector3(3.2, 0.8, 0.9), Color("#76543a"))
			_adicionar_bloco("Braseiro_Forja", Vector3(2.5, 1.42, -2.96), Vector3(0.82, 0.12, 0.72), Color("#d45b27"), Color("#ff6b25"), 1.8)
			_adicionar_luz_local("Luz_Forja", Vector3(2.5, 1.9, -2.8), Color("#ff8a42"), 1.45, 6.5)
			_adicionar_bloco("Bigorna_Base", Vector3(-2.8, 0.17, -1.8), Vector3(1.42, 0.24, 0.96), Color("#493f39"))
		"aurelia_clinica":
			_adicionar_bloco("Leito", Vector3(-2.4, 0.45, -2.2), Vector3(2.3, 0.55, 3.0), Color("#d8d1c0"))
			_adicionar_bloco("Armario_ervas", Vector3(3.2, 1.0, -3.7), Vector3(1.2, 2.0, 0.8), Color("#765b40"))
			_adicionar_bloco("Mesa_preparo", Vector3(2.5, 0.55, 0), Vector3(2.2, 0.8, 1.0), Color("#8a704e"))
			_adicionar_frascos("Frascos_Curativos", Vector3(2.15, 1.08, -0.05), Color("#73b9a0"))
			_adicionar_luz_local("Luz_Clinica", Vector3(-1.8, 2.65, -2.0), Color("#c4e7d5"), 0.72, 7.0)
		"aurelia_mercado_armas":
			_adicionar_prateleiras(Color("#76513a"), true)
			_adicionar_bloco("Expositor_armas", Vector3(0, 0.7, -3.4), Vector3(3.8, 1.2, 0.6), Color("#5d4937"))
		"aurelia_mercado_armaduras":
			_adicionar_prateleiras(Color("#76634e"), false)
			_adicionar_bloco("Suporte_armadura", Vector3(0, 1.0, -3.2), Vector3(1.3, 2.0, 0.8), Color("#777b7a"))
		"aurelia_alquimia":
			_adicionar_bloco("Balcao_alquimia", Vector3(0, 0.6, -2.4), Vector3(4.0, 1.0, 1.1), Color("#68543f"))
			_adicionar_bloco("Estante_frascos", Vector3(-3.9, 1.1, -2.7), Vector3(0.8, 2.2, 3.0), Color("#6e5945"))
			_adicionar_bloco("Caldeirao", Vector3(3.0, 0.6, -3.4), Vector3(1.4, 1.2, 1.4), Color("#455e59"))
			_adicionar_frascos("Frascos_Alquimicos", Vector3(-3.35, 0.5, -1.7), Color("#9a79d1"))
			_adicionar_bloco("Liquido_Caldeirao", Vector3(3.0, 1.23, -3.4), Vector3(0.92, 0.08, 0.92), Color("#5f9d83"), Color("#4ce0ad"), 1.1)
			_adicionar_luz_local("Luz_Caldeirao", Vector3(3.0, 1.8, -3.4), Color("#70e0b1"), 0.9, 5.0)
		"aurelia_guilda":
			_adicionar_bloco("Mesa_contratos", Vector3(0, 0.6, -2.5), Vector3(4.0, 1.0, 1.5), Color("#79583d"))
			_adicionar_bloco("Painel_guilda", Vector3(0, 1.5, -4.7), Vector3(3.8, 1.8, 0.18), Color("#73533a"))
		"aurelia_biblioteca":
			_adicionar_prateleiras(Color("#684b36"), false)
			_adicionar_bloco("Mesa_leitura", Vector3(0, 0.55, -1.8), Vector3(3.2, 0.8, 1.6), Color("#8a6c49"))
		"aurelia_estalagem":
			for indice in range(3):
				_adicionar_bloco("Mesa_%d" % indice, Vector3(-3.0 + indice * 3.0, 0.55, -2.5), Vector3(1.6, 0.8, 1.3), Color("#805b3d"))
			_adicionar_bloco("Lareira", Vector3(0, 0.8, -4.3), Vector3(2.2, 1.6, 0.55), Color("#754333"))
			_adicionar_bloco("Brasa_Lareira", Vector3(0, 0.22, -3.98), Vector3(0.95, 0.18, 0.12), Color("#d65a2d"), Color("#ff7134"), 1.6)
			_adicionar_luz_local("Luz_Lareira", Vector3(0, 1.45, -3.7), Color("#ff9a56"), 1.15, 7.5)
		_:
			push_warning("Distrito sem decoração específica: " + distrito)


func _adicionar_luz_local(id: String, posicao: Vector3, cor: Color, energia: float, alcance: float) -> void:
	var luz := OmniLight3D.new()
	luz.name = id
	luz.position = posicao
	luz.light_color = cor
	luz.light_energy = energia
	luz.omni_range = alcance
	luz.shadow_enabled = false
	add_child(luz)


func _adicionar_frascos(id: String, origem: Vector3, cor: Color) -> void:
	for indice in range(3):
		var frasco := MeshInstance3D.new()
		frasco.name = "%s_%02d" % [id, indice]
		var vidro := CylinderMesh.new()
		vidro.top_radius = 0.105
		vidro.bottom_radius = 0.14
		vidro.height = 0.34 + float(indice % 2) * 0.08
		vidro.radial_segments = 10
		frasco.mesh = vidro
		frasco.position = origem + Vector3(float(indice) * 0.34, 0.18, 0.0)
		var material := StandardMaterial3D.new()
		material.albedo_color = cor
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color.a = 0.78
		material.roughness = 0.18
		material.metallic = 0.08
		frasco.material_override = material
		add_child(frasco)
		var tampa := MeshInstance3D.new()
		tampa.name = frasco.name + "_Tampa"
		var rolha := CylinderMesh.new()
		rolha.top_radius = 0.055
		rolha.bottom_radius = 0.07
		rolha.height = 0.08
		tampa.mesh = rolha
		tampa.position = frasco.position + Vector3(0.0, vidro.height * 0.5 + 0.04, 0.0)
		tampa.material_override = _material_decorativo(Color("#b78b52"))
		add_child(tampa)


func _material_decorativo(cor: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	material.roughness = 0.62
	return material


func _adicionar_prateleiras(cor: Color, horizontais: bool) -> void:
	for lado in [-1.0, 1.0]:
		_adicionar_bloco("Prateleira_%s" % str(lado), Vector3(lado * 4.25, 1.15, -1.4), Vector3(0.8, 2.3, 5.5), cor)
	if horizontais:
		_adicionar_bloco("Suporte_horizontal", Vector3(0, 0.65, -4.0), Vector3(5.0, 0.9, 0.7), cor)


func _criar_porta_animada() -> void:
	eixo_porta = Node3D.new()
	eixo_porta.name = "Eixo_Porta"
	eixo_porta.position = Vector3(-0.84, 0.0, 4.82)
	add_child(eixo_porta)
	var porta := MeshInstance3D.new()
	porta.name = "Porta_Saida"
	var malha := BoxMesh.new()
	malha.size = Vector3(1.68, 2.25, 0.12)
	porta.mesh = malha
	porta.position = Vector3(0.84, 1.15, 0.0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#49362b")
	material.roughness = 0.82
	porta.material_override = material
	eixo_porta.add_child(porta)


func definir_porta_aberta(aberta: bool) -> void:
	if not is_instance_valid(eixo_porta) or porta_aberta == aberta:
		return
	porta_aberta = aberta
	if is_instance_valid(animacao_porta) and animacao_porta.is_running():
		animacao_porta.kill()
	animacao_porta = create_tween()
	var angulo := deg_to_rad(-82.0) if aberta else 0.0
	animacao_porta.tween_property(eixo_porta, "rotation:y", angulo, 0.32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _criar_pontos_de_interacao() -> void:
	ponto_saida = Marker3D.new()
	ponto_saida.name = "PontoSaida"
	ponto_saida.position = Vector3(0, 0, 4.7)
	add_child(ponto_saida)
	ponto_npc = Marker3D.new()
	ponto_npc.name = "PontoNPC"
	ponto_npc.position = Vector3(0, 0, -1.0)
	add_child(ponto_npc)
	ponto_servico = Marker3D.new()
	ponto_servico.name = "PontoServico"
	ponto_servico.position = Vector3(0, 0, -2.5)
	add_child(ponto_servico)


func _adicionar_bloco(id: String, posicao: Vector3, dimensoes: Vector3, cor: Color, emissao: Color = Color.BLACK, intensidade_emissao: float = 0.0) -> void:
	var no := MeshInstance3D.new()
	no.name = id
	var malha := BoxMesh.new()
	malha.size = dimensoes
	no.mesh = malha
	no.position = posicao
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	material.roughness = 0.88
	if intensidade_emissao > 0.0:
		material.emission_enabled = true
		material.emission = emissao
		material.emission_energy_multiplier = intensidade_emissao
	no.material_override = material
	add_child(no)


func _adicionar_paisagem_sonora() -> void:
	var paisagem := PAISAGEM_SONORA.new() as Node3D
	paisagem.name = "PaisagemSonora"
	paisagem.set("estabelecimento_id", estabelecimento_id)
	paisagem.position = Vector3(0.0, 1.1, -1.0)
	add_child(paisagem)


## Camadas arquitetônicas compartilhadas: piso trabalhado, vigas, rodapés e tapete
## com paleta própria para que cada sala tenha leitura visual distinta.
func _criar_detalhes_arquitetonicos() -> void:
	var cor_madeira := Color("#684832")
	var cor_rodape := Color("#49372b")
	var cor_tapete := Color("#785044")
	match estabelecimento_id:
		"aurelia_ferraria":
			cor_madeira = Color("#51443a")
			cor_rodape = Color("#302b28")
			cor_tapete = Color("#60402e")
		"aurelia_clinica":
			cor_madeira = Color("#9b8669")
			cor_rodape = Color("#6f604d")
			cor_tapete = Color("#8eaa91")
		"aurelia_mercado_armas":
			cor_madeira = Color("#795239")
			cor_rodape = Color("#503727")
			cor_tapete = Color("#754c39")
		"aurelia_mercado_armaduras":
			cor_madeira = Color("#756b5a")
			cor_rodape = Color("#49443d")
			cor_tapete = Color("#536875")
		"aurelia_alquimia":
			cor_madeira = Color("#71563e")
			cor_rodape = Color("#4c3c31")
			cor_tapete = Color("#596f59")
		"aurelia_guilda":
			cor_madeira = Color("#77563a")
			cor_rodape = Color("#4d3828")
			cor_tapete = Color("#765b38")
		"aurelia_biblioteca":
			cor_madeira = Color("#745b45")
			cor_rodape = Color("#4b392e")
			cor_tapete = Color("#66577b")
		"aurelia_estalagem":
			cor_madeira = Color("#91633f")
			cor_rodape = Color("#5b3c2b")
			cor_tapete = Color("#8a5035")
	# Tábuas estreitas criam escala e quebram a aparência de piso monolítico.
	for indice in range(17):
		var tabua := MeshInstance3D.new()
		tabua.name = "Tabua_Piso_%02d" % indice
		var malha := BoxMesh.new()
		malha.size = Vector3(11.55, 0.025, 0.105)
		tabua.mesh = malha
		tabua.position = Vector3(0.0, 0.012, -4.35 + float(indice) * 0.54)
		var material := StandardMaterial3D.new()
		var variacao := 0.94 + float(posmod(indice * 7, 5)) * 0.025
		material.albedo_color = cor_madeira * variacao
		material.roughness = 0.9
		tabua.material_override = material
		add_child(tabua)
	# Rodapés e travessas superiores dão profundidade às paredes.
	_adicionar_bloco("Rodape_Fundo", Vector3(0.0, 0.16, -4.82), Vector3(11.65, 0.22, 0.12), cor_rodape)
	_adicionar_bloco("Rodape_Esquerdo", Vector3(-5.82, 0.16, 0.0), Vector3(0.12, 0.22, 9.65), cor_rodape)
	_adicionar_bloco("Rodape_Direito", Vector3(5.82, 0.16, 0.0), Vector3(0.12, 0.22, 9.65), cor_rodape)
	for indice in range(4):
		_adicionar_bloco("Viga_Teto_%02d" % indice, Vector3(-4.5 + indice * 3.0, 2.88, 0.0), Vector3(0.16, 0.22, 9.55), cor_rodape)
	# Tapete central de tecido, sem obstruir a passagem da porta.
	var tapete := MeshInstance3D.new()
	tapete.name = "Tapete_Identidade"
	var malha_tapete := BoxMesh.new()
	malha_tapete.size = Vector3(3.2, 0.035, 2.15)
	tapete.mesh = malha_tapete
	tapete.position = Vector3(0.0, 0.025, 0.85)
	var material_tapete := StandardMaterial3D.new()
	material_tapete.albedo_color = cor_tapete
	material_tapete.roughness = 1.0
	tapete.material_override = material_tapete
	add_child(tapete)
	# Luminária suspensa com emissivo e luz local suave.
	var lampada := MeshInstance3D.new()
	lampada.name = "Lanterna_Teto"
	var malha_lampada := SphereMesh.new()
	malha_lampada.radius = 0.16
	malha_lampada.height = 0.32
	lampada.mesh = malha_lampada
	lampada.position = Vector3(0.0, 2.58, 0.0)
	var material_lampada := StandardMaterial3D.new()
	material_lampada.albedo_color = Color("#e9c88a")
	material_lampada.emission_enabled = true
	material_lampada.emission = Color("#ffcb78")
	material_lampada.emission_energy_multiplier = 0.65
	lampada.material_override = material_lampada
	add_child(lampada)
	var luz_ambiente := OmniLight3D.new()
	luz_ambiente.name = "Luz_Lanterna_Teto"
	luz_ambiente.position = Vector3(0.0, 2.45, 0.0)
	luz_ambiente.light_color = Color("#f2d6a5")
	luz_ambiente.light_energy = 0.38
	luz_ambiente.omni_range = 8.0
	luz_ambiente.shadow_enabled = false
	add_child(luz_ambiente)
