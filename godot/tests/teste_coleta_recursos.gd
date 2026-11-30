extends SceneTree
const Coleta = preload("res://scripts/sistema_coleta_recursos.gd")

func _initialize() -> void:
	var nos := Coleta.listar_nos()
	if nos.size() < 6:
		_falhar("O catálogo inicial não possui os pontos de coleta esperados."); return
	var no := Coleta.obter_no("madeira_arcana_01")
	if no.is_empty() or str(no.get("itemId", "")) != "madeira_arcana":
		_falhar("O ponto de madeira não está ligado ao material correto."); return
	var perto := Vector2(float(no["x"]), float(no["y"]))
	var valido := Coleta.validar_coleta("madeira_arcana_01", perto, 0, 1000)
	if not bool(valido.get("ok", false)) or int(valido.get("drop", {}).get("quantidade", 0)) != 2:
		_falhar("Uma coleta válida não gerou a recompensa definida pelo servidor."); return
	var longe := Coleta.validar_coleta("madeira_arcana_01", perto + Vector2(200, 0), 0, 1000)
	if bool(longe.get("ok", false)):
		_falhar("Aceitou coleta fora do alcance."); return
	var desconhecido := Coleta.validar_coleta("id_inventado", perto, 0, 1000)
	if bool(desconhecido.get("ok", false)):
		_falhar("Aceitou um ID de recurso inventado pelo cliente."); return
	var recuperando := Coleta.validar_coleta("madeira_arcana_01", perto, 900, 1000)
	if bool(recuperando.get("ok", false)) or int(recuperando.get("segundosRestantes", 0)) != 800:
		_falhar("Não respeitou o tempo de recuperação individual do ponto."); return
	var recuperado := Coleta.validar_coleta("madeira_arcana_01", perto, 900, 1800)
	if not bool(recuperado.get("ok", false)):
		_falhar("O recurso não voltou a ficar disponível após o tempo definido."); return
	print("TESTE DE COLETA: catálogo, alcance, IDs, recompensas e recuperação aprovados.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE COLETA: " + mensagem)
	quit(1)
