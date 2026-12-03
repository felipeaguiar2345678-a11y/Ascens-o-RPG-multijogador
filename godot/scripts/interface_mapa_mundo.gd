extends Control
## HUD cartográfico: minimapa circular e mapa-múndi com zoom e arrasto.
const Geometria = preload("res://scripts/sistema_geometria_mundo.gd")
const MALHAS_GEOGRAFICAS = preload("res://scripts/sistema_malhas_geograficas.gd")
const COR_OCEANO := Color("#183c49")
const COR_COSTA := Color("#d5c18f")
const COR_ESTRADA := Color("#d4bd8b")
const COR_RIO := Color("#77b9b2")
const TEXTURA_OCEANO_MAR_ETRNO: Texture2D = preload("res://assets/biomas/oceano_mareterno.svg")
const TEXTURA_MONTANHAS_GELIDAS: Texture2D = preload("res://assets/biomas/terreno_montanhas_gelidas.svg")
const TEXTURA_FLORESTA_ARCANA: Texture2D = preload("res://assets/biomas/terreno_floresta_arcana.svg")
const TEXTURA_AURELIA: Texture2D = preload("res://assets/biomas/terreno_aurelia.svg")
const TEXTURA_SOMBRAS: Texture2D = preload("res://assets/biomas/terreno_sombras.svg")
const TEXTURA_REGIAO_CENTRAL: Texture2D = preload("res://assets/biomas/terreno_regiao_central.svg")
const TEXTURA_DESERTO_ANCESTRAL: Texture2D = preload("res://assets/biomas/terreno_deserto_ancestral.svg")

var jogador: Node2D
var _malhas_geograficas: Dictionary = {}
var jogadores_remotos: Dictionary
var mapa_aberto := false
var zoom_mapa := 1.0
var deslocamento_mapa := Vector2.ZERO
var arrastando := false
var ultimo_toque := Vector2.ZERO
var _toques: Dictionary = {}
var _viewport_tamanho := Vector2(1280.0, 720.0)
var _contexto_celeste: Dictionary = {}
var _hora_mostrador := "06:00"
var _contexto_visual_teste := false

func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

func configurar(alvo: Node2D, remotos: Dictionary) -> void:
	jogador = alvo
	jogadores_remotos = remotos
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func aplicar_contexto_visual_teste(contexto: Dictionary) -> void:
	_contexto_visual_teste = true
	_contexto_celeste = contexto.duplicate(true)
	_hora_mostrador = _calcular_hora_mostrador(_contexto_celeste)
	queue_redraw()

func _process(_delta: float) -> void:
	if not mapa_aberto and not _contexto_visual_teste:
		var contexto: Dictionary = RedeMultiplayer.obter_contexto_celeste_publico()
		if not contexto.is_empty():
			_contexto_celeste = contexto
			_hora_mostrador = _calcular_hora_mostrador(contexto)
	if is_instance_valid(jogador):
		queue_redraw()

func _calcular_hora_mostrador(contexto: Dictionary) -> String:
	var segundo := posmod(int(contexto.get("segundoNoCiclo", 0)), maxi(1, int(contexto.get("duracaoCicloSegundos", 12600))))
	var hora := 6
	var minuto := 0
	if segundo < 7200:
		var minutos_periodo := int(floor(float(segundo) / 7200.0 * 720.0))
		hora = 6 + int(minutos_periodo / 60)
		minuto = minutos_periodo % 60
	elif segundo < 8400:
		var tempo := segundo - 7200
		var minutos_periodo := int(floor(float(tempo) / 1200.0 * 120.0))
		hora = 18 + int(minutos_periodo / 60)
		minuto = minutos_periodo % 60
	elif segundo < 10800:
		var tempo := segundo - 8400
		var minutos_periodo := int(floor(float(tempo) / 2400.0 * 480.0))
		hora = (20 + int(minutos_periodo / 60)) % 24
		minuto = minutos_periodo % 60
	else:
		var tempo := segundo - 10800
		var minutos_periodo := int(floor(float(tempo) / 1800.0 * 120.0))
		hora = 4 + int(minutos_periodo / 60)
		minuto = minutos_periodo % 60
	return "%02d:%02d" % [hora, minuto]

func _draw() -> void:
	_viewport_tamanho = get_viewport_rect().size
	if mapa_aberto:
		_desenhar_mapa_completo()
	else:
		_desenhar_minimapa()

func _desenhar_minimapa() -> void:
	var centro := Vector2(_viewport_tamanho.x - 72.0, 76.0)
	var raio := 43.0
	var raio_anel := 51.0
	# A moldura do minimapa também funciona como relógio circular.
	draw_circle(centro + Vector2(0, 3), raio_anel + 4.0, Color("#080f0e", 0.62))
	draw_circle(centro, raio_anel, Color("#171d19"))
	draw_arc(centro, raio_anel, 0.0, TAU, 96, Color("#9a8050", 0.95), 3.0, true)
	draw_circle(centro, raio + 3.0, Color("#c2a56d"))
	draw_circle(centro, raio, COR_OCEANO)
	_desenhar_oceano_texturizado(centro, raio)
	_desenhar_geografia(centro, raio, raio / Geometria.RAIO_TERRA, Vector2.ZERO, false)
	draw_arc(centro, raio - 1.0, 0.0, TAU, 80, Color("#e1cf9e", 0.95), 2.0, true)
	if is_instance_valid(jogador):
		var pos := _projetar(jogador.global_position, centro, raio / Geometria.RAIO_TERRA, Vector2.ZERO)
		draw_circle(pos, 5.5, Color("#fff2c5"))
		draw_circle(pos, 3.0, Color("#d64c42"))
		var direcao := _direcao_jogador()
		var ponta := pos + direcao * 10.0
		var base := pos - direcao * 4.0
		draw_colored_polygon(PackedVector2Array([ponta, base + direcao.rotated(0.72) * 5.0, base + direcao.rotated(-0.72) * 5.0]), Color("#fff2c5"))
	for id in jogadores_remotos:
		var remoto: Node2D = jogadores_remotos[id]
		if is_instance_valid(remoto):
			var ponto := _projetar(remoto.global_position, centro, raio / Geometria.RAIO_TERRA, Vector2.ZERO)
			if ponto.distance_to(centro) <= raio - 4.0:
				draw_circle(ponto, 3.0, Color("#78d7ee"))
	# O aro e a hora ficam por cima da geografia e dos marcadores do mapa.
	_desenhar_anel_relogio(centro, raio_anel)
	_desenhar_botao_mapa()

func _desenhar_anel_relogio(centro: Vector2, raio: float) -> void:
	var periodo := str(_contexto_celeste.get("periodo", "dia"))
	var cor := Color("#d9bd7c")
	if periodo == "crepusculo":
		cor = Color("#d58b68")
	elif periodo == "noite" or periodo == "madrugada":
		cor = Color("#86a9c8")

	# Mostrador integrado ao aro do minimapa, com doze horas e marcas de minutos.
	for marca in range(60):
		var angulo := -PI * 0.5 + TAU * float(marca) / 60.0
		var principal := marca % 5 == 0
		var comprimento := 5.0 if principal else 2.0
		var inicio := centro + Vector2(cos(angulo), sin(angulo)) * (raio - comprimento)
		var fim := centro + Vector2(cos(angulo), sin(angulo)) * (raio - 1.0)
		draw_line(inicio, fim, Color("#e2d0a7", 0.95 if principal else 0.62), 1.25 if principal else 0.7)

	# Números cardeais para leitura rápida do relógio.
	var fonte: Font = ThemeDB.fallback_font
	for item in [{"n": "12", "a": -PI * 0.5}, {"n": "3", "a": 0.0}, {"n": "6", "a": PI * 0.5}, {"n": "9", "a": PI}]:
		var pos_numero := centro + Vector2(cos(item.a), sin(item.a)) * (raio - 9.0)
		var largura := fonte.get_string_size(item.n, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x
		draw_string(fonte, pos_numero + Vector2(-largura * 0.5, 2.5), item.n, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#f0dfb8"))

	# Os ponteiros acompanham o horário calculado do tempo decorrido no mundo.
	var minutos_dia := _minutos_desde_meia_noite(_contexto_celeste)
	var minuto := fposmod(minutos_dia, 60.0)
	var hora := fposmod(minutos_dia / 60.0, 12.0)
	var angulo_minuto := -PI * 0.5 + TAU * minuto / 60.0
	var angulo_hora := -PI * 0.5 + TAU * hora / 12.0
	var ponta_hora := centro + Vector2(cos(angulo_hora), sin(angulo_hora)) * 19.0
	var ponta_minuto := centro + Vector2(cos(angulo_minuto), sin(angulo_minuto)) * 29.0
	# Sombra discreta para destacar os ponteiros sobre a geografia.
	draw_line(centro + Vector2(1, 1), ponta_minuto + Vector2(1, 1), Color("#101713", 0.8), 3.8, true)
	draw_line(centro + Vector2(1, 1), ponta_hora + Vector2(1, 1), Color("#101713", 0.85), 4.8, true)
	draw_line(centro, ponta_hora, Color("#f0dfb8"), 3.0, true)
	draw_line(centro, ponta_minuto, cor, 1.8, true)
	draw_circle(centro, 3.2, Color("#d8bd83"))
	draw_circle(centro, 1.4, Color("#fff0c9"))

	# A hora digital permanece no disco, abaixo do eixo dos ponteiros.
	var pos_hora := Vector2(centro.x, centro.y + 36.0)
	draw_string(fonte, pos_hora + Vector2(0.0, 1.0), _hora_mostrador, HORIZONTAL_ALIGNMENT_CENTER, 30.0, 8, Color("#101712", 0.9))
	draw_string(fonte, pos_hora, _hora_mostrador, HORIZONTAL_ALIGNMENT_CENTER, 30.0, 8, Color("#f0dfb8"))

func _minutos_desde_meia_noite(contexto: Dictionary) -> float:
	var duracao := maxi(1, int(contexto.get("duracaoCicloSegundos", 12600)))
	var segundo := float(posmod(int(contexto.get("segundoNoCiclo", 0)), duracao))
	if segundo < 7200.0:
		return 6.0 * 60.0 + segundo / 7200.0 * 720.0
	elif segundo < 8400.0:
		return 18.0 * 60.0 + (segundo - 7200.0) / 1200.0 * 120.0
	elif segundo < 10800.0:
		return 20.0 * 60.0 + (segundo - 8400.0) / 2400.0 * 480.0
	else:
		return 4.0 * 60.0 + (segundo - 10800.0) / 1800.0 * 120.0

func _desenhar_botao_mapa() -> void:
	var caixa := Rect2(_viewport_tamanho.x - 134.0, 138.0, 120.0, 27.0)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("#192923", 0.94)
	estilo.border_color = Color("#b99a5b", 0.9)
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(9)
	draw_style_box(estilo, caixa)
	var fonte := ThemeDB.fallback_font
	if fonte:
		draw_string(fonte, Vector2(_viewport_tamanho.x - 119.0, 156.0), "⌖  MAPA-MÚNDI", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#f1dfb6"))

func _desenhar_mapa_completo() -> void:
	draw_rect(Rect2(Vector2.ZERO, _viewport_tamanho), Color("#091512", 1.0), true)
	var centro := _viewport_tamanho * 0.5 + Vector2(0.0, 10.0)
	var raio := minf(_viewport_tamanho.x, _viewport_tamanho.y) * 0.435
	draw_circle(centro + Vector2(0, 6), raio + 11.0, Color("#050a09", 0.82))
	draw_circle(centro, raio + 7.0, Color("#142b2d"))
	draw_circle(centro, raio + 5.0, Color("#c4a66a"))
	draw_circle(centro, raio + 2.0, Color("#e5d2a3"))
	draw_circle(centro, raio, COR_OCEANO)
	_desenhar_oceano_texturizado(centro, raio)
	var escala := (raio / Geometria.RAIO_TERRA) * zoom_mapa
	_desenhar_geografia(centro, raio, escala, deslocamento_mapa, true)
	draw_arc(centro, raio, 0.0, TAU, 144, Color("#e4d2a4"), 2.0, true)
	_desenhar_marcas_cartograficas(centro, raio)
	var fonte := ThemeDB.fallback_font
	if fonte:
		# O título fica na margem superior esquerda, sem cobrir as regiões do norte.
		var titulo := Rect2(12.0, 17.0, 136.0, 28.0)
		var placa := StyleBoxFlat.new()
		placa.bg_color = Color("#12241f", 0.96)
		placa.border_color = Color("#b99a5b", 0.94)
		placa.set_border_width_all(1)
		placa.set_corner_radius_all(6)
		draw_style_box(placa, titulo)
		draw_string(fonte, Vector2(20.0, 36.0), "MAPA-MÚNDI", HORIZONTAL_ALIGNMENT_CENTER, 120.0, 14, Color("#f0dfb7"))
	_desenhar_controles_mapa()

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
			return TEXTURA_AURELIA


func _desenhar_poligono_geografico(pontos_mundo: PackedVector2Array, centro: Vector2, escala: float, pan: Vector2, textura: Texture2D, cor_base: Color, opacidade: float, id_malha: String) -> void:
	if pontos_mundo.size() < 3:
		return
	if not _malhas_geograficas.has(id_malha):
		_malhas_geograficas[id_malha] = MALHAS_GEOGRAFICAS.criar(pontos_mundo, cor_base, opacidade)
	var malhas: Dictionary = _malhas_geograficas[id_malha]
	if malhas.is_empty():
		return
	var origem := centro - Geometria.CENTRO_MUNDO * escala + pan
	var transformacao := Transform2D(Vector2(escala, 0.0), Vector2(0.0, escala), origem)
	# ArrayMesh fica retido no cache do CanvasItem; draw_mesh não depende de
	# PackedArrays locais que seriam liberados antes do processamento do desenho.
	draw_mesh(malhas["base"], null, transformacao)
	if textura != null:
		draw_mesh(malhas["textura"], textura, transformacao)


func _desenhar_oceano_texturizado(centro: Vector2, raio: float) -> void:
	var segmentos := 72
	var cor := Color(1.0, 1.0, 1.0, 0.76)
	for indice in range(segmentos):
		var a0 := -PI * 0.5 + TAU * float(indice) / float(segmentos)
		var a1 := -PI * 0.5 + TAU * float(indice + 1) / float(segmentos)
		var p0 := centro + Vector2(cos(a0), sin(a0)) * raio
		var p1 := centro + Vector2(cos(a1), sin(a1)) * raio
		var triangulo := PackedVector2Array([centro, p0, p1])
		var uvs := PackedVector2Array([centro / 128.0, p0 / 128.0, p1 / 128.0])
		draw_polygon(triangulo, PackedColorArray([cor, cor, cor]), uvs, TEXTURA_OCEANO_MAR_ETRNO)


func _desenhar_geografia(centro: Vector2, raio: float, escala: float, pan: Vector2, completo: bool) -> void:
	var continentes: Array = Geometria.obter_continentes()
	for continente in continentes:
		var pontos_mundo: PackedVector2Array = continente["pontos"]
		var id_continente := str(continente.get("id", "continente"))
		var textura := _obter_textura_terreno_continente(id_continente)
		_desenhar_poligono_geografico(pontos_mundo, centro, escala, pan, textura, continente["cor"], 0.94, "continente_" + id_continente)

	for regiao in Geometria.obter_regioes_bioma():
		var pontos_regiao: PackedVector2Array = regiao.get("pontos", PackedVector2Array())
		var id_regiao := str(regiao.get("id", "bioma"))
		_desenhar_poligono_geografico(pontos_regiao, centro, escala, pan, TEXTURA_DESERTO_ANCESTRAL, Color("#b18a55"), 0.96, "bioma_" + id_regiao)

	# Contorno cartográfico em camadas: rocha, areia, água rasa e espuma.
	for continente in continentes:
		var pontos_mundo: PackedVector2Array = continente["pontos"]
		var contorno := PackedVector2Array()
		for ponto in pontos_mundo:
			contorno.append(_projetar(ponto, centro, escala, pan))
		contorno.append(contorno[0])
		draw_polyline(contorno, Color("#0b2832", 0.98), maxf(1.2, escala * 21.0), true)
		draw_polyline(contorno, Color("#b99a6b", 0.98), maxf(1.0, escala * 13.0), true)
		draw_polyline(contorno, Color("#6fa9a3", 0.88), maxf(0.8, escala * 6.0), true)
		draw_polyline(contorno, Color("#e6d8b1", 0.58), maxf(0.6, escala * 1.8), true)

	if completo:
		_desenhar_motivos_biomas(centro, escala, pan, raio)


	# Rio principal: meandros suaves seguem o vale central sem parecerem cortes retos.
	var rio := PackedVector2Array([
		Vector2(1510, 1090), Vector2(1430, 1220), Vector2(1320, 1330),
		Vector2(1370, 1460), Vector2(1280, 1590), Vector2(1320, 1750),
		Vector2(1190, 1910)
	])
	_desenhar_rio_mapeado(rio, centro, escala, pan, raio, maxf(1.1, escala * 15.0))

	# Cada trilha termina dentro do próprio continente; nenhuma estrada cruza o Mar Eterno.
	var estrada_principal := PackedVector2Array([
		Vector2(1190, 1520), Vector2(1130, 1380), Vector2(1050, 1250),
		Vector2(1110, 1120), Vector2(1260, 1010)
	])
	var estrada_oeste := PackedVector2Array([
		Vector2(900, 1340), Vector2(790, 1380), Vector2(700, 1430)
	])
	var estrada_norte := PackedVector2Array([
		Vector2(1400, 710), Vector2(1435, 695), Vector2(1470, 680)
	])
	var estrada_leste_imperio := PackedVector2Array([
		Vector2(1260, 1010), Vector2(1450, 1050), Vector2(1600, 1190), Vector2(1685, 1350)
	])
	var estrada_leste_sombras := PackedVector2Array([
		Vector2(1785, 1350), Vector2(1900, 1450), Vector2(2030, 1600)
	])
	var estrada_sul_imperio := PackedVector2Array([
		Vector2(1190, 1520), Vector2(1260, 1660), Vector2(1320, 1800)
	])
	var estrada_sul_central := PackedVector2Array([
		Vector2(1400, 1950), Vector2(1480, 2040)
	])
	_desenhar_caminho_mapeado(estrada_principal, centro, escala, pan, raio, COR_ESTRADA, maxf(1.0, escala * 10.0))
	_desenhar_caminho_mapeado(estrada_oeste, centro, escala, pan, raio, COR_ESTRADA, maxf(0.9, escala * 8.0))
	_desenhar_caminho_mapeado(estrada_norte, centro, escala, pan, raio, COR_ESTRADA, maxf(0.9, escala * 7.0))
	_desenhar_caminho_mapeado(estrada_leste_imperio, centro, escala, pan, raio, COR_ESTRADA, maxf(1.0, escala * 18.0))
	_desenhar_caminho_mapeado(estrada_leste_sombras, centro, escala, pan, raio, COR_ESTRADA, maxf(1.0, escala * 18.0))
	_desenhar_caminho_mapeado(estrada_sul_imperio, centro, escala, pan, raio, COR_ESTRADA, maxf(1.0, escala * 18.0))
	_desenhar_caminho_mapeado(estrada_sul_central, centro, escala, pan, raio, COR_ESTRADA, maxf(1.0, escala * 18.0))

	_desenhar_ponto_mapa(Vector2(1260, 1010), centro, escala, pan, raio, Color("#e8c47c"), 6.0, "")
	_desenhar_ponto_mapa(Vector2(1190, 1520), centro, escala, pan, raio, Color("#b5d78d"), 5.0, "")
	_desenhar_ponto_mapa(Vector2(1370, 1510), centro, escala, pan, raio, Color("#80c8d7"), 4.0, "")
	if completo:
		_desenhar_ponto_mapa(Vector2(1600, 350), centro, escala, pan, raio, Color("#d96b55"), 5.5, "")
		_desenhar_ponto_mapa(Vector2(1200, 270), centro, escala, pan, raio, Color("#d7c58f"), 4.5, "")
		_desenhar_ponto_mapa(Vector2(1530, 820), centro, escala, pan, raio, Color("#6db4a9"), 4.0, "")
		_rotulo_mapa("MONTANHAS GÉLIDAS", Vector2(1380, 565), centro, escala, pan, raio, Color("#e3edf0"))
		_rotulo_mapa("FLORESTA ARCANA", Vector2(550, 1120), centro, escala, pan, raio, Color("#e0e8c7"))
		_rotulo_mapa("DESERTO ANCESTRAL", Vector2(680, 1570), centro, escala, pan, raio, Color("#f0d09b"))
		_rotulo_mapa("IMPÉRIO", Vector2(1510, 1500), centro, escala, pan, raio, Color("#f8e4b7"))
		_rotulo_mapa("REGIÃO DAS SOMBRAS", Vector2(1870, 1300), centro, escala, pan, raio, Color("#e1d8ec"))
		_rotulo_mapa("REGIÃO CENTRAL", Vector2(1310, 2035), centro, escala, pan, raio, Color("#e0e8c7"))
		_rotulo_mapa("ARENA", Vector2(1200, 270), centro, escala, pan, raio, Color("#f1dfa9"))
		_rotulo_mapa("LAGO AURÉLIA", Vector2(1540, 920), centro, escala, pan, raio, Color("#d2edf0"))
		_rotulo_mapa("AURÉLIA", Vector2(1180, 1080), centro, escala, pan, raio, Color("#f8e4b7"))
		_rotulo_mapa("CLAREIRA INICIAL", Vector2(1100, 1730), centro, escala, pan, raio, Color("#e5efc9"))

	if is_instance_valid(jogador):
		var pos := _projetar(jogador.global_position, centro, escala, pan)
		if pos.distance_to(centro) <= raio:
			draw_circle(pos, 7.0 if completo else 5.0, Color("#fff0b5"))
			draw_circle(pos, 3.5 if completo else 2.8, Color("#c84c42"))
	for id in jogadores_remotos:
		var remoto: Node2D = jogadores_remotos[id]
		if is_instance_valid(remoto):
			var pos_remoto := _projetar(remoto.global_position, centro, escala, pan)
			if pos_remoto.distance_to(centro) <= raio:
				draw_circle(pos_remoto, 4.0, Color("#75d9f0"))
	if completo:
		_desenhar_cidade_cartografica(Vector2(1260, 1010), centro, escala, pan, raio)


func _desenhar_marcas_cartograficas(centro: Vector2, raio: float) -> void:
	for marca in range(72):
		var angulo := -PI * 0.5 + TAU * float(marca) / 72.0
		var principal := marca % 6 == 0
		var comprimento := 7.0 if principal else 3.0
		var inicio := centro + Vector2(cos(angulo), sin(angulo)) * (raio + 3.0)
		var fim := centro + Vector2(cos(angulo), sin(angulo)) * (raio + 3.0 + comprimento)
		draw_line(inicio, fim, Color("#d7c18e", 0.86 if principal else 0.46), 1.4 if principal else 0.8, true)
	var fonte := ThemeDB.fallback_font
	if fonte:
		draw_string(fonte, centro + Vector2(-3.0, -raio + 22.0), "N", HORIZONTAL_ALIGNMENT_CENTER, 8.0, 9, Color("#ead9b2"))


func _desenhar_motivos_biomas(centro: Vector2, escala: float, pan: Vector2, raio: float) -> void:
	# Cordilheira principal: uma espinha de rocha contínua une picos e contrafortes.
	var espinha_montanhas := PackedVector2Array([
		Vector2(990, 600), Vector2(1090, 540), Vector2(1195, 500),
		Vector2(1305, 535), Vector2(1415, 470), Vector2(1515, 505),
		Vector2(1610, 550), Vector2(1715, 600)
	])
	_desenhar_linha_geografica(espinha_montanhas, centro, escala, pan, Color("#536d75", 0.78), maxf(2.2, escala * 42.0))
	_desenhar_linha_geografica(espinha_montanhas, centro, escala, pan, Color("#a8bdba", 0.52), maxf(1.0, escala * 15.0))
	for mundo in [
		Vector2(1010, 575), Vector2(1100, 520), Vector2(1205, 430),
		Vector2(1305, 500), Vector2(1410, 410), Vector2(1510, 460),
		Vector2(1610, 520), Vector2(1700, 565)
	]:
		_desenhar_montanha_cartografica(mundo, centro, escala, pan, raio)

	# Floresta Arcana: três bosques irregulares, em vez de árvores igualmente espaçadas.
	for mundo in [
		Vector2(315, 930), Vector2(365, 885), Vector2(420, 955), Vector2(350, 1015), Vector2(445, 1045),
		Vector2(525, 900), Vector2(585, 950), Vector2(645, 910), Vector2(620, 1005), Vector2(700, 1050),
		Vector2(735, 1150), Vector2(795, 1205), Vector2(745, 1280), Vector2(660, 1245), Vector2(575, 1310),
		Vector2(1080, 1120), Vector2(1550, 1190), Vector2(1540, 1570)
	]:
		_desenhar_arvore_cartografica(mundo, centro, escala, pan, raio, false)

	# Cursos de água interiores alimentam a floresta e os vales do Império.
	var riacho_floresta := PackedVector2Array([
		Vector2(300, 850), Vector2(350, 925), Vector2(330, 1000),
		Vector2(385, 1080), Vector2(375, 1160), Vector2(425, 1235),
		Vector2(465, 1320)
	])
	var riacho_imperial := PackedVector2Array([
		Vector2(1085, 920), Vector2(1130, 980), Vector2(1110, 1040),
		Vector2(1160, 1100), Vector2(1145, 1170), Vector2(1195, 1230)
	])
	_desenhar_rio_mapeado(riacho_floresta, centro, escala, pan, raio, maxf(0.8, escala * 6.0))
	_desenhar_rio_mapeado(riacho_imperial, centro, escala, pan, raio, maxf(0.8, escala * 6.0))

	# Um braço curto liga o Lago Aurélia ao vale principal, como nascente natural.
	var saida_lago := PackedVector2Array([
		Vector2(1530, 820), Vector2(1545, 900), Vector2(1530, 970), Vector2(1510, 1090)
	])
	_desenhar_rio_mapeado(saida_lago, centro, escala, pan, raio, maxf(0.8, escala * 5.5))

	# Colinas suaves: curvas de nível discretas dão volume sem poluir o mapa.
	var colinas_ocidente := PackedVector2Array([
		Vector2(250, 1360), Vector2(355, 1325), Vector2(465, 1345), Vector2(575, 1318), Vector2(675, 1350)
	])
	var colinas_centrais := PackedVector2Array([
		Vector2(980, 1990), Vector2(1100, 1950), Vector2(1230, 1965), Vector2(1360, 1940), Vector2(1510, 1975)
	])
	_desenhar_linha_geografica(colinas_ocidente, centro, escala, pan, Color("#b5c28a", 0.42), maxf(0.7, escala * 3.2))
	_desenhar_linha_geografica(colinas_centrais, centro, escala, pan, Color("#c6c48a", 0.38), maxf(0.7, escala * 3.0))

	# Dunas seguem a faixa sul-oeste do continente, sem atravessar a costa.
	var duna_1 := PackedVector2Array([Vector2(300, 1620), Vector2(420, 1592), Vector2(550, 1610), Vector2(690, 1582), Vector2(820, 1604)])
	var duna_2 := PackedVector2Array([Vector2(280, 1690), Vector2(410, 1665), Vector2(540, 1684), Vector2(690, 1658), Vector2(820, 1675)])
	var duna_3 := PackedVector2Array([Vector2(365, 1760), Vector2(500, 1738), Vector2(640, 1754), Vector2(760, 1735)])
	for duna in [duna_1, duna_2, duna_3]:
		var pontos_tela := PackedVector2Array()
		for ponto in duna:
			pontos_tela.append(_projetar(ponto, centro, escala, pan))
		draw_polyline(pontos_tela, Color("#f0d39a", 0.52), maxf(0.8, escala * 4.0), true)
		draw_polyline(pontos_tela, Color("#72553c", 0.26), maxf(0.5, escala * 1.4), true)

	# Cactos e dunas identificam o Deserto Ancestral sem invadir as praias.
	for mundo in [Vector2(370, 1650), Vector2(560, 1800), Vector2(790, 1635)]:
		_desenhar_cacto_cartografico(mundo, centro, escala, pan, raio)

	# Cristais e rochas de obsidiana marcam a Região das Sombras.
	for mundo in [Vector2(1900, 1030), Vector2(2070, 1190), Vector2(1980, 1480), Vector2(1855, 1640), Vector2(2140, 1360)]:
		_desenhar_cristal_cartografico(mundo, centro, escala, pan, raio)

	# Aurélia: castelo central, aldeias e campos de cultivo.
	for mundo in [Vector2(1085, 1370), Vector2(1530, 1500), Vector2(1460, 1120)]:
		_desenhar_arvore_cartografica(mundo, centro, escala, pan, raio, true)

	# Região Central: três bosques e um vulcão, mantendo o relevo distante da clareira.
	for mundo in [Vector2(955, 2010), Vector2(1110, 2120), Vector2(1580, 2070)]:
		_desenhar_arvore_cartografica(mundo, centro, escala, pan, raio, false)
	_desenhar_vulcao_cartografico(Vector2(1430, 2045), centro, escala, pan, raio)


func _desenhar_montanha_cartografica(mundo: Vector2, centro: Vector2, escala: float, pan: Vector2, raio: float) -> void:
	var p := _projetar(mundo, centro, escala, pan)
	if p.distance_to(centro) > raio - 16.0:
		return
	var h := clampf(escala * 58.0, 11.0, 35.0)
	var sombra := PackedVector2Array([p + Vector2(-h * 0.82, h * 0.48), p + Vector2(-h * 0.10, -h), p + Vector2(h * 0.78, h * 0.48)])
	draw_colored_polygon(sombra, Color("#415c66", 0.95))
	var crista := PackedVector2Array([p + Vector2(-h * 0.10, -h), p + Vector2(h * 0.30, -h * 0.02), p + Vector2(h * 0.05, -h * 0.12), p + Vector2(-h * 0.10, h * 0.14), p + Vector2(-h * 0.30, -h * 0.02)])
	draw_colored_polygon(crista, Color("#eef4e9", 0.96))
	var encosta := PackedVector2Array([p + Vector2(-h * 0.82, h * 0.48), p + Vector2(-h * 0.10, -h), p + Vector2(-h * 0.02, h * 0.48)])
	draw_colored_polygon(encosta, Color("#708d96", 0.92))


func _desenhar_arvore_cartografica(mundo: Vector2, centro: Vector2, escala: float, pan: Vector2, raio: float, dourada: bool) -> void:
	var p := _projetar(mundo, centro, escala, pan)
	if p.distance_to(centro) > raio - 12.0:
		return
	var tamanho := clampf(escala * 43.0, 7.0, 25.0)
	var copa := Color("#244d3d") if not dourada else Color("#3f6846")
	var luz := Color("#6e9a62") if not dourada else Color("#9baa64")
	var sombra := Color("#12271f", 0.48)
	draw_circle(p + Vector2(0.0, tamanho * 0.18), tamanho * 0.52, sombra)
	draw_circle(p + Vector2(-tamanho * 0.22, 0.02 * tamanho), tamanho * 0.34, copa)
	draw_circle(p + Vector2(tamanho * 0.22, -tamanho * 0.06), tamanho * 0.36, copa)
	draw_circle(p + Vector2(0.0, -tamanho * 0.25), tamanho * 0.40, copa)
	draw_circle(p + Vector2(-tamanho * 0.10, -tamanho * 0.25), tamanho * 0.22, luz)
	draw_circle(p + Vector2(tamanho * 0.20, tamanho * 0.12), tamanho * 0.14, luz)


func _desenhar_cristal_cartografico(mundo: Vector2, centro: Vector2, escala: float, pan: Vector2, raio: float) -> void:
	var p := _projetar(mundo, centro, escala, pan)
	if p.distance_to(centro) > raio - 13.0:
		return
	var h := clampf(escala * 42.0, 8.0, 28.0)
	draw_circle(p + Vector2(0, h * 0.34), h * 0.48, Color("#5a3b81", 0.22))
	var grande := PackedVector2Array([p + Vector2(-h * 0.56, h * 0.50), p + Vector2(-h * 0.24, -h * 0.76), p + Vector2(0, -h), p + Vector2(h * 0.38, h * 0.48)])
	draw_colored_polygon(grande, Color("#594b80", 0.98))
	draw_colored_polygon(PackedVector2Array([p + Vector2(-h * 0.24, -h * 0.76), p + Vector2(0, -h), p + Vector2(-h * 0.06, h * 0.40)]), Color("#c2a8e4", 0.96))
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -h), p + Vector2(h * 0.38, h * 0.48), p + Vector2(-h * 0.06, h * 0.40)]), Color("#8068af", 0.96))


func _desenhar_cacto_cartografico(mundo: Vector2, centro: Vector2, escala: float, pan: Vector2, raio: float) -> void:
	var p := _projetar(mundo, centro, escala, pan)
	if p.distance_to(centro) > raio - 13.0:
		return
	var s := clampf(escala * 42.0, 7.0, 25.0)
	draw_circle(p + Vector2(0, s * 0.38), s * 0.50, Color("#4a3928", 0.27))
	var corpo := Color("#4f8056")
	var luz := Color("#a9c27a")
	draw_line(p + Vector2(0, s * 0.45), p + Vector2(0, -s * 0.70), corpo, maxf(2.0, s * 0.26), true)
	draw_line(p + Vector2(-s * 0.38, s * 0.20), p + Vector2(-s * 0.38, -s * 0.12), corpo, maxf(2.0, s * 0.22), true)
	draw_line(p + Vector2(-s * 0.38, -s * 0.12), p + Vector2(-s * 0.12, -s * 0.12), corpo, maxf(2.0, s * 0.22), true)
	draw_line(p + Vector2(s * 0.35, s * 0.26), p + Vector2(s * 0.35, -s * 0.18), corpo, maxf(2.0, s * 0.22), true)
	draw_line(p + Vector2(s * 0.35, -s * 0.18), p + Vector2(s * 0.12, -s * 0.18), corpo, maxf(2.0, s * 0.22), true)
	draw_line(p + Vector2(-s * 0.07, -s * 0.55), p + Vector2(-s * 0.07, s * 0.28), luz, maxf(0.8, s * 0.06), true)


func _desenhar_cidade_cartografica(mundo: Vector2, centro: Vector2, escala: float, pan: Vector2, raio: float) -> void:
	var p := _projetar(mundo, centro, escala, pan)
	if p.distance_to(centro) > raio - 18.0:
		return
	var s := clampf(escala * 70.0, 13.0, 37.0)
	draw_circle(p, s * 0.82, Color("#f1d18b", 0.24))
	draw_rect(Rect2(p + Vector2(-s * 0.42, -s * 0.12), Vector2(s * 0.84, s * 0.68)), Color("#554332"), true)
	draw_rect(Rect2(p + Vector2(-s * 0.34, -s * 0.22), Vector2(s * 0.68, s * 0.70)), Color("#d0b078"), true)
	for torre in [-0.30, 0.0, 0.30]:
		draw_rect(Rect2(p + Vector2(s * torre - s * 0.10, -s * 0.53), Vector2(s * 0.20, s * 0.42)), Color("#f0d69b"), true)
		draw_colored_polygon(PackedVector2Array([p + Vector2(s * torre - s * 0.15, -s * 0.53), p + Vector2(s * torre, -s * 0.76), p + Vector2(s * torre + s * 0.15, -s * 0.53)]), Color("#845d3d"))
	draw_rect(Rect2(p + Vector2(-s * 0.075, s * 0.20), Vector2(s * 0.15, s * 0.28)), Color("#4b3b30"), true)


func _desenhar_vulcao_cartografico(mundo: Vector2, centro: Vector2, escala: float, pan: Vector2, raio: float) -> void:
	var p := _projetar(mundo, centro, escala, pan)
	if p.distance_to(centro) > raio - 18.0:
		return
	var h := clampf(escala * 64.0, 13.0, 38.0)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-h, h * 0.60), p + Vector2(0, -h * 0.88), p + Vector2(h, h * 0.60)]), Color("#34313a"))
	draw_colored_polygon(PackedVector2Array([p + Vector2(-h * 0.42, h * 0.12), p + Vector2(0, -h * 0.88), p + Vector2(h * 0.38, h * 0.12)]), Color("#65514b"))
	draw_arc(p + Vector2(0, -h * 0.74), h * 0.20, PI, TAU, 16, Color("#ffb65f"), maxf(1.0, h * 0.10), true)
	draw_line(p + Vector2(0, -h * 0.34), p + Vector2(h * 0.26, h * 0.45), Color("#db6946"), maxf(1.0, h * 0.11), true)


func _desenhar_ponto_mapa(mundo: Vector2, centro: Vector2, escala: float, pan: Vector2, raio: float, cor: Color, tamanho: float, letra: String) -> void:
	var ponto := _projetar(mundo, centro, escala, pan)
	if ponto.distance_to(centro) > raio - 2.0:
		return
	draw_circle(ponto, tamanho + 2.0, Color("#17221a", 0.8))
	draw_circle(ponto, tamanho, cor)
	if letra != "":
		var fonte := ThemeDB.fallback_font
		if fonte:
			draw_string(fonte, ponto + Vector2(-4, 4), letra, HORIZONTAL_ALIGNMENT_CENTER, 8, 8, Color("#20251c"))

func _rotulo_mapa(rotulo: String, mundo: Vector2, centro: Vector2, escala: float, pan: Vector2, raio: float, cor: Color) -> void:
	var ancora := _projetar(mundo, centro, escala, pan)
	var fonte := ThemeDB.fallback_font
	if fonte == null:
		return
	var tamanho := 8 if rotulo.length() <= 13 else 7
	var medida := fonte.get_string_size(rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho)
	var largura := minf(160.0, medida.x + 18.0)
	var altura := 16.0
	var caixa := Rect2(ancora - Vector2(largura * 0.5, altura * 0.5), Vector2(largura, altura))
	# A placa inteira, e não apenas sua âncora, precisa permanecer dentro da máscara circular.
	for canto in [caixa.position, Vector2(caixa.end.x, caixa.position.y), caixa.end, Vector2(caixa.position.x, caixa.end.y)]:
		if canto.distance_to(centro) > raio - 9.0:
			return
	var placa := StyleBoxFlat.new()
	placa.bg_color = Color("#13251f", 0.88)
	placa.border_color = Color("#b99a5b", 0.78)
	placa.set_border_width_all(1)
	placa.set_corner_radius_all(4)
	draw_style_box(placa, caixa)
	draw_string(fonte, Vector2(caixa.position.x + 8.0, caixa.position.y + 12.5), rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1.0, tamanho, cor)

func _direcao_jogador() -> Vector2:
	if not is_instance_valid(jogador):
		return Vector2.UP
	if jogador is CharacterBody2D:
		var movimento := (jogador as CharacterBody2D).velocity
		if movimento.length_squared() > 1.0:
			return movimento.normalized()
	var direcao_virtual = jogador.get("direcao_virtual")
	if direcao_virtual is Vector2 and direcao_virtual.length_squared() > 0.01:
		return direcao_virtual.normalized()
	return Vector2.UP

func _projetar(mundo: Vector2, centro: Vector2, escala: float, pan: Vector2) -> Vector2:
	return centro + (mundo - Geometria.CENTRO_MUNDO) * escala + pan

func _desenhar_linha_geografica(pontos_mundo: PackedVector2Array, centro: Vector2, escala: float, pan: Vector2, cor: Color, largura: float) -> void:
	if pontos_mundo.size() < 2:
		return
	var pontos_tela := PackedVector2Array()
	for ponto in pontos_mundo:
		pontos_tela.append(_projetar(ponto, centro, escala, pan))
	draw_polyline(pontos_tela, cor, largura, true)

static func suavizar_caminho_cartografico(pontos: PackedVector2Array, subdivisoes: int = 8) -> PackedVector2Array:
	if pontos.size() < 3 or subdivisoes < 2:
		return pontos.duplicate()
	var resultado := PackedVector2Array()
	for indice in range(pontos.size() - 1):
		var p0 := pontos[maxi(indice - 1, 0)]
		var p1 := pontos[indice]
		var p2 := pontos[indice + 1]
		var p3 := pontos[mini(indice + 2, pontos.size() - 1)]
		for passo in range(subdivisoes):
			var t := float(passo) / float(subdivisoes)
			var t2 := t * t
			var t3 := t2 * t
			var curva := 0.5 * (
				(2.0 * p1)
				+ (-p0 + p2) * t
				+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
				+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
			)
			resultado.append(curva)
	resultado.append(pontos[pontos.size() - 1])
	return resultado


func _desenhar_caminho_mapeado(pontos: PackedVector2Array, centro: Vector2, escala: float, pan: Vector2, raio: float, cor: Color, largura: float) -> void:
	var caminho := suavizar_caminho_cartografico(pontos, 8)
	var trecho := PackedVector2Array()
	for mundo in caminho:
		var p := _projetar(mundo, centro, escala, pan)
		if p.distance_to(centro) <= raio - 1.0:
			trecho.append(p)
		elif trecho.size() > 1:
			draw_polyline(trecho, cor, largura, true)
			trecho.clear()
		else:
			trecho.clear()
	if trecho.size() > 1:
		draw_polyline(trecho, Color("#342f27", 0.52), largura + 2.0, true)
		draw_polyline(trecho, cor, largura, true)
		draw_polyline(trecho, Color("#f2dfb4", 0.42), maxf(0.55, largura * 0.24), true)


func _desenhar_rio_mapeado(pontos: PackedVector2Array, centro: Vector2, escala: float, pan: Vector2, raio: float, largura: float) -> void:
	var caminho := suavizar_caminho_cartografico(pontos, 9)
	var trecho := PackedVector2Array()
	for mundo in caminho:
		var p := _projetar(mundo, centro, escala, pan)
		if p.distance_to(centro) <= raio - 1.0:
			trecho.append(p)
		elif trecho.size() > 1:
			_desenhar_trecho_rio(trecho, largura)
			trecho.clear()
		else:
			trecho.clear()
	if trecho.size() > 1:
		_desenhar_trecho_rio(trecho, largura)


func _desenhar_trecho_rio(trecho: PackedVector2Array, largura: float) -> void:
	# Margens azul-escuras, água mineral e reflexo fino no eixo do curso.
	draw_polyline(trecho, Color("#234d55", 0.72), largura + 3.6, true)
	draw_polyline(trecho, Color("#63aeb2", 0.96), largura, true)
	draw_polyline(trecho, Color("#c6e3d8", 0.62), maxf(0.55, largura * 0.18), true)

func _desenhar_controles_mapa() -> void:
	var fonte := ThemeDB.fallback_font
	var x := _viewport_tamanho.x - 118.0
	for i in range(3):
		var caixa := Rect2(x, 24.0 + float(i) * 48.0, 42.0, 38.0)
		var estilo := StyleBoxFlat.new()
		estilo.bg_color = Color("#1b2a23", 0.96)
		estilo.border_color = Color("#c0a46c")
		estilo.set_border_width_all(1)
		estilo.set_corner_radius_all(8)
		draw_style_box(estilo, caixa)
		if fonte:
			var rotulo := "×" if i == 0 else ("+" if i == 1 else "−")
			draw_string(fonte, caixa.position + Vector2(14, 26), rotulo, HORIZONTAL_ALIGNMENT_LEFT, 20, 21, Color("#f1dfb6"))

func _input(event: InputEvent) -> void:
	var pos := Vector2.ZERO
	if event is InputEventMouseButton:
		pos = event.position
		if mapa_aberto:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
				zoom_mapa = minf(zoom_mapa * 1.2, 3.5)
				queue_redraw()
				get_viewport().set_input_as_handled()
				return
			if event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
				zoom_mapa = maxf(zoom_mapa / 1.2, 0.8)
				queue_redraw()
				get_viewport().set_input_as_handled()
				return
			if event.button_index == MOUSE_BUTTON_LEFT:
				if event.pressed:
					if _tratar_controles_mapa(pos):
						get_viewport().set_input_as_handled()
						return
					arrastando = true
					ultimo_toque = pos
				else:
					arrastando = false
				get_viewport().set_input_as_handled()
				return
		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if Rect2(_viewport_tamanho.x - 134.0, 126.0, 120.0, 27.0).has_point(pos) or pos.distance_to(Vector2(_viewport_tamanho.x - 72.0, 76.0)) <= 54.0:
				_abrir_mapa()
				get_viewport().set_input_as_handled()
				return
	elif event is InputEventMouseMotion and mapa_aberto and arrastando:
		deslocamento_mapa += event.position - ultimo_toque
		ultimo_toque = event.position
		queue_redraw()
		get_viewport().set_input_as_handled()
		return
	elif event is InputEventScreenTouch:
		pos = event.position
		if event.pressed:
			_toques[event.index] = pos
			if mapa_aberto:
				if _tratar_controles_mapa(pos):
					get_viewport().set_input_as_handled()
					return
				arrastando = true
				ultimo_toque = pos
			elif Rect2(_viewport_tamanho.x - 134.0, 126.0, 120.0, 27.0).has_point(pos) or pos.distance_to(Vector2(_viewport_tamanho.x - 72.0, 76.0)) <= 54.0:
				_abrir_mapa()
				get_viewport().set_input_as_handled()
				return
		else:
			_toques.erase(event.index)
			arrastando = false
		get_viewport().set_input_as_handled()
		return
	elif event is InputEventScreenDrag and mapa_aberto:
		deslocamento_mapa += event.relative
		queue_redraw()
		get_viewport().set_input_as_handled()
		return

func _tratar_controles_mapa(pos: Vector2) -> bool:
	var x := _viewport_tamanho.x - 118.0
	if Rect2(x, 24, 42, 38).has_point(pos):
		_fechar_mapa()
		return true
	if Rect2(x, 72, 42, 38).has_point(pos):
		zoom_mapa = minf(zoom_mapa * 1.25, 3.5)
		queue_redraw()
		return true
	if Rect2(x, 120, 42, 38).has_point(pos):
		zoom_mapa = maxf(zoom_mapa / 1.25, 0.8)
		queue_redraw()
		return true
	return false

func _abrir_mapa() -> void:
	mapa_aberto = true
	zoom_mapa = 1.0
	deslocamento_mapa = Vector2.ZERO
	queue_redraw()

func _fechar_mapa() -> void:
	mapa_aberto = false
	arrastando = false
	queue_redraw()
