extends RefCounted
## Constrói a capital como conteúdo regional carregado sob demanda.
## As portas já carregam IDs estáveis para a futura interação autoritativa.
const CATALOGO_ESTABELECIMENTOS = preload("res://scripts/sistema_estabelecimentos_aurelia.gd")
const CENTRO_MUNDO_2D := CATALOGO_ESTABELECIMENTOS.CENTRO_CIDADE_MUNDO_2D
const IDS_ESTABELECIMENTOS := CATALOGO_ESTABELECIMENTOS.ORDEM_ANGULAR_ESTABELECIMENTOS
const ENTIDADE_INTERAGIVEL_3D = preload("res://scripts/entidade_interagivel_3d.gd")

const RAIO_MURALHA_3D := 22.0
const DIRECOES_PORTAO_3D := [0.0, PI * 0.5, PI, PI * 1.5]
const POSICOES_CASAS_RESIDENCIAIS := [
	Vector2(-270.0, -155.0), Vector2(-150.0, -285.0),
	Vector2(45.0, -305.0), Vector2(230.0, -235.0),
	Vector2(305.0, 35.0), Vector2(205.0, 255.0),
	Vector2(-45.0, 305.0), Vector2(-255.0, 195.0)
]
const ESCALA_ESTABELECIMENTO_3D := 1.15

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

	# A muralha externa envolve os bairros, não apenas a praça central.
	var muralhas := Node3D.new()
	muralhas.name = "Muralhas"
	cidade.add_child(muralhas)
	for indice in range(64):
		var angulo := TAU * float(indice) / 64.0
		if _angulo_proximo_portao(angulo):
			continue
		var radial := Vector3(cos(angulo), 0.0, sin(angulo))
		var ponto := radial * RAIO_MURALHA_3D
		_adicionar_bloco(muralhas, "Muro_%02d" % indice, ponto + Vector3(0.0, 1.18, 0.0), Vector3(2.02, 2.36, 0.62), Color("#93876f"), Vector3(0.0, angulo + PI * 0.5, 0.0))
		if indice % 4 == 0:
			_adicionar_bloco(muralhas, "Merlon_%02d" % indice, ponto + Vector3(0.0, 2.48, 0.0), Vector3(0.48, 0.46, 0.72), Color("#b3a486"), Vector3(0.0, angulo + PI * 0.5, 0.0))
	var torres := Node3D.new()
	torres.name = "Torres"
	cidade.add_child(torres)
	for indice in range(8):
		var angulo := TAU * (float(indice) + 0.5) / 8.0
		var ponto := Vector3(cos(angulo), 0.0, sin(angulo)) * RAIO_MURALHA_3D
		var torre := MeshInstance3D.new()
		torre.name = "Torre_%02d" % indice
		var corpo_torre := CylinderMesh.new()
		corpo_torre.top_radius = 0.52
		corpo_torre.bottom_radius = 0.68
		corpo_torre.height = 2.85
		corpo_torre.radial_segments = 10
		torre.mesh = corpo_torre
		torre.position = ponto + Vector3(0.0, 1.43, 0.0)
		torre.material_override = _material(Color("#a99a7d"))
		torres.add_child(torre)
		var telhado_torre := MeshInstance3D.new()
		telhado_torre.name = "Telhado_Torre_%02d" % indice
		var cone_torre := CylinderMesh.new()
		cone_torre.top_radius = 0.035
		cone_torre.bottom_radius = 0.86
		cone_torre.height = 1.18
		cone_torre.radial_segments = 8
		telhado_torre.mesh = cone_torre
		telhado_torre.position = ponto + Vector3(0.0, 3.38, 0.0)
		telhado_torre.material_override = _material(Color("#784a3c"))
		torres.add_child(telhado_torre)

	# Quatro portões cardeais conectam a muralha às avenidas da cidade.
	var portao := Node3D.new()
	portao.name = "Portao_Principal"
	portao.position = Vector3(0.0, 0.0, RAIO_MURALHA_3D)
	portao.rotation.y = -PI
	portao.scale = Vector3(1.45, 1.45, 1.45)
	cidade.add_child(portao)
	for lado in [-1.0, 1.0]:
		_adicionar_bloco(portao, "Pilar_%s" % ("Esquerdo" if lado < 0.0 else "Direito"), Vector3(lado * 1.22, 1.24, 0.0), Vector3(0.48, 2.48, 0.72), Color("#b6a184"))
		_adicionar_bloco(portao, "Capitel_%s" % ("Esquerdo" if lado < 0.0 else "Direito"), Vector3(lado * 1.22, 2.55, 0.0), Vector3(0.72, 0.22, 0.88), Color("#d1bd99"))
		var folha_portao := MeshInstance3D.new()
		folha_portao.name = "FolhaAberta_%s" % ("Esquerda" if lado < 0.0 else "Direita")
		var madeira_portao := BoxMesh.new()
		madeira_portao.size = Vector3(0.14, 1.82, 0.76)
		folha_portao.mesh = madeira_portao
		folha_portao.position = Vector3(lado * 0.82, 0.92, 0.0)
		folha_portao.rotation.y = lado * PI * 0.5
		folha_portao.material_override = _material(Color("#553a2b"))
		portao.add_child(folha_portao)
	_adicionar_bloco(portao, "Viga_Arco", Vector3(0.0, 2.55, 0.0), Vector3(2.85, 0.42, 0.78), Color("#c8b28d"))
	_adicionar_bloco(portao, "Friso_Dourado", Vector3(0.0, 2.78, 0.0), Vector3(2.12, 0.08, 0.82), Color("#b18a4e"))
	for indice in range(5):
		_adicionar_bloco(portao, "Merlon_%02d" % indice, Vector3(-0.88 + float(indice) * 0.44, 2.98, 0.0), Vector3(0.24, 0.28, 0.76), Color("#b6a184"))
	var portoes_secundarios := Node3D.new()
	portoes_secundarios.name = "Portoes_Secundarios"
	cidade.add_child(portoes_secundarios)
	var nomes_portoes := ["Leste", "Oeste", "Norte"]
	var indices_direcoes := [0, 2, 3]
	for indice in range(indices_direcoes.size()):
		var angulo: float = DIRECOES_PORTAO_3D[int(indices_direcoes[indice])]
		var portao_secundario := portao.duplicate() as Node3D
		portao_secundario.name = "Portao_" + nomes_portoes[indice]
		portao_secundario.position = Vector3(cos(angulo), 0.0, sin(angulo)) * RAIO_MURALHA_3D
		portao_secundario.rotation.y = -PI * 0.5 - angulo
		portoes_secundarios.add_child(portao_secundario)
	var ruas := Node3D.new()
	ruas.name = "Ruas"
	cidade.add_child(ruas)
	for indice_direcao in range(DIRECOES_PORTAO_3D.size()):
		var angulo: float = DIRECOES_PORTAO_3D[indice_direcao]
		var radial := Vector3(cos(angulo), 0.0, sin(angulo))
		var avenida := Node3D.new()
		avenida.name = "Avenida_%02d" % indice_direcao
		ruas.add_child(avenida)
		# A avenida sul tem pavimentação própria, alinhada ao portão principal.
		# Mantemos o nó cardeal para a estrutura urbana continuar com quatro vias.
		if is_equal_approx(angulo, PI * 0.5):
			continue
		for indice_laje in range(9):
			var laje := MeshInstance3D.new()
			laje.name = "Laje_%02d" % indice_laje
			var malha_laje := BoxMesh.new()
			malha_laje.size = Vector3(2.55, 0.075, 1.42)
			laje.mesh = malha_laje
			var raio := 19.0 - float(indice_laje) * 1.42
			laje.position = radial * raio + Vector3(0.0, 0.06, 0.0)
			laje.rotation.y = -PI * 0.5 - angulo
			laje.material_override = _material(Color("#b5a181") if indice_laje % 2 == 0 else Color("#a38f70"))
			avenida.add_child(laje)

	# A avenida de entrada mantém o mesmo contrato visual usado pelos testes
	# da capital: seis lajes contínuas entre o portão sul e a borda da praça.
	var rua_portao := Node3D.new()
	rua_portao.name = "Rua_Entrada_Praca"
	cidade.add_child(rua_portao)
	for indice in range(6):
		var laje := MeshInstance3D.new()
		laje.name = "Laje_%02d" % indice
		var malha_laje := BoxMesh.new()
		malha_laje.size = Vector3(2.55, 0.075, 1.42)
		laje.mesh = malha_laje
		laje.position = Vector3(0.0, 0.075, RAIO_MURALHA_3D - 1.35 - float(indice) * 2.15)
		laje.material_override = _material(Color("#b5a181") if indice % 2 == 0 else Color("#a38f70"))
		rua_portao.add_child(laje)

	# Fonte baixa como marco da praça central, sem ocupar as entradas dos prédios.
	var fonte := Node3D.new()
	fonte.name = "Fonte_Praca_Central"
	fonte.position = Vector3(0.0, 0.0, 4.6)
	cidade.add_child(fonte)
	var base_fonte := MeshInstance3D.new()
	var base_circular := CylinderMesh.new()
	base_circular.top_radius = 1.18
	base_circular.bottom_radius = 1.32
	base_circular.height = 0.34
	base_circular.radial_segments = 32
	base_fonte.mesh = base_circular
	base_fonte.position.y = 0.18
	base_fonte.material_override = _material(Color("#88765e"))
	fonte.add_child(base_fonte)
	var agua_fonte := MeshInstance3D.new()
	var agua_circular := CylinderMesh.new()
	agua_circular.top_radius = 0.94
	agua_circular.bottom_radius = 0.94
	agua_circular.height = 0.055
	agua_circular.radial_segments = 32
	agua_fonte.mesh = agua_circular
	agua_fonte.position.y = 0.36
	agua_fonte.material_override = _material(Color("#65999a"), 0.24, Color("#3b777d"), 0.12)
	fonte.add_child(agua_fonte)
	var coluna_fonte := MeshInstance3D.new()
	var coluna_malha := CylinderMesh.new()
	coluna_malha.top_radius = 0.19
	coluna_malha.bottom_radius = 0.27
	coluna_malha.height = 0.88
	coluna_fonte.mesh = coluna_malha
	coluna_fonte.position.y = 0.76
	coluna_fonte.material_override = _material(Color("#c1aa83"))
	fonte.add_child(coluna_fonte)

	_criar_castelo_central(cidade)
	_criar_barracas_mercado(cidade)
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
		predio.scale = Vector3.ONE * ESCALA_ESTABELECIMENTO_3D
		estabelecimentos.add_child(predio)

	var casas_residenciais := Node3D.new()
	casas_residenciais.name = "Casas_Residenciais"
	for indice in range(POSICOES_CASAS_RESIDENCIAIS.size()):
		var posicao_2d: Vector2 = POSICOES_CASAS_RESIDENCIAIS[indice]
		var posicao_casa := Vector3(posicao_2d.x / 10.0, 0.0, posicao_2d.y / 10.0)
		var angulo := atan2(posicao_casa.z, posicao_casa.x)
		var casa := _criar_estabelecimento("residencial_%02d" % indice, Color("#b9a783") if indice % 2 == 0 else Color("#c7b18c"), Color("#765043") if indice % 2 == 0 else Color("#647b82"))
		casa.name = "Casa_Residencial_%02d" % indice
		casa.position = posicao_casa
		casa.rotation.y = -PI * 0.5 - angulo
		casa.scale = Vector3(1.95, 1.95, 1.95)
		var area_interacao := casa.get_node_or_null("AreaEntrada")
		if is_instance_valid(area_interacao):
			area_interacao.free()
		casa.set_meta("tipo_edificio", "residencial")
		casas_residenciais.add_child(casa)
	cidade.add_child(casas_residenciais)
	return cidade


static func _angulo_proximo_portao(angulo: float) -> bool:
	for direcao in DIRECOES_PORTAO_3D:
		if absf(wrapf(angulo - float(direcao), -PI, PI)) < 0.13:
			return true
	return false


static func _criar_castelo_central(cidade: Node3D) -> void:
	var castelo := Node3D.new()
	castelo.name = "Castelo_Central"
	castelo.position = Vector3(0.0, 0.0, -2.8)
	cidade.add_child(castelo)
	_adicionar_bloco(castelo, "Fundacao_Castelo", Vector3(0.0, 0.18, 0.0), Vector3(5.4, 0.36, 5.0), Color("#766f60"))
	_adicionar_bloco(castelo, "Corpo_Castelo", Vector3(0.0, 1.95, 0.0), Vector3(4.7, 3.2, 4.3), Color("#b9aa8d"))
	_adicionar_bloco(castelo, "Porta_Castelo", Vector3(0.0, 1.08, 2.18), Vector3(1.05, 2.0, 0.14), Color("#60432f"))
	_adicionar_bloco(castelo, "Friso_Castelo", Vector3(0.0, 3.52, 0.0), Vector3(5.0, 0.24, 4.6), Color("#8f8067"))
	var telhado := MeshInstance3D.new()
	telhado.name = "Telhado_Castelo"
	var piramide := CylinderMesh.new()
	piramide.top_radius = 0.06
	piramide.bottom_radius = 3.25
	piramide.height = 1.75
	piramide.radial_segments = 4
	telhado.mesh = piramide
	telhado.position = Vector3(0.0, 4.48, 0.0)
	telhado.rotation.y = PI * 0.25
	telhado.material_override = _material(Color("#814b3d"))
	castelo.add_child(telhado)
	for x in [-1.92, 1.92]:
		for z in [-1.7, 1.7]:
			var torre := MeshInstance3D.new()
			torre.name = "Torre_Castelo_%s_%s" % [str(x), str(z)]
			var corpo := CylinderMesh.new()
			corpo.top_radius = 0.38
			corpo.bottom_radius = 0.48
			corpo.height = 3.9
			corpo.radial_segments = 8
			torre.mesh = corpo
			torre.position = Vector3(x, 2.0, z)
			torre.material_override = _material(Color("#c6b798"))
			castelo.add_child(torre)
			var coroa := MeshInstance3D.new()
			coroa.name = "Telhado_Torre_Castelo"
			var cone := CylinderMesh.new()
			cone.top_radius = 0.025
			cone.bottom_radius = 0.62
			cone.height = 0.9
			cone.radial_segments = 8
			coroa.mesh = cone
			coroa.position = Vector3(x, 4.35, z)
			coroa.material_override = _material(Color("#a15e45"))
			castelo.add_child(coroa)


static func _criar_barracas_mercado(cidade: Node3D) -> void:
	var grupo := Node3D.new()
	grupo.name = "Barracas_Mercado"
	cidade.add_child(grupo)
	var posicoes := [Vector3(-11.6, 0.0, -1.8), Vector3(5.4, 0.0, -1.8)]
	var cores := [Color("#a65e48"), Color("#d1b56e")]
	for indice in range(posicoes.size()):
		var barraca := Node3D.new()
		barraca.name = "Barraca_%02d" % indice
		barraca.position = posicoes[indice]
		grupo.add_child(barraca)
		for x in [-1.15, 1.15]:
			for z in [-0.68, 0.68]:
				_adicionar_bloco(barraca, "Mastro_%s_%s" % [str(x), str(z)], Vector3(x, 0.9, z), Vector3(0.13, 1.8, 0.13), Color("#765239"))
		_adicionar_bloco(barraca, "Balcao", Vector3(0.0, 0.86, 0.0), Vector3(2.75, 0.18, 1.55), Color("#98744e"))
		_adicionar_bloco(barraca, "Toldo", Vector3(0.0, 1.86, 0.0), Vector3(3.05, 0.16, 1.92), cores[indice])
		for faixa in range(5):
			var x_faixa := -1.2 + float(faixa) * 0.6
			_adicionar_bloco(barraca, "Faixa_Toldo_%02d" % faixa, Vector3(x_faixa, 1.75, 0.0), Vector3(0.12, 0.12, 1.94), Color("#e2c88b") if faixa % 2 == 0 else cores[indice])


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
	area_porta.position = Vector3(0.0, 0.9, CATALOGO_ESTABELECIMENTOS.PROFUNDIDADE_AREA_PORTA_3D / ESCALA_ESTABELECIMENTO_3D)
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
	volume.size = Vector3(0.62, 0.95, 0.75)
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



static func _adicionar_bloco(pai: Node3D, id: String, posicao: Vector3, dimensoes: Vector3, cor: Color, rotacao: Vector3 = Vector3.ZERO) -> void:
	var bloco := MeshInstance3D.new()
	bloco.name = id
	var malha := BoxMesh.new()
	malha.size = dimensoes
	bloco.mesh = malha
	bloco.position = posicao
	bloco.rotation = rotacao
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
