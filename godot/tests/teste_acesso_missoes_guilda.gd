extends SceneTree

const AcessoMissoes = preload("res://scripts/sistema_acesso_missoes_estabelecimento.gd")

func _initialize() -> void:
	_verificar(
		AcessoMissoes.pode_interagir("orven_guilda", true, "aurelia_guilda", Vector2(120.0, 78.0), Vector2.ZERO),
		"Orven deveria aceitar interação dentro do alcance na Guilda."
	)
	_verificar(
		not AcessoMissoes.pode_interagir("orven_guilda", true, "aurelia_guilda", Vector2(200.0, 78.0), Vector2.ZERO),
		"Orven aceitou interação fora do alcance."
	)
	_verificar(
		not AcessoMissoes.pode_interagir("orven_guilda", false, "", Vector2(120.0, 78.0), Vector2(120.0, 78.0)),
		"Orven aceitou interação fora do interior da Guilda."
	)
	_verificar(
		not AcessoMissoes.pode_interagir("iren_viajante", false, "", Vector2.ZERO, Vector2(1370.0, 1510.0)),
		"O identificador removido da antiga viajante ainda permite interação."
	)
	_verificar(
		not AcessoMissoes.pode_interagir("orven_guilda", true, "aurelia_guilda", Vector2(INF, 0.0), Vector2.ZERO),
		"Uma posição não finita foi aceita."
	)
	print("TESTE DE ACESSO AOS CONTRATOS: somente Orven, alcance e interior corretos aprovados.")
	quit(0)

func _verificar(condicao: bool, mensagem: String) -> void:
	if not condicao:
		push_error("TESTE DE ACESSO AOS CONTRATOS: " + mensagem)
		quit(1)
