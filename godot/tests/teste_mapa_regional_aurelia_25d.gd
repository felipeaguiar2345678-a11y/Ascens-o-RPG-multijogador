extends SceneTree

const GEOMETRIA = preload("res://scripts/sistema_geometria_mundo.gd")

func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	# A região jogável não pode desenhar estradas ou trilhas rurais. As ruas
	# internas de Aurélia continuam pertencendo à composição urbana da cidade.
	var codigo_mundo := FileAccess.get_file_as_string("res://scripts/mundo_principal.gd")
	if codigo_mundo.contains("_desenhar_estradas()") or codigo_mundo.contains("_desenhar_trilha_texturizada(") or codigo_mundo.contains("TRILHA_TERRA"):
		_falhar("O mundo jogável ainda contém desenho de estrada ou trilha rural.")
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
		_falhar("O Mar Eterno precisa separar visualmente as massas terrestres.")
		return
	for continente in GEOMETRIA.obter_continentes():
		var raiz_agua := mapa.get_node_or_null("Continente_" + str(continente.get("id", ""))) as Node3D
		if raiz_agua == null or raiz_agua.get_node_or_null("Espuma_Costeira") == null:
			_falhar("A transição entre terra e mar precisa ter leitura costeira.")
			return
	for continente in GEOMETRIA.obter_continentes():
		var id := str(continente.get("id", ""))
		var raiz := mapa.get_node_or_null("Continente_" + id) as Node3D
		if raiz == null:
			_falhar("Falta a massa terrestre existente: " + id)
			return
		var superficie := raiz.get_node_or_null("Superficie") as MeshInstance3D
		var falesias := raiz.get_node_or_null("Falesias") as MeshInstance3D
		if superficie == null or superficie.mesh == null or superficie.mesh.get_surface_count() == 0:
			_falhar("A superfície 3D do continente não foi criada: " + id)
			return
		if falesias == null or falesias.mesh == null or falesias.mesh.get_surface_count() == 0:
			_falhar("As costas volumétricas do continente não foram criadas: " + id)
			return

	for nome in [
		"Capital_Aurelia",
		"Lago_Aurelia",
		"Clareira_Inicial",
		"Fenda_Violeta",
		"Cidadela_das_Sombras",
		"Vulcao_Regiao_Central",
		"Deserto_Ancestral_Malha",
		"Rotulo_império_de_aurélia"
	]:
		if mapa.get_node_or_null(nome) == null:
			_falhar("Falta um marco importante da composição regional: " + nome)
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
	for nome_vila in ["Vila_do_Lago", "Vila_dos_Campos"]:
		var vila := mapa.get_node_or_null(nome_vila) as Node3D
		if vila == null or vila.get_node_or_null("Barraca_Mercado_3D") == null:
			_falhar("A vila precisa ter construções e mercado 3D no terreno: " + nome_vila)
			return

	var arvore_count := 0
	for filho in mapa.get_children():
		if filho.name.begins_with("Arvore_Floresta_") or filho.name.begins_with("Arvore_Imperio_"):
			arvore_count += 1
	if arvore_count < 45:
		_falhar("O mapa precisa mostrar bosques distribuídos em grupos na Floresta Arcana e no Império.")
		return

	# Somente rios permanecem como elementos naturais de orientação.
	for nome_rio in ["Rio_Floresta_Arcana", "Rio_Imperial"]:
		var rio := mapa.get_node_or_null(nome_rio) as MeshInstance3D
		if rio == null or rio.mesh == null or rio.mesh.get_surface_count() == 0:
			_falhar("O curso d'água regional está ausente: " + nome_rio)
			return
	for filho in mapa.get_children():
		if filho.name.begins_with("Estrada_") or filho.name.begins_with("Trilha_"):
			_falhar("O mapa regional não pode conter estradas ou trilhas artificiais: " + filho.name)
			return

	for nome_marco in [
		"Arvore_Arcana_3D_00", "Arvore_Arcana_3D_01", "Arvore_Arcana_3D_02",
		"Arbusto_Floresta_00", "Folhagem_Floresta_00",
		"Pinheiro_Gelido_00", "Cacto_Ancestral_00",
		"Rocha_Natural_Deserto_00", "Ruinas_Ancestrais",
		"Cristais_Sombrios_00", "Arvore_Sombria_00",
		"Arvore_Central_00", "Vila_do_Lago", "Vila_dos_Campos"
	]:
		if mapa.get_node_or_null(nome_marco) == null:
			_falhar("O bioma não recebeu seus elementos de habitat: " + nome_marco)
			return

	var vulcao := mapa.get_node_or_null("Vulcao_Regiao_Central") as Node3D
	if vulcao == null or vulcao.get_child_count() < 10:
		_falhar("O vulcão regional precisa incluir cratera, lava e filetes descendo a encosta.")
		return

	# O atlas regional não pode substituir a cena de jogo nem mover as coordenadas.
	var cena_principal := load("res://scenes/mundo_principal.tscn") as PackedScene
	if cena_principal == null:
		_falhar("A cena principal do mundo deixou de existir.")
		return
	var mundo := cena_principal.instantiate()
	if not mundo is Node2D:
		_falhar("A simulação principal deve continuar sob a raiz 2D autoritativa.")
		return
	if GEOMETRIA.CENTRO_MUNDO != Vector2(1200.0, 1200.0) or GEOMETRIA.RAIO_TERRA != 1040.0:
		_falhar("A visualização regional não pode alterar a geometria compartilhada.")
		return

	print("MAPA_REGIONAL_AURELIA_25D_OK: 5 continentes, mar visual, capital, biomas e marcos.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
