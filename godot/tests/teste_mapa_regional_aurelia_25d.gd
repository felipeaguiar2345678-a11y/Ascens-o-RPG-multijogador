extends SceneTree

const GEOMETRIA = preload("res://scripts/sistema_geometria_mundo.gd")

func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var codigo_mundo := FileAccess.get_file_as_string("res://scripts/mundo_principal.gd")
	if codigo_mundo.contains("_desenhar_estradas()") or codigo_mundo.contains("_desenhar_trilha_texturizada(") or codigo_mundo.contains("TRILHA_TERRA"):
		_falhar("O mundo jogável ainda contém desenho de estrada ou trilha rural.")
		return
	var codigo_mapa := FileAccess.get_file_as_string("res://scripts/interface_mapa_mundo.gd")
	if not codigo_mundo.contains("obter_continentes_mini_versao()") or not codigo_mapa.contains("obter_continentes_mini_versao()"):
		_falhar("O mapa principal e o mapa de navegação não estão usando a geografia ativa da mini versão.")
		return

	var ativos := GEOMETRIA.obter_continentes_mini_versao()
	if ativos.size() != 2:
		_falhar("A mini versão deve conter somente Floresta Arcana e território de Aurélia.")
		return
	var ids_ativos: Array[String] = []
	for continente in ativos:
		ids_ativos.append(str(continente.get("id", "")))
	if not ids_ativos.has("ocidente") or not ids_ativos.has("imperio"):
		_falhar("A geografia ativa não corresponde à Floresta Arcana e Aurélia.")
		return
	if GEOMETRIA.obter_continentes().size() != 5:
		_falhar("A geografia reservada da versão final deve permanecer preservada.")
		return
	if not GEOMETRIA.posicao_na_mini_versao(Vector2(1190, 1520)):
		_falhar("A Clareira Inicial precisa permanecer dentro da área ativa.")
		return
	if not GEOMETRIA.posicao_na_mini_versao(Vector2(955, 1250)):
		_falhar("O istmo natural precisa conectar a Floresta Arcana a Aurélia.")
		return
	if GEOMETRIA.posicao_na_mini_versao(Vector2(955, 1050)):
		_falhar("O istmo não pode transformar o mar ao norte em terreno.")
		return
	if GEOMETRIA.posicao_na_mini_versao(Vector2(1950, 1400)):
		_falhar("A Região das Sombras não pode estar acessível na mini versão.")
		return
	if GEOMETRIA.posicao_na_mini_versao(Vector2(570, 1850)):
		_falhar("O Deserto Ancestral não pode estar acessível na mini versão.")
		return
	if GEOMETRIA.posicao_na_mini_versao(Vector2(1300, 350)):
		_falhar("As Montanhas Gélidas não podem estar acessíveis na mini versão.")
		return

	var packed := load("res://scenes/mapa_regional_aurelia_25d.tscn") as PackedScene
	if packed == null:
		_falhar("A cena regional 2.5D de Aurélia não pôde ser carregada.")
		return
	var mapa := packed.instantiate() as Node3D
	if mapa == null:
		_falhar("O mapa regional precisa ter raiz Node3D.")
		return
	root.add_child(mapa)
	await process_frame
	await process_frame

	if mapa.get_node_or_null("Mar_Eterno") == null:
		_falhar("O oceano precisa contornar naturalmente a região inicial.")
		return

	var serpente := mapa.get_node_or_null("Jormungandr_Oceano_25D")
	if serpente == null:
		_falhar("A Jormungandr precisa estar integrada ao panorama marítimo 2.5D.")
		return
	for nome_serpente in ["Corpo_Colossal_Anel_Oceanico", "Pescoco_Emergindo_Do_Oceano", "Cabeca_Jormungandr", "Arena_Mundial_Ancorada_A_Cabeca"]:
		if serpente.find_child(nome_serpente, true, false) == null:
			_falhar("Falta uma parte essencial da serpente/arena: " + nome_serpente)
			return
	if not serpente.has_method("obter_posicao_arena_mundo"):
		_falhar("A arena precisa expor sua coordenada mundial para integração com o chefe.")
		return
	var posicao_arena: Vector2 = serpente.call("obter_posicao_arena_mundo")
	if not GEOMETRIA.posicao_no_mar_navegavel_mini_versao(posicao_arena):
		_falhar("A arena da cabeça precisa estar ancorada no oceano navegável.")
		return
	if not GEOMETRIA.dentro_do_limite_circular(posicao_arena):
		_falhar("A arena da cabeça não pode ultrapassar o limite do primeiro mundo.")
		return
	var fila: Array[Node] = [serpente]
	while not fila.is_empty():
		var atual: Node = fila.pop_back()
		if atual is CollisionObject3D:
			_falhar("O corpo visual da serpente não pode bloquear a navegação marítima.")
			return
		for filho in atual.get_children():
			fila.append(filho)
	var istmo := mapa.get_node_or_null("Istmo_Natural_Floresta_Aurelia") as MeshInstance3D
	if istmo == null or istmo.mesh == null or istmo.mesh.get_surface_count() == 0:
		_falhar("A conexão terrestre contínua entre floresta e Aurélia está ausente.")
		return
	for continente in ativos:
		var id := str(continente.get("id", ""))
		var raiz := mapa.get_node_or_null("Continente_" + id) as Node3D
		if raiz == null:
			_falhar("Falta uma das duas áreas iniciais: " + id)
			return
		var superficie := raiz.get_node_or_null("Superficie") as MeshInstance3D
		var falesias := raiz.get_node_or_null("Falesias") as MeshInstance3D
		var espuma := raiz.get_node_or_null("Espuma_Costeira") as MeshInstance3D
		if superficie == null or superficie.mesh == null or superficie.mesh.get_surface_count() == 0:
			_falhar("A superfície 3D não foi criada: " + id)
			return
		if falesias == null or falesias.mesh == null or falesias.mesh.get_surface_count() == 0:
			_falhar("As costas volumétricas não foram criadas: " + id)
			return
		if espuma == null or espuma.mesh == null:
			_falhar("A transição costeira não foi criada: " + id)
			return

	for id_reservado in ["montanhas_gelidas", "sombras", "regiao_central"]:
		if mapa.get_node_or_null("Continente_" + id_reservado) != null:
			_falhar("Uma região reservada apareceu no mapa da mini versão: " + id_reservado)
			return

	for nome in ["Capital_Aurelia", "Lago_Aurelia", "Clareira_Inicial", "Rotulo_floresta_arcana", "Rotulo_aurélia", "Rotulo_clareira_inicial"]:
		if mapa.get_node_or_null(nome) == null:
			_falhar("Falta um marco da região inicial: " + nome)
			return
	for nome_reservado in ["Fenda_Violeta", "Cidadela_das_Sombras", "Vulcao_Regiao_Central", "Deserto_Ancestral_Malha", "Vila_do_Lago", "Vila_dos_Campos"]:
		if mapa.get_node_or_null(nome_reservado) != null:
			_falhar("Um marco de região futura foi instanciado: " + nome_reservado)
			return

	var capital := mapa.get_node_or_null("Capital_Aurelia") as Node3D
	if capital == null:
		_falhar("A capital ilustrada de Aurélia não foi criada.")
		return
	for nome_sprite in ["Castelo_Ilustrado", "Portao_Ilustrado", "Torre_Ocidental_Ilustrada", "Casa_Ilustrada_00"]:
		var sprite := capital.get_node_or_null(nome_sprite) as Sprite3D
		if sprite == null or sprite.texture == null:
			_falhar("A arquitetura ilustrada da capital está ausente: " + nome_sprite)
			return

	var arvore_count := 0
	for filho in mapa.get_children():
		if filho.name.begins_with("Arvore_Floresta_") or filho.name.begins_with("Arvore_Imperio_"):
			arvore_count += 1
	if arvore_count < 45:
		_falhar("A floresta inicial precisa manter vegetação distribuída em grupos.")
		return

	for nome_rio in ["Rio_Floresta_Arcana", "Rio_Imperial"]:
		var rio := mapa.get_node_or_null(nome_rio) as MeshInstance3D
		if rio == null or rio.mesh == null or rio.mesh.get_surface_count() == 0:
			_falhar("Um curso d'água natural está ausente: " + nome_rio)
			return
	for filho in mapa.get_children():
		if filho.name.begins_with("Estrada_") or filho.name.begins_with("Trilha_"):
			_falhar("O mapa não pode conter estradas ou trilhas artificiais: " + filho.name)
			return

	var cena_principal := load("res://scenes/mundo_principal.tscn") as PackedScene
	if cena_principal == null:
		_falhar("A cena principal do mundo deixou de existir.")
		return
	var mundo := cena_principal.instantiate()
	if not mundo is Node2D:
		_falhar("A simulação principal deve continuar sob a raiz 2D autoritativa.")
		return
	if GEOMETRIA.CENTRO_MUNDO != Vector2(1200.0, 1200.0) or GEOMETRIA.RAIO_TERRA != 1040.0:
		_falhar("A visualização regional não pode alterar as coordenadas compartilhadas.")
		return

	print("MAPA_REGIONAL_AURELIA_25D_OK: mapa contínuo com Aurélia, Floresta Arcana e Clareira Inicial; regiões futuras preservadas.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
