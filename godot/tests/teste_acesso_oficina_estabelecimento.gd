extends SceneTree

const OFICINA = preload("res://scripts/sistema_acesso_oficina_estabelecimento.gd")


func _initialize() -> void:
	_assertar(OFICINA.esta_no_alcance("aurelia_ferraria", OFICINA.POSICAO_BANCADA_LOCAL), "A bancada deve aceitar o jogador ao lado dela.")
	_assertar(OFICINA.esta_no_alcance("aurelia_ferraria", Vector2(120.0, 167.0)), "O limite exato da bancada deve ser aceito.")
	_assertar(not OFICINA.esta_no_alcance("aurelia_ferraria", Vector2(120.0, 167.1)), "A bancada deve rejeitar jogadores fora do alcance.")
	_assertar(not OFICINA.esta_no_alcance("aurelia_clinica", OFICINA.POSICAO_BANCADA_LOCAL), "A fabricação não pode ocorrer na clínica.")
	_assertar(not OFICINA.esta_no_alcance("aurelia_mercado_armas", OFICINA.POSICAO_BANCADA_LOCAL), "A fabricação não pode ocorrer no mercado.")
	_assertar(not OFICINA.esta_no_alcance("aurelia_ferraria", Vector2(NAN, 112.0)), "Coordenadas inválidas devem ser rejeitadas.")
	print("TESTE DE ACESSO À BANCADA DA FERRARIA: aprovado.")
	quit(0)


func _assertar(condicao: bool, mensagem: String) -> void:
	if not condicao:
		push_error(mensagem)
		quit(1)
