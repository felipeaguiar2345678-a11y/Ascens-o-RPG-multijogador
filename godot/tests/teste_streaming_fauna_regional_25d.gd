extends SceneTree

const GERENCIADOR_TERRENO = preload("res://scripts/gerenciador_regioes_terreno_25d.gd")
const GERENCIADOR_FAUNA = preload("res://scripts/gerenciador_criaturas_25d.gd")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var terreno := Node3D.new()
	terreno.name = "TerrenoTesteStreaming"
	terreno.set_script(GERENCIADOR_TERRENO)
	terreno.set("raio_regioes", 0)
	terreno.set("subdivisoes", 4)
	root.add_child(terreno)
	await process_frame

	var fauna := Node3D.new()
	fauna.name = "FaunaTesteStreaming"
	fauna.set_script(GERENCIADOR_FAUNA)
	root.add_child(fauna)
	fauna.call("configurar_terreno", terreno)
	terreno.connect("janela_regional_atualizada", fauna.atualizar_streaming_regional)

	terreno.call("atualizar_regioes_3d", Vector3.ZERO)
	if not bool(terreno.call("posicao_local_esta_em_regiao_carregada", Vector3(2.0, 90.0, 2.0))):
		_falhar("A célula do jogador não foi reconhecida como carregada.")
		return
	if bool(terreno.call("posicao_local_esta_em_regiao_carregada", Vector3(100.0, 0.0, 100.0))):
		_falhar("Uma célula distante foi marcada como carregada.")
		return

	fauna.call("receber_grupos_selvagens", [
		{"id": "individuo_proximo_stream", "posicao3D": Vector3(2.0, 0.0, 2.0), "especieId": "lobo_teste"},
		{"id": "individuo_distante_stream", "posicao3D": Vector3(50.0, 0.0, 50.0), "especieId": "lobo_teste"}
	])
	if fauna.call("obter_quantidade_entidades") != 1:
		_falhar("A fauna materializou entidades fora da janela regional.")
		return
	if fauna.call("obter_entidade", "individuo_proximo_stream") == null:
		_falhar("O indivíduo próximo não recebeu projeção visual.")
		return
	if fauna.call("obter_entidade", "individuo_distante_stream") != null:
		_falhar("O indivíduo distante recebeu projeção antes de sua região carregar.")
		return
	if fauna.get("dados_por_id").size() != 2:
		_falhar("O descarregamento visual apagou dados persistentes da fauna.")
		return

	# O indivíduo distante recebe uma nova posição enquanto seu nó visual está descarregado.
	fauna.call("receber_posicoes_grupos_selvagens", [
		{"individuoId": "individuo_distante_stream", "posicao3D": Vector3(74.0, 0.0, 74.0)}
	])
	var cache: Dictionary = fauna.get("dados_por_id")
	if cache["individuo_distante_stream"].get("posicao3D") != Vector3(74.0, 0.0, 74.0):
		_falhar("Uma atualização recebida fora da janela foi descartada.")
		return

	terreno.call("atualizar_regioes_3d", Vector3(74.0, 0.0, 74.0))
	if fauna.call("obter_quantidade_entidades") != 1:
		_falhar("A troca de região não substituiu a projeção visual antiga.")
		return
	if fauna.call("obter_entidade", "individuo_proximo_stream") != null:
		_falhar("O indivíduo da região anterior permaneceu materializado.")
		return
	if fauna.call("obter_entidade", "individuo_distante_stream") == null:
		_falhar("O indivíduo da nova região não foi materializado.")
		return
	if fauna.get("dados_por_id").size() != 2:
		_falhar("A migração entre janelas perdeu registros de indivíduos.")
		return

	terreno.call("atualizar_regioes_3d", Vector3.ZERO)
	if fauna.call("obter_quantidade_entidades") != 1:
		_falhar("O retorno à região inicial criou projeções duplicadas.")
		return
	if fauna.call("obter_entidade", "individuo_proximo_stream") == null:
		_falhar("O indivíduo não foi restaurado ao recarregar sua região.")
		return
	if fauna.call("obter_entidade", "individuo_distante_stream") != null:
		_falhar("A projeção distante não foi descarregada no retorno.")
		return
	if fauna.get("dados_por_id").size() != 2:
		_falhar("O ciclo descarregar/recarregar não preservou a identidade persistente.")
		return

	# Snapshot autoritativo sem o indivíduo distante: mesmo descarregado, ele
	# precisa sair do cache para não ressurgir quando sua região for visitada.
	fauna.call("receber_grupos_selvagens", [
		{"id": "individuo_proximo_stream", "posicao3D": Vector3(2.0, 0.0, 2.0), "especieId": "lobo_teste"}
	])
	if fauna.get("dados_por_id").has("individuo_distante_stream"):
		_falhar("Registro ausente do snapshot permaneceu no cache sem nó visual.")
		return
	if fauna.call("obter_entidade", "individuo_distante_stream") != null:
		_falhar("Registro removido manteve projeção visual.")
		return

	print("TESTE DE STREAMING REGIONAL DA FAUNA: aprovado.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE DE STREAMING REGIONAL DA FAUNA: " + mensagem)
	quit(1)
