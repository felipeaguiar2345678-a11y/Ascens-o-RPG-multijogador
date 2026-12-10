extends SceneTree

const AMBIENTES = preload("res://scripts/sistema_ambientes_mundo.gd")
const CIDADE_AURELIA = preload("res://scripts/cidade_aurelia_25d.gd")
const COORDENADAS = preload("res://scripts/ponte_coordenadas_25d.gd")

func _initialize() -> void:
	call_deferred("_capturar")


func _capturar() -> void:
	var packed := load("res://scenes/prototipo_clareira_25d.tscn") as PackedScene
	if packed == null:
		push_error("Não foi possível carregar a apresentação 2.5D.")
		quit(1)
		return
	var piloto := packed.instantiate() as Node3D
	if piloto == null:
		push_error("A cena 2.5D não instanciou um Node3D.")
		quit(1)
		return
	root.add_child(piloto)
	var ator := Node2D.new()
	ator.name = "AtorAutoritativoCaptura"
	root.add_child(ator)
	for _i in range(4):
		await process_frame

	var vistas := [
		{"nome": "ascensao-regional-clareira-25d.png", "posicao": Vector2(1190.0, 1520.0), "ecossistema": "", "habitat": ""},
		{"nome": "ascensao-regional-floresta-25d.png", "posicao": Vector2(900.0, 1320.0), "ecossistema": "floresta_arcana", "habitat": ""},
		{"nome": "ascensao-regional-lago-25d.png", "posicao": Vector2(1530.0, 820.0), "ecossistema": "", "habitat": "agua_doce"},
		{"nome": "ascensao-regional-rio-25d.png", "posicao": Vector2(1510.0, 1090.0), "ecossistema": "", "habitat": "rio"},
		{"nome": "ascensao-regional-pantano-25d.png", "posicao": Vector2(1815.0, 1450.0), "ecossistema": "", "habitat": "agua_pantanosa"},
		{"nome": "ascensao-regional-aurelia-25d.png", "posicao": Vector2(1260.0, 1010.0), "ecossistema": "imperio", "habitat": ""},
		{"nome": "ascensao-regional-deserto-25d.png", "posicao": Vector2(600.0, 1700.0), "ecossistema": "deserto_ancestral", "habitat": ""},
		{"nome": "ascensao-regional-montanhas-25d.png", "posicao": Vector2(1630.0, 542.0), "ecossistema": "montanhas_gelidas", "habitat": ""}
	]
	var chaves_anteriores: Array[String] = []
	for vista in vistas:
		ator.global_position = vista["posicao"]
		if not piloto.conectar_ator_jogador_2d(ator):
			push_error("Não foi possível conectar o ator 2D autoritativo à apresentação.")
			quit(1)
			return
		if not piloto.ativar_mapa_regional_25d(true):
			push_error("O gerenciador regional 2.5D não pôde ser ativado.")
			quit(1)
			return
		for _i in range(12):
			await process_frame

		# A referência mantida pelo próprio piloto é a fonte de verdade:
		# a árvore pode renomear ou reorganizar nós visuais sem quebrar o teste.
		var gerenciador := piloto.get("_gerenciador_regioes_25d") as Node3D
		if not is_instance_valid(gerenciador):
			gerenciador = piloto.find_child("GerenciadorRegioesTerreno25D", true, false) as Node3D
		if not is_instance_valid(gerenciador):
			var filhos: Array[String] = []
			for filho in piloto.get_children():
				filhos.append("%s:%s" % [filho.name, filho.get_class()])
			push_error("O gerenciador regional não foi anexado ao piloto. Filhos atuais: %s" % ", ".join(filhos))
			quit(1)
			return
		var quantidade: int = gerenciador.call("obter_quantidade_regioes_carregadas")
		if quantidade != 9:
			push_error("Esperadas nove regiões ao redor do jogador; carregadas=%d." % quantidade)
			quit(1)
			return

		var chaves_atuais: Array[String] = []
		var vegetacao_total := 0
		var vegetacao_floresta := 0
		var cobertura_verde_total := 0
		var pedras_total := 0
		for chave in gerenciador.get("_regioes_carregadas").keys():
			var regiao := gerenciador.get("_regioes_carregadas")[chave] as Node3D
			chaves_atuais.append(str(chave))
			if not is_instance_valid(regiao):
				continue
			for filho in regiao.get_children():
				if not filho.is_in_group("vegetacao_25d"):
					continue
				vegetacao_total += 1
				# Classifica cada modelo pela coordenada real em que foi instanciado,
				# não pelo centro da região (que pode cruzar uma fronteira de bioma).
				var mundo_detalhe: Vector2 = gerenciador.call("_posicao_mundo", chave, filho.position.x, filho.position.z)
				var contexto_detalhe: Dictionary = AMBIENTES.obter_contexto(mundo_detalhe)
				if str(contexto_detalhe.get("ecossistemaId", "")) == "floresta_arcana":
					vegetacao_floresta += 1
				# Métricas específicas consideram apenas objetos dentro do ecossistema
				# que está sendo fotografado; a janela 3x3 também contém biomas vizinhos.
				if str(contexto_detalhe.get("ecossistemaId", "")) == str(vista.get("ecossistema", "")):
					if filho.is_in_group("cobertura_verde_25d"):
						cobertura_verde_total += 1
					if filho.is_in_group("pedra_25d"):
						pedras_total += 1
		chaves_atuais.sort()
		if not chaves_anteriores.is_empty() and chaves_atuais == chaves_anteriores:
			push_error("A travessia não substituiu o conjunto de regiões carregadas.")
			quit(1)
			return
		chaves_anteriores = chaves_atuais

		var contexto_vista: Dictionary = AMBIENTES.obter_contexto(vista["posicao"])
		var ecossistema_esperado := str(vista["ecossistema"])
		if ecossistema_esperado == "imperio":
			var centro_local := COORDENADAS.mundo_2d_para_local_3d(CIDADE_AURELIA.CENTRO_MUNDO_2D, gerenciador.get("origem_mundo_2d"), gerenciador.get("pixels_por_unidade"))
			var tamanho_regiao := float(gerenciador.get("tamanho_regiao_3d"))
			var chave_cidade := Vector2i(floori(centro_local.x / tamanho_regiao), floori(centro_local.z / tamanho_regiao))
			var caminho_cidade := "Regiao_%d_%d/Capital_Aurelia" % [chave_cidade.x, chave_cidade.y]
			var cidade := gerenciador.get_node_or_null(caminho_cidade) as Node3D
			if not is_instance_valid(cidade):
				push_error("A captura de Aurélia não encontrou a cidade 3D dentro do gerenciador regional.")
				quit(1)
				return
			var estabelecimentos := cidade.get_node_or_null("Estabelecimentos")
			if not is_instance_valid(estabelecimentos) or estabelecimentos.get_child_count() != 8:
				push_error("A captura de Aurélia não encontrou os oito estabelecimentos 3D.")
				quit(1)
				return

		if not ecossistema_esperado.is_empty() and str(contexto_vista.get("ecossistemaId", "")) != ecossistema_esperado:
			push_error("A coordenada de captura deveria pertencer a %s, mas recebeu %s." % [ecossistema_esperado, contexto_vista])
			quit(1)
			return
		if ecossistema_esperado == "floresta_arcana" and vegetacao_floresta <= 0:
			push_error("Nenhum modelo de vegetação foi instanciado nas regiões florestais carregadas.")
			quit(1)
			return
		if ecossistema_esperado == "deserto_ancestral" and cobertura_verde_total > 0:
			push_error("O deserto recebeu %d modelos de cobertura verde genérica." % cobertura_verde_total)
			quit(1)
			return
		if ecossistema_esperado == "montanhas_gelidas" and cobertura_verde_total > 0:
			push_error("As montanhas geladas receberam %d modelos de cobertura verde genérica." % cobertura_verde_total)
			quit(1)
			return
		if ecossistema_esperado in ["deserto_ancestral", "montanhas_gelidas"] and pedras_total <= 0:
			push_error("O bioma %s não recebeu modelos de rocha específicos." % ecossistema_esperado)
			quit(1)
			return
		var habitat_esperado := str(vista["habitat"])
		if not habitat_esperado.is_empty():
			if str(contexto_vista.get("habitat", "")) != habitat_esperado:
				push_error("A coordenada de captura deveria ser %s, mas recebeu %s." % [habitat_esperado, contexto_vista])
				quit(1)
				return
			var malhas_agua := 0
			for chave_agua in gerenciador.get("_regioes_carregadas").keys():
				var regiao_agua := gerenciador.get("_regioes_carregadas")[chave_agua] as Node3D
				if is_instance_valid(regiao_agua) and regiao_agua.has_node("AguaRegional"):
					malhas_agua += 1
			if malhas_agua <= 0:
				push_error("Nenhuma malha de água foi criada na vizinhança de %s." % habitat_esperado)
				quit(1)
				return

		await RenderingServer.frame_post_draw
		var imagem := root.get_texture().get_image()
		if imagem.is_empty():
			push_error("A captura regional ficou vazia: " + str(vista["nome"]))
			quit(1)
			return
		var workspace := OS.get_environment("GITHUB_WORKSPACE")
		if workspace.is_empty():
			workspace = "artifacts"
		DirAccess.make_dir_recursive_absolute(workspace.path_join("artifacts"))
		var destino := workspace.path_join("artifacts").path_join(str(vista["nome"]))
		var erro := imagem.save_png(destino)
		if erro != OK:
			push_error("Falha ao salvar captura regional %s: %s" % [destino, erro])
			quit(1)
			return
		print("CAPTURA_REGIONAL=%s regioes=%d vegetacao=%d vegetacao_floresta=%d cobertura_verde=%d pedras=%d" % [destino, quantidade, vegetacao_total, vegetacao_floresta, cobertura_verde_total, pedras_total])

	print("OK: mapa regional 2.5D carregou nove regiões e atualizou a vizinhança durante a travessia.")
	quit(0)
