extends Control
## HUD cartográfico: minimapa circular e mapa-múndi com zoom e arrasto.
const Geometria = preload("res://scripts/sistema_geometria_mundo.gd")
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
	var raio := minf(_viewport_tamanho.x, _viewport_tamanho.y) * 0.405
	draw_circle(centro + Vector2(0, 5), raio + 8.0, Color("#050a09", 0.75))
	draw_circle(centro, raio + 5.0, Color("#c4a66a"))
	draw_circle(centro, raio, COR_OCEANO)
	_desenhar_oceano_texturizado(centro, raio)
	var escala := (raio / Geometria.RAIO_TERRA) * zoom_mapa
	_desenhar_geografia(centro, raio, escala, deslocamento_mapa, true)
	draw_arc(centro, raio, 0.0, TAU, 128, Color("#e4d2a4"), 2.5, true)
	var fonte := ThemeDB.fallback_font
	if fonte:
		draw_string(fonte, Vector2(centro.x - 74, 34), "MAPA-MÚNDI", HORIZONTAL_ALIGNMENT_CENTER, 148, 18, Color("#f0dfb7"))
		draw_string(fonte, Vector2(centro.x - 88, _viewport_tamanho.y - 22), "Arraste para explorar • Use + e − para zoom", HORIZONTAL_ALIGNMENT_CENTER, 176, 11, Color("#d3c7a7"))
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


func _desenhar_poligono_geografico(pontos_mundo: PackedVector2Array, centro: Vector2, escala: float, pan: Vector2, textura: Texture2D, cor_base: Color, opacidade: float = 0.92) -> void:
	if pontos_mundo.size() < 3:
		return
	var triangulos := Geometry2D.triangulate_polygon(pontos_mundo)
	if triangulos.is_empty():
		return
	var cor_textura := Color(1.0, 1.0, 1.0, opacidade)
	for indice in range(0, triangulos.size(), 3):
		var triangulo_tela := PackedVector2Array()
		var triangulo_mundo := PackedVector2Array()
		var uvs := PackedVector2Array()
		for indice_ponto in range(3):
			var ponto_mundo: Vector2 = pontos_mundo[triangulos[indice + indice_ponto]]
			triangulo_mundo.append(ponto_mundo)
			triangulo_tela.append(_projetar(ponto_mundo, centro, escala, pan))
			uvs.append(ponto_mundo / 512.0)
		draw_colored_polygon(triangulo_tela, cor_base)
		if textura != null:
			draw_polygon(triangulo_tela, PackedColorArray([cor_textura, cor_textura, cor_textura]), uvs, textura)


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
		var textura := _obter_textura_terreno_continente(str(continente.get("id", "")))
		_desenhar_poligono_geografico(pontos_mundo, centro, escala, pan, textura, continente["cor"], 0.94)

	for regiao in Geometria.obter_regioes_bioma():
		var pontos_regiao: PackedVector2Array = regiao.get("pontos", PackedVector2Array())
		_desenhar_poligono_geografico(pontos_regiao, centro, escala, pan, TEXTURA_DESERTO_ANCESTRAL, Color("#b18a55"), 0.96)

	# Contorno cartográfico em camadas: rocha, areia, água rasa e espuma.
	for continente in continentes:
		var pontos_mundo: PackedVector2Array = continente["pontos"]
		var contorno := PackedVector2Array()
		for ponto in pontos_mundo:
			contorno.append(_projetar(ponto, centro, escala, pan))
		contorno.append(contorno[0])
		draw_polyline(contorno, Color("#103543", 0.96), maxf(1.0, escala * 34.0), true)
		draw_polyline(contorno, Color("#b99a6b", 0.98), maxf(1.0, escala * 23.0), true)
		draw_polyline(contorno, Color("#6fa9a3", 0.83), maxf(1.0, escala * 12.0), true)
		draw_polyline(contorno, Color("#e6d8b1", 0.68), maxf(0.8, escala * 3.5), true)


	# As pontes aparecem como travessias estreitas; a água continua visível dos dois lados.
	for ponte in Geometria.obter_pontes():
		var inicio: Vector2 = _projetar(ponte["inicio"], centro, escala, pan)
		var fim: Vector2 = _projetar(ponte["fim"], centro, escala, pan)
		var largura := maxf(1.2, escala * float(ponte["largura"]) * 0.46)
		draw_line(inicio, fim, Color("#513a2a"), largura + maxf(1.0, escala * 5.0), true)
		draw_line(inicio, fim, Color("#bd9561"), largura, true)

	var rio := PackedVector2Array([
		Vector2(1510, 1090), Vector2(1430, 1220), Vector2(1320, 1330),
		Vector2(1370, 1460), Vector2(1280, 1590), Vector2(1320, 1750),
		Vector2(1190, 1910)
	])
	_desenhar_caminho_mapeado(rio, centro, escala, pan, raio, COR_RIO, maxf(1.1, escala * 18.0))

	var estrada_principal := PackedVector2Array([
		Vector2(1190, 1520), Vector2(1130, 1380), Vector2(1050, 1250),
		Vector2(1110, 1120), Vector2(1260, 1010)
	])
	var estrada_oeste := PackedVector2Array([
		Vector2(1260, 1010), Vector2(1140, 1100), Vector2(1030, 1210),
		Vector2(967, 1300), Vector2(850, 1340), Vector2(700, 1430)
	])
	var estrada_norte := PackedVector2Array([
		Vector2(1260, 1010), Vector2(1320, 920), Vector2(1380, 830),
		Vector2(1400, 755), Vector2(1400, 710), Vector2(1470, 680)
	])
	var estrada_leste := PackedVector2Array([
		Vector2(1260, 1010), Vector2(1450, 1050), Vector2(1600, 1190),
		Vector2(1732, 1350), Vector2(1780, 1350), Vector2(1900, 1450),
		Vector2(2030, 1600)
	])
	var estrada_sul := PackedVector2Array([
		Vector2(1190, 1520), Vector2(1260, 1660), Vector2(1320, 1800),
		Vector2(1340, 1872), Vector2(1400, 1950), Vector2(1480, 2040)
	])
	_desenhar_caminho_mapeado(estrada_principal, centro, escala, pan, raio, COR_ESTRADA, maxf(1.0, escala * 22.0))
	_desenhar_caminho_mapeado(estrada_oeste, centro, escala, pan, raio, COR_ESTRADA, maxf(1.0, escala * 18.0))
	_desenhar_caminho_mapeado(estrada_norte, centro, escala, pan, raio, COR_ESTRADA, maxf(1.0, escala * 16.0))
	_desenhar_caminho_mapeado(estrada_leste, centro, escala, pan, raio, COR_ESTRADA, maxf(1.0, escala * 18.0))
	_desenhar_caminho_mapeado(estrada_sul, centro, escala, pan, raio, COR_ESTRADA, maxf(1.0, escala * 18.0))

	_desenhar_ponto_mapa(Vector2(1260, 1010), centro, escala, pan, raio, Color("#e8c47c"), 7.0, "A" if completo else "")
	_desenhar_ponto_mapa(Vector2(1190, 1520), centro, escala, pan, raio, Color("#b5d78d"), 5.5, "C" if completo else "")
	_desenhar_ponto_mapa(Vector2(1370, 1510), centro, escala, pan, raio, Color("#80c8d7"), 4.5, "I" if completo else "")
	if completo:
		_desenhar_ponto_mapa(Vector2(1200, 80), centro, escala, pan, raio, Color("#d96b55"), 6.0, "J")
		_desenhar_ponto_mapa(Vector2(1200, 270), centro, escala, pan, raio, Color("#d7c58f"), 4.5, "")
		_desenhar_ponto_mapa(Vector2(1530, 820), centro, escala, pan, raio, Color("#6db4a9"), 4.0, "")
		_rotulo_mapa("MONTANHAS GÉLIDAS", Vector2(1390, 430), centro, escala, pan, raio, Color("#e3edf0"))
		_rotulo_mapa("FLORESTA ARCANA", Vector2(550, 1120), centro, escala, pan, raio, Color("#e0e8c7"))
		_rotulo_mapa("DESERTO ANCESTRAL", Vector2(590, 1760), centro, escala, pan, raio, Color("#f0d09b"))
		_rotulo_mapa("IMPÉRIO", Vector2(1480, 1350), centro, escala, pan, raio, Color("#f8e4b7"))
		_rotulo_mapa("SOMBRAS", Vector2(1890, 1340), centro, escala, pan, raio, Color("#e1d8ec"))
		_rotulo_mapa("TERRAS DO SUL", Vector2(1250, 1880), centro, escala, pan, raio, Color("#e0e8c7"))
		_rotulo_mapa("ARENA", Vector2(1200, 270), centro, escala, pan, raio, Color("#f1dfa9"))
		_rotulo_mapa("LAGO AURÉLIA", Vector2(1400, 800), centro, escala, pan, raio, Color("#d2edf0"))
		_rotulo_mapa("AURÉLIA", Vector2(1260, 1010), centro, escala, pan, raio, Color("#f8e4b7"))
		_rotulo_mapa("CLAREIRA INICIAL", Vector2(1200, 1585), centro, escala, pan, raio, Color("#e5efc9"))
		_rotulo_mapa("MAR ETERNO", Vector2(1800, 650), centro, escala, pan, raio, Color("#9ed9e4"))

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
	var ancora := _projetar(mundo, centro, escala, pan) + Vector2(0, -12)
	var fonte := ThemeDB.fallback_font
	if fonte == null:
		return
	var tamanho := 10 if rotulo.length() <= 12 else 9
	var medida := fonte.get_string_size(rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho)
	var largura := minf(154.0, medida.x + 8.0)
	# A âncora é o centro do rótulo; a caixa inteira precisa caber dentro do mapa circular.
	var inicio := Vector2(ancora.x - largura * 0.5, ancora.y - tamanho - 4.0)
	var fim := Vector2(ancora.x + largura * 0.5, ancora.y + 4.0)
	for canto in [inicio, Vector2(fim.x, inicio.y), fim, Vector2(inicio.x, fim.y)]:
		if canto.distance_to(centro) > raio - 7.0:
			return
	var linha_base := Vector2(ancora.x - largura * 0.5, ancora.y)
	draw_string(fonte, linha_base + Vector2(1.2, 1.5), rotulo, HORIZONTAL_ALIGNMENT_LEFT, largura, tamanho, Color("#101d20", 0.92))
	draw_string(fonte, linha_base, rotulo, HORIZONTAL_ALIGNMENT_LEFT, largura, tamanho, cor)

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

func _desenhar_caminho_mapeado(pontos: PackedVector2Array, centro: Vector2, escala: float, pan: Vector2, raio: float, cor: Color, largura: float) -> void:
	for i in range(pontos.size() - 1):
		var a := _projetar(pontos[i], centro, escala, pan)
		var b := _projetar(pontos[i + 1], centro, escala, pan)
		var trecho := PackedVector2Array()
		for passo in range(17):
			var p := a.lerp(b, float(passo) / 16.0)
			if p.distance_to(centro) <= raio - 1.0:
				trecho.append(p)
			elif trecho.size() > 1:
				draw_polyline(trecho, cor, largura, true)
				trecho.clear()
			else:
				trecho.clear()
		if trecho.size() > 1:
			draw_polyline(trecho, cor, largura, true)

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
