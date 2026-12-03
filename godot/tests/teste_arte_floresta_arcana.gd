extends SceneTree

const CAMINHOS_ARTE := [
	"res://assets/biomas/arvore_arcana_01.svg",
	"res://assets/biomas/arvore_arcana_02.svg",
	"res://assets/biomas/vegetacao_arcana.svg",
	"res://assets/biomas/abrigo_clareira.svg",
	"res://assets/biomas/abrigo_clareira_02.svg",
	"res://assets/biomas/abrigo_clareira_03.svg",
	"res://assets/biomas/fogueira_clareira.svg",
	"res://assets/biomas/trilha_terra.svg",
	"res://assets/biomas/clareira_solo.svg",
	"res://assets/biomas/casa_aurelia_01.svg",
	"res://assets/biomas/casa_aurelia_02.svg",
	"res://assets/biomas/torre_aurelia.svg",
	"res://assets/biomas/castelo_aurelia.svg",
	"res://assets/biomas/lampiao_aurelia.svg",
	"res://assets/biomas/barraca_mercado_aurelia.svg",
	"res://assets/biomas/muralha_aurelia.svg",
	"res://assets/biomas/portao_aurelia.svg",
	"res://assets/biomas/samambaia_arcana.svg",
	"res://assets/biomas/pedra_arcana.svg",
	"res://assets/biomas/flores_lunares.svg",
	"res://assets/biomas/tronco_caido_arcano.svg",
	"res://assets/biomas/fungos_arcanos.svg",
	"res://assets/biomas/arvore_salgueiro_arcano.svg",
	"res://assets/biomas/arvore_conifera_arcana.svg",
	"res://assets/biomas/arvore_ancestral_arcana.svg"
]

func _initialize() -> void:
	var script_mundo := load("res://scripts/mundo_principal.gd") as Script
	if script_mundo == null:
		_falhar("O renderizador do mundo não compilou com a nova biblioteca de arte.")
		return
	for caminho in CAMINHOS_ARTE:
		var textura := load(caminho) as Texture2D
		if textura == null:
			_falhar("A arte ambiental não foi importada como textura: " + caminho)
			return
		var dimensoes := textura.get_size()
		if dimensoes.x < 32.0 or dimensoes.y < 32.0:
			_falhar("A textura ambiental possui dimensões inválidas: " + caminho)
			return
		if caminho.ends_with("clareira_solo.svg") and (dimensoes.x < 1024.0 or dimensoes.y < 768.0):
			_falhar("O solo da Clareira Inicial precisa manter a textura vetorial em resolução 1024x768.")
			return

	# Além de existir, a nova biblioteca precisa estar ligada à cena real do mundo.
	var arquivo_mundo := FileAccess.open("res://scripts/mundo_principal.gd", FileAccess.READ)
	if arquivo_mundo == null:
		_falhar("Não foi possível verificar a integração da arte no mundo.")
		return
	var codigo_mundo := arquivo_mundo.get_as_text()
	for caminho in CAMINHOS_ARTE:
		var nome_arquivo: String = caminho.get_file()
		if not codigo_mundo.contains(nome_arquivo):
			_falhar("Textura sem referência no renderizador do mundo: " + nome_arquivo)
			return
	for identificador in ["SAMAMBAIA_ARCANA", "PEDRA_ARCANA", "FLORES_LUNARES", "TRONCO_CAIDO_ARCANO", "FUNGOS_ARCANOS", "ARVORE_SALGUEIRO_ARCANO", "ARVORE_CONIFERA_ARCANA", "ARVORE_ANCESTRAL_ARCANA", "_obter_textura_arvore_arcana"]:
		if not codigo_mundo.contains(identificador):
			_falhar("O renderizador não utiliza a camada visual " + identificador)
			return
	print("TESTE DE ARTE DA FLORESTA ARCANA: vinte e cinco texturas vetoriais válidas e referenciadas pelo mundo.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE ARTE DA FLORESTA ARCANA: " + mensagem)
	quit(1)
