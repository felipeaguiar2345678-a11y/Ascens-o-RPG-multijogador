extends Control
## HUD cartográfico: minimapa circular e mapa-múndi com zoom e arrasto.
const Geometria = preload("res://scripts/sistema_geometria_mundo.gd")
const MALHAS_GEOGRAFICAS = preload("res://scripts/sistema_malhas_geograficas.gd")
const Cartografia = preload("res://scripts/sistema_cartografia.gd")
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

func _centro_minimapa() -> Vector2:
	return Vector2(_viewport_tamanho.x - 44.0, 52.0)


func _raio_minimapa() -> float:
	return 31.0


func _caixa_relogio_compacto() -> Rect2:
	return Rect2(_viewport_tamanho.x - 151.0, 40.0, 70.0, 24.0)


func _caixa_botao_mapa() -> Rect2:
	return Rect2(_viewport_tamanho.x - 92.0, 91.0, 80.0, 22.0)


func _desenhar_minimapa() -> void:
	var centro := _centro_minimapa()
	var raio := _raio_minimapa()
	# Aro em camadas: metal escurecido, latão polido e filete interno de luz.
	draw_circle(centro + Vector2(0.0, 2.5), raio + 5.5, Color("#050b0c", 0.72))
	draw_circle(centro, raio + 4.2, Color("#172323"))
	draw_circle(centro, raio + 3.2, Color("#654b2b"))
	draw_circle(centro, raio + 2.0, Color("#d4b875"))
	draw_circle(centro, raio + 0.6, Color("#6d5735"))
	draw_circle(centro, raio - 0.4, Color("#102b35"))
	_desenhar_oceano_texturizado(centro, raio - 0.8)
	_desenhar_geografia(centro, raio - 0.8, (raio - 0.8) / Geometria.RAIO_TERRA, Vector2.ZERO, false)
	# O aro ornamental e o astro ativo fazem parte da mesma peça cartográfica.
	_desenhar_aro_minimapa(centro, raio)
	_desenhar_astro_minimapa(centro, raio)
	if is_instance_valid(jogador):
		var pos := _projetar(jogador.global_position, centro, (raio - 0.8) / Geometria.RAIO_TERRA, Vector2.ZERO)
		draw_circle(pos, 4.0, Color("#fff2c5"))
		draw_circle(pos, 2.2, Color("#d64c42"))
		var direcao := _direcao_jogador()
		var ponta := pos + direcao * 7.0
		var base := pos - direcao * 3.0
		draw_colored_polygon(PackedVector2Array([ponta, base + direcao.rotated(0.72) * 3.5, base + direcao.rotated(-0.72) * 3.5]), Color("#fff2c5"))
	for id in jogadores_remotos:
		var remoto: Node2D = jogadores_remotos[id]
		if is_instance_valid(remoto):
			var ponto := _projetar(remoto.global_position, centro, (raio - 0.8) / Geometria.RAIO_TERRA, Vector2.ZERO)
			if ponto.distance_to(centro) <= raio - 3.0:
				draw_circle(ponto, 2.2, Color("#78d7ee"))
	_desenhar_relogio_compacto()
	_desenhar_botao_mapa()


func _desenhar_aro_minimapa(centro: Vector2, raio: float) -> void:
	# Filetes concêntricos simulam uma borda metálica chanfrada sem ampliar o HUD.
	draw_arc(centro, raio + 2.5, 0.0, TAU, 96, Color("#f0d99c", 0.88), 0.8, true)
	draw_arc(centro, raio - 1.8, 0.0, TAU, 96, Color("#e7d6a8", 0.78), 0.9, true)
	draw_arc(centro, raio - 3.0, PI * 0.08, PI * 0.92, 48, Color("#5f9b9a", 0.58), 0.8, true)
	for marca in range(48):
		var angulo := -PI * 0.5 + TAU * float(marca) / 48.0
		var principal := marca % 6 == 0
		var inicio := centro + Vector2(cos(angulo), sin(angulo)) * (raio + 0.8)
		var fim := centro + Vector2(cos(angulo), sin(angulo)) * (raio + (3.0 if principal else 1.8))
		draw_line(inicio, fim, Color("#f3dfaa", 0.9 if principal else 0.48), 0.9 if principal else 0.55, true)
	# Rebites discretos prendem visualmente o aro à moldura.
	for angulo in [PI * 0.25, PI * 0.75, PI * 1.25, PI * 1.75]:
		var p := centro + Vector2(cos(angulo), sin(angulo)) * (raio + 1.2)
		draw_circle(p, 1.35, Color("#5a4025"))
		draw_circle(p + Vector2(-0.25, -0.25), 0.62, Color("#f4d99a", 0.95))


func _desenhar_astro_minimapa(centro: Vector2, raio: float) -> void:
	# O sol ou a lua fica encaixado no aro superior, como um medalhão funcional.
	var pos := centro + Vector2(0.0, -raio + 0.4)
	var periodo := str(_contexto_celeste.get("periodo", "dia"))
	var minutos := _minutos_desde_meia_noite(_contexto_celeste)
	var noite := periodo == "noite" or periodo == "madrugada" or minutos >= 20.0 * 60.0 or minutos < 5.0 * 60.0
	draw_circle(pos, 5.6, Color("#49351f"))
	draw_circle(pos, 4.8, Color("#d7b978"))
	draw_circle(pos, 3.9, Color("#152c35"))
	if noite:
		draw_circle(pos + Vector2(-0.15, 0.1), 2.55, Color("#e5efff"))
		draw_circle(pos + Vector2(1.15, -0.8), 2.35, Color("#152c35"))
	else:
		draw_circle(pos, 1.9, Color("#ffe08a"))
		for indice in range(8):
			var angulo := TAU * float(indice) / 8.0
			var a := pos + Vector2(cos(angulo), sin(angulo)) * 2.65
			var b := pos + Vector2(cos(angulo), sin(angulo)) * 3.45
			draw_line(a, b, Color("#ffe6a0"), 0.7, true)


func _desenhar_relogio_compacto() -> void:
	var caixa := _caixa_relogio_compacto()
	var sombra := StyleBoxFlat.new()
	sombra.bg_color = Color("#080f0e", 0.72)
	sombra.border_color = Color("#4b3821")
	sombra.set_border_width_all(2)
	sombra.set_corner_radius_all(9)
	draw_style_box(sombra, caixa.grow(1.5))
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("#182b2a", 0.97)
	estilo.border_color = Color("#c5a568", 0.96)
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(8)
	draw_style_box(estilo, caixa)
	var filete := StyleBoxFlat.new()
	filete.bg_color = Color(0, 0, 0, 0)
	filete.border_color = Color("#f0dba8", 0.42)
	filete.set_border_width_all(1)
	filete.set_corner_radius_all(6)
	draw_style_box(filete, caixa.grow(-3.0))
	var centro := caixa.position + Vector2(12.0, caixa.size.y * 0.5)
	var cor := Color("#d9bd7c")
	var periodo := str(_contexto_celeste.get("periodo", "dia"))
	if periodo == "crepusculo":
		cor = Color("#d58b68")
	elif periodo == "noite" or periodo == "madrugada":
		cor = Color("#86a9c8")
	draw_arc(centro, 6.0, 0.0, TAU, 24, cor, 1.2, true)
	draw_line(centro, centro + Vector2(0.0, -4.0), Color("#f0dfb8"), 1.2, true)
	draw_line(centro, centro + Vector2(3.5, 1.5), Color("#f0dfb8"), 1.2, true)
	var fonte: Font = ThemeDB.fallback_font
	if fonte:
		draw_string(fonte, caixa.position + Vector2(23.0, 16.0), _hora_mostrador, HORIZONTAL_ALIGNMENT_LEFT, 43.0, 9, Color("#f0dfb8"))


func _desenhar_botao_mapa() -> void:
	var caixa := _caixa_botao_mapa()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("#192923", 0.94)
	estilo.border_color = Color("#b99a5b", 0.86)
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(7)
	draw_style_box(estilo, caixa)
	var fonte: Font = ThemeDB.fallback_font
	if fonte:
		draw_string(fonte, caixa.position + Vector2(21.0, 15.0), "MAPA", HORIZONTAL_ALIGNMENT_LEFT, 42.0, 9, Color("#f1dfb6"))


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

func _desenhar_mapa_completo() -> void:
	# Composição inspirada diretamente na referência aprovada: cartografia
	# circular deslocada à direita, astrolábio à esquerda e controles à direita.
	draw_rect(Rect2(Vector2.ZERO, _viewport_tamanho), Color("#071713", 1.0), true)
	var escala_ui := clampf(minf(_viewport_tamanho.x / 1280.0, _viewport_tamanho.y / 720.0), 0.62, 1.0)
	var centro := Vector2(_viewport_tamanho.x * 0.54, _viewport_tamanho.y * 0.50)
	var raio := minf(_viewport_tamanho.x, _viewport_tamanho.y) * 0.435
	_desenhar_relogio_astronomico_integrado(centro, raio)
	# Sombra profunda, aro de bronze, filete de ouro e oceano interno.
	draw_circle(centro + Vector2(0, 7.0 * escala_ui), raio + 13.0 * escala_ui, Color("#030908", 0.88))
	draw_circle(centro, raio + 10.0 * escala_ui, Color("#172b2b"))
	draw_circle(centro, raio + 7.0 * escala_ui, Color("#704b28"))
	draw_circle(centro, raio + 4.0 * escala_ui, Color("#e2bd70"))
	draw_circle(centro, raio + 1.5 * escala_ui, Color("#5b3d23"))
	draw_circle(centro, raio, COR_OCEANO)
	_desenhar_oceano_texturizado(centro, raio)
	var escala := (raio / Geometria.RAIO_TERRA) * zoom_mapa
	_desenhar_geografia(centro, raio, escala, deslocamento_mapa, true)
	# Duplo filete de costa e pequenos pontos cardeais dão continuidade ao aro.
	draw_arc(centro, raio, 0.0, TAU, 180, Color("#f0d99c", 0.94), 2.2 * escala_ui, true)
	draw_arc(centro, raio - 4.0 * escala_ui, 0.0, TAU, 180, Color("#8d6738", 0.9), 1.0 * escala_ui, true)
	_desenhar_marcas_cartograficas(centro, raio)
	var fonte: Font = ThemeDB.fallback_font
	if fonte:
		var largura_titulo := 300.0 * escala_ui
		var titulo := Rect2(centro.x - largura_titulo * 0.5, 15.0 * escala_ui, largura_titulo, 42.0 * escala_ui)
		var placa := StyleBoxFlat.new()
		placa.bg_color = Color("#10201c", 0.97)
		placa.border_color = Color("#d2a45a", 0.98)
		placa.set_border_width_all(2)
		placa.set_corner_radius_all(10)
		draw_style_box(placa, titulo)
		draw_arc(Vector2(titulo.position.x - 12.0 * escala_ui, titulo.position.y + titulo.size.y * 0.5), 17.0 * escala_ui, -0.8, 0.8, 24, Color("#d6a34f"), 3.0 * escala_ui, true)
		draw_arc(Vector2(titulo.end.x + 12.0 * escala_ui, titulo.position.y + titulo.size.y * 0.5), 17.0 * escala_ui, PI - 0.8, PI + 0.8, 24, Color("#d6a34f"), 3.0 * escala_ui, true)
		draw_string(fonte, Vector2(titulo.position.x, titulo.position.y + 29.0 * escala_ui), "MAPA-MÚNDI", HORIZONTAL_ALIGNMENT_CENTER, titulo.size.x, int(23.0 * escala_ui), Color("#f4d89a"))
	_desenhar_controles_mapa()


func _desenhar_relogio_astronomico_integrado(centro_mapa: Vector2, raio_mapa: float) -> void:
	# O painel nasce atrás da borda circular: o próprio aro do mapa recorta
	# visualmente seu lado interno, como uma peça única da moldura.
	var escala_ui := clampf(minf(_viewport_tamanho.x / 1280.0, _viewport_tamanho.y / 720.0), 0.62, 1.0)
	var largura := 310.0 * escala_ui
	var altura := 526.0 * escala_ui
	var origem := Vector2(centro_mapa.x - raio_mapa * 1.52, centro_mapa.y - altura * 0.50)
	var painel := Rect2(origem, Vector2(largura, altura))
	var sombra := StyleBoxFlat.new()
	sombra.bg_color = Color("#050b0c", 0.96)
	sombra.border_color = Color("#4a351e")
	sombra.set_border_width_all(7)
	sombra.set_corner_radius_all(34)
	draw_style_box(sombra, painel.grow(5.0 * escala_ui))
	var moldura := StyleBoxFlat.new()
	moldura.bg_color = Color("#102b37", 0.98)
	moldura.border_color = Color("#c59a50")
	moldura.set_border_width_all(5)
	moldura.set_corner_radius_all(30)
	draw_style_box(moldura, painel)
	var interior := StyleBoxFlat.new()
	interior.bg_color = Color("#123e59", 0.98)
	interior.border_color = Color("#e4c47b", 0.88)
	interior.set_border_width_all(2)
	interior.set_corner_radius_all(24)
	draw_style_box(interior, painel.grow(-12.0 * escala_ui))
	# Filetes e gemas de canto fazem o painel parecer uma peça de ourivesaria.
	var canto_superior := origem + Vector2(largura * 0.5, 13.0 * escala_ui)
	var canto_inferior := origem + Vector2(largura * 0.5, altura - 13.0 * escala_ui)
	for ponto_ornamento in [canto_superior, canto_inferior, origem + Vector2(15.0 * escala_ui, altura * 0.5), origem + Vector2(largura - 15.0 * escala_ui, altura * 0.5)]:
		draw_circle(ponto_ornamento, 7.0 * escala_ui, Color("#56391f"))
		draw_circle(ponto_ornamento, 4.5 * escala_ui, Color("#e1b965"))
		draw_circle(ponto_ornamento, 2.0 * escala_ui, Color("#fff0bd"))
	for lado in [-1.0, 1.0]:
		var inicio_floral := origem + Vector2(largura * (0.5 + lado * 0.31), altura * 0.79)
		var fim_floral := inicio_floral + Vector2(lado * 27.0 * escala_ui, -18.0 * escala_ui)
		draw_line(inicio_floral, fim_floral, Color("#d4aa60", 0.88), 2.0 * escala_ui, true)
		draw_arc(fim_floral, 8.0 * escala_ui, 0.0, TAU, 20, Color("#e6c47c", 0.88), 1.5 * escala_ui, true)
	# Arcos concêntricos evocam um astrolábio e acompanham a curva do mapa.
	var centro_astral := Vector2(origem.x + largura * 0.49, origem.y + altura * 0.39)
	var raio_astral := minf(largura * 0.43, altura * 0.32)
	draw_circle(centro_astral, raio_astral + 10.0 * escala_ui, Color("#081b2b", 0.96))
	draw_circle(centro_astral, raio_astral + 6.0 * escala_ui, Color("#d2ad68"))
	draw_circle(centro_astral, raio_astral + 3.0 * escala_ui, Color("#1b4260"))
	draw_circle(centro_astral, raio_astral, Color("#102d49"))
	for indice in range(36):
		var angulo := TAU * float(indice) / 36.0
		var interno := centro_astral + Vector2(cos(angulo), sin(angulo)) * (raio_astral - 2.0 * escala_ui)
		var externo := centro_astral + Vector2(cos(angulo), sin(angulo)) * (raio_astral + (5.0 if indice % 3 == 0 else 2.0) * escala_ui)
		draw_line(interno, externo, Color("#e6c77e", 0.82), 1.3 * escala_ui, true)
	var periodo := str(_contexto_celeste.get("periodo", "dia"))
	var minutos := _minutos_desde_meia_noite(_contexto_celeste)
	var noite := periodo == "noite" or periodo == "madrugada" or minutos >= 20.0 * 60.0 or minutos < 5.0 * 60.0
	var sol := centro_astral + Vector2(-raio_astral * 0.34, raio_astral * 0.22)
	var lua := centro_astral + Vector2(raio_astral * 0.34, -raio_astral * 0.22)
	# Os dois astros permanecem no mostrador; o astro do período recebe o brilho.
	var cor_sol := Color("#fff0a0") if not noite else Color("#a88b53")
	var cor_lua := Color("#e8f1ff") if noite else Color("#8398ae")
	draw_circle(sol, 18.0 * escala_ui, Color("#ffbf45", 0.20 if noite else 0.42))
	draw_circle(sol, 11.0 * escala_ui, cor_sol)
	draw_circle(sol + Vector2(-3.0, -4.0) * escala_ui, 4.0 * escala_ui, Color("#fff8d0", 0.9))
	# Raios finos em duas camadas para o sol ter o mesmo destaque da referência.
	for indice_raio in range(16):
		var angulo_raio := TAU * float(indice_raio) / 16.0
		var raio_interno := sol + Vector2(cos(angulo_raio), sin(angulo_raio)) * 14.0 * escala_ui
		var raio_externo := sol + Vector2(cos(angulo_raio), sin(angulo_raio)) * (24.0 if indice_raio % 2 == 0 else 20.0) * escala_ui
		draw_line(raio_interno, raio_externo, Color("#ffd46f", 0.9 if not noite else 0.48), 2.0 * escala_ui, true)
	draw_circle(lua, 15.0 * escala_ui, Color("#a9c9ed", 0.18 if not noite else 0.38))
	draw_circle(lua, 10.0 * escala_ui, cor_lua)
	draw_circle(lua + Vector2(4.0, -2.0) * escala_ui, 8.0 * escala_ui, Color("#102d49"))
	for estrela in [Vector2(-0.58, -0.20), Vector2(0.04, -0.66), Vector2(0.62, 0.42), Vector2(-0.12, 0.64)]:
		var p := centro_astral + Vector2(estrela.x * raio_astral, estrela.y * raio_astral)
		draw_line(p - Vector2(2.5, 0.0) * escala_ui, p + Vector2(2.5, 0.0) * escala_ui, Color("#f4dfaa", 0.8), 1.0 * escala_ui)
		draw_line(p - Vector2(0.0, 2.5) * escala_ui, p + Vector2(0.0, 2.5) * escala_ui, Color("#f4dfaa", 0.8), 1.0 * escala_ui)
	# Placa inferior: somente o horário, sem dia, data ou moeda.
	var placa_hora := Rect2(origem.x + 24.0 * escala_ui, origem.y + altura - 92.0 * escala_ui, largura - 48.0 * escala_ui, 62.0 * escala_ui)
	var estilo_hora := StyleBoxFlat.new()
	estilo_hora.bg_color = Color("#d9b875")
	estilo_hora.border_color = Color("#70451f")
	estilo_hora.set_border_width_all(3)
	estilo_hora.set_corner_radius_all(9)
	draw_style_box(estilo_hora, placa_hora)
	var brilho := StyleBoxFlat.new()
	brilho.bg_color = Color(0, 0, 0, 0)
	brilho.border_color = Color("#f5dfa4", 0.9)
	brilho.set_border_width_all(1)
	brilho.set_corner_radius_all(6)
	draw_style_box(brilho, placa_hora.grow(-5.0 * escala_ui))
	var fonte: Font = ThemeDB.fallback_font
	if fonte:
		draw_string(fonte, placa_hora.position + Vector2(0.0, 42.0 * escala_ui), _hora_mostrador, HORIZONTAL_ALIGNMENT_CENTER, placa_hora.size.x, int(30.0 * escala_ui), Color("#392315"))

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
	# O mapa-múndi aberto mostra a geografia global; o minimapa continua
	# restrito às terras iniciais efetivamente liberadas para exploração.
	var continentes: Array = Geometria.obter_continentes() if completo else Geometria.obter_continentes_mini_versao()
	for continente in continentes:
		var pontos_mundo: PackedVector2Array = continente["pontos"]
		var id_continente := str(continente.get("id", "continente"))
		var textura := _obter_textura_terreno_continente(id_continente)
		_desenhar_poligono_geografico(pontos_mundo, centro, escala, pan, textura, continente["cor"], 0.94, "continente_" + id_continente)


	var corredor := Geometria.obter_corredor_terrestre_mini_versao()
	_desenhar_poligono_geografico(corredor, centro, escala, pan, TEXTURA_FLORESTA_ARCANA, Color("#4d7048"), 0.94, "istmo_natural_floresta_aurelia")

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
		_desenhar_relevo_cartografico(centro, escala, pan, raio)


	# Rio principal: meandros suaves seguem o vale central sem parecerem cortes retos.
	var rio := PackedVector2Array([
		Vector2(1510, 1090), Vector2(1430, 1220), Vector2(1320, 1330),
		Vector2(1370, 1460), Vector2(1280, 1590), Vector2(1320, 1750),
		Vector2(1190, 1910)
	])
	_desenhar_rio_mapeado(rio, centro, escala, pan, raio, maxf(1.1, escala * 15.0))


	_desenhar_ponto_mapa(Vector2(1260, 1010), centro, escala, pan, raio, Color("#e8c47c"), 6.0, "")
	_desenhar_ponto_mapa(Vector2(1190, 1520), centro, escala, pan, raio, Color("#b5d78d"), 5.0, "")
	_desenhar_ponto_mapa(Vector2(1370, 1510), centro, escala, pan, raio, Color("#80c8d7"), 4.0, "")
	if completo:
		_rotulo_mapa("FLORESTA ARCANA", Vector2(550, 1120), centro, escala, pan, raio, Color("#e0e8c7"))
		_rotulo_mapa("AURÉLIA", Vector2(1180, 1080), centro, escala, pan, raio, Color("#f8e4b7"))
		_rotulo_mapa("CLAREIRA INICIAL", Vector2(1100, 1730), centro, escala, pan, raio, Color("#e5efc9"))
		_rotulo_mapa("LAGO AURÉLIA", Vector2(1540, 920), centro, escala, pan, raio, Color("#d2edf0"))
		_rotulo_mapa("MONTANHAS GÉLIDAS", Vector2(1330, 430), centro, escala, pan, raio, Color("#e8f2f2"))
		_rotulo_mapa("REGIÃO DAS SOMBRAS", Vector2(1980, 1330), centro, escala, pan, raio, Color("#e3d8ee"))
		_rotulo_mapa("TERRAS DO SUL", Vector2(1280, 2050), centro, escala, pan, raio, Color("#e4e8bd"))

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
	var fonte: Font = ThemeDB.fallback_font
	if fonte:
		draw_string(fonte, centro + Vector2(-3.0, -raio + 22.0), "N", HORIZONTAL_ALIGNMENT_CENTER, 8.0, 9, Color("#ead9b2"))


func _desenhar_relevo_cartografico(centro: Vector2, escala: float, pan: Vector2, raio: float) -> void:
	# Bosques em manchas sobrepostas: copa, sombra e luz dão leitura de floresta.
	var arvores_floresta := [
		Vector2(300, 900), Vector2(390, 840), Vector2(500, 790), Vector2(620, 820),
		Vector2(740, 875), Vector2(820, 960), Vector2(760, 1040), Vector2(650, 990),
		Vector2(520, 1080), Vector2(390, 1120), Vector2(300, 1230), Vector2(430, 1320),
		Vector2(570, 1390), Vector2(720, 1450), Vector2(800, 1570), Vector2(680, 1690)
	]
	for indice in range(arvores_floresta.size()):
		_desenhar_arvore_cartografica(arvores_floresta[indice], centro, escala, pan, raio, indice % 4 == 0)
	# Picos nevados, com faces claras e sombras frias voltadas para o sul.
	var picos := [
		Vector2(1050, 500), Vector2(1150, 390), Vector2(1260, 470), Vector2(1370, 340),
		Vector2(1490, 450), Vector2(1600, 520), Vector2(1690, 570), Vector2(1430, 590)
	]
	for indice in range(picos.size()):
		var p := _projetar(picos[indice], centro, escala, pan)
		if p.distance_to(centro) > raio - 14.0:
			continue
		var altura_pico := clampf(escala * 58.0, 11.0, 24.0) * (1.0 if indice % 3 != 0 else 1.25)
		var largura_pico := altura_pico * 0.78
		draw_colored_polygon(PackedVector2Array([
			p + Vector2(-largura_pico, altura_pico * 0.48),
			p + Vector2(0.0, -altura_pico),
			p + Vector2(largura_pico, altura_pico * 0.48)
		]), Color("#dce8e8"))
		draw_colored_polygon(PackedVector2Array([
			p + Vector2(0.0, -altura_pico),
			p + Vector2(largura_pico, altura_pico * 0.48),
			p + Vector2(largura_pico * 0.12, altura_pico * 0.25)
		]), Color("#8fa9b1", 0.92))
		draw_line(p + Vector2(-largura_pico * 0.55, altura_pico * 0.22), p + Vector2(largura_pico * 0.55, altura_pico * 0.22), Color("#fff8e7", 0.9), 1.2, true)
	# Escarpas e pedras escuras na costa oriental.
	var rochas := [
		Vector2(1830, 1050), Vector2(1920, 980), Vector2(2070, 1030), Vector2(2150, 1180),
		Vector2(2110, 1330), Vector2(2040, 1470), Vector2(1950, 1590), Vector2(1840, 1510),
		Vector2(1900, 1710), Vector2(2110, 1640)
	]
	for indice in range(rochas.size()):
		var p := _projetar(rochas[indice], centro, escala, pan)
		if p.distance_to(centro) > raio - 10.0:
			continue
		var tamanho := clampf(escala * 27.0, 5.0, 12.0)
		draw_colored_polygon(PackedVector2Array([
			p + Vector2(-tamanho, tamanho * 0.35),
			p + Vector2(-tamanho * 0.25, -tamanho),
			p + Vector2(tamanho, -tamanho * 0.1),
			p + Vector2(tamanho * 0.55, tamanho * 0.8)
		]), Color("#343344", 0.9))
		draw_line(p + Vector2(-tamanho * 0.2, -tamanho * 0.55), p + Vector2(tamanho * 0.45, -tamanho * 0.1), Color("#aaa0b4", 0.48), 1.0, true)
	# Sul com ondulações de campo, clareiras e pequenas moitas espaçadas.
	for indice in range(9):
		var y := 1940.0 + float(indice) * 22.0
		var x := 1040.0 + float((indice * 73) % 260)
		var linha := PackedVector2Array([
			Vector2(x, y), Vector2(x + 48.0, y - 8.0), Vector2(x + 96.0, y + 2.0)
		])
		_desenhar_linha_geografica(linha, centro, escala, pan, Color("#d0d39a", 0.42), maxf(0.7, escala * 2.0))
	for mundo in [Vector2(1080, 1980), Vector2(1190, 2070), Vector2(1450, 2010), Vector2(1540, 2110)]:
		_desenhar_arvore_cartografica(mundo, centro, escala, pan, raio, true)


func _desenhar_motivos_biomas(centro: Vector2, escala: float, pan: Vector2, raio: float) -> void:
	# Apenas marcos naturais da região inicial são exibidos no mapa.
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
	var saida_lago := PackedVector2Array([
		Vector2(1530, 820), Vector2(1545, 900), Vector2(1530, 970), Vector2(1510, 1090)
	])
	_desenhar_rio_mapeado(saida_lago, centro, escala, pan, raio, maxf(0.8, escala * 5.5))
	var colinas_floresta := PackedVector2Array([
		Vector2(250, 1360), Vector2(355, 1325), Vector2(465, 1345), Vector2(575, 1318), Vector2(675, 1350)
	])
	_desenhar_linha_geografica(colinas_floresta, centro, escala, pan, Color("#b5c28a", 0.42), maxf(0.7, escala * 3.2))
	for mundo in [Vector2(1085, 1370), Vector2(1530, 1500), Vector2(1460, 1120)]:
		_desenhar_arvore_cartografica(mundo, centro, escala, pan, raio, true)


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
		var fonte: Font = ThemeDB.fallback_font
		if fonte:
			draw_string(fonte, ponto + Vector2(-4, 4), letra, HORIZONTAL_ALIGNMENT_CENTER, 8, 8, Color("#20251c"))

func _rotulo_mapa(rotulo: String, mundo: Vector2, centro: Vector2, escala: float, pan: Vector2, raio: float, cor: Color) -> void:
	var ancora := _projetar(mundo, centro, escala, pan)
	var fonte: Font = ThemeDB.fallback_font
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

func _desenhar_caminho_mapeado(pontos: PackedVector2Array, centro: Vector2, escala: float, pan: Vector2, raio: float, cor: Color, largura: float) -> void:
	var caminho := Cartografia.suavizar_caminho_aberto(pontos, 8)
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
	var caminho := Cartografia.suavizar_caminho_aberto(pontos, 9)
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
	# Botões maiores e verticais, como os controles de pedra e ouro da referência.
	var escala_ui := clampf(minf(_viewport_tamanho.x / 1280.0, _viewport_tamanho.y / 720.0), 0.62, 1.0)
	var x := _viewport_tamanho.x - 150.0 * escala_ui
	for i in range(3):
		var caixa := Rect2(x, (34.0 + float(i) * 80.0) * escala_ui, 82.0 * escala_ui, 66.0 * escala_ui)
		var sombra := StyleBoxFlat.new()
		sombra.bg_color = Color("#050a08", 0.88)
		sombra.border_color = Color("#56391f")
		sombra.set_border_width_all(int(round(4.0 * escala_ui)))
		sombra.set_corner_radius_all(int(round(13.0 * escala_ui)))
		draw_style_box(sombra, caixa.grow(3.0 * escala_ui))
		var estilo := StyleBoxFlat.new()
		estilo.bg_color = Color("#1a2923", 0.98)
		estilo.border_color = Color("#d7a957")
		estilo.set_border_width_all(int(round(3.0 * escala_ui)))
		estilo.set_corner_radius_all(int(round(10.0 * escala_ui)))
		draw_style_box(estilo, caixa)
		var brilho := StyleBoxFlat.new()
		brilho.bg_color = Color(0, 0, 0, 0)
		brilho.border_color = Color("#f4d58e", 0.72)
		brilho.set_border_width_all(maxi(1, int(round(1.0 * escala_ui))))
		brilho.set_corner_radius_all(maxi(1, int(round(7.0 * escala_ui))))
		draw_style_box(brilho, caixa.grow(-7.0 * escala_ui))
		var cor := Color("#f4d18a")
		var centro_botao := caixa.get_center()
		if i == 0:
			var meio := 19.0 * escala_ui
			draw_line(centro_botao + Vector2(-meio, -meio), centro_botao + Vector2(meio, meio), cor, 5.0 * escala_ui, true)
			draw_line(centro_botao + Vector2(meio, -meio), centro_botao + Vector2(-meio, meio), cor, 5.0 * escala_ui, true)
		elif i == 1:
			draw_line(centro_botao + Vector2(-20.0, 0.0) * escala_ui, centro_botao + Vector2(20.0, 0.0) * escala_ui, cor, 5.0 * escala_ui, true)
			draw_line(centro_botao + Vector2(0.0, -20.0) * escala_ui, centro_botao + Vector2(0.0, 20.0) * escala_ui, cor, 5.0 * escala_ui, true)
		else:
			draw_line(centro_botao + Vector2(-20.0, 0.0) * escala_ui, centro_botao + Vector2(20.0, 0.0) * escala_ui, cor, 5.0 * escala_ui, true)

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
			if _caixa_botao_mapa().has_point(pos) or pos.distance_to(_centro_minimapa()) <= _raio_minimapa() + 4.0:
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
			elif _caixa_botao_mapa().has_point(pos) or pos.distance_to(_centro_minimapa()) <= _raio_minimapa() + 4.0:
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
	var escala_ui := clampf(minf(_viewport_tamanho.x / 1280.0, _viewport_tamanho.y / 720.0), 0.62, 1.0)
	var x := _viewport_tamanho.x - 150.0 * escala_ui
	if Rect2(x, 34.0 * escala_ui, 82.0 * escala_ui, 66.0 * escala_ui).has_point(pos):
		_fechar_mapa()
		return true
	if Rect2(x, 114.0 * escala_ui, 82.0 * escala_ui, 66.0 * escala_ui).has_point(pos):
		zoom_mapa = minf(zoom_mapa * 1.25, 3.5)
		queue_redraw()
		return true
	if Rect2(x, 194.0 * escala_ui, 82.0 * escala_ui, 66.0 * escala_ui).has_point(pos):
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
