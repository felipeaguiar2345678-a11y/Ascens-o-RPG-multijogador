extends SceneTree
## Verifica que os mesmos pontos determinísticos do servidor aparecem como entidades 3D interagíveis.

const GERENCIADOR = preload("res://scripts/gerenciador_regioes_terreno_25d.gd")
const COLETA = preload("res://scripts/sistema_coleta_recursos.gd")
const COORDENADAS = preload("res://scripts/ponte_coordenadas_25d.gd")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var catalogo: Array = COLETA.listar_nos()
	if catalogo.is_empty():
		_falhar("O catálogo determinístico de recursos não foi carregado.")
		return
	var recurso: Dictionary = catalogo[0]
	var mundo_2d := Vector2(float(recurso.get("x", 0.0)), float(recurso.get("y", 0.0)))
	var local := COORDENADAS.mundo_2d_para_local_3d(mundo_2d)
	var terreno := Node3D.new()
	terreno.set_script(GERENCIADOR)
	root.add_child(terreno)
	await process_frame
	terreno.call("atualizar_regioes_3d", local)
	await process_frame
	await physics_frame
	var encontrado: Area3D
	for candidato in get_nodes_in_group("entidades_interagiveis_3d"):
		if candidato is Area3D and str(candidato.get("identificador_persistente")) == str(recurso.get("id", "")):
			encontrado = candidato
			break
	if encontrado == null:
		_falhar("O ponto de coleta do catálogo não foi instanciado na região 3D correspondente.")
		return
	var dados: Dictionary = encontrado.call("obter_dados_interacao")
	if str(dados.get("entityType", "")) != "recurso" or str(dados.get("entityId", "")) != str(recurso.get("id", "")):
		_falhar("A entidade 3D perdeu o ID ou tipo de recurso autoritativo.")
		return
	var raiz := encontrado.get_parent() as Node3D
	if raiz == null or raiz.get_child_count() < 2:
		_falhar("O ponto de coleta 3D não recebeu o modelo visual e sua área de interação.")
		return
	terreno.queue_free()
	print("OK: pontos do catálogo persistente instanciados com modelos 3D e IDs aceitos pelo servidor.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE RECURSOS PERSISTENTES 3D: " + mensagem)
	quit(1)
