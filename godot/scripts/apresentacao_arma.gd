extends Node2D
class_name ApresentacaoArma

const CatalogoVisual = preload("res://scripts/catalogo_visual_equipamentos.gd")
const CatalogoArmas = preload("res://scripts/catalogo_armas_one_piece.gd")
const IdentidadeOnePiece = preload("res://scripts/sistema_identidade_armas_one_piece.gd")

## Contrato único entre o item persistido, a miniatura do inventário e a arte equipada.
## As texturas finais são arquivos transparentes, preparados por arma; nenhum placeholder é desenhado.

const CATALOGO_VISUAL := {
	"kikoku": {"inventario":"res://assets/armas_one_piece/kikoku.svg","equipada":"res://assets/armas_one_piece/kikoku.svg","escala":1.45},
	"gryphon": {"inventario":"res://assets/armas_one_piece/gryphon.svg","equipada":"res://assets/armas_one_piece/gryphon.svg","escala":1.2},
	"wado_ichimonji": {"inventario":"res://assets/armas_one_piece/wado_ichimonji.svg","equipada":"res://assets/armas_one_piece/wado_ichimonji.svg","escala":0.23},
	"sandai_kitetsu": {"inventario":"res://assets/armas_one_piece/sandai_kitetsu.svg","equipada":"res://assets/armas_one_piece/sandai_kitetsu.svg","escala":0.23},
	"enma": {"inventario":"res://assets/armas_one_piece/enma.svg","equipada":"res://assets/armas_one_piece/enma.svg","escala":0.23},
	"murakumogiri": {"inventario":"res://assets/armas_one_piece/murakumogiri.svg","equipada":"res://assets/armas_one_piece/murakumogiri.svg","escala":2.25},
	"tripla_katana": {"inventario":"res://assets/armas_one_piece/tripla_katana.svg","equipada":"res://assets/armas_one_piece/tripla_katana.svg","escala":1.3}
}

const POSICOES_MAO := {
	"frente": Vector2(8.0, 4.0),
	"costas": Vector2(-7.0, 3.0),
	"esquerda": Vector2(-8.0, 3.0),
	"direita": Vector2(8.0, 3.0)
}
const ROTACOES := {"frente": -0.48, "costas": 0.48, "esquerda": -1.15, "direita": 0.35}

## Pivôs normalizados (0..1) medidos nas artes SVG iniciais de equipamento.
## As artes PNG definitivas devem declarar seu próprio ponto de empunhadura no catálogo.
const PIVOS_EMPUNHADURA_NORMALIZADOS := {
	"espada_madeira": Vector2(0.46, 0.68),
	"lanca_freixo": Vector2(0.48, 0.72),
	"cajado_raiz": Vector2(0.43, 0.71),
	"arco_teixo": Vector2(0.28, 0.50),
	"adagas_galho": Vector2(0.48, 0.76),
	"machado_carvalho": Vector2(0.40, 0.64),
	"bastao_lunar": Vector2(0.48, 0.78),
	"bastao_monge": Vector2(0.48, 0.78),
	"cetro_brotos": Vector2(0.46, 0.76)
}

## Fallbacks por família para que armas novas não usem automaticamente o centro
## da arte como empunhadura. São referências iniciais; cada arte final pode sobrescrever.
const PIVOS_POR_CATEGORIA := {
	"espada": Vector2(0.48, 0.78),
	"espadas": Vector2(0.48, 0.78),
	"espada_viva": Vector2(0.48, 0.78),
	"espada_zou": Vector2(0.48, 0.78),
	"espada_negra": Vector2(0.48, 0.78),
	"nodachi": Vector2(0.49, 0.82),
	"bengala_espada": Vector2(0.49, 0.80),
	"par_de_espadas": Vector2(0.48, 0.76),
	"conjunto_santoryu": Vector2(0.48, 0.76),
	"machado": Vector2(0.48, 0.80),
	"bisento": Vector2(0.49, 0.84),
	"bastao": Vector2(0.49, 0.84),
	"tridente": Vector2(0.49, 0.84),
	"foices": Vector2(0.48, 0.76),
	"garras": Vector2(0.48, 0.78),
	"chicote": Vector2(0.12, 0.52),
	"lanca": Vector2(0.49, 0.84),
	"adaga": Vector2(0.48, 0.72),
	"arco": Vector2(0.28, 0.50),
	"cajado": Vector2(0.47, 0.82),
	"orbe": Vector2(0.50, 0.50),
	"arma": Vector2(0.50, 0.50)
}

## Multiplicadores por família; IDs especiais podem sobrescrever estes valores.
const ESCALAS_CATEGORIA := {
	"espada": 1.0, "espadas": 1.0, "espada_viva": 1.1, "espada_zou": 1.15,
	"espada_negra": 1.35, "nodachi": 1.45, "bengala_espada": 0.95,
	"par_de_espadas": 0.9, "conjunto_santoryu": 1.3, "machado": 1.55,
	"bisento": 2.25, "bastao": 1.25, "tridente": 1.35, "foices": 1.2,
	"garras": 0.8, "chicote": 1.35, "lanca": 1.35, "adaga": 0.78,
	"arco": 1.05, "cajado": 1.2, "orbe": 0.85, "arma": 1.0
}
const ESCALAS_ID := {
	"kikoku": 0.34, "gryphon": 0.31, "murakumogiri": 0.50,
	"tripla_katana": 0.34, "bruiser_axe": 0.36, "yoru": 0.46,
	"ace": 0.33, "nonosama_bo": 0.30, "mogura": 0.32,
	"wado_ichimonji": 0.23, "sandai_kitetsu": 0.23, "enma": 0.23,
	"machado_carvalho": 0.43, "espada_madeira": 0.43,
	"lanca_freixo": 0.48, "adagas_galho": 0.38,
	"arco_teixo": 0.43, "cajado_raiz": 0.43,
	"bastao_lunar": 0.43, "bastao_monge": 0.43, "cetro_brotos": 0.40
}

var arma_id := ""
var direcao := "frente"
var sprite_arma: Sprite2D
var durabilidade_atual := 100
var durabilidade_maxima := 100

func _ready() -> void:
	sprite_arma = Sprite2D.new()
	sprite_arma.name = "SpriteArmaEquipada"
	sprite_arma.centered = true
	add_child(sprite_arma)
	z_index = 3
	_atualizar_apresentacao()

func configurar(novo_arma_id: String, nova_direcao: String = "frente") -> void:
	arma_id = novo_arma_id.strip_edges().to_lower()
	definir_direcao(nova_direcao)

func definir_direcao(nova_direcao: String) -> void:
	direcao = nova_direcao if POSICOES_MAO.has(nova_direcao) else "frente"
	_atualizar_apresentacao()

static func obter_caminho_miniatura(id: String) -> String:
	var chave := id.strip_edges().to_lower()
	var dados: Dictionary = CATALOGO_VISUAL.get(chave, {})
	var caminho := str(dados.get("inventario", ""))
	return caminho if not caminho.is_empty() else CatalogoVisual.obter_caminho_miniatura(chave)

static func obter_escala_visual(id: String) -> float:
	var chave := id.strip_edges().to_lower()
	if ESCALAS_ID.has(chave):
		return float(ESCALAS_ID[chave])
	var dados: Dictionary = CATALOGO_VISUAL.get(chave, {})
	if dados.has("escala"):
		return maxf(0.1, float(dados.escala))
	var arma := CatalogoArmas.obter(chave)
	if not arma.is_empty():
		var categoria_one_piece := str(arma.get("categoria", "espada"))
		var escala_categoria := 0.25
		match categoria_one_piece:
			"bisento":
				escala_categoria = 0.46
			"machado":
				escala_categoria = 0.36
			"bastao", "tridente":
				escala_categoria = 0.30
			"garras", "foices":
				escala_categoria = 0.27
			"chicote":
				escala_categoria = 0.30
			"arma":
				escala_categoria = 0.28
			_:
				escala_categoria = 0.25
		var raridade_one_piece := str(arma.get("raridade", "comum"))
		if raridade_one_piece == "lendaria":
			escala_categoria += 0.015
		elif raridade_one_piece == "mitica":
			escala_categoria += 0.035
		elif raridade_one_piece == "suprema":
			escala_categoria += 0.055
		return escala_categoria
	var categoria := str(arma.get("categoria", ""))
	return maxf(0.1, float(ESCALAS_CATEGORIA.get(categoria, 1.0)))

static func obter_configuracao_santoryu(id: String) -> Dictionary:
	if id.strip_edges().to_lower() != "tripla_katana":
		return {}
	return {"mao_principal":"enma","mao_secundaria":"sandai_kitetsu","boca":"wado_ichimonji"}

static func obter_pivo_empunhadura(id: String) -> Vector2:
	var chave := id.strip_edges().to_lower()
	if PIVOS_EMPUNHADURA_NORMALIZADOS.has(chave):
		return PIVOS_EMPUNHADURA_NORMALIZADOS[chave]
	var arma := CatalogoArmas.obter(chave)
	if not arma.is_empty():
		var pivotos_especiais := {
			"yoru":Vector2(0.5, 0.87), "gryphon":Vector2(0.5, 0.81),
			"kikoku":Vector2(0.5, 0.88), "murakumogiri":Vector2(0.47, 0.83),
			"ace":Vector2(0.5, 0.81), "shodai_kitetsu":Vector2(0.5, 0.84),
			"tripla_katana":Vector2(0.5, 0.82)
		}
		if pivotos_especiais.has(chave):
			return pivotos_especiais[chave]
		var categoria_one_piece := str(arma.get("categoria", "espada"))
		match categoria_one_piece:
			"bastao", "tridente":
				return Vector2(0.5, 0.88)
			"bisento":
				return Vector2(0.47, 0.83)
			"chicote":
				return Vector2(0.43, 0.70)
			"garras", "foices":
				return Vector2(0.5, 0.78)
			"machado":
				return Vector2(0.48, 0.88)
		return Vector2(0.5, 0.89)
	var categoria := str(arma.get("categoria", "arma"))
	return PIVOS_POR_CATEGORIA.get(categoria, Vector2(0.5, 0.5))

func definir_durabilidade(atual: int, maxima: int = 100) -> void:
	durabilidade_maxima = clampi(maxima, 1, 100)
	durabilidade_atual = clampi(atual, 0, durabilidade_maxima)
	_aplicar_acabamento_one_piece()

func possui_arte_equipada(id: String) -> bool:
	var chave := id.strip_edges().to_lower()
	var dados: Dictionary = CATALOGO_VISUAL.get(chave, {})
	var caminho := str(dados.get("equipada", ""))
	if caminho.is_empty():
		caminho = CatalogoVisual.obter_caminho_equipado(chave)
	return not caminho.is_empty() and ResourceLoader.exists(caminho)

func _atualizar_apresentacao() -> void:
	if not is_instance_valid(sprite_arma):
		return
	var dados: Dictionary = CATALOGO_VISUAL.get(arma_id, {})
	var caminho := str(dados.get("equipada", ""))
	if caminho.is_empty():
		caminho = CatalogoVisual.obter_caminho_equipado(arma_id)
	sprite_arma.texture = load(caminho) as Texture2D if not caminho.is_empty() and ResourceLoader.exists(caminho) else null
	sprite_arma.visible = sprite_arma.texture != null
	sprite_arma.position = POSICOES_MAO[direcao]
	sprite_arma.rotation = float(ROTACOES[direcao])
	var escala := obter_escala_visual(arma_id)
	sprite_arma.scale = Vector2.ONE * escala
	_aplicar_acabamento_one_piece()
 
## O material realça a lâmina com reflexo e cor de assinatura sem substituir a arte.
func _aplicar_acabamento_one_piece() -> void:
	if not is_instance_valid(sprite_arma):
		return
	var perfil := IdentidadeOnePiece.obter_perfil(arma_id)
	var cor := Color(str(perfil.get("cor", "#d8e4ee"))) if not perfil.is_empty() else Color("#d8e4ee")
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/acabamento_arma_one_piece.gdshader") as Shader
	material.set_shader_parameter("cor_assinatura", cor)
	var raridade := str(perfil.get("raridade", "comum"))
	var nivel_raridade := 0
	match raridade:
		"rara":
			nivel_raridade = 1
		"lendaria":
			nivel_raridade = 2
		"mitica":
			nivel_raridade = 3
		"suprema":
			nivel_raridade = 4
	var teto_visual := 0.44 if nivel_raridade == 0 else 0.58 if nivel_raridade == 1 else 0.72 if nivel_raridade == 2 else 0.92 if nivel_raridade == 3 else 1.0
	var intensidade_base := clampf(float(perfil.get("intensidade", 0.4)), 0.14, teto_visual) if not perfil.is_empty() else 0.0
	material.set_shader_parameter("intensidade", intensidade_base)
	material.set_shader_parameter("raridade_especial", bool(perfil.get("especial", false)))
	material.set_shader_parameter("nivel_raridade", float(nivel_raridade))
	var perfil_dano_especial := 0
	match arma_id:
		"enma":
			perfil_dano_especial = 1
		"yoru":
			perfil_dano_especial = 2
		"murakumogiri", "bisento_gura_gura", "bisento":
			perfil_dano_especial = 3
	material.set_shader_parameter("perfil_dano_especial", perfil_dano_especial)
	var desgaste := 1.0 - float(durabilidade_atual) / float(maxi(1, durabilidade_maxima))
	material.set_shader_parameter("desgaste", clampf(desgaste, 0.0, 1.0))
	material.set_shader_parameter("sujeira", clampf(desgaste * 0.85, 0.0, 1.0))
	sprite_arma.material = material

## A arma acompanha a mão dominante na arena. O pivô normalizado de cada arte
## desloca o centro da textura para que a empunhadura coincida com a mão.
## O offset é compensado pela rotação e escala local antes do scale racial do nó.
func ancorar_na_mao(posicao_mao: Vector2, angulo_braco: float, angulo_base: float = 0.12, progresso_saque: float = 1.0) -> void:
	position = posicao_mao
	if is_instance_valid(sprite_arma):
		# POSICOES_MAO era um deslocamento absoluto do corpo. Com o nó pai
		# ancorado diretamente na mão, manter esse offset afastaria a empunhadura.
		var rotacao_final := float(ROTACOES.get(direcao, ROTACOES["costas"])) + (angulo_braco - angulo_base)
		var rotacao_inicial := float(ROTACOES["costas"])
		var progresso := clampf(progresso_saque, 0.0, 1.0)
		progresso = progresso * progresso * (3.0 - 2.0 * progresso)
		sprite_arma.rotation = lerp_angle(rotacao_inicial, rotacao_final, progresso)
		var pivo := obter_pivo_empunhadura(arma_id)
		if sprite_arma.texture != null:
			var deslocamento_pivo := (pivo - Vector2(0.5, 0.5)) * Vector2(sprite_arma.texture.get_size()) * sprite_arma.scale
			sprite_arma.position = -deslocamento_pivo.rotated(sprite_arma.rotation)
		else:
			sprite_arma.position = Vector2.ZERO
