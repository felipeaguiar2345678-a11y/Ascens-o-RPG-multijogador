extends SceneTree
## Captura dedicada de Aurélia na escala real da câmera de cidade.
## Executada somente no CI; não altera cenas, estado persistente ou multiplayer.

const CIDADE_AURELIA = preload("res://scripts/cidade_aurelia_25d.gd")
const COORDENADAS = preload("res://scripts/ponte_coordenadas_25d.gd")
const POSICAO_CIDADE: Vector2 = CIDADE_AURELIA.CENTRO_MUNDO_2D
const DIRETORIO := "artifacts"

func _initialize() -> void:
	call_deferred("_capturar")

func _capturar() -> void:
	root.size = Vector2i(1280, 720)
	var packed := load("res://scenes/prototipo_clareira_25d.tscn") as PackedScene
	if packed == null:
		push_error("Não foi possível carregar o piloto 2.5D para a captura de Aurélia.")
		quit(1)
		return
	var piloto := packed.instantiate() as Node3D
	if piloto == null:
		push_error("O piloto 2.5D não instanciou.")
		quit(1)
		return
	root.add_child(piloto)

	var ator := Node2D.new()
	ator.name = "AtorAutoritativoCapturaAurelia"
	ator.global_position = POSICAO_CIDADE
	root.add_child(ator)
	for _i in range(8):
		await process_frame

	if not piloto.conectar_ator_jogador_2d(ator):
		push_error("Não foi possível vincular o ator de captura ao piloto.")
		quit(1)
		return
	if not piloto.ativar_mapa_regional_25d(true):
		push_error("O mapa regional não foi ativado para a captura de Aurélia.")
		quit(1)
		return
	for _i in range(24):
		await process_frame

	var camera := piloto.get_node_or_null("Camera3D") as Camera3D
	var gerenciador := piloto.get("_gerenciador_regioes_25d") as Node3D
	if camera == null or not camera.current or gerenciador == null:
		push_error("Câmera ou gerenciador regional ausente na captura de Aurélia.")
		quit(1)
		return
	var centro_local := COORDENADAS.mundo_2d_para_local_3d(POSICAO_CIDADE, gerenciador.get("origem_mundo_2d"), float(gerenciador.get("pixels_por_unidade")))
	var tamanho_regiao := float(gerenciador.get("tamanho_regiao_3d"))
	var chave_cidade: Vector2i = gerenciador.call("_chave_regiao_local", Vector2(centro_local.x, centro_local.z))
	var caminho_cidade := "Regiao_%d_%d/Capital_Aurelia" % [chave_cidade.x, chave_cidade.y]
	var cidade := gerenciador.get_node_or_null(caminho_cidade) as Node3D
	var estabelecimentos := cidade.get_node_or_null("Estabelecimentos") if cidade != null else null
	if cidade == null or estabelecimentos == null or estabelecimentos.get_child_count() != 8:
		push_error("A captura precisa conter Aurélia e seus oito estabelecimentos.")
		quit(1)
		return
	var portao := cidade.get_node_or_null("Portao_Principal")
	var praca := cidade.get_node_or_null("Praca_Central")
	var fonte := cidade.get_node_or_null("Fonte_Praca_Central")
	if portao == null or praca == null or fonte == null:
		push_error("Portão, praça ou fonte não estão presentes na cidade renderizada.")
		quit(1)
		return
	var muralhas := cidade.get_node_or_null("Muralhas")
	var torres := cidade.get_node_or_null("Torres")
	var portoes_secundarios := cidade.get_node_or_null("Portoes_Secundarios")
	var ruas := cidade.get_node_or_null("Ruas")
	var casas := cidade.get_node_or_null("Casas_Residenciais")
	if muralhas == null or muralhas.get_child_count() < 48:
		push_error("A muralha externa de Aurélia não circunda os bairros.")
		quit(1)
		return
	if torres == null or torres.get_child_count() < 16:
		push_error("As oito torres de muralha não foram construídas.")
		quit(1)
		return
	if portoes_secundarios == null or portoes_secundarios.get_child_count() != 3:
		push_error("Aurélia precisa ter quatro portões cardeais.")
		quit(1)
		return
	if ruas == null or ruas.get_child_count() != 4:
		push_error("As quatro avenidas cardeais da cidade não foram construídas.")
		quit(1)
		return
	if casas == null or casas.get_child_count() != 8:
		push_error("Os oito edifícios residenciais do bairro não foram construídos.")
		quit(1)
		return
	if cidade.get_node_or_null("Castelo_Central") == null or cidade.get_node_or_null("Barracas_Mercado") == null:
		push_error("O castelo central ou o mercado da praça está ausente.")
		quit(1)
		return

	# A captura precisa preservar o enquadramento solicitado. O _process do piloto
	# atualiza a câmera continuamente; pausamos somente a atualização visual do
	# piloto durante estes quadros de auditoria, sem tocar no ator ou no mundo.
	piloto.call("_atualizar_camera_25d", 10.0)
	var posicao_ator: Vector2 = piloto.call("obter_posicao_mundo_2d_do_avatar")
	if posicao_ator.distance_to(POSICAO_CIDADE) > 1.0:
		push_error("O ator visual não está no centro de Aurélia: %s." % posicao_ator)
		quit(1)
		return
	if not is_equal_approx(camera.size, 25.0):
		push_error("A câmera não entrou no enquadramento de cidade esperado: %.2f." % camera.size)
		quit(1)
		return
	piloto.set_process(false)
	for _i in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	if not is_equal_approx(camera.size, 25.0):
		push_error("O enquadramento da câmera mudou durante a captura principal.")
		quit(1)
		return
	if not _salvar("ascensao-aurelia-camera-cidade-25d.png"):
		quit(1)
		return

	# Segundo quadro: aproximação real de auditoria. O processamento do piloto
	# continua pausado para impedir que a câmera de exploração sobrescreva o zoom.
	camera.size = 14.0
	for _i in range(3):
		await process_frame
	await RenderingServer.frame_post_draw
	if not is_equal_approx(camera.size, 14.0):
		push_error("O zoom de detalhe foi sobrescrito durante a captura.")
		quit(1)
		return
	if not _salvar("ascensao-aurelia-detalhe-fachadas-25d.png"):
		quit(1)
		return

	print("OK: Aurélia capturada em câmera de cidade (25) e detalhe (14), com oito estabelecimentos, oito casas, quatro portões, muralhas, avenidas, castelo, mercado, praça e fonte. Ator=%s." % posicao_ator)
	quit(0)

func _salvar(nome: String) -> bool:
	var imagem := root.get_texture().get_image()
	if imagem.is_empty():
		push_error("A captura de Aurélia ficou vazia: " + nome)
		return false
	var diferentes := 0
	var amostrados := 0
	var fundo := imagem.get_pixel(0, 0)
	for y in range(0, imagem.get_height(), 12):
		for x in range(0, imagem.get_width(), 12):
			var pixel := imagem.get_pixel(x, y)
			if maxf(absf(pixel.r - fundo.r), maxf(absf(pixel.g - fundo.g), absf(pixel.b - fundo.b))) > 0.08:
				diferentes += 1
			amostrados += 1
	if amostrados == 0 or float(diferentes) / float(amostrados) < 0.025:
		push_error("A captura de Aurélia não contém geometria visível suficiente: " + nome)
		return false
	var workspace := OS.get_environment("GITHUB_WORKSPACE")
	if workspace.is_empty():
		workspace = ProjectSettings.globalize_path("res://..")
	var diretorio := workspace.path_join(DIRETORIO)
	var erro_dir := DirAccess.make_dir_recursive_absolute(diretorio)
	if erro_dir != OK and erro_dir != ERR_ALREADY_EXISTS:
		push_error("Não foi possível criar a pasta de artefatos.")
		return false
	var destino := diretorio.path_join(nome)
	var erro := imagem.save_png(destino)
	if erro != OK:
		push_error("Falha ao salvar captura %s: %s" % [destino, erro])
		return false
	print("CAPTURA_AURELIA=%s pixels=%d/%d" % [destino, diferentes, amostrados])
	return true
