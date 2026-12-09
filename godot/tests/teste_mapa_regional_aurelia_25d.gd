extends SceneTree

const GEOMETRIA = preload("res://scripts/sistema_geometria_mundo.gd")
const CATALOGO_ESTABELECIMENTOS = preload("res://scripts/sistema_estabelecimentos_aurelia.gd")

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

	# Esta suíte valida exclusivamente a etapa terrestre. O oceano e a serpente
	# não devem ser instanciados antes de concluir o mapa principal.
	if mapa.get_node_or_null("Mar_Eterno") != null:
		_falhar("O oceano deve permanecer fora da cena durante a finalização terrestre.")
		return
	if mapa.get_node_or_null("Jormungandr_Oceano_25D") != null:
		_falhar("A Jormungandr será integrada somente depois da etapa marítima.")
		return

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
	for nome_sprite in ["Castelo_Ilustrado", "Portao_Ilustrado", "Torre_Ocidental_Ilustrada"]:
		var sprite := capital.get_node_or_null(nome_sprite) as Sprite3D
		if sprite == null or sprite.texture == null:
			_falhar("A arquitetura ilustrada da capital está ausente: " + nome_sprite)
			return
	var residencial_sprite := capital.get_node_or_null("Distrito_Residencial/Casa_Ilustrada_00") as Sprite3D
	if residencial_sprite == null or residencial_sprite.texture == null:
		_falhar("A primeira fachada residencial não está agrupada no distrito correto.")
		return

	var praca_portao := capital.get_node_or_null("Praca_Externa_Portao") as Node3D
	if praca_portao == null:
		_falhar("A entrada monumental de Aurélia precisa ter uma praça externa integrada à capital.")
		return
	for nome_detalhe in ["Bacia_Fonte_Aurelia", "Agua_Fonte_Aurelia", "Coluna_Fonte_Aurelia", "Orbe_Fonte_Aurelia"]:
		if praca_portao.get_node_or_null(nome_detalhe) == null:
			_falhar("A praça externa da capital está incompleta: " + nome_detalhe)
			return
	var luminarias := 0
	for detalhe in praca_portao.get_children():
		if detalhe.name.begins_with("Luminaria_Praca_"):
			luminarias += 1
	if luminarias != 4:
		_falhar("A praça externa precisa de quatro luminárias distribuídas ao redor da fonte.")
		return
	var lajes := 0
	var canteiros := 0
	for detalhe in praca_portao.get_children():
		if detalhe.name.begins_with("Laje_Pavimento_Praca_"):
			lajes += 1
		if detalhe.name.begins_with("Canteiro_Praca_"):
			canteiros += 1
			if detalhe.get_node_or_null("Arbusto_Canteiro") == null:
				_falhar("Cada canteiro da praça precisa receber vegetação real instanciada.")
				return
	if lajes != 12 or canteiros != 4:
		_falhar("A praça precisa de doze placas de pavimento e quatro canteiros vegetados.")
		return

	# A capital precisa ter setores identificáveis e comércio construído em 3D.
	var residencial := capital.get_node_or_null("Distrito_Residencial") as Node3D
	var comercial := capital.get_node_or_null("Distrito_Comercial") as Node3D
	var civico := capital.get_node_or_null("Distrito_Civico") as Node3D
	if residencial == null or comercial == null or civico == null:
		_falhar("Aurélia precisa separar os distritos residencial, comercial e cívico.")
		return
	var casas_residenciais := 0
	for filho in residencial.get_children():
		if filho is Sprite3D and filho.name.begins_with("Casa_Ilustrada_"):
			casas_residenciais += 1
	if casas_residenciais != 10:
		_falhar("As dez fachadas residenciais precisam pertencer ao distrito residencial.")
		return
	for distrito_nome in ["Distrito_Oficios", "Distrito_Cura", "Distrito_Aventureiros", "Distrito_Cultural"]:
		if capital.get_node_or_null(distrito_nome) == null:
			_falhar("Falta um distrito de serviços de Aurélia: " + distrito_nome)
			return
	var edificios_validados := 0
	var codigo_apresentacao_interior := FileAccess.get_file_as_string("res://scripts/apresentacao_interior_estabelecimento.gd")
	var codigo_transicao := FileAccess.get_file_as_string("res://scripts/mundo_principal.gd")
	for elo in ["obter_posicao_porta_mundo_2d", "solicitar_entrar_estabelecimento", "resultado_transicao_estabelecimento", "_abrir_apresentacao_interior", "_ao_interacao_servico_interior"]:
		if not codigo_transicao.contains(elo):
			_falhar("A porta 3D perdeu integração com o fluxo autoritativo de entrada e serviços: " + elo)
			return
	var codigo_apresentacao_25d := FileAccess.get_file_as_string("res://scripts/apresentacao_mundo_25d.gd")
	if not codigo_apresentacao_25d.contains("conectar_ator_jogador_2d") or not codigo_apresentacao_25d.contains("registrar_jogador_remoto_2d"):
		_falhar("A apresentação 2.5D não está conectando os atores da simulação autoritativa.")
		return
	var codigo_interior_fisico := FileAccess.get_file_as_string("res://scripts/interior_estabelecimento_aurelia.gd")
	for detalhe in ["Luz_Forja", "Braseiro_Forja", "Frascos_Curativos", "Frascos_Alquimicos", "Liquido_Caldeirao", "Luz_Lareira", "func _adicionar_luz_local", "func _adicionar_frascos"]:
		if not codigo_interior_fisico.contains(detalhe):
			_falhar("Os interiores perderam um detalhe visual ou recurso de iluminação: " + detalhe)
			return
	var nomes_npc_esperados := [
		"Bram • Ferreiro", "Maelis • Curandeira", "Darian • Armeiro", "Helga • Armeira",
		"Elyra • Alquimista", "Orven • Guilda", "Selen • Bibliotecária", "Mira • Estalajadeira"
	]
	for nome_npc in nomes_npc_esperados:
		if not codigo_apresentacao_interior.contains(nome_npc):
			_falhar("O interior compartilhado perdeu a identificação do NPC: " + nome_npc)
			return
	for registro in CATALOGO_ESTABELECIMENTOS.listar_estabelecimentos():
		var id_cena := str(registro.get("id", ""))
		var caminho_interior := str(registro.get("cena_interior", ""))
		var recurso_interior := load(caminho_interior) as PackedScene
		if recurso_interior == null:
			_falhar("A cena interna não pode ser carregada: " + caminho_interior)
			return
		var instancia_interior := recurso_interior.instantiate() as Node3D
		if instancia_interior == null or str(instancia_interior.get("estabelecimento_id")) != id_cena:
			_falhar("A cena interna não corresponde ao seu estabelecimento: " + id_cena)
			return
		instancia_interior.free()
		var id_estabelecimento := str(registro.get("id", ""))
		var edificio := capital.find_child(id_estabelecimento, true, false) as Node3D
		if edificio == null:
			_falhar("O estabelecimento não possui construção externa própria: " + id_estabelecimento)
			return
		for parte in ["Porta_Fechada", "Moldura_Porta", "Puxador_Porta", "Janela_Esquerda", "Janela_Direita", "Ponto_Entrada", "Identificacao_Estabelecimento"]:
			if edificio.get_node_or_null(parte) == null:
				_falhar("A fachada do estabelecimento está incompleta: " + id_estabelecimento + "/" + parte)
				return
		if str(edificio.get_meta("cena_interior", "")) != str(registro.get("cena_interior", "")):
			_falhar("A construção perdeu o vínculo com seu interior catalogado: " + id_estabelecimento)
			return
		var entrada_3d := edificio.get_node("Ponto_Entrada") as Marker3D
		var entrada_global := entrada_3d.global_position
		var entrada_catalogo_2d := CATALOGO_ESTABELECIMENTOS.obter_posicao_porta_mundo_2d(id_estabelecimento)
		# A capital possui escala 1.34 e está posicionada no referencial do mapa
		# (centro global 1200,1200). Comparar diretamente as coordenadas mundiais
		# evita o deslocamento incorreto usado pela antiga conversão local.
		var entrada_esperada_global := Vector3(
			(entrada_catalogo_2d.x - GEOMETRIA.CENTRO_MUNDO.x) * 0.038,
			capital.global_position.y,
			(entrada_catalogo_2d.y - GEOMETRIA.CENTRO_MUNDO.y) * 0.032
		)
		if Vector2(entrada_global.x, entrada_global.z).distance_to(Vector2(entrada_esperada_global.x, entrada_esperada_global.z)) > 0.025:
			_falhar("A porta visual 3D não coincide com a entrada lógica 2D: " + id_estabelecimento)
			return
		edificios_validados += 1
	if edificios_validados != 8:
		_falhar("Aurélia precisa materializar exatamente os oito estabelecimentos do catálogo.")
		return
	if comercial.get_node_or_null("aurelia_mercado_armas") == null or comercial.get_node_or_null("aurelia_mercado_armaduras") == null or comercial.get_node_or_null("aurelia_alquimia") == null:
		_falhar("Arsenal, armaduraria e alquimia devem ser prédios separados no distrito comercial.")
		return
	if civico.get_node_or_null("Marco_Civico_Aurelia") == null or civico.get_node_or_null("Emblema_Civico_Aurelia") == null:
		_falhar("O distrito cívico precisa de seu marco arquitetônico próprio.")
		return

	var cobertura_solo_count := 0
	for filho in mapa.get_children():
		if filho.name.begins_with("Cobertura_Solo_Floresta_"):
			cobertura_solo_count += 1
	if cobertura_solo_count < 18:
		_falhar("A Floresta Arcana precisa de cobertura de solo variada, além das árvores e arbustos.")
		return

	var arvore_count := 0
	var arvores_floresta_expandidas := 0
	var arvores_imperiais_expandidas := 0
	for filho in mapa.get_children():
		if filho.name.begins_with("Arvore_Floresta_") or filho.name.begins_with("Arvore_Imperio_"):
			arvore_count += 1
		if filho.name.begins_with("Arvore_Floresta_Expansao_"):
			arvores_floresta_expandidas += 1
		if filho.name.begins_with("Arvore_Imperio_Expansao_"):
			arvores_imperiais_expandidas += 1
	if arvore_count < 110:
		_falhar("O território inicial ainda não possui vegetação suficiente distribuída além dos marcos centrais.")
		return
	if arvores_floresta_expandidas < 35 or arvores_imperiais_expandidas < 35:
		_falhar("A expansão visual precisa preencher tanto os setores externos da floresta quanto os campos imperiais.")
		return

	# Nenhuma árvore imperial pode invadir a área de respiro do acampamento.
	for filho in mapa.get_children():
		if not filho.name.begins_with("Arvore_Imperio_"):
			continue
		var coordenada_mundo := Vector2(
			filho.position.x / 0.038 + 1200.0,
			filho.position.z / 0.032 + 1200.0
		)
		if coordenada_mundo.distance_to(Vector2(1190.0, 1520.0)) < 220.0:
			_falhar("A vegetação imperial está invadindo a clareira e o ponto de surgimento.")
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
