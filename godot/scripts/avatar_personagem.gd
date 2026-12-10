extends Node2D
## Avatar pixelado por camadas, orientado pelo perfil validado pelo servidor.
## A animação não altera o contrato de aparência/equipamentos.

var raca_id := "humano"
var sexo := "masculino"
var aparencia_id := ""
var equipamentos: Dictionary = {}
var durabilidades_equipamentos: Dictionary = {}
var _tempo_animacao := 0.0
var _intensidade_movimento := 0.0
var _direcao_movimento := Vector2.ZERO
## Orientação cardinal persistente do ator no mapa.
var direcao_atual := "frente"
var _camada_rosto: Node2D
var _usar_camada_rosto := false
var _camada_costas: Node2D
var _camada_perfil_lateral: Node2D
var _cabelo_fisico: Node2D
var _mechas_fisicas: Array[Dictionary] = []
var _membros_articulados: Array[Dictionary] = []
var _olhos_expressao: Array[Polygon2D] = []
var _sobrancelhas_expressao: Array[Polygon2D] = []
var _boca_expressao: Polygon2D
var _expressao_atual := "neutra"
var _duracao_expressao := 0.0
var _impulso_cabelo := Vector2.ZERO
var _velocidade_cabelo := Vector2.ZERO
var _alvo_cabelo := Vector2.ZERO
const APRESENTACAO_ARMA = preload("res://scripts/apresentacao_arma.gd")
const CATALOGO_CRIACAO = preload("res://scripts/catalogo_criacao_personagem.gd")
var _apresentacao_arma: Node2D

func definir_movimento(intensidade: float, direcao: Vector2 = Vector2.ZERO) -> void:
	_intensidade_movimento = clampf(intensidade, 0.0, 1.0)
	if direcao.length_squared() > 0.0001:
		_direcao_movimento = direcao.normalized()
		# O eixo dominante evita alternância instável nas diagonais.
		if absf(direcao.x) > absf(direcao.y):
			direcao_atual = "esquerda" if direcao.x < 0.0 else "direita"
		else:
			direcao_atual = "costas" if direcao.y < 0.0 else "frente"
		if direcao_atual == "esquerda":
			_direcao_movimento.x = -_direcao_movimento.x
	elif _intensidade_movimento <= 0.01:
		_direcao_movimento = Vector2.ZERO
	if direcao_atual == "esquerda":
		scale.x = -absf(scale.x)
	elif direcao_atual == "direita":
		scale.x = absf(scale.x)
	if is_instance_valid(_camada_rosto):
		_camada_rosto.visible = direcao_atual == "frente"
	if is_instance_valid(_camada_costas):
		_camada_costas.visible = direcao_atual == "costas"
	if is_instance_valid(_camada_perfil_lateral):
		_camada_perfil_lateral.visible = direcao_atual in ["esquerda", "direita"]
	if is_instance_valid(_apresentacao_arma):
		_apresentacao_arma.definir_direcao(direcao_atual)


func obter_direcao_atual() -> String:
	return direcao_atual


func _process(delta: float) -> void:
	_tempo_animacao += delta
	var passo := sin(_tempo_animacao * 13.0)
	position.y = -absf(passo) * 1.7 * _intensidade_movimento + sin(_tempo_animacao * 2.4) * 0.35 * (1.0 - _intensidade_movimento)
	rotation = sin(_tempo_animacao * 13.0) * 0.035 * _intensidade_movimento
	_animar_membros_articulados(delta)
	_atualizar_fisica_cabelo(delta)
	_atualizar_expressao(delta)



func _criar_membro_articulado(nome: String, origem: Vector2, formas: Array, cores: Array, fase: float) -> void:
	var junta := Node2D.new()
	junta.name = nome
	junta.position = origem
	var escala_membro := Vector2.ONE
	var eh_perna := nome.begins_with("Perna")
	match raca_id:
		"elfo":
			escala_membro = Vector2(0.88, 1.13) if eh_perna else Vector2(0.84, 1.12)
		"anao":
			escala_membro = Vector2(1.22, 0.78) if eh_perna else Vector2(1.12, 0.92)
			if eh_perna:
				junta.position.y += 1.0
		"orc":
			escala_membro = Vector2(1.18, 1.06) if eh_perna else Vector2(1.34, 1.08)
		"fera":
			escala_membro = Vector2(1.04, 1.16) if eh_perna else Vector2(1.08, 1.04)
		"draconiano":
			escala_membro = Vector2(1.12, 1.08)
		"silvestre":
			escala_membro = Vector2(0.94, 1.08)
		"umbral":
			escala_membro = Vector2(0.96, 1.04)
		"gigante":
			escala_membro = Vector2(1.14, 1.12)
	junta.scale = escala_membro
	add_child(junta)
	for indice in range(formas.size()):
		var parte := Polygon2D.new()
		parte.polygon = PackedVector2Array(formas[indice])
		parte.color = cores[indice]
		junta.add_child(parte)
	_membros_articulados.append({"no": junta, "fase": fase, "nome": nome, "recuo": 0.0, "velocidade_recuo": 0.0})


func _animar_membros_articulados(delta: float) -> void:
	# Pernas alternam a passada; braços acompanham em oposição, com amplitude
	# reduzida para manter a leitura da silhueta na câmera superior.
	var ritmo := 13.0
	var amplitude_raca := 1.0
	match raca_id:
		"elfo", "silvestre":
			ritmo = 14.5
			amplitude_raca = 0.88
		"anao", "orc", "gigante":
			ritmo = 10.5
			amplitude_raca = 0.82
		"fera":
			ritmo = 15.0
			amplitude_raca = 1.12
	var ciclo := sin(_tempo_animacao * ritmo) * _intensidade_movimento
	for membro in _membros_articulados:
		var junta := membro.get("no") as Node2D
		if not is_instance_valid(junta):
			continue
		var fase := float(membro.get("fase", 1.0))
		var nome := str(membro.get("nome", ""))
		var amplitude := 0.34 if nome.begins_with("Perna") else 0.19
		var recuo := float(membro.get("recuo", 0.0))
		var velocidade_recuo := float(membro.get("velocidade_recuo", 0.0))
		var aceleracao_recuo := -recuo * 24.0 - velocidade_recuo * 8.5
		velocidade_recuo += aceleracao_recuo * minf(delta, 0.05)
		recuo += velocidade_recuo * minf(delta, 0.05)
		membro["recuo"] = recuo
		membro["velocidade_recuo"] = velocidade_recuo
		junta.rotation = ciclo * fase * amplitude * amplitude_raca + recuo

func configurar(perfil: Dictionary) -> void:
	# A configuração pode ser refeita muitas vezes durante a criação (troca de
	# raça, sexo ou aparência). Remover imediatamente evita colisões de nomes
	# com nós que ainda aguardam queue_free() e mantém referências previsíveis.
	for filho in get_children():
		remove_child(filho)
		filho.free()
	_camada_rosto = null
	_usar_camada_rosto = false
	_camada_costas = null
	_camada_perfil_lateral = null
	_cabelo_fisico = null
	_mechas_fisicas.clear()
	_membros_articulados.clear()
	_olhos_expressao.clear()
	_sobrancelhas_expressao.clear()
	_boca_expressao = null
	_expressao_atual = "neutra"
	_impulso_cabelo = Vector2.ZERO
	_velocidade_cabelo = Vector2.ZERO
	_alvo_cabelo = Vector2.ZERO
	_direcao_movimento = Vector2.ZERO
	_apresentacao_arma = null
	raca_id = str(perfil.get("racaId", "humano"))
	sexo = str(perfil.get("sexo", "masculino"))
	aparencia_id = str(perfil.get("aparenciaId", ""))
	equipamentos = perfil.get("equipamentos", {}).duplicate(true)
	durabilidades_equipamentos = perfil.get("durabilidadeEquipamentos", {}).duplicate(true)
	# Começa com os padrões da raça e sobrepõe somente os campos enviados.
	# Isso também protege perfis antigos/parciais sem apagar altura e porte raciais.
	var anatomia: Dictionary = CATALOGO_CRIACAO.ANATOMIA_RACAS.get(
		raca_id,
		CATALOGO_CRIACAO.ANATOMIA_RACAS["humano"]
	).duplicate(true)
	var anatomia_recebida: Variant = perfil.get("anatomiaRacial", {})
	if anatomia_recebida is Dictionary:
		for chave in anatomia_recebida:
			anatomia[chave] = anatomia_recebida[chave]
	var altura := float(anatomia.get("altura", 1.0))
	var porte := str(anatomia.get("porte", "medio"))
	var largura := 1.0
	if raca_id == "gigante":
		largura = 1.32
	if porte in ["baixo_robusto", "robusto", "muito_forte"]:
		largura = 1.28 if porte == "baixo_robusto" else 1.18
	elif porte == "esguio":
		largura = 0.86
	elif porte == "leve":
		largura = 0.9
	scale = Vector2(largura, altura)
	_desenhar_asas(anatomia)
	_desenhar_cauda(anatomia)
	_desenhar_corpo()
	_desenhar_orelhas(str(anatomia.get("orelhas", "humanas")))
	_desenhar_tracos(anatomia)
	_desenhar_detalhes_pixel(anatomia)
	_desenhar_equipamentos()
	_apresentar_arma_equipada()
	_criar_camada_costas()
	_criar_fisica_cabelo()

func _desenhar_corpo() -> void:
	var pele := Color("#d8a879")
	match raca_id:
		"elfo": pele = Color("#d5b58e")
		"anao": pele = Color("#b98561")
		"orc": pele = Color("#668b55")
		"fera": pele = Color("#c18b68")
		"draconiano": pele = Color("#8d7866")
		"silvestre": pele = Color("#c6c99a")
		"umbral": pele = Color("#75658e")
		"gigante": pele = Color("#b58b68")
	var roupa := Color("#344b62")
	var cabelo := Color("#382b27")
	if "prateado" in aparencia_id or "cor_de_lua" in aparencia_id:
		cabelo = Color("#d5d7df")
	elif "ruivo" in aparencia_id:
		cabelo = Color("#a94e2f")
	elif "trancas" in aparencia_id:
		cabelo = Color("#5a3929")
	elif "careca" in aparencia_id:
		cabelo = pele
	elif raca_id == "umbral":
		cabelo = Color("#211d35")
	elif raca_id == "draconiano":
		cabelo = Color("#403f4a")
	# Personagem recém-criado usa somente roupa íntima: cueca para o masculino;
	# calcinha e sutiã discretos para o feminino. Não há armadura nem acessórios.
	var roupa_intima := Color("#344b62") if sexo == "masculino" else Color("#493c5b")
	_poligono([Vector2(-5, 1), Vector2(5, 1), Vector2(6, 10), Vector2(-6, 10)], pele)
	_desenhar_roupa_intima(roupa_intima)
	_criar_membro_articulado("PernaEsquerda", Vector2(-3, 9), [
		[Vector2(-2, 0), Vector2(2, 0), Vector2(2, 5), Vector2(-2, 5)],
		[Vector2(-3, 4), Vector2(2, 4), Vector2(2, 7), Vector2(-3, 7)]
	], [pele, Color("#302b2a")], -1.0)
	_criar_membro_articulado("PernaDireita", Vector2(3, 9), [
		[Vector2(-2, 0), Vector2(2, 0), Vector2(2, 5), Vector2(-2, 5)],
		[Vector2(-2, 4), Vector2(3, 4), Vector2(4, 7), Vector2(-2, 7)]
	], [pele, Color("#302b2a")], 1.0)
	_criar_membro_articulado("BracoEsquerdo", Vector2(-5, 0), [
		[Vector2(-3, 1), Vector2(0, -1), Vector2(1, 7), Vector2(-2, 8)]
	], [pele], 1.0)
	_criar_membro_articulado("BracoDireito", Vector2(5, 0), [
		[Vector2(0, -1), Vector2(3, 1), Vector2(2, 8), Vector2(-1, 7)]
	], [pele], -1.0)
	_poligono([Vector2(-4, -8), Vector2(4, -8), Vector2(5, -1), Vector2(-5, -1)], pele)
	_desenhar_cabelo(cabelo)
	if "cicatriz" in aparencia_id:
		_poligono([Vector2(1, -6), Vector2(2, -6), Vector2(-1, -2), Vector2(-2, -2)], Color("#8e4d48"))




func _desenhar_roupa_intima(cor: Color) -> void:
	if sexo == "feminino":
		# Sutiã com duas taças, alças e faixa inferior claramente separadas.
		_poligono([Vector2(-4, -2), Vector2(-3, -6), Vector2(-2, -6), Vector2(-2, -1)], cor.darkened(0.04))
		_poligono([Vector2(4, -2), Vector2(3, -6), Vector2(2, -6), Vector2(2, -1)], cor.darkened(0.04))
		_poligono([Vector2(-5, -2), Vector2(-3, -3), Vector2(-1, -2), Vector2(-1, 2), Vector2(-5, 2)], cor)
		_poligono([Vector2(5, -2), Vector2(3, -3), Vector2(1, -2), Vector2(1, 2), Vector2(5, 2)], cor)
		_poligono([Vector2(-5, 1), Vector2(5, 1), Vector2(5, 3), Vector2(-5, 3)], cor.darkened(0.12))
		_poligono([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 2), Vector2(-1, 2)], cor.lightened(0.10))
		_poligono([Vector2(-5, 8), Vector2(5, 8), Vector2(4, 10), Vector2(2, 13), Vector2(-2, 13), Vector2(-4, 10)], cor)
		_poligono([Vector2(-5, 8), Vector2(5, 8), Vector2(5, 9), Vector2(-5, 9)], cor.lightened(0.13))
		_poligono([Vector2(-1, 10), Vector2(1, 10), Vector2(2, 12), Vector2(-2, 12)], cor.darkened(0.10))
	else:
		# Cueca de corte simples, com cós e pernas definidos sem parecer uma calça.
		_poligono([Vector2(-5, 8), Vector2(5, 8), Vector2(5, 10), Vector2(3, 13), Vector2(-3, 13), Vector2(-5, 10)], cor)
		_poligono([Vector2(-5, 8), Vector2(5, 8), Vector2(5, 9), Vector2(-5, 9)], cor.lightened(0.14))
		_poligono([Vector2(-1, 9), Vector2(1, 9), Vector2(2, 12), Vector2(-2, 12)], cor.darkened(0.10))
	# Costuras laterais discretas ajudam a roupa a continuar legível em escala pequena.
	_poligono([Vector2(-5, 9), Vector2(-4, 9), Vector2(-4, 10), Vector2(-5, 10)], cor.lightened(0.08))
	_poligono([Vector2(5, 9), Vector2(4, 9), Vector2(4, 10), Vector2(5, 10)], cor.lightened(0.08))


func _desenhar_cabelo(cor: Color) -> void:
	if "careca" in aparencia_id:
		return
	var base := [Vector2(-5, -8), Vector2(-3, -12), Vector2(3, -12), Vector2(5, -8), Vector2(4, -4), Vector2(-4, -4)]
	_poligono(base, cor)
	if "cabelo_curto" in aparencia_id:
		_poligono([Vector2(-5, -9), Vector2(-4, -13), Vector2(0, -12), Vector2(4, -13), Vector2(5, -9), Vector2(3, -8), Vector2(-3, -8)], cor.darkened(0.08))
	elif "cabelo_longo" in aparencia_id or "cabelo_ondulado" in aparencia_id:
		_poligono([Vector2(-5, -9), Vector2(-7, -5), Vector2(-7, 3), Vector2(-5, 5), Vector2(-4, -3)], cor)
		_poligono([Vector2(5, -9), Vector2(7, -5), Vector2(7, 3), Vector2(5, 5), Vector2(4, -3)], cor)
		if "ondulado" in aparencia_id:
			_poligono([Vector2(-7, -1), Vector2(-9, 1), Vector2(-7, 3), Vector2(-5, 1)], cor.lightened(0.08))
	elif "trancas" in aparencia_id:
		for lado in [-1, 1]:
			for faixa in range(2):
				var x := float(lado) * (4.0 + faixa * 1.5)
				_poligono([Vector2(x, -10), Vector2(x + lado, -6), Vector2(x, -2), Vector2(x + lado, 2), Vector2(x - lado, 3), Vector2(x - lado * 0.5, -3)], cor.lightened(0.04 * faixa))
	elif "rabo_cavalo" in aparencia_id:
		_poligono([Vector2(4, -9), Vector2(8, -8), Vector2(10, -3), Vector2(8, 3), Vector2(6, 2), Vector2(7, -4)], cor)
	elif "cicatriz" in aparencia_id:
		_poligono([Vector2(-5, -9), Vector2(-3, -13), Vector2(3, -12), Vector2(5, -8), Vector2(2, -9), Vector2(-2, -9)], cor)
	else:
		_poligono([Vector2(-5, -9), Vector2(-3, -12), Vector2(3, -12), Vector2(5, -8), Vector2(4, -7), Vector2(-4, -7)], cor)

func _desenhar_asas(anatomia: Dictionary) -> void:
	var tipo := str(anatomia.get("asas", "nenhuma"))
	if tipo not in ["draconicas_recolhidas", "sombrias_opcionais"]:
		return
	var grupo := Node2D.new()
	grupo.name = "AsasRaciais"
	grupo.z_index = -2
	add_child(grupo)
	if tipo == "draconicas_recolhidas":
		var membrana := Color("#76584d")
		var borda := Color("#403b3d")
		_poligono_em(grupo, "ContornoAsaEsquerda", [Vector2(-4, 0), Vector2(-10, -5), Vector2(-20, -15), Vector2(-19, -3), Vector2(-25, 7), Vector2(-13, 5), Vector2(-7, 11)], borda)
		_poligono_em(grupo, "ContornoAsaDireita", [Vector2(4, 0), Vector2(10, -5), Vector2(20, -15), Vector2(19, -3), Vector2(25, 7), Vector2(13, 5), Vector2(7, 11)], borda)
		_poligono_em(grupo, "MembranaAsaEsquerda", [Vector2(-5, 1), Vector2(-10, -4), Vector2(-18, -12), Vector2(-17, -3), Vector2(-22, 5), Vector2(-12, 3), Vector2(-7, 9)], membrana)
		_poligono_em(grupo, "MembranaAsaDireita", [Vector2(5, 1), Vector2(10, -4), Vector2(18, -12), Vector2(17, -3), Vector2(22, 5), Vector2(12, 3), Vector2(7, 9)], membrana)
	else:
		var contorno_sombrio := Color("#29263c", 0.94)
		var membrana_sombria := Color("#62527f", 0.86)
		_poligono_em(grupo, "ContornoAsaEsquerda", [Vector2(-4, 0), Vector2(-12, -4), Vector2(-22, -11), Vector2(-20, -1), Vector2(-24, 8), Vector2(-13, 6), Vector2(-7, 10)], contorno_sombrio)
		_poligono_em(grupo, "ContornoAsaDireita", [Vector2(4, 0), Vector2(12, -4), Vector2(22, -11), Vector2(20, -1), Vector2(24, 8), Vector2(13, 6), Vector2(7, 10)], contorno_sombrio)
		_poligono_em(grupo, "MembranaAsaEsquerda", [Vector2(-5, 1), Vector2(-11, -3), Vector2(-19, -8), Vector2(-17, 0), Vector2(-21, 6), Vector2(-12, 4), Vector2(-7, 8)], membrana_sombria)
		_poligono_em(grupo, "MembranaAsaDireita", [Vector2(5, 1), Vector2(11, -3), Vector2(19, -8), Vector2(17, 0), Vector2(21, 6), Vector2(12, 4), Vector2(7, 8)], membrana_sombria)


func _desenhar_cauda(anatomia: Dictionary) -> void:
	var tipo := str(anatomia.get("cauda", "nenhuma"))
	if tipo not in ["draconica", "bestial"]:
		return
	var grupo := Node2D.new()
	grupo.name = "CaudaRacial"
	grupo.z_index = -3
	add_child(grupo)
	if tipo == "draconica":
		var escamas := Color("#8d7866")
		_poligono_em(grupo, "ContornoCauda", [Vector2(3, 7), Vector2(8, 8), Vector2(14, 12), Vector2(20, 13), Vector2(25, 10), Vector2(23, 17), Vector2(17, 19), Vector2(11, 16), Vector2(6, 12), Vector2(2, 10)], Color("#403b3d"))
		_poligono_em(grupo, "EscamasCauda", [Vector2(4, 8), Vector2(9, 9), Vector2(14, 13), Vector2(20, 14), Vector2(23, 12), Vector2(21, 16), Vector2(17, 17), Vector2(11, 14), Vector2(6, 11)], escamas)
		_poligono_em(grupo, "PontaCauda", [Vector2(20, 13), Vector2(25, 10), Vector2(23, 17), Vector2(19, 18)], escamas.darkened(0.28))
	else:
		var pelo := Color("#a87856")
		_poligono_em(grupo, "ContornoCauda", [Vector2(3, 7), Vector2(8, 9), Vector2(14, 13), Vector2(20, 16), Vector2(25, 15), Vector2(22, 21), Vector2(16, 19), Vector2(10, 15), Vector2(5, 11)], Color("#654632"))
		_poligono_em(grupo, "PeloCauda", [Vector2(4, 8), Vector2(9, 10), Vector2(15, 14), Vector2(20, 17), Vector2(23, 16), Vector2(21, 19), Vector2(16, 17), Vector2(10, 14), Vector2(5, 10)], pelo)
		_poligono_em(grupo, "PontaCauda", [Vector2(20, 16), Vector2(25, 15), Vector2(22, 21), Vector2(18, 19)], pelo.lightened(0.12))


func _desenhar_detalhes_pixel(anatomia: Dictionary) -> void:
	var pele := Color("#d8a879")
	match raca_id:
		"elfo": pele = Color("#d5b58e")
		"anao": pele = Color("#b98561")
		"orc": pele = Color("#668b55")
		"fera": pele = Color("#c18b68")
		"draconiano": pele = Color("#8d7866")
		"silvestre": pele = Color("#c6c99a")
		"umbral": pele = Color("#75658e")
	var sombra_pele := pele.darkened(0.22)
	# Luz e sombra em blocos para reforçar o aspecto de pixel art.
	_poligono([Vector2(-4, -7), Vector2(-2, -8), Vector2(-2, -2), Vector2(-4, -1)], pele.lightened(0.18))
	_poligono([Vector2(3, -1), Vector2(5, -2), Vector2(4, 7), Vector2(2, 8)], sombra_pele)
	_poligono([Vector2(-5, 2), Vector2(-3, 2), Vector2(-3, 8), Vector2(-5, 8)], sombra_pele)
	# O rosto é uma camada separada: ao caminhar para longe da câmera superior,
	# os traços frontais desaparecem sem apagar cabelo, crânio ou anatomia racial.
	_camada_rosto = Node2D.new()
	_camada_rosto.name = "CamadaRostoFrontal"
	add_child(_camada_rosto)
	_camada_rosto.visible = direcao_atual == "frente"
	_usar_camada_rosto = true
	# Olhos, sobrancelhas e boca são nós próprios: podem piscar e mudar
	# de expressão sem redesenhar o corpo nem interferir com a câmera superior.
	if not "elmo_fechado" in aparencia_id:
		_criar_tracos_faciais_animados(sombra_pele, anatomia)
	_usar_camada_rosto = false
	# Mantemos a referência à camada para alternar frente/costas/perfil
	# durante a movimentação; somente a inserção de novos polígonos é desligada.
	# Detalhes discretos de costura da roupa íntima, sem cinto ou ornamentos.
	_poligono([Vector2(-4, 9), Vector2(4, 9), Vector2(4, 10), Vector2(-4, 10)], Color("#b8a9c0") if sexo == "feminino" else Color("#9eabb7"))

func _criar_tracos_faciais_animados(sombra_pele: Color, anatomia: Dictionary) -> void:
	var cor_olho := Color("#302c2b")
	var marcas: Array = anatomia.get("marcas", [])
	if marcas.has("olhos_luminosos"):
		cor_olho = Color("#8de4e6")
	elif marcas.has("olhos_reptilianos"):
		cor_olho = Color("#e5bd67")
	for indice in range(2):
		var olho := Polygon2D.new()
		olho.name = "OlhoEsquerdo" if indice == 0 else "OlhoDireito"
		var x := -2.0 if indice == 0 else 2.0
		olho.polygon = PackedVector2Array([
			Vector2(x - 1.0, -6.0), Vector2(x + 1.0, -6.0),
			Vector2(x + 1.0, -5.0), Vector2(x - 1.0, -5.0)
		])
		olho.color = cor_olho
		_camada_rosto.add_child(olho)
		_olhos_expressao.append(olho)
		var sobrancelha := Polygon2D.new()
		sobrancelha.name = "SobrancelhaEsquerda" if indice == 0 else "SobrancelhaDireita"
		sobrancelha.position = Vector2(x, -7.0)
		sobrancelha.polygon = PackedVector2Array([
			Vector2(-1.2, 0.0), Vector2(1.2, -0.7), Vector2(1.2, 0.0)
		])
		sobrancelha.color = Color("#4a3730")
		_camada_rosto.add_child(sobrancelha)
		_sobrancelhas_expressao.append(sobrancelha)
	_poligono([Vector2(0, -5), Vector2(1, -4), Vector2(0, -3)], sombra_pele)
	_boca_expressao = Polygon2D.new()
	_boca_expressao.name = "BocaExpressao"
	_boca_expressao.position = Vector2(0.0, -2.7)
	_boca_expressao.polygon = PackedVector2Array([
		Vector2(-1.2, 0.0), Vector2(1.2, 0.0), Vector2(1.0, 0.45), Vector2(-1.0, 0.45)
	])
	_boca_expressao.color = Color("#754b43")
	_camada_rosto.add_child(_boca_expressao)
	_aplicar_expressao_atual()


## Pode ser chamada por reações do mundo, diálogos e eventos de combate.
## A expressão é cosmética e nunca altera atributos ou decisões do servidor.
func definir_expressao(expressao: String) -> void:
	var permitidas := ["neutra", "feliz", "raiva", "surpresa", "dor", "esforco"]
	_expressao_atual = expressao if expressao in permitidas else "neutra"
	_duracao_expressao = 0.0
	_aplicar_expressao_atual()


## Reações curtas são disparadas por eventos já confirmados pelo jogo.
## A duração é local e não altera dano, animação autoritativa ou rede.
func reagir_a_evento(evento: String, intensidade: float = 1.0) -> void:
	var nome := evento.to_lower()
	if "dano" in nome or "ating" in nome or "golpe" in nome or "impacto" in nome:
		reagir_a_dano(intensidade)
	elif "surpresa" in nome or "descoberta" in nome or "apareceu" in nome:
		_definir_expressao_temporaria("surpresa", 0.85)
	elif "habilidade" in nome or "suprema" in nome or "esforco" in nome or "esforço" in nome:
		_definir_expressao_temporaria("esforco", 0.7)
	elif "vitoria" in nome or "vitória" in nome or "alegria" in nome:
		_definir_expressao_temporaria("feliz", 1.1)


func _definir_expressao_temporaria(expressao: String, duracao: float) -> void:
	definir_expressao(expressao)
	_duracao_expressao = maxf(0.1, duracao)


func _aplicar_expressao_atual() -> void:
	if _olhos_expressao.size() != 2 or _sobrancelhas_expressao.size() != 2 or not is_instance_valid(_boca_expressao):
		return
	for olho in _olhos_expressao:
		olho.scale.y = 1.0
	for sobrancelha in _sobrancelhas_expressao:
		sobrancelha.rotation = 0.0
	_boca_expressao.scale = Vector2.ONE
	match _expressao_atual:
		"feliz":
			_sobrancelhas_expressao[0].rotation = -0.10
			_sobrancelhas_expressao[1].rotation = 0.10
			_boca_expressao.polygon = PackedVector2Array([Vector2(-1.4, -0.1), Vector2(1.4, -0.1), Vector2(1.0, 0.8), Vector2(-1.0, 0.8)])
		"esforco":
			_sobrancelhas_expressao[0].rotation = 0.26
			_sobrancelhas_expressao[1].rotation = -0.26
			for olho in _olhos_expressao:
				olho.scale.y = 0.72
			_boca_expressao.polygon = PackedVector2Array([Vector2(-1.3, 0.05), Vector2(1.3, 0.05), Vector2(0.9, 0.65), Vector2(-0.9, 0.65)])
		"raiva":
			_sobrancelhas_expressao[0].rotation = 0.48
			_sobrancelhas_expressao[1].rotation = -0.48
			_boca_expressao.polygon = PackedVector2Array([Vector2(-1.2, 0.0), Vector2(1.2, 0.0), Vector2(0.8, 0.28), Vector2(-0.8, 0.28)])
		"surpresa":
			for olho in _olhos_expressao:
				olho.scale.y = 1.45
			_boca_expressao.polygon = PackedVector2Array([Vector2(-0.65, -0.25), Vector2(0.65, -0.25), Vector2(0.65, 0.75), Vector2(-0.65, 0.75)])
		"dor":
			for olho in _olhos_expressao:
				olho.scale.y = 0.24
			_sobrancelhas_expressao[0].rotation = -0.38
			_sobrancelhas_expressao[1].rotation = 0.38
			_boca_expressao.polygon = PackedVector2Array([Vector2(-1.0, 0.35), Vector2(1.0, 0.35), Vector2(0.8, -0.15), Vector2(-0.8, -0.15)])
		_:
			_boca_expressao.polygon = PackedVector2Array([Vector2(-1.2, 0.0), Vector2(1.2, 0.0), Vector2(1.0, 0.45), Vector2(-1.0, 0.45)])


func _atualizar_expressao(delta: float) -> void:
	if _duracao_expressao > 0.0:
		_duracao_expressao = maxf(0.0, _duracao_expressao - delta)
		if _duracao_expressao <= 0.0:
			_expressao_atual = "neutra"
			_aplicar_expressao_atual()
	if _olhos_expressao.size() != 2 or _expressao_atual in ["dor", "surpresa"]:
		return
	# Piscada breve e desencontrada em ciclos longos, sem depender de timers.
	var fase := fposmod(_tempo_animacao, 4.8)
	var piscada := clampf(1.0 - absf(fase - 4.62) / 0.10, 0.0, 1.0)
	var atraso_direito := clampf(1.0 - absf(fase - 4.66) / 0.10, 0.0, 1.0)
	var escala_base := 0.72 if _expressao_atual == "esforco" else 1.0
	_olhos_expressao[0].scale.y = lerpf(escala_base, 0.12, piscada)
	_olhos_expressao[1].scale.y = lerpf(escala_base, 0.12, atraso_direito)


func _desenhar_orelhas(tipo: String) -> void:
	if tipo in ["humanas", "nenhuma", ""]:
		return
	var cor := Color("#d8a879")
	if raca_id == "orc":
		cor = Color("#668b55")
	elif raca_id == "draconiano":
		cor = Color("#8d7866")
	var grupo := Node2D.new()
	grupo.name = "OrelhasRaciais"
	add_child(grupo)
	if tipo == "curtas":
		_poligono_em(grupo, "OrelhaEsquerda", [Vector2(-4, -6), Vector2(-8, -8), Vector2(-7, -3), Vector2(-4, -2)], cor)
		_poligono_em(grupo, "OrelhaDireita", [Vector2(4, -6), Vector2(8, -8), Vector2(7, -3), Vector2(4, -2)], cor)
	elif tipo in ["elficas_pontudas", "alongadas", "pontudas_sutis", "orc", "bestiais", "draconicas"]:
		_poligono_em(grupo, "OrelhaEsquerda", [Vector2(-4, -7), Vector2(-12, -10), Vector2(-6, -3)], cor)
		_poligono_em(grupo, "OrelhaDireita", [Vector2(4, -7), Vector2(12, -10), Vector2(6, -3)], cor)


func _desenhar_tracos(anatomia: Dictionary) -> void:
	var marcas: Array = anatomia.get("marcas", [])
	if marcas.has("presas"):
		_poligono([Vector2(-3, -2), Vector2(-2, 1), Vector2(-1, -2)], Color("#f1e8d2"))
		_poligono([Vector2(1, -2), Vector2(2, 1), Vector2(3, -2)], Color("#f1e8d2"))
	if marcas.has("escamas_visiveis"):
		_poligono([Vector2(-6, -1), Vector2(-11, -6), Vector2(-9, 3), Vector2(-5, 5)], Color("#62564f"))
		_poligono([Vector2(6, -1), Vector2(11, -6), Vector2(9, 3), Vector2(5, 5)], Color("#62564f"))
		for i in range(3):
			_poligono([Vector2(-4 + i * 3, 1), Vector2(-3 + i * 3, 0), Vector2(-2 + i * 3, 2)], Color("#d6c18b"))
	if str(anatomia.get("orelhas", "")) == "bestiais":
		_poligono([Vector2(-4, -8), Vector2(-7, -16), Vector2(-1, -11)], Color("#a87856"))
		_poligono([Vector2(4, -8), Vector2(7, -16), Vector2(1, -11)], Color("#a87856"))
	if marcas.has("marcas_folhas"):
		_poligono([Vector2(-5, -2), Vector2(-10, -7), Vector2(-4, -5)], Color("#8da66a"))
		_poligono([Vector2(5, -2), Vector2(10, -7), Vector2(4, -5)], Color("#8da66a"))
	if marcas.has("olhos_luminosos"):
		_poligono([Vector2(-3, -5), Vector2(-1, -5), Vector2(-1, -4), Vector2(-3, -4)], Color("#8de4e6"))
		_poligono([Vector2(1, -5), Vector2(3, -5), Vector2(3, -4), Vector2(1, -4)], Color("#8de4e6"))
	var chifres := str(anatomia.get("chifres", "nenhum"))
	var possui_chifres_visiveis := chifres in ["draconicos", "galhos_opcionais", "sombrios_opcionais"] or (chifres == "variavel" and raca_id == "orc")
	if possui_chifres_visiveis:
		var grupo_chifres := Node2D.new()
		grupo_chifres.name = "ChifresRaciais"
		grupo_chifres.z_index = 2
		add_child(grupo_chifres)
		match chifres:
			"draconicos":
				_poligono_em(grupo_chifres, "ChifreEsquerdo", [Vector2(-4, -10), Vector2(-8, -18), Vector2(-2, -13)], Color("#51483f"))
				_poligono_em(grupo_chifres, "ChifreDireito", [Vector2(4, -10), Vector2(8, -18), Vector2(2, -13)], Color("#51483f"))
			"variavel":
				if raca_id == "orc":
					_poligono_em(grupo_chifres, "ChifreEsquerdo", [Vector2(-4, -9), Vector2(-9, -13), Vector2(-7, -7)], Color("#d2c5a0"))
					_poligono_em(grupo_chifres, "ChifreDireito", [Vector2(4, -9), Vector2(9, -13), Vector2(7, -7)], Color("#d2c5a0"))
			"galhos_opcionais":
				_poligono_em(grupo_chifres, "GalhoEsquerdo", [Vector2(-4, -10), Vector2(-7, -15), Vector2(-6, -12), Vector2(-9, -13), Vector2(-7, -10), Vector2(-3, -8)], Color("#718e4f"))
				_poligono_em(grupo_chifres, "GalhoDireito", [Vector2(4, -10), Vector2(7, -15), Vector2(6, -12), Vector2(9, -13), Vector2(7, -10), Vector2(3, -8)], Color("#718e4f"))
			"sombrios_opcionais":
				_poligono_em(grupo_chifres, "ChifreEsquerdo", [Vector2(-4, -10), Vector2(-8, -16), Vector2(-5, -13), Vector2(-2, -11)], Color("#30283f"))
				_poligono_em(grupo_chifres, "ChifreDireito", [Vector2(4, -10), Vector2(8, -16), Vector2(5, -13), Vector2(2, -11)], Color("#30283f"))
	if marcas.has("barba_opcional") and sexo == "masculino":
		_poligono([Vector2(-4, -2), Vector2(-3, 1), Vector2(0, 4), Vector2(3, 1), Vector2(4, -2), Vector2(2, 2), Vector2(-2, 2)], Color("#76503a"))
	if marcas.has("marcas_folhas"):
		_poligono([Vector2(-5, 3), Vector2(-8, 1), Vector2(-6, 6)], Color("#8da66a"))
		_poligono([Vector2(5, 3), Vector2(8, 1), Vector2(6, 6)], Color("#8da66a"))
	if marcas.has("garras"):
		var grupo_garras := Node2D.new()
		grupo_garras.name = "GarrasRaciais"
		grupo_garras.z_index = 3
		add_child(grupo_garras)
		var cor_garra := Color("#ead8b4")
		_poligono_em(grupo_garras, "GarrasMaoEsquerda", [Vector2(-9, 4), Vector2(-11, 7), Vector2(-8, 6), Vector2(-7, 5)], cor_garra)
		_poligono_em(grupo_garras, "GarrasMaoDireita", [Vector2(9, 4), Vector2(11, 7), Vector2(8, 6), Vector2(7, 5)], cor_garra)
		_poligono_em(grupo_garras, "GarrasPeEsquerdo", [Vector2(-5, 14), Vector2(-7, 17), Vector2(-3, 16)], cor_garra.darkened(0.08))
		_poligono_em(grupo_garras, "GarrasPeDireito", [Vector2(5, 14), Vector2(7, 17), Vector2(3, 16)], cor_garra.darkened(0.08))
	if marcas.has("runa_sombria"):
		var grupo_runas := Node2D.new()
		grupo_runas.name = "MarcasArcanas"
		grupo_runas.z_index = 2
		add_child(grupo_runas)
		var cor_runa := Color("#8de4e6")
		_poligono_em(grupo_runas, "RunaCentral", [Vector2(0, 1), Vector2(2, 3), Vector2(0, 6), Vector2(-2, 3)], cor_runa)
		_poligono_em(grupo_runas, "RunaLateralEsquerda", [Vector2(-4, 3), Vector2(-3, 2), Vector2(-2, 4), Vector2(-4, 5)], cor_runa.darkened(0.12))
		_poligono_em(grupo_runas, "RunaLateralDireita", [Vector2(4, 3), Vector2(3, 2), Vector2(2, 4), Vector2(4, 5)], cor_runa.darkened(0.12))


func _poligono_em(grupo: Node2D, nome: String, pontos: Array, cor: Color) -> void:
	var forma := Polygon2D.new()
	forma.name = nome
	forma.polygon = PackedVector2Array(pontos)
	forma.color = cor
	grupo.add_child(forma)


func _poligono(pontos: Array, cor: Color) -> void:
	var forma := Polygon2D.new()
	forma.polygon = PackedVector2Array(pontos)
	forma.color = cor
	if _usar_camada_rosto and is_instance_valid(_camada_rosto):
		_camada_rosto.add_child(forma)
	else:
		add_child(forma)

func _desenhar_equipamentos() -> void:
	# As peças ocupam somente a silhueta humana; orelhas, chifres, asas e caudas raciais permanecem visíveis.
	var torso := str(equipamentos.get("torso", ""))
	var cabeca := str(equipamentos.get("cabeca", ""))
	var pernas := str(equipamentos.get("pernas", ""))
	var maos := str(equipamentos.get("maos", ""))
	var pes := str(equipamentos.get("pes", ""))
	var costas := str(equipamentos.get("costas", ""))
	var principal := str(equipamentos.get("mao_principal", ""))
	var secundaria := str(equipamentos.get("mao_secundaria", ""))
	var colar := str(equipamentos.get("colar", ""))
	var bracelete := str(equipamentos.get("bracelete", ""))
	var anel := str(equipamentos.get("anel", ""))
	var cinto := str(equipamentos.get("cinto", ""))

	if not costas.is_empty():
		var capa := Color("#57436f") if costas == "manto_arcano" else Color("#654b38")
		_poligono([Vector2(-6, -1), Vector2(-8, 2), Vector2(-7, 12), Vector2(0, 15), Vector2(7, 12), Vector2(8, 2), Vector2(6, -1)], capa)
		_poligono([Vector2(-5, 1), Vector2(5, 1), Vector2(4, 3), Vector2(-4, 3)], capa.lightened(0.18))
		_poligono([Vector2(-1, 0), Vector2(1, 0), Vector2(2, 2), Vector2(-2, 2)], Color("#c6a66d"))
		if costas == "manto_arcano":
			_poligono([Vector2(-1, 4), Vector2(0, 3), Vector2(1, 4), Vector2(0, 7)], Color("#9b83dc"))
			_poligono([Vector2(-3, 8), Vector2(-2, 7), Vector2(-1, 8), Vector2(-2, 9)], Color("#c4b5f0"))
	if not pernas.is_empty():
		var cor_pernas := _cor_peca(pernas)
		_poligono([Vector2(-5, 10), Vector2(-1, 10), Vector2(-1, 15), Vector2(-5, 15)], cor_pernas)
		_poligono([Vector2(1, 10), Vector2(5, 10), Vector2(5, 15), Vector2(1, 15)], cor_pernas)
		var costura_pernas := cor_pernas.lightened(0.22)
		_poligono([Vector2(-4, 11), Vector2(-3, 11), Vector2(-3, 14), Vector2(-4, 14)], costura_pernas)
		_poligono([Vector2(3, 11), Vector2(4, 11), Vector2(4, 14), Vector2(3, 14)], costura_pernas)
	if not pes.is_empty():
		var cor_pes := _cor_peca(pes)
		_poligono([Vector2(-6, 13), Vector2(-1, 13), Vector2(-1, 16), Vector2(-7, 16)], cor_pes)
		_poligono([Vector2(1, 13), Vector2(6, 13), Vector2(7, 16), Vector2(1, 16)], cor_pes)
		_poligono([Vector2(-6, 14), Vector2(-2, 14), Vector2(-2, 15), Vector2(-6, 15)], cor_pes.lightened(0.24))
		_poligono([Vector2(2, 14), Vector2(6, 14), Vector2(6, 15), Vector2(2, 15)], cor_pes.lightened(0.24))
	if not torso.is_empty():
		var cor_torso := _cor_peca(torso)
		_poligono([Vector2(-6, 1), Vector2(-5, -1), Vector2(5, -1), Vector2(6, 1), Vector2(5, 10), Vector2(-5, 10)], cor_torso)
		if torso == "peitoral_placas":
			_poligono([Vector2(-3, 1), Vector2(0, 0), Vector2(3, 1), Vector2(2, 8), Vector2(-2, 8)], Color("#c0c5c8"))
			_poligono([Vector2(-4, 2), Vector2(-3, 2), Vector2(-3, 3), Vector2(-4, 3)], Color("#e5edf2"))
			_poligono([Vector2(3, 2), Vector2(4, 2), Vector2(4, 3), Vector2(3, 3)], Color("#e5edf2"))
		elif torso == "peitoral_malha":
			for y in range(3, 9, 2):
				_poligono([Vector2(-4, y), Vector2(4, y), Vector2(4, y + 1), Vector2(-4, y + 1)], Color("#9da6a9"))
		elif torso == "peitoral_casca":
			_poligono([Vector2(-4, 1), Vector2(-2, 3), Vector2(-3, 8), Vector2(-5, 7)], Color("#a97945"))
			_poligono([Vector2(2, 0), Vector2(4, 3), Vector2(3, 8), Vector2(1, 7)], Color("#5d3927"))
		elif torso == "peitoral_couro":
			_poligono([Vector2(-5, 0), Vector2(-4, 0), Vector2(-3, 9), Vector2(-4, 9)], Color("#c18b58"))
			_poligono([Vector2(4, 0), Vector2(5, 0), Vector2(4, 9), Vector2(3, 9)], Color("#513626"))
		elif torso == "peitoral_malha":
			_poligono([Vector2(-1, 1), Vector2(1, 1), Vector2(1, 9), Vector2(-1, 9)], Color("#aeb8bf"))
	if not maos.is_empty():
		var cor_maos := _cor_peca(maos)
		_poligono([Vector2(-9, 3), Vector2(-5, 4), Vector2(-5, 8), Vector2(-9, 8)], cor_maos)
		_poligono([Vector2(5, 4), Vector2(9, 3), Vector2(9, 8), Vector2(5, 8)], cor_maos)
		_poligono([Vector2(-8, 5), Vector2(-6, 5), Vector2(-6, 6), Vector2(-8, 6)], cor_maos.lightened(0.28))
		_poligono([Vector2(6, 5), Vector2(8, 5), Vector2(8, 6), Vector2(6, 6)], cor_maos.lightened(0.28))
	if not cabeca.is_empty():
		var cor_cabeca := _cor_peca(cabeca)
		_poligono([Vector2(-6, -9), Vector2(-5, -13), Vector2(5, -13), Vector2(6, -9), Vector2(4, -5), Vector2(-4, -5)], cor_cabeca)
		# Laterais abertas para não esconder orelhas raciais.
		_poligono([Vector2(-6, -9), Vector2(-5, -13), Vector2(-2, -13), Vector2(-3, -8)], cor_cabeca)
		_poligono([Vector2(6, -9), Vector2(5, -13), Vector2(2, -13), Vector2(3, -8)], cor_cabeca)
		if cabeca == "capuz_folhas":
			_poligono([Vector2(-3, -12), Vector2(-1, -15), Vector2(1, -12), Vector2(0, -9)], Color("#9ac56b"))
			_poligono([Vector2(0, -12), Vector2(2, -15), Vector2(4, -12), Vector2(2, -9)], Color("#6e9d4d"))
		elif cabeca == "elmo_placas":
			_poligono([Vector2(-4, -12), Vector2(4, -12), Vector2(3, -11), Vector2(-3, -11)], Color("#dce4e9"))
			_poligono([Vector2(-5, -8), Vector2(5, -8), Vector2(4, -7), Vector2(-4, -7)], Color("#64727e"))
		elif cabeca == "elmo_couro":
			_poligono([Vector2(-4, -12), Vector2(4, -12), Vector2(3, -11), Vector2(-3, -11)], Color("#b9895e"))
	if not colar.is_empty():
		var gema_colar := Color("#57d8e8") if colar == "colar_mana" else Color("#e4c66d")
		_poligono([Vector2(-2, -1), Vector2(0, 1), Vector2(2, -1), Vector2(1, 3), Vector2(-1, 3)], Color("#b9a16c"))
		_poligono([Vector2(-1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(0, 3)], gema_colar)
		if colar == "colar_mana":
			_poligono([Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0), Vector2(0, 1)], Color("#c8fbff"))
	if not bracelete.is_empty():
		var metal_bracelete := Color("#d7b65f") if bracelete == "bracelete_runa" else Color("#a9b7c4")
		_poligono([Vector2(-9, 5), Vector2(-5, 5), Vector2(-5, 7), Vector2(-9, 7)], metal_bracelete)
		if bracelete == "bracelete_runa":
			_poligono([Vector2(-8, 5), Vector2(-7, 4), Vector2(-6, 5), Vector2(-7, 6)], Color("#78e5df"))
	if not anel.is_empty():
		_poligono([Vector2(6, 7), Vector2(9, 7), Vector2(9, 9), Vector2(6, 9)], Color("#e7d17a"))
		_poligono([Vector2(7, 6), Vector2(8, 6), Vector2(8, 8), Vector2(7, 8)], Color("#f6e6a4"))
		if anel == "anel_poder":
			_poligono([Vector2(7, 5), Vector2(8, 5), Vector2(9, 6), Vector2(8, 7), Vector2(7, 6)], Color("#d84f57"))
	if not cinto.is_empty():
		var couro_cinto := Color("#8a633e") if cinto == "cinto_viajante" else Color("#6b547e")
		_poligono([Vector2(-5, 7), Vector2(5, 7), Vector2(5, 9), Vector2(-5, 9)], couro_cinto)
		_poligono([Vector2(-1, 7), Vector2(1, 7), Vector2(1, 9), Vector2(-1, 9)], Color("#d7b65f"))
		if cinto == "cinto_viajante":
			_poligono([Vector2(3, 7), Vector2(5, 5), Vector2(6, 8), Vector2(4, 9)], Color("#b88a55"))
	if not secundaria.is_empty():
		var cor_escudo := Color("#98734b") if secundaria == "escudo_madeira" else Color("#9ca8b5")
		_poligono([Vector2(-11, 0), Vector2(-7, -2), Vector2(-5, 1), Vector2(-5, 9), Vector2(-9, 11), Vector2(-12, 7)], cor_escudo)
		_poligono([Vector2(-9, 2), Vector2(-7, 2), Vector2(-7, 8), Vector2(-9, 8)], Color("#e1c37c"))
		if secundaria == "escudo_aco":
			_poligono([Vector2(-10, 1), Vector2(-8, 0), Vector2(-6, 2), Vector2(-6, 3), Vector2(-9, 3)], Color("#dce5eb"))
		elif secundaria == "escudo_arcano":
			_poligono([Vector2(-9, 3), Vector2(-7, 3), Vector2(-7, 7), Vector2(-9, 7)], Color("#67cfe8"))
	# Marcas discretas acompanham a durabilidade real, sem transformar o avatar
	# em uma textura de tecido: placas recebem riscos/entalhes, couro recebe sujeira.
	_aplicar_marcas_desgaste_equipamentos()
	# Armas são renderizadas por ApresentacaoArma; não desenhar silhuetas genéricas.

func _aplicar_marcas_desgaste_equipamentos() -> void:
	var pontos_por_slot := {
		"cabeca":Vector2(0, -10),
		"torso":Vector2(0, 5),
		"pernas":Vector2(0, 12),
		"maos":Vector2(-7, 6),
		"pes":Vector2(3, 14),
		"costas":Vector2(0, 7),
		"mao_secundaria":Vector2(-9, 5)
	}
	for slot in pontos_por_slot:
		var item_id := str(equipamentos.get(slot, ""))
		if item_id.is_empty():
			continue
		var estado_bruto: Variant = durabilidades_equipamentos.get(slot, {})
		var estado: Dictionary = estado_bruto if estado_bruto is Dictionary else {}
		if str(estado.get("itemId", "")) != item_id:
			continue
		var integridade := clampi(int(estado.get("atual", 100)), 0, 100)
		if integridade > 75:
			continue
		var centro: Vector2 = pontos_por_slot[slot]
		var intensidade := 1.0 - float(integridade) / 100.0
		var cor_sujeira := Color(0.20, 0.16, 0.12, 0.22 + intensidade * 0.38)
		var cor_risco := Color("#30363a") if slot in ["cabeca", "torso", "pernas", "maos", "pes", "mao_secundaria"] else Color("#4b3426")
		_poligono([centro + Vector2(-3, -1), centro + Vector2(1, -2), centro + Vector2(3, 0), centro + Vector2(-1, 1)], cor_sujeira)
		_poligono([centro + Vector2(-2, -2), centro + Vector2(1, 1), centro + Vector2(0, 2)], cor_risco)
		if integridade <= 50:
			_poligono([centro + Vector2(2, -3), centro + Vector2(3, -2), centro + Vector2(1, 1), centro + Vector2(0, 0)], cor_sujeira.darkened(0.12))
			_poligono([centro + Vector2(3, 1), centro + Vector2(4, 2), centro + Vector2(1, 3)], cor_risco)
		if integridade <= 25:
			# Trinca/entalhe mais visível no estado crítico.
			_poligono([centro + Vector2(-1, -3), centro + Vector2(0, -2), centro + Vector2(-2, 1), centro + Vector2(-3, 2)], Color("#211f20", 0.92))
			_poligono([centro + Vector2(-2, 1), centro + Vector2(0, 2), centro + Vector2(1, 4)], Color("#d0a36c", 0.7))


func _cor_peca(item_id: String) -> Color:
	match item_id:
		"capuz_folhas":
			return Color("#557b43")
		"peitoral_casca":
			return Color("#80512f")
		"calcas_fibra":
			return Color("#9a784d")
		"luvas_cipo":
			return Color("#66804a")
		"botas_raiz":
			return Color("#70472e")
		"manto_folhas":
			return Color("#476b3d")
		"elmo_couro", "peitoral_couro", "calcas_couro", "luvas_couro", "botas_caminhante":
			return Color("#80583d")
		"elmo_placas", "peitoral_placas", "grevas_aco", "manoplas_placas", "botas_placas":
			return Color("#8998a5")
		"peitoral_malha":
			return Color("#737f89")
	return Color("#66517e")

func _apresentar_arma_equipada() -> void:
	var arma_id := str(equipamentos.get("mao_principal", "")).strip_edges()
	if arma_id.is_empty():
		_apresentacao_arma = null
		return
	_apresentacao_arma = APRESENTACAO_ARMA.new()
	_apresentacao_arma.name = "ApresentacaoArmaEquipada"
	add_child(_apresentacao_arma)
	_apresentacao_arma.configurar(arma_id, "frente")
	var estado_arma: Dictionary = durabilidades_equipamentos.get("mao_principal", {})
	_apresentacao_arma.definir_durabilidade(int(estado_arma.get("atual", 100)), int(estado_arma.get("maxima", 100)))


func _criar_camada_costas() -> void:
	# A vista traseira não é apenas o sprite frontal sem olhos: recebe uma
	# silhueta própria de cabelo/nuca, preservando a mesma identidade escolhida.
	_camada_costas = Node2D.new()
	_camada_costas.name = "CamadaCostas"
	_camada_costas.z_index = 3
	_camada_costas.visible = direcao_atual == "costas"
	add_child(_camada_costas)
	if "careca" in aparencia_id:
		return
	var cor_cabelo := Color("#382b27")
	if "prateado" in aparencia_id or "cor_de_lua" in aparencia_id:
		cor_cabelo = Color("#d5d7df")
	elif "ruivo" in aparencia_id:
		cor_cabelo = Color("#a94e2f")
	elif "trancas" in aparencia_id:
		cor_cabelo = Color("#5a3929")
	elif raca_id == "umbral":
		cor_cabelo = Color("#211d35")
	elif raca_id == "draconiano":
		cor_cabelo = Color("#403f4a")
	var cabelo_traseiro := Polygon2D.new()
	cabelo_traseiro.name = "MassaCabeloTraseiro"
	cabelo_traseiro.polygon = PackedVector2Array([
		Vector2(-7, -7), Vector2(-8, -12), Vector2(-6, -16),
		Vector2(-2, -18), Vector2(3, -17), Vector2(7, -13),
		Vector2(8, -8), Vector2(7, -2), Vector2(6, 3),
		Vector2(4, 5), Vector2(-4, 5), Vector2(-7, 2)
	])
	cabelo_traseiro.color = cor_cabelo
	_camada_costas.add_child(cabelo_traseiro)

	# O perfil lateral usa um único olho e nariz deslocado; não reutiliza o
	# conjunto frontal de dois olhos. A escala horizontal espelha o lado oposto.
	_camada_perfil_lateral = Node2D.new()
	_camada_perfil_lateral.name = "CamadaPerfilLateral"
	_camada_perfil_lateral.z_index = 4
	_camada_perfil_lateral.visible = direcao_atual in ["esquerda", "direita"]
	add_child(_camada_perfil_lateral)
	var olho_perfil := Polygon2D.new()
	olho_perfil.name = "OlhoPerfil"
	olho_perfil.polygon = PackedVector2Array([
		Vector2(2, -6), Vector2(4, -6), Vector2(4, -5), Vector2(2, -5)
	])
	olho_perfil.color = Color("#302c2b")
	_camada_perfil_lateral.add_child(olho_perfil)
	var nariz_perfil := Polygon2D.new()
	nariz_perfil.name = "NarizPerfil"
	nariz_perfil.polygon = PackedVector2Array([
		Vector2(4, -4), Vector2(7, -3), Vector2(4, -2)
	])
	nariz_perfil.color = Color("#b98572")
	_camada_perfil_lateral.add_child(nariz_perfil)
	if "cabelo_longo" in aparencia_id or "cabelo_ondulado" in aparencia_id or "trancas" in aparencia_id:
		var mecha := Polygon2D.new()
		mecha.name = "MechaTraseira"
		mecha.polygon = PackedVector2Array([
			Vector2(-5, -4), Vector2(-7, 1), Vector2(-6, 7),
			Vector2(-3, 9), Vector2(0, 6), Vector2(1, 0)
		])
		mecha.color = cor_cabelo.darkened(0.08)
		_camada_costas.add_child(mecha)
	elif "rabo_cavalo" in aparencia_id:
		var rabo := Polygon2D.new()
		rabo.name = "RaboCavaloTraseiro"
		rabo.polygon = PackedVector2Array([
			Vector2(3, -10), Vector2(8, -8), Vector2(10, -2),
			Vector2(8, 5), Vector2(5, 4), Vector2(6, -3)
		])
		rabo.color = cor_cabelo
		_camada_costas.add_child(rabo)


## Física secundária das mechas: balanço contínuo, inércia ao correr e
## impulso reativo quando o personagem recebe um golpe. A simulação é local;
## não altera hitboxes, dano ou estado autoritativo do servidor.
func reagir_a_dano(intensidade: float = 1.0, direcao_impacto: Vector2 = Vector2.ZERO) -> void:
	var forca := clampf(intensidade, 0.0, 3.0)
	_definir_expressao_temporaria("dor", clampf(0.48 + forca * 0.12, 0.5, 0.9))
	var direcao := direcao_impacto.normalized()
	if direcao_atual == "esquerda":
		direcao.x = -direcao.x
	if direcao.length_squared() < 0.001:
		direcao = Vector2(0.0, 1.0)
	_impulso_cabelo += direcao * (2.8 + forca * 4.2)
	_velocidade_cabelo += direcao * (1.5 + forca * 2.5)
	# O impacto também desloca braços e pernas com respostas diferentes;
	# a mola amortecida evita que o corpo pareça rígido ao receber dano.
	for indice in range(_membros_articulados.size()):
		var membro: Dictionary = _membros_articulados[indice]
		var nome := str(membro.get("nome", ""))
		var lado := -1.0 if nome.ends_with("Esquerda") else 1.0
		var peso := 0.72 if nome.begins_with("Braco") else 0.38
		var sentido := direcao.x * lado + direcao.y * (1.0 if nome.begins_with("Perna") else -0.55)
		membro["velocidade_recuo"] = float(membro.get("velocidade_recuo", 0.0)) + clampf(sentido, -1.5, 1.5) * peso * (1.8 + forca * 1.2)
		_membros_articulados[indice] = membro


func _criar_fisica_cabelo() -> void:
	if "careca" in aparencia_id:
		return
	_cabelo_fisico = Node2D.new()
	_cabelo_fisico.name = "FisicaCabelo"
	_cabelo_fisico.z_index = 5
	add_child(_cabelo_fisico)
	var cor := _obter_cor_cabelo()
	var longo := "cabelo_longo" in aparencia_id or "cabelo_ondulado" in aparencia_id
	var trancado := "trancas" in aparencia_id
	var rabo := "rabo_cavalo" in aparencia_id
	var quantidade := 4 if (longo or trancado or rabo) else 2
	for indice in range(quantidade):
		var fracao := float(indice) / maxf(1.0, float(quantidade - 1))
		var lado := -1.0 if indice % 2 == 0 else 1.0
		var pos_x := lado * (6.5 if indice < 2 else 4.5)
		var pos_y := -5.0 if indice % 2 == 0 else -3.5
		if rabo:
			pos_x = lerpf(4.0, 7.0, fracao)
			pos_y = -7.0
		var comprimento := 5.0
		if longo:
			comprimento = 13.0 + float(indice % 2) * 2.0
		elif trancado:
			comprimento = 15.0 + float(indice % 2) * 1.5
		elif rabo:
			comprimento = 16.0
		var segmentos := 3 if comprimento >= 10.0 else 2
		var raiz := Node2D.new()
		raiz.name = "MechaFisica_%d" % indice
		raiz.position = Vector2(pos_x, pos_y)
		_cabelo_fisico.add_child(raiz)
		var cadeia: Array[Dictionary] = []
		var no_anterior: Node2D = raiz
		var comprimento_segmento := comprimento / float(segmentos)
		for parte in range(segmentos):
			var no_segmento: Node2D
			if parte == 0:
				no_segmento = raiz
			else:
				no_segmento = Node2D.new()
				no_segmento.name = "Segmento_%d" % parte
				no_segmento.position = Vector2(0.0, comprimento_segmento)
				no_anterior.add_child(no_segmento)
			var geometria := Polygon2D.new()
			geometria.name = "GeometriaSegmento"
			var largura_base := 1.25 * (1.0 - float(parte) * 0.13)
			geometria.polygon = PackedVector2Array([
				Vector2(-largura_base, -0.8),
				Vector2(-largura_base * 0.82, comprimento_segmento * 0.48),
				Vector2(-largura_base * 0.35, comprimento_segmento * 0.82),
				Vector2(0.0, comprimento_segmento),
				Vector2(largura_base, comprimento_segmento * 0.58),
				Vector2(largura_base * 0.8, -0.8)
			])
			geometria.color = cor.darkened(0.035 * indice + 0.025 * parte)
			no_segmento.add_child(geometria)
			cadeia.append({
				"no": no_segmento,
				"fase": float(indice) * 1.37 + float(parte) * 0.82,
				"peso": 0.75 + float(indice) * 0.16 + float(parte) * 0.22,
				"velocidade_angular": 0.0,
				"angulo": 0.0,
				"parte": parte,
				"lado": lado
			})
			no_anterior = no_segmento
		_mechas_fisicas.append({
			"no": raiz,
			"segmentos": cadeia,
			"comprimento": comprimento
		})


func _atualizar_fisica_cabelo(delta: float) -> void:
	if _mechas_fisicas.is_empty():
		return
	var dt := minf(delta, 0.05)
	var movimento := -_direcao_movimento * _intensidade_movimento * 2.4
	var vento := Vector2(sin(_tempo_animacao * 1.35) * 0.48, cos(_tempo_animacao * 1.1) * 0.18)
	var alvo := movimento + vento + _impulso_cabelo
	var aceleracao := (alvo - _alvo_cabelo) * 15.0 - _velocidade_cabelo * 7.5
	_velocidade_cabelo += aceleracao * dt
	_alvo_cabelo += _velocidade_cabelo * dt
	_impulso_cabelo = _impulso_cabelo.lerp(Vector2.ZERO, clampf(dt * 4.0, 0.0, 1.0))
	for indice in range(_mechas_fisicas.size()):
		var mecha: Dictionary = _mechas_fisicas[indice]
		var cadeia: Array = mecha.get("segmentos", [])
		var angulo_pai := 0.0
		for parte in range(cadeia.size()):
			var registro: Dictionary = cadeia[parte]
			var no := registro.get("no") as Node2D
			if not is_instance_valid(no):
				continue
			var fase := float(registro.get("fase", 0.0))
			var peso := float(registro.get("peso", 1.0))
			var lado := float(registro.get("lado", 1.0))
			var profundidade := float(parte + 1) / maxf(1.0, float(cadeia.size()))
			var oscilacao := sin(_tempo_animacao * (4.8 + peso) + fase) * 0.055 * _intensidade_movimento
			var direcao_inercia := _alvo_cabelo.x * 0.052 + _alvo_cabelo.y * 0.042
			var impulso_local := (_impulso_cabelo.x * 0.075 + _impulso_cabelo.y * 0.045) * (0.6 + profundidade)
			var alvo_angular := clampf((direcao_inercia + impulso_local) * peso + oscilacao, -0.82, 0.82)
			# Colisão angular acumulada com ombro/costas. O limite é aplicado
			# ao ângulo mundial da cadeia, não apenas à rotação local de cada
			# segmento; assim uma ponta não atravessa o tronco pela soma das juntas.
			var limite_interno := 0.16 if profundidade > 0.5 else 0.30
			var massa := 1.0 + peso * 0.55
			var vel_angular := float(registro.get("velocidade_angular", 0.0))
			var angulo := float(registro.get("angulo", 0.0))
			# Segmentos distais seguem o movimento da raiz com atraso próprio.
			var alvo_final := clampf(alvo_angular + angulo_pai * 0.42, -0.9, 0.9)
			var angulo_global_alvo := alvo_final + angulo_pai
			if lado < 0.0:
				angulo_global_alvo = maxf(angulo_global_alvo, -limite_interno)
			else:
				angulo_global_alvo = minf(angulo_global_alvo, limite_interno)
			alvo_final = clampf(angulo_global_alvo - angulo_pai, -0.9, 0.9)
			var aceleracao_angular := (alvo_final - angulo) * (17.0 / massa) - vel_angular * (6.8 / sqrt(massa))
			vel_angular += aceleracao_angular * dt
			angulo = clampf(angulo + vel_angular * dt, -0.9, 0.9)
			# A barreira também corrige overshoot da integração, mantendo a ponta
			# dentro do envelope seguro mesmo sob impulso forte de dano.
			var angulo_global_atual := angulo + angulo_pai
			if lado < 0.0 and angulo_global_atual < -limite_interno:
				angulo = -limite_interno - angulo_pai
				vel_angular = maxf(0.0, vel_angular)
			elif lado > 0.0 and angulo_global_atual > limite_interno:
				angulo = limite_interno - angulo_pai
				vel_angular = minf(0.0, vel_angular)
			registro["velocidade_angular"] = vel_angular
			registro["angulo"] = angulo
			cadeia[parte] = registro
			no.rotation = angulo
			angulo_pai = angulo
		mecha["segmentos"] = cadeia
		_mechas_fisicas[indice] = mecha


func _obter_cor_cabelo() -> Color:
	if "prateado" in aparencia_id or "cor_de_lua" in aparencia_id:
		return Color("#d5d7df")
	if "ruivo" in aparencia_id:
		return Color("#a94e2f")
	if "trancas" in aparencia_id:
		return Color("#5a3929")
	if raca_id == "umbral":
		return Color("#211d35")
	if raca_id == "draconiano":
		return Color("#403f4a")
	return Color("#382b27")
