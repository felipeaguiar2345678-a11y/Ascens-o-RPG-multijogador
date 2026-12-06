extends SceneTree

const ACESSO = preload("res://scripts/sistema_acesso_loja_estabelecimento.gd")


func _initialize() -> void:
	_testar_compras_por_estabelecimento()
	_testar_vendas_apenas_nos_mercados()
	_testar_proximidade_e_posicao()
	print("TESTE DE ACESSO ÀS LOJAS INTERNAS: aprovado.")
	quit(0)


func _testar_compras_por_estabelecimento() -> void:
	_assertar(ACESSO.avaliar_acesso("aurelia_mercado_armas", ACESSO.POSICAO_NPC_LOCAL, "espada_madeira", false, {"categoria": "arma"}).get("ok", false), "Armas devem ser compradas no arsenal.")
	_assertar(ACESSO.avaliar_acesso("aurelia_mercado_armaduras", ACESSO.POSICAO_NPC_LOCAL, "peitoral_casca", false, {"categoria": "equipamento"}).get("ok", false), "Armaduras devem ser compradas na armaduraria.")
	_assertar(ACESSO.avaliar_acesso("aurelia_alquimia", ACESSO.POSICAO_NPC_LOCAL, "pocao_cura", false, {"categoria": "consumivel"}).get("ok", false), "Poções devem ser compradas na alquimia.")
	_assertar(not ACESSO.avaliar_acesso("aurelia_mercado_armas", ACESSO.POSICAO_NPC_LOCAL, "pocao_cura", false, {"categoria": "consumivel"}).get("ok", false), "Poções não podem ser compradas no arsenal.")
	_assertar(not ACESSO.avaliar_acesso("aurelia_alquimia", ACESSO.POSICAO_NPC_LOCAL, "espada_madeira", false, {"categoria": "arma"}).get("ok", false), "Armas não podem ser compradas na alquimia.")


func _testar_vendas_apenas_nos_mercados() -> void:
	_assertar(ACESSO.avaliar_acesso("aurelia_mercado_armas", ACESSO.POSICAO_NPC_LOCAL, "madeira_arcana", true).get("ok", false), "O mercado de armas aceita venda de materiais.")
	_assertar(ACESSO.avaliar_acesso("aurelia_mercado_armaduras", ACESSO.POSICAO_NPC_LOCAL, "erva_lunar", true).get("ok", false), "O mercado de armaduras aceita venda de materiais.")
	_assertar(not ACESSO.avaliar_acesso("aurelia_alquimia", ACESSO.POSICAO_NPC_LOCAL, "erva_lunar", true).get("ok", false), "A alquimia não aceita venda pelo catálogo atual.")


func _testar_proximidade_e_posicao() -> void:
	_assertar(not ACESSO.avaliar_acesso("aurelia_mercado_armas", Vector2(120.0, 150.0), "espada_madeira", false, {"categoria": "arma"}).get("ok", false), "A transação deve exigir proximidade do NPC.")
	_assertar(not ACESSO.avaliar_acesso("aurelia_mercado_armas", Vector2(INF, 78.0), "espada_madeira", false, {"categoria": "arma"}).get("ok", false), "Coordenadas infinitas devem ser rejeitadas.")
	_assertar(not ACESSO.avaliar_acesso("aurelia_mercado_armas", ACESSO.POSICAO_NPC_LOCAL, "", false, {"categoria": "arma"}).get("ok", false), "ID vazio deve ser rejeitado.")


func _assertar(condicao: bool, mensagem: String) -> void:
	if not condicao:
		push_error(mensagem)
		quit(1)
