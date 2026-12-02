extends SceneTree

const CAMINHOS_ARTE := [
	"res://assets/biomas/arvore_arcana_01.svg",
	"res://assets/biomas/arvore_arcana_02.svg",
	"res://assets/biomas/vegetacao_arcana.svg",
	"res://assets/biomas/abrigo_clareira.svg",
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
	"res://assets/biomas/fungos_arcanos.svg"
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
	print("TESTE DE ARTE DA FLORESTA ARCANA: vinte texturas vetoriais importadas e válidas.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE ARTE DA FLORESTA ARCANA: " + mensagem)
	quit(1)
