extends SceneTree

const REGISTRO = preload("res://scripts/registro_entidades_visuais_25d.gd")


func _initialize() -> void:
	var registro = REGISTRO.new()
	var ator_antigo := Node2D.new()
	var ator_novo := Node2D.new()
	root.add_child(ator_antigo)
	root.add_child(ator_novo)

	if not registro.registrar("uid-jogador-1", ator_antigo, 1, "exterior", {"raca": "elfo"}):
		_falhar("Registro inicial do ator foi rejeitado.")
		return
	if registro.registrar("uid-jogador-1", ator_novo, 1, "interior", {}):
		_falhar("Duas origens diferentes foram aceitas na mesma geração.")
		return
	if registro.registrar("uid-jogador-1", ator_novo, 0, "interior", {}):
		_falhar("Geração antiga foi aceita.")
		return
	if not registro.registrar("uid-jogador-1", ator_novo, 2, "interior", {"raca": "anao"}):
		_falhar("Reconexão com geração nova foi rejeitada.")
		return
	if registro.obter_origem("uid-jogador-1") != ator_novo:
		_falhar("A origem da geração nova não foi preservada.")
		return
	if registro.remover("uid-jogador-1", 1):
		_falhar("Desconexão antiga removeu a reconexão atual.")
		return
	if not registro.atualizar_perfil("uid-jogador-1", 2, {"raca": "humano", "cabelo": "longo"}):
		_falhar("Atualização de perfil da geração atual falhou.")
		return
	if not registro.atualizar_ambiente("uid-jogador-1", 2, "aurelia_ferraria"):
		_falhar("Mudança de ambiente da geração atual falhou.")
		return
	var dados: Dictionary = registro.obter_registro("uid-jogador-1")
	if dados.get("ambiente_id", "") != "aurelia_ferraria" or dados.get("perfil_visual", {}).get("raca", "") != "humano":
		_falhar("Snapshot do registro não reflete o perfil e ambiente atuais.")
		return
	if registro.listar_ids("exterior").size() != 0 or registro.listar_ids("aurelia_ferraria") != ["uid-jogador-1"]:
		_falhar("Filtro de entidades por ambiente retornou resultado incorreto.")
		return
	if not registro.remover("uid-jogador-1", 2) or registro.quantidade() != 0:
		_falhar("Remoção da geração atual falhou.")
		return

	var ator_orfao := Node2D.new()
	root.add_child(ator_orfao)
	if not registro.registrar("uid-orfa", ator_orfao, 1):
		_falhar("Registro de ator para teste de referência fraca falhou.")
		return
	ator_orfao.free()
	if registro.limpar_invalidos() != 1 or registro.quantidade() != 0:
		_falhar("Referência de ator destruído não foi limpa.")
		return

	print("TESTE DE REGISTRO VISUAL 2.5D: identidade, geração, reconexão, ambiente e limpeza aprovados.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE DE REGISTRO VISUAL 2.5D: " + mensagem)
	quit(1)
