extends SceneTree

const CATALOGO = preload("res://scripts/sistema_estabelecimentos_aurelia.gd")
const IDS := [
	"aurelia_ferraria", "aurelia_clinica", "aurelia_mercado_armas",
	"aurelia_mercado_armaduras", "aurelia_alquimia", "aurelia_guilda",
	"aurelia_biblioteca", "aurelia_estalagem"
]

func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var ids_cenas := {}
	var posicoes_portas: Array[Vector2] = []
	if CATALOGO.CENTRO_CIDADE_MUNDO_2D != Vector2(1260.0, 1010.0):
		_falhar("Centro 2D das portas não acompanha o deslocamento do mapa de Aurelia.")
		return
	var quadras_reais: Array[Vector2] = [
		Vector2(-126, -132), Vector2(-42, -157), Vector2(54, -151), Vector2(139, -118),
		Vector2(151, -28), Vector2(132, 91), Vector2(58, 151), Vector2(-42, 158)
	]
	for indice_quadra in range(IDS.size()):
		var posicao_3d_quadra: Vector3 = CATALOGO.obter_posicao_estabelecimento_3d(IDS[indice_quadra])
		var posicao_2d_quadra := Vector2(posicao_3d_quadra.x, posicao_3d_quadra.z) * CATALOGO.ESCALA_3D_POR_PIXEL
		if posicao_2d_quadra.distance_to(quadras_reais[indice_quadra]) > 0.01:
			_falhar("Prédio não está sobre a quadra real do mapa 2D: " + IDS[indice_quadra])
			return
	for id in IDS:
		var posicao_porta: Vector2 = CATALOGO.obter_posicao_porta_mundo_2d(id)
		if not is_finite(posicao_porta.x) or not is_finite(posicao_porta.y):
			_falhar("Porta sem coordenada 2D válida: " + id)
			return
		var posicao_3d: Vector3 = CATALOGO.obter_posicao_estabelecimento_3d(id)
		if not is_finite(posicao_3d.x) or not is_finite(posicao_3d.z):
			_falhar("Construção 3D sem posição válida na quadra: " + id)
			return
		var radial := Vector2(posicao_3d.x, posicao_3d.z)
		var porta_esperada := CATALOGO.CENTRO_CIDADE_MUNDO_2D + (radial - radial.normalized() * CATALOGO.PROFUNDIDADE_AREA_PORTA_3D) * CATALOGO.ESCALA_3D_POR_PIXEL
		if posicao_porta.distance_to(porta_esperada) > 0.01:
			_falhar("Porta 2D não coincide com a fachada 3D: " + id)
			return
		for anterior in posicoes_portas:
			if anterior.distance_to(posicao_porta) < 60.0:
				_falhar("Portas de estabelecimentos ficaram sobrepostas: " + id)
				return
		posicoes_portas.append(posicao_porta)
	for id in IDS:
		var dados: Dictionary = CATALOGO.obter_estabelecimento(id)
		var caminho := str(dados.get("cena_interior", ""))
		if caminho.is_empty() or not ResourceLoader.exists(caminho):
			_falhar("Cena de interior ausente para " + id)
			return
		var cena := load(caminho) as PackedScene
		if not is_instance_valid(cena):
			_falhar("Não foi possível carregar a cena de " + id)
			return
		var interior := cena.instantiate() as Node3D
		if not is_instance_valid(interior) or str(interior.get("estabelecimento_id")) != id:
			_falhar("Cena não corresponde ao ID " + id)
			if is_instance_valid(interior):
				interior.free()
			return
		root.add_child(interior)
		await process_frame
		for detalhe in ["Tabua_Piso_00", "Tabua_Piso_16", "Rodape_Fundo", "Viga_Teto_00", "Tapete_Identidade", "Lanterna_Teto", "Luz_Lanterna_Teto"]:
			if not is_instance_valid(interior.get_node_or_null(detalhe)):
				_falhar("Interior %s sem detalhe arquitetônico %s." % [id, detalhe])
				interior.queue_free()
				return
		for marcador in ["PontoSaida", "PontoNPC", "PontoServico"]:
			if not is_instance_valid(interior.get_node_or_null(marcador)):
				_falhar("Interior %s sem marcador %s" % [id, marcador])
				interior.queue_free()
				return
		var player_som := interior.get_node_or_null("PaisagemSonora/SomAmbiente_" + id) as AudioStreamPlayer3D
		if not is_instance_valid(player_som) or not player_som.stream is AudioStreamWAV:
			_falhar("Interior %s sem paisagem sonora procedural própria." % id)
			interior.queue_free()
			return
		if (player_som.stream as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_FORWARD or player_som.volume_db > -16.0:
			_falhar("Áudio de %s precisa tocar em loop contínuo e volume ambiente controlado." % id)
			interior.queue_free()
			return
		var area_saida := interior.get_node_or_null("AreaSaida") as Area3D
		if not is_instance_valid(area_saida) or str(area_saida.get_meta("estabelecimento_id", "")) != id or str(area_saida.get_meta("tipo_interacao", "")) != "sair_estabelecimento":
			_falhar("Interior %s sem porta/área de saída vinculada." % id)
			interior.queue_free()
			return
		if not is_instance_valid(interior.get_node_or_null("Eixo_Porta/Porta_Saida")):
			_falhar("Interior %s sem porta física de retorno." % id)
			interior.queue_free()
			return
		if not bool(interior.get_meta("interior_compartilhavel", false)):
			_falhar("Interior não declarou identidade compartilhável: " + id)
			interior.queue_free()
			return
		if interior.get_child_count() < 8:
			_falhar("Interior sem estrutura/decoracao suficiente: " + id)
			interior.queue_free()
			return
		if ids_cenas.has(caminho):
			_falhar("Dois estabelecimentos estão usando a mesma cena: " + caminho)
			interior.queue_free()
			return
		ids_cenas[caminho] = true
		interior.queue_free()
		await process_frame
	if posicoes_portas.size() != 8 or is_finite(CATALOGO.obter_posicao_porta_mundo_2d("estabelecimento_inexistente").x):
		_falhar("Mapa de portas/quadras não rejeita IDs inválidos ou está incompleto.")
		return
	print("OK: oito interiores próprios, detalhes arquitetônicos, portas 3D, saídas físicas e paisagens sonoras em loop validadas.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
