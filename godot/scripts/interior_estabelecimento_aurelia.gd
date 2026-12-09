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
	_adicionar_bloco("Porta_Saida", Vector3(0, 1.15, 4.82), Vector3(1.68, 2.25, 0.12), Color("#49362b"))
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
