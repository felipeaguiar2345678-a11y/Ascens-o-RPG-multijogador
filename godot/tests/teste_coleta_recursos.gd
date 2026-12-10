extends SceneTree
const Coleta = preload("res://scripts/sistema_coleta_recursos.gd")
const Ambientes = preload("res://scripts/sistema_ambientes_mundo.gd")
const Geometria = preload("res://scripts/sistema_geometria_mundo.gd")

func _initialize() -> void:
	var nos := Coleta.listar_nos()
	if nos.size() < 30:
		_falhar("A distribuição contextual não gerou recursos suficientes pelo mundo."); return
	var repetidos := {}
	var biomas := {}
	for no in nos:
		var id := str(no.get("id", ""))
		if id.is_empty() or repetidos.has(id):
			_falhar("A geração produziu IDs vazios ou duplicados."); return
		repetidos[id] = true
		var escala := float(no.get("escalaVisual", 0.0))
		if escala < 0.8 or escala > 1.2 or int(no.get("variacaoVisual", -1)) < 0 or int(no.get("variacaoVisual", 3)) > 2:
			_falhar("A variação visual do recurso está fora dos limites."); return
		var contexto := Ambientes.obter_contexto(Vector2(float(no["x"]), float(no["y"])))
		if contexto.is_empty() or str(contexto.get("bioma", "")) != str(no.get("bioma", "")) or str(contexto.get("ecossistemaId", "")) != str(no.get("ecossistemaId", "")):
			_falhar("Um recurso foi distribuído fora do bioma declarado."); return
		if not Geometria.dentro_do_continente(Vector2(float(no["x"]), float(no["y"])), 14.0) or bool(contexto.get("agua", false)) or str(contexto.get("terreno", "")) == "urbano":
			_falhar("Um recurso terrestre foi criado em água, fora do continente, perto da costa ou em área urbana."); return
		biomas[str(no.get("ecossistemaId", ""))] = true
	if biomas.size() < 3:
		_falhar("A coleta não alcança variedade suficiente de biomas."); return
	var segunda_geracao := Coleta.listar_nos()
	if nos != segunda_geracao:
		_falhar("A geração não é determinística entre consultas."); return
	var no: Dictionary = nos[0]
	var id := str(no["id"])
	var perto := Vector2(float(no["x"]), float(no["y"]))
	var mais_proximo := Coleta.obter_mais_proximo(perto, 1.0)
	if str(mais_proximo.get("id", "")) != id:
		_falhar("A busca otimizada não encontrou o recurso mais próximo."); return
	if not Coleta.obter_mais_proximo(perto + Vector2(1000, 1000), 10.0).is_empty():
		_falhar("A busca de proximidade retornou recurso fora do raio máximo."); return
	var valido := Coleta.validar_coleta(id, perto, 0, 1000)
	if not bool(valido.get("ok", false)) or int(valido.get("drop", {}).get("quantidade", 0)) <= 0:
		_falhar("Uma coleta válida não gerou a recompensa definida pelo servidor."); return
	var longe := Coleta.validar_coleta(id, perto + Vector2(200, 0), 0, 1000)
	if bool(longe.get("ok", false)):
		_falhar("Aceitou coleta fora do alcance."); return
	var desconhecido := Coleta.validar_coleta("id_inventado", perto, 0, 1000)
	if bool(desconhecido.get("ok", false)):
		_falhar("Aceitou um ID de recurso inventado pelo cliente."); return
	var recuperando := Coleta.validar_coleta(id, perto, 900, 1000)
	var respawn := int(no["respawnSegundos"])
	if bool(recuperando.get("ok", false)) or int(recuperando.get("segundosRestantes", 0)) != respawn - 100:
		_falhar("Não respeitou o tempo de recuperação individual do recurso."); return
	var recuperado := Coleta.validar_coleta(id, perto, 900, 900 + respawn)
	if not bool(recuperado.get("ok", false)):
		_falhar("O recurso não voltou a ficar disponível após o tempo definido."); return
	print("TESTE DE COLETA: distribuição por bioma, determinismo, IDs, alcance, recompensas e recuperação aprovados.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE COLETA: " + mensagem)
	quit(1)
