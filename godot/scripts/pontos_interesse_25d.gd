extends RefCounted
## Constrói pontos de interesse físicos no terreno regional 2.5D.
## Cada local recebe malhas próprias, colisão estática e um contrato de interação
## com ID persistente. A progressão/recompensa continua sob autoridade do servidor.
const ENTIDADE_INTERAGIVEL = preload("res://scripts/entidade_interagivel_3d.gd")

static func construir(pai: Node3D, posicao: Vector3, dados: Dictionary) -> Node3D:
	if not is_instance_valid(pai):
		return null
	var id := str(dados.get("id", "")).strip_edges()
	if id.is_empty():
		return null
	var raiz := Node3D.new()
	raiz.name = "PontoInteresse_" + id
	raiz.position = posicao
	raiz.set_meta("poi_id", id)
	raiz.set_meta("poi_nome", str(dados.get("nome", id)))
	pai.add_child(raiz)
	var tipo := id
	match tipo:
		"clareira_ocidental_ruinas":
			_ruinas_clareira(raiz)
		"bosque_alto_observatorio":
			_observatorio(raiz)
		"istmo_marco_antigo":
			_marco_antigo(raiz)
		"aurelia_arredores_fazenda":
			_fazenda(raiz)
		"campos_imperiais_ruinas":
			_ruinas_imperiais(raiz)
		"margem_rio_acampamento":
			_acampamento(raiz)
		"vale_ribeirinho_caverna":
			_caverna(raiz)
		_:
			pai.remove_child(raiz)
			raiz.free()
			return null
	_adicionar_interacao(raiz, id, str(dados.get("nome", id)))
	return raiz


static func _ruinas_clareira(raiz: Node3D) -> void:
	_bloco(raiz, "BaseRuina", Vector3(0,0.12,0), Vector3(5.8,0.24,4.8), Color("#756c58"))
	_bloco(raiz, "MuroOeste", Vector3(-2.0,0.95,0), Vector3(0.32,1.65,3.9), Color("#92856b"))
	_bloco(raiz, "MuroNorte", Vector3(0.4,0.78,-1.9), Vector3(4.4,1.3,0.3), Color("#877a63"))
	_bloco(raiz, "ColunaCaida", Vector3(1.4,0.36,1.0), Vector3(2.4,0.32,0.34), Color("#aaa087"), Vector3(0,0,0.28))
	_coluna(raiz, "PilarPartido", Vector3(1.9,0.75,-1.2), 0.25, 1.5, Color("#a69a7e"))
	_bloco(raiz, "PedraInscrita", Vector3(-0.4,0.7,0.4), Vector3(0.8,1.1,0.22), Color("#a89b7d"), Vector3(0,0.18,0))


static func _observatorio(raiz: Node3D) -> void:
	_bloco(raiz, "Plataforma", Vector3(0,0.16,0), Vector3(5.2,0.32,5.2), Color("#716d5c"))
	_coluna(raiz, "TorreBase", Vector3(0,1.15,0), 1.25, 2.1, Color("#a79a7b"))
	_coluna(raiz, "AnelSuperior", Vector3(0,2.25,0), 1.55, 0.32, Color("#706b5d"))
	for indice in range(8):
		var angulo := TAU * float(indice) / 8.0
		var p := Vector3(cos(angulo)*1.25, 2.75, sin(angulo)*1.25)
		_coluna(raiz, "Pilar_%02d" % indice, p, 0.16, 1.0, Color("#c0b18d"))
	_cone(raiz, "Coroa", Vector3(0,3.42,0), 1.45, 0.7, Color("#526e69"))
	_coluna(raiz, "Lente", Vector3(0,3.0,0), 0.34, 0.38, Color("#8fc0b7"), true)


static func _marco_antigo(raiz: Node3D) -> void:
	_bloco(raiz, "Pedestal", Vector3(0,0.28,0), Vector3(1.4,0.56,1.4), Color("#82745e"))
	_bloco(raiz, "BaseEscalonada", Vector3(0,0.68,0), Vector3(1.2,0.28,1.2), Color("#a39170"))
	_coluna(raiz, "Monolito", Vector3(0,1.9,0), 0.58, 2.35, Color("#65756d"))
	_cone(raiz, "PontaMonolito", Vector3(0,3.22,0), 0.58, 0.62, Color("#87978a"))
	_bloco(raiz, "Inscricao", Vector3(0,1.85,0.61), Vector3(0.48,0.72,0.06), Color("#c1b58f"))


static func _fazenda(raiz: Node3D) -> void:
	_bloco(raiz, "Fundacao", Vector3(0,0.12,0), Vector3(5.8,0.24,4.8), Color("#8d785c"))
	_bloco(raiz, "CasaEsquerda", Vector3(-1.0,1.05,0), Vector3(2.5,1.9,2.7), Color("#d0bd96"))
	_bloco(raiz, "CasaDireita", Vector3(1.15,0.78,0.25), Vector3(1.7,1.35,2.2), Color("#c8b18a"))
	_cone(raiz, "TelhadoCasa", Vector3(-1.0,2.25,0), 1.85, 1.05, Color("#914e3d"), 4)
	_cone(raiz, "TelhadoAnexo", Vector3(1.15,1.62,0.25), 1.25, 0.7, Color("#a15d43"), 4)
	_bloco(raiz, "CercaFundo", Vector3(0,0.52,-2.35), Vector3(5.2,0.72,0.12), Color("#8b6946"))
	for x in [-2.4, -0.8, 0.8, 2.4]:
		_coluna(raiz, "Estaca_%s" % str(x), Vector3(x,0.48,-2.35), 0.09, 0.9, Color("#9b754b"))
	for indice in range(3):
		_bloco(raiz, "Canteiro_%d" % indice, Vector3(-1.7 + float(indice)*1.65,0.22,1.85), Vector3(1.25,0.16,0.78), Color("#594c36"))


static func _ruinas_imperiais(raiz: Node3D) -> void:
	_bloco(raiz, "LajeCentral", Vector3(0,0.12,0), Vector3(6.0,0.24,5.2), Color("#8c8069"))
	for indice in range(4):
		var x := -2.0 + float(indice % 2) * 4.0
		var z := -1.6 + float(indice / 2) * 3.2
		_coluna(raiz, "ColunaImperial_%d" % indice, Vector3(x,1.0,z), 0.32, 2.0 if indice != 2 else 0.9, Color("#c0b18f"))
	_bloco(raiz, "VigaQueda", Vector3(0,1.95,-1.6), Vector3(4.2,0.3,0.42), Color("#a99a7c"), Vector3(0,0,0.16))
	_bloco(raiz, "FragmentoMuro", Vector3(2.35,0.7,0.8), Vector3(0.28,1.3,2.1), Color("#9b8c71"))


static func _acampamento(raiz: Node3D) -> void:
	_bloco(raiz, "BaseTerra", Vector3(0,0.08,0), Vector3(4.8,0.16,4.2), Color("#79634b"))
	_bloco(raiz, "Lona", Vector3(0,1.45,-0.3), Vector3(3.0,0.12,2.5), Color("#a58b5f"), Vector3(0,0,0.12))
	for lado in [-1.0,1.0]:
		_coluna(raiz, "Mastro_%s" % str(lado), Vector3(lado*1.25,0.9,-0.3), 0.07, 1.8, Color("#76563a"))
	_coluna(raiz, "FogueiraPedras", Vector3(0,0.22,1.25), 0.52, 0.18, Color("#756e5e"))
	_coluna(raiz, "Brasa", Vector3(0,0.35,1.25), 0.22, 0.12, Color("#e58b42"), false, true)
	for lado in [-1.0,1.0]:
		_bloco(raiz, "Caixa_%s" % str(lado), Vector3(lado*1.7,0.38,1.15), Vector3(0.72,0.72,0.72), Color("#806044"))


static func _caverna(raiz: Node3D) -> void:
	_bloco(raiz, "LajeEntrada", Vector3(0,0.12,0), Vector3(5.6,0.24,3.8), Color("#68695e"))
	_coluna(raiz, "RochaEsquerda", Vector3(-1.7,1.35,0), 1.0, 2.7, Color("#555b54"))
	_coluna(raiz, "RochaDireita", Vector3(1.7,1.35,0), 1.0, 2.7, Color("#62695e"))
	_bloco(raiz, "LintelRocha", Vector3(0,2.55,0), Vector3(4.3,0.65,1.5), Color("#4c554d"))
	_bloco(raiz, "SombraEntrada", Vector3(0,1.15,0.65), Vector3(1.85,1.65,0.12), Color("#202b2a"), Vector3.ZERO, true)
	# O túnel segue para dentro da encosta; piso, teto e paredes têm colisão,
	# mas a boca permanece livre para o personagem atravessar.
	_bloco(raiz, "TunelPiso", Vector3(0,0.22,-0.95), Vector3(1.8,0.16,3.1), Color("#454d45"))
	_bloco(raiz, "TunelParedeEsquerda", Vector3(-1.02,1.12,-0.95), Vector3(0.22,2.0,3.1), Color("#414a43"))
	_bloco(raiz, "TunelParedeDireita", Vector3(1.02,1.12,-0.95), Vector3(0.22,2.0,3.1), Color("#4a5148"))
	_bloco(raiz, "TunelTeto", Vector3(0,2.18,-0.95), Vector3(2.2,0.22,3.1), Color("#353e39"))
	for lado in [-1.0,1.0]:
		_coluna(raiz, "Cristal_%s" % str(lado), Vector3(lado*1.05,0.65,1.25), 0.12, 0.75, Color("#6c9b91"), true)


static func _adicionar_interacao(raiz: Node3D, id: String, nome: String) -> void:
	var area := Area3D.new()
	area.name = "Interacao"
	area.set_script(ENTIDADE_INTERAGIVEL)
	area.set("identificador_persistente", "poi_" + id)
	area.set("tipo_interacao", "objeto")
	area.set("raio_interacao", 2.8)
	area.set("prioridade_interacao", 12)
	area.set("dados_publicos", {"poiId":id,"nome":nome,"tipo":"ponto_interesse"})
	raiz.add_child(area)


static func _bloco(pai: Node3D, id: String, posicao: Vector3, tamanho: Vector3, cor: Color, rotacao: Vector3 = Vector3.ZERO, sem_colisao: bool = false) -> void:
	var visual := MeshInstance3D.new()
	visual.name = id
	var malha := BoxMesh.new()
	malha.size = tamanho
	visual.mesh = malha
	visual.position = posicao
	visual.rotation = rotacao
	visual.material_override = _material(cor)
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	pai.add_child(visual)
	if sem_colisao:
		return
	var corpo := StaticBody3D.new()
	corpo.name = "Colisao_" + id
	corpo.collision_layer = 2
	corpo.collision_mask = 0
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = tamanho
	forma.shape = caixa
	forma.position = posicao
	forma.rotation = rotacao
	corpo.add_child(forma)
	pai.add_child(corpo)


static func _coluna(pai: Node3D, id: String, posicao: Vector3, raio: float, altura: float, cor: Color, emissiva: bool = false, sem_colisao: bool = false) -> void:
	var visual := MeshInstance3D.new()
	visual.name = id
	var malha := CylinderMesh.new()
	malha.top_radius = raio * 0.86
	malha.bottom_radius = raio
	malha.height = altura
	malha.radial_segments = 10
	visual.mesh = malha
	visual.position = posicao
	visual.material_override = _material(cor, emissiva)
	pai.add_child(visual)
	if sem_colisao:
		return
	var corpo := StaticBody3D.new()
	corpo.name = "Colisao_" + id
	corpo.collision_layer = 2
	corpo.collision_mask = 0
	var forma := CollisionShape3D.new()
	var cilindro := CylinderShape3D.new()
	cilindro.radius = raio
	cilindro.height = altura
	forma.shape = cilindro
	forma.position = posicao
	corpo.add_child(forma)
	pai.add_child(corpo)


static func _cone(pai: Node3D, id: String, posicao: Vector3, raio: float, altura: float, cor: Color, lados: int = 10) -> void:
	var visual := MeshInstance3D.new()
	visual.name = id
	var malha := CylinderMesh.new()
	malha.top_radius = 0.02
	malha.bottom_radius = raio
	malha.height = altura
	malha.radial_segments = lados
	visual.mesh = malha
	visual.position = posicao
	visual.material_override = _material(cor)
	pai.add_child(visual)


static func _material(cor: Color, emissiva: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	material.roughness = 0.92
	material.metallic = 0.0
	if emissiva:
		material.emission_enabled = true
		material.emission = cor
		material.emission_energy_multiplier = 0.65
	return material
