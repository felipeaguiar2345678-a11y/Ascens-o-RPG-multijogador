extends SceneTree

const ACESSO = preload("res://scripts/sistema_acesso_missoes_estabelecimento.gd")

func _initialize() -> void:
	_assertar(ACESSO.pode_interagir("orven_guilda", true, "aurelia_guilda", Vector2(120.0, 78.0), Vector2.ZERO), "Orven deve atender dentro da guilda.")
	_assertar(ACESSO.pode_interagir("orven_guilda", true, "aurelia_guilda", Vector2(120.0, 136.0), Vector2.ZERO), "O limite exato de interação com Orven deve ser aceito.")
	_assertar(not ACESSO.pode_interagir("orven_guilda", true, "aurelia_guilda", Vector2(120.0, 136.1), Vector2.ZERO), "Orven deve rejeitar jogadores distantes.")
	_assertar(not ACESSO.pode_interagir("orven_guilda", false, "", Vector2(120.0, 78.0), Vector2.ZERO), "Orven não pode atender na rua.")
	_assertar(not ACESSO.pode_interagir("orven_guilda", true, "aurelia_clinica", Vector2(120.0, 78.0), Vector2.ZERO), "Contratos da guilda não podem ser consultados na clínica.")
	_assertar(not ACESSO.pode_interagir("iren_viajante", false, "", Vector2.ZERO, Vector2(1370.0, 1510.0)), "O identificador da personagem removida não pode mais permitir interação.")
	_assertar(not ACESSO.pode_interagir("npc_desconhecido", false, "", Vector2.ZERO, Vector2.ZERO), "NPCs sem cadastro devem ser rejeitados.")
	_assertar(not ACESSO.pode_interagir("orven_guilda", true, "aurelia_guilda", Vector2(INF, 78.0), Vector2.ZERO), "Posições não finitas devem ser rejeitadas.")
	print("TESTE DE ACESSO ÀS MISSÕES DA GUILDA: aprovado.")
	quit(0)

func _assertar(condicao: bool, mensagem: String) -> void:
	assert(condicao, mensagem)
