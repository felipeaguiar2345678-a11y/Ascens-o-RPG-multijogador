extends RefCounted
## Constrói a capital como conteúdo regional carregado sob demanda.
## As portas já carregam IDs estáveis para a futura interação autoritativa.
const CATALOGO_ESTABELECIMENTOS = preload("res://scripts/sistema_estabelecimentos_aurelia.gd")
const CENTRO_MUNDO_2D := CATALOGO_ESTABELECIMENTOS.CENTRO_CIDADE_MUNDO_2D
const IDS_ESTABELECIMENTOS := CATALOGO_ESTABELECIMENTOS.ORDEM_ANGULAR_ESTABELECIMENTOS
const ENTIDADE_INTERAGIVEL_3D = preload("res://scripts/entidade_interagivel_3d.gd")

static func construir(pai: Node3D, posicao: Vector3) -> Node3D:
	if not is_instance_valid(pai):
		return null
	var cidade := Node3D.new()
	cidade.name = "Capital_Aurelia"
	cidade.position = posicao
	cidade.set_meta("regiao_id", "imperio_aurelia")
	pai.add_child(cidade)

	var praca := MeshInstance3D.new()
	praca.name = "Praca_Central"
	var piso := CylinderMesh.new()
	piso.top_radius = 8.35
	piso.bottom_radius = 8.35
	piso.height = 0.12
	piso.radial_segments = 40
	praca.mesh = piso
	praca.position.y = 0.035
	praca.material_override = _material(Color("#a99575"))
	cidade.add_child(praca)

	var muralhas := Node3D.new()
	muralhas.name = "Muralhas"
	cidade.add_child(muralhas)
	for indice in range(16):
		var angulo := TAU * float(indice) / 16.0
		var ponto := Vector3(cos(angulo) * 8.2, 0.0, sin(angulo) * 8.2)
		if indice != 3 and indice != 4:
			var muro := MeshInstance3D.new()
			var bloco := BoxMesh.new()
			bloco.size = Vector3(3.15, 0.72, 0.34)
			muro.mesh = bloco
			muro.position = ponto + Vector3(0.0, 0.43, 0.0)
			muro.rotation.y = angulo + PI * 0.5
			muro.material_override = _material(Color("#9d876b"))
			muralhas.add_child(muro)
		var torre := MeshInstance3D.new()
		var corpo := CylinderMesh.new()
		corpo.top_radius = 0.22
		corpo.bottom_radius = 0.29
		corpo.height = 1.25
		corpo.radial_segments = 9
		torre.mesh = corpo
		torre.position = ponto + Vector3(0.0, 0.62, 0.0)
		torre.material_override = _material(Color("#b19a78"))
		muralhas.add_child(torre)
		var telhado_torre := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.025
		cone.bottom_radius = 0.34
		cone.height = 0.48
		cone.radial_segments = 6
		telhado_torre.mesh = cone
		telhado_torre.position = ponto + Vector3(0.0, 1.48, 0.0)
		telhado_torre.material_override = _material(Color("#854c3c"))
		muralhas.add_child(telhado_torre)

	var estabelecimentos := Node3D.new()
	estabelecimentos.name = "Estabelecimentos"
	cidade.add_child(estabelecimentos)
	var paleta_paredes := [
		Color("#d8c5a2"), Color("#d6c8ae"), Color("#d4b98e"), Color("#c9b69b"),
		Color("#d9c49c"), Color("#c9b99b"), Color("#d8d0b8"), Color("#c9a987")
	]
	var paleta_telhados := [
		Color("#914d3c"), Color("#667b72"), Color("#a45b42"), Color("#87513f"),
		Color("#806b9a"), Color("#8b5942"), Color("#657b80"), Color("#a16b47")
	]
	for indice in range(IDS_ESTABELECIMENTOS.size()):
		var posicao_predio: Vector3 = CATALOGO_ESTABELECIMENTOS.obter_posicao_estabelecimento_3d(IDS_ESTABELECIMENTOS[indice])
		var angulo := atan2(posicao_predio.z, posicao_predio.x)
		var predio := _criar_estabelecimento(
			IDS_ESTABELECIMENTOS[indice],
			paleta_paredes[indice],
			paleta_telhados[indice]
		)
		predio.position = posicao_predio
		predio.rotation.y = -PI * 0.5 - angulo
		estabelecimentos.add_child(predio)

	return cidade


static func _criar_estabelecimento(id: String, cor_parede: Color, cor_telhado: Color) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Estabelecimento_" + id
	raiz.set_meta("estabelecimento_id", id)

	var base := MeshInstance3D.new()
	base.name = "Fundacao"
	var fundacao := BoxMesh.new()
	fundacao.size = Vector3(2.05, 0.18, 1.95)
	base.mesh = fundacao
	base.position.y = 0.09
	base.material_override = _material(Color("#786a58"))
	raiz.add_child(base)

	# A fachada é construída em três partes: o vão central fica livre,
	# sem uma parede invisível bloqueando a porta.
	_adicionar_bloco(raiz, "Fachada_Esquerda", Vector3(-0.68, 0.88, 0.0), Vector3(0.52, 1.42, 1.72), cor_parede)
	_adicionar_bloco(raiz, "Fachada_Direita", Vector3(0.68, 0.88, 0.0), Vector3(0.52, 1.42, 1.72), cor_parede)
	_adicionar_bloco(raiz, "Fachada_Sobre_Porta", Vector3(0.0, 1.48, 0.0), Vector3(0.84, 0.22, 1.72), cor_parede)

	var telhado := MeshInstance3D.new()
	telhado.name = "Telhado"
	var cone := CylinderMesh.new()
	cone.top_radius = 0.035
	cone.bottom_radius = 1.48
	cone.height = 0.94
	cone.radial_segments = 4
	telhado.mesh = cone
	telhado.position.y = 2.02
	telhado.rotation.y = PI * 0.25
	telhado.material_override = _material(cor_telhado)
	raiz.add_child(telhado)

	var porta := MeshInstance3D.new()
	porta.name = "Porta"
	var folha := BoxMesh.new()
	folha.size = Vector3(0.58, 1.02, 0.11)
	porta.mesh = folha
	porta.position = Vector3(0.0, 0.61, 0.91)
	porta.material_override = _material(Color("#49362b"))
	porta.set_meta("estabelecimento_id", id)
	porta.set_meta("interacao_porta", true)
	raiz.add_child(porta)

	var area_porta := Area3D.new()
	area_porta.name = "AreaEntrada"
	area_porta.position = Vector3(0.0, 0.9, CATALOGO_ESTABELECIMENTOS.PROFUNDIDADE_AREA_PORTA_3D)
	area_porta.collision_layer = 0
	area_porta.collision_mask = 1
	area_porta.monitoring = true
	area_porta.set_meta("estabelecimento_id", id)
	area_porta.set_meta("tipo_interacao", "entrar_estabelecimento")
	area_porta.set_script(ENTIDADE_INTERAGIVEL_3D)
	area_porta.set("identificador_persistente", id)
	area_porta.set("tipo_interacao", "estabelecimento")
	area_porta.set("raio_interacao", 2.2)
	area_porta.set("dados_publicos", {"estabelecimentoId": id})
	var alcance := CollisionShape3D.new()
	var volume := BoxShape3D.new()
	volume.size = Vector3(1.35, 2.0, 1.5)
	alcance.shape = volume
	area_porta.add_child(alcance)
	raiz.add_child(area_porta)

	for lado in [-1.0, 1.0]:
		var janela := MeshInstance3D.new()
		janela.name = "Janela"
		var vidro := BoxMesh.new()
		vidro.size = Vector3(0.38, 0.42, 0.09)
		janela.mesh = vidro
		janela.position = Vector3(lado * 0.59, 1.08, 0.89)
		janela.material_override = _material(Color("#8eb2ae"), 0.28, Color("#5c8d87"), 0.16)
		raiz.add_child(janela)

	return raiz



static func _adicionar_bloco(pai: Node3D, id: String, posicao: Vector3, dimensoes: Vector3, cor: Color) -> void:
	var bloco := MeshInstance3D.new()
	bloco.name = id
	var malha := BoxMesh.new()
	malha.size = dimensoes
	bloco.mesh = malha
	bloco.position = posicao
	bloco.material_override = _material(cor)
	pai.add_child(bloco)


static func _material(cor: Color, rugosidade: float = 0.9, emissao: Color = Color.BLACK, energia: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	material.roughness = rugosidade
	material.metallic = 0.0
	if emissao != Color.BLACK:
		material.emission_enabled = true
		material.emission = emissao
		material.emission_energy_multiplier = energia
	return material
