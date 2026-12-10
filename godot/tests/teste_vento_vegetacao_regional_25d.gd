extends SceneTree
## Garante que a vegetação do streaming regional receba vento e que objetos rígidos não balancem.

const GERENCIADOR = preload("res://scripts/gerenciador_regioes_terreno_25d.gd")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var gerenciador = GERENCIADOR.new()
	root.add_child(gerenciador)
	await process_frame

	if absf(gerenciador._intensidade_vento_categoria("arvore") - 0.009) > 0.0001:
		_falhar("Árvores regionais não receberam intensidade própria de vento.")
		return
	if absf(gerenciador._intensidade_vento_categoria("arbusto") - 0.016) > 0.0001:
		_falhar("Arbustos regionais não receberam intensidade própria de vento.")
		return
	if absf(gerenciador._intensidade_vento_categoria("cobertura_verde") - 0.038) > 0.0001:
		_falhar("Grama, samambaias e cobertura baixa não receberam vento mais perceptível.")
		return
	if gerenciador._intensidade_vento_categoria("pedra") != 0.0 or gerenciador._intensidade_vento_categoria("fungo") != 0.0:
		_falhar("Pedras ou cogumelos foram configurados para balançar.")
		return

	var pivo := Node3D.new()
	root.add_child(pivo)
	gerenciador._vegetacao_vento.append({
		"pivo": pivo,
		"x": 13.0,
		"z": -8.0,
		"intensidade": 0.038,
		"fase": 0.73
	})
	gerenciador._tempo_vento = 2.0
	gerenciador._atualizar_vento_regional()
	var rotacao_inicial := pivo.rotation
	if not is_finite(rotacao_inicial.x) or not is_finite(rotacao_inicial.z):
		_falhar("O cálculo de vento produziu rotação não finita.")
		return
	if absf(rotacao_inicial.x) > 0.04 or absf(rotacao_inicial.z) > 0.04:
		_falhar("A oscilação inicial excedeu a amplitude suave definida.")
		return

	gerenciador._tempo_vento = 9.0
	gerenciador._atualizar_vento_regional()
	var rotacao_seguinte := pivo.rotation
	if rotacao_seguinte.distance_to(rotacao_inicial) < 0.000001:
		_falhar("A vegetação não respondeu à passagem do tempo.")
		return

	pivo.queue_free()
	await process_frame
	gerenciador._atualizar_vento_regional()
	if gerenciador._vegetacao_vento.size() != 0:
		_falhar("O streaming manteve referência de vento para vegetação descarregada.")
		return
	gerenciador.queue_free()
	await process_frame
	print("TESTE VENTO REGIONAL 2.5D: intensidades por bioma/vegetação, oscilação temporal suave, objetos rígidos imóveis e limpeza de referências aprovados.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE VENTO REGIONAL 2.5D: " + mensagem)
	quit(1)
