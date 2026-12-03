extends SceneTree

func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var packed := load("res://scenes/prototipo_clareira_25d.tscn") as PackedScene
	if packed == null:
		_falhar("A cena isolada do piloto 2.5D não pôde ser carregada.")
		return
	var piloto := packed.instantiate() as Node3D
	if piloto == null:
		_falhar("A raiz do piloto 2.5D não é Node3D.")
		return
	root.add_child(piloto)
	await process_frame

	var terreno := piloto.get_node_or_null("Terreno") as MeshInstance3D
	if terreno == null or terreno.mesh == null or terreno.mesh.get_surface_count() == 0:
		_falhar("A malha do terreno 2.5D não foi gerada.")
		return
	var extensao_terreno := terreno.mesh.get_aabb().size
	if extensao_terreno.x < 78.0 or extensao_terreno.z < 78.0:
		_falhar("O terreno precisa ultrapassar o enquadramento para esconder bordas retangulares.")
		return
	var material_solo := terreno.mesh.surface_get_material(0) as ShaderMaterial
	if material_solo == null or material_solo.shader == null:
		_falhar("O terreno precisa usar o shader procedural dedicado.")
		return
	var codigo_solo := material_solo.shader.code
	if not codigo_solo.contains("noise2d") or not codigo_solo.contains("COLOR.rgb"):
		_falhar("O shader do piso precisa combinar ruído em escalas diferentes com a cor de vértice.")
		return
	var prado := piloto.get_node_or_null("Prado_Visual") as MeshInstance3D
	if prado == null or prado.mesh == null or prado.mesh.get_surface_count() == 0:
		_falhar("A textura vetorial orgânica da clareira não foi integrada ao terreno 3D.")
		return
	var material_prado := prado.mesh.surface_get_material(0) as StandardMaterial3D
	if material_prado == null or material_prado.albedo_texture == null or material_prado.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA:
		_falhar("O prado 3D precisa preservar a transparência da arte vetorial da clareira.")
		return
	if piloto.get_node_or_null("Camera3D") == null:
		_falhar("A câmera superior inclinada não foi criada.")
		return
	var camera := piloto.get_node("Camera3D") as Camera3D
	if camera.size < 36.0 or camera.size > 40.0:
		_falhar("O enquadramento amplo deve mostrar a clareira e as copas sem cortes.")
		return
	if piloto.get_node_or_null("Personagem_Referencia") == null:
		_falhar("O manequim 3D de escala não foi integrado ao terreno.")
		return
	if piloto.get_node_or_null("LuzPrincipal") == null:
		_falhar("A luz principal do ambiente não foi criada.")
		return

	var arvores := 0
	var arbustos := 0
	for filho in piloto.get_children():
		if filho.name.begins_with("Arvore_"):
			arvores += 1
		elif filho.name.begins_with("Arbusto_"):
			arbustos += 1
	if arvores < 28:
		_falhar("O piloto precisa de pelo menos 28 árvores em primeiro e segundo plano para formar mata ao redor da clareira.")
		return
	var arvore_real := piloto.get_node_or_null("Arvore_00") as Node3D
	if arvore_real == null:
		_falhar("A primeira árvore procedural 3D não foi instanciada.")
		return
	if arvore_real.get_node_or_null("Tronco") == null or arvore_real.get_node_or_null("CopaOrganica") == null:
		_falhar("A árvore de copa larga precisa ter tronco e copa volumétrica integrados.")
		return
	var raizes := 0
	for parte_raiz in arvore_real.get_children():
		if parte_raiz.name.begins_with("Raiz_"):
			raizes += 1
	if raizes < 5:
		_falhar("As árvores precisam de raízes expostas para integrar os troncos ao terreno.")
		return
	var copa_unica := arvore_real.get_node("CopaOrganica") as MeshInstance3D
	if copa_unica == null or copa_unica.mesh == null:
		_falhar("A copa principal precisa ser uma malha orgânica contínua.")
		return
	for parte_arvore in arvore_real.get_children():
		if parte_arvore.name.begins_with("LoboFolhagem_"):
			_falhar("A copa não pode voltar a parecer várias esferas encaixadas.")
			return
	var arvore_segunda := piloto.get_node_or_null("Arvore_01") as Node3D
	if arvore_segunda == null:
		_falhar("O segundo exemplar 3D de árvore não foi instanciado.")
		return
	if arvore_real.scale.distance_to(arvore_segunda.scale) < 0.08:
		_falhar("As árvores não podem repetir exatamente a mesma silhueta e proporção.")
		return
	var modelos_quaternius := 0
	for indice_modelo in range(17, 28):
		var arvore_fundo := piloto.get_node_or_null("Arvore_%02d" % indice_modelo) as Node3D
		if arvore_fundo == null:
			_falhar("A árvore de segundo plano %02d não foi criada." % indice_modelo)
			return
		var modelo_importado := arvore_fundo.get_node_or_null("ModeloQuaternius")
		if modelo_importado == null:
			_falhar("O modelo Quaternius CC0 não foi instanciado no segundo plano.")
			return
		var malha_importada := _encontrar_malha(modelo_importado)
		if malha_importada == null or malha_importada.mesh == null or malha_importada.mesh.get_surface_count() < 2:
			_falhar("As árvores importadas precisam preservar casca e folhagem como superfícies distintas.")
			return
		var material_folhas_importado := malha_importada.get_active_material(1) as StandardMaterial3D
		if material_folhas_importado == null or material_folhas_importado.albedo_texture == null:
			_falhar("A textura original das folhas Quaternius não foi preservada.")
			return
		if material_folhas_importado.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
			_falhar("A transparência recortada das folhas precisa ser preservada no material importado.")
			return
		modelos_quaternius += 1
	if modelos_quaternius != 11:
		_falhar("O segundo plano deve usar onze modelos Quaternius distribuídos entre as três variações.")
		return
	if arvore_segunda.get_node_or_null("CopaConifera") == null:
		_falhar("O pinheiro precisa de uma copa 3D contínua, não de camadas de cones soltas.")
		return
	for parte_pinheiro in arvore_segunda.get_children():
		if parte_pinheiro.name.begins_with("CamadaConifera_"):
			_falhar("O pinheiro não pode voltar a usar cones empilhados com degraus visíveis.")
			return
	var salgueiro := piloto.get_node_or_null("Arvore_02") as Node3D
	if salgueiro == null:
		_falhar("A terceira silhueta de árvore não foi instanciada.")
		return
	var fronde_pendente := salgueiro.get_node_or_null("RamoPendente_00") as MeshInstance3D
	if fronde_pendente == null or fronde_pendente.mesh == null or not fronde_pendente.mesh is ArrayMesh:
		_falhar("O salgueiro precisa de ramos pendentes em malha, não de volumes esféricos.")
		return
	if arbustos < 12:
		_falhar("O piloto precisa de sub-bosque modular suficiente para testar densidade.")
		return
	var primeiro_arbusto := piloto.get_node_or_null("Arbusto_00")
	if primeiro_arbusto == null or primeiro_arbusto.get_child_count() < 3:
		_falhar("Os arbustos precisam ter massas orgânicas de folhagem agrupadas.")
		return
	for massa in primeiro_arbusto.get_children():
		if not massa is MeshInstance3D or not massa.mesh is ArrayMesh:
			_falhar("O sub-bosque não pode voltar às esferas geométricas provisórias.")
			return
	var quantidade_samambaias := 0
	for filho in piloto.get_children():
		if filho.name.begins_with("Samambaia_"):
			quantidade_samambaias += 1
	if quantidade_samambaias < 18:
		_falhar("O sub-bosque precisa manter pelo menos dezoito pontos de samambaias 3D.")
		return
	var samambaia := piloto.get_node_or_null("Samambaia_00") as MeshInstance3D
	if samambaia == null or samambaia.mesh == null or not samambaia.mesh is ArrayMesh:
		_falhar("A samambaia precisa ser uma malha 3D própria, não um disco ou sprite provisório.")
		return
	if samambaia.scale.x < 1.15 or samambaia.scale.z < 1.15:
		_falhar("As frondes do sub-bosque precisam ser legíveis na escala da câmera.")
		return
	if piloto.get_node_or_null("Margem_Rio") == null:
		_falhar("As margens do riacho não foram criadas.")
		return
	if piloto.get_node_or_null("Rio") == null:
		_falhar("O pequeno curso d'água não foi criado.")
		return
	if piloto.get_node_or_null("Trilha_Norte") == null or piloto.get_node_or_null("Trilha_Sudeste") == null:
		_falhar("As duas rotas de exploração não foram criadas.")
		return

	print("TESTE PILOTO 2.5D: %d árvores, 11 modelos Quaternius CC0 texturizados no fundo, raízes e copas orgânicas, %d arbustos, %d samambaias, prado e riacho." % [arvores, arbustos, quantidade_samambaias])
	piloto.queue_free()
	quit(0)


func _encontrar_malha(no: Node) -> MeshInstance3D:
	if no is MeshInstance3D:
		return no as MeshInstance3D
	for filho in no.get_children():
		var encontrada := _encontrar_malha(filho)
		if encontrada != null:
			return encontrada
	return null


func _falhar(mensagem: String) -> void:
	push_error("TESTE PILOTO 2.5D: " + mensagem)
	quit(1)
