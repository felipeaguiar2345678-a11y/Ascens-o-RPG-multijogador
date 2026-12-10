extends SceneTree
## Smoke test de runtime: não basta instanciar a cena; o mundo precisa entrar na árvore,
## carregar o mapa Tiled, criar o jogador/avatar e ativar a câmera sem sessão online.

const CENA_MUNDO := "res://scenes/mundo_principal.tscn"
const SistemaLojaAurelia = preload("res://scripts/sistema_loja_aurelia.gd")
const SistemaGuardaAurelia = preload("res://scripts/sistema_guarda_aurelia.gd")
const SistemaColetaRecursos = preload("res://scripts/sistema_coleta_recursos.gd")
const Coordenadas25D = preload("res://scripts/ponte_coordenadas_25d.gd")

func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	# A tela de autenticação precisa montar seus campos e botões ao entrar na árvore.
	var login_packed := load("res://scenes/conexao_multiplayer.tscn") as PackedScene
	if login_packed == null:
		_falhar("A tela inicial de autenticação não pôde ser carregada.")
		return
	var login := login_packed.instantiate() as Control
	root.add_child(login)
	await process_frame
	if not login.is_visible_in_tree():
		_falhar("A tela de autenticação não ficou visível.")
		login.free()
		return
	if not (login.get("campo_email") is LineEdit) or not (login.get("campo_senha") is LineEdit):
		_falhar("Os campos de login não foram criados.")
		login.free()
		return
	if not (login.get("botao_entrar") is Button) or not (login.get("botao_criar") is Button):
		_falhar("Os botões de entrar e criar conta não foram criados.")
		login.free()
		return
	login.free()
	await process_frame

	# A tela de personagem também é iniciada de verdade, não somente instanciada.
	var criacao_packed := load("res://scenes/criacao_personagem.tscn") as PackedScene
	if criacao_packed == null:
		_falhar("A tela de criação de personagem não pôde ser carregada.")
		return
	var criacao := criacao_packed.instantiate() as Control
	root.add_child(criacao)
	await process_frame
	if not criacao.is_visible_in_tree():
		_falhar("A tela de criação de personagem não ficou visível.")
		criacao.free()
		return
	if not (criacao.get("campo_nome") is LineEdit) or not (criacao.get("botao_criar") is Button):
		_falhar("Os controles principais da criação de personagem não foram criados.")
		criacao.free()
		return
	criacao.free()
	await process_frame

	var packed := load(CENA_MUNDO) as PackedScene
	if packed == null:
		_falhar("A cena do mundo principal não pôde ser carregada.")
		return

	var mundo := packed.instantiate() as Node2D
	if mundo == null:
		_falhar("A cena principal não possui uma raiz Node2D.")
		return

	root.add_child(mundo)
	# Permite que _ready das cenas-filhas e os imports do Tiled terminem.
	await process_frame
	await process_frame
	await process_frame

	# A entrada no mundo externo precisa mostrar o 2.5D regional como imagem
	# principal, não apenas instanciar o componente ou validar o piloto isolado.
	var apresentacao_25d := mundo.get_node_or_null("ApresentacaoMundo25D") as CanvasLayer
	if apresentacao_25d == null or not apresentacao_25d.visible or apresentacao_25d.layer <= 0:
		_falhar("O mundo externo não iniciou com a apresentação 2.5D visível acima do canvas antigo.")
		mundo.free()
		return
	var container_visual_25d := apresentacao_25d.get_node_or_null("ContainerVisual25D") as SubViewportContainer
	if container_visual_25d == null or container_visual_25d.mouse_filter != Control.MOUSE_FILTER_IGNORE or container_visual_25d.size.x < 640.0 or container_visual_25d.size.y < 360.0:
		_falhar("A composição 2.5D não ocupa a tela ou está interceptando os controles.")
		mundo.free()
		return
	var viewport_mundo_25d := apresentacao_25d.get("viewport_mundo") as SubViewport
	var piloto_25d := apresentacao_25d.get("piloto") as Node3D
	var escala_renderizacao_25d := clampf(float(apresentacao_25d.get("escala_renderizacao")), 1.0, 2.0)
	var resolucao_logica_25d := get_root().get_visible_rect().size
	var resolucao_esperada_25d := Vector2i(
		ceili(resolucao_logica_25d.x * escala_renderizacao_25d),
		ceili(resolucao_logica_25d.y * escala_renderizacao_25d)
	)
	if viewport_mundo_25d == null or viewport_mundo_25d.size.x < resolucao_esperada_25d.x or viewport_mundo_25d.size.y < resolucao_esperada_25d.y:
		_falhar("O mundo 2.5D está sendo ampliado de uma textura abaixo da resolução configurada.")
		mundo.free()
		return
	if container_visual_25d.scale.distance_to(Vector2.ONE / escala_renderizacao_25d) > 0.01:
		_falhar("A composição 2.5D não está compensando a escala da renderização de alta resolução.")
		mundo.free()
		return
	if viewport_mundo_25d == null or viewport_mundo_25d.render_target_update_mode != SubViewport.UPDATE_ALWAYS or viewport_mundo_25d.get_camera_3d() == null or piloto_25d == null:
		_falhar("A camada 2.5D está visível, mas não possui câmera e renderização 3D ativas.")
		mundo.free()
		return
	var gerenciador_25d := piloto_25d.get("_gerenciador_regioes_25d") as Node3D
	if not is_instance_valid(gerenciador_25d):
		_falhar("O terreno regional 2.5D não assumiu a paisagem da cena principal.")
		mundo.free()
		return
	var jogador_25d := mundo.get_node_or_null("Jogador") as CharacterBody2D
	if jogador_25d == null:
		_falhar("O ator 2D autoritativo não está disponível para a ponte visual 2.5D.")
		mundo.free()
		return
	var deslocamento_grade_25d: Vector2 = gerenciador_25d.get("deslocamento_grade_regional_3d")
	if deslocamento_grade_25d.distance_to(Vector2(12.0, 0.0)) > 0.001:
		_falhar("A fase da grade regional não está alinhada à coordenada local real do spawn.")
		mundo.free()
		return
	var origem_mundo_25d: Vector2 = gerenciador_25d.get("origem_mundo_2d")
	var pixels_por_unidade_25d := float(gerenciador_25d.get("pixels_por_unidade"))
	var local_jogador_25d: Vector3 = Coordenadas25D.mundo_2d_para_local_3d(
		jogador_25d.global_position,
		origem_mundo_25d,
		pixels_por_unidade_25d
	)
	var chave_jogador_25d: Vector2i = gerenciador_25d.call(
		"_chave_regiao_local", Vector2(local_jogador_25d.x, local_jogador_25d.z)
	)
	var origem_regiao_jogador_25d: Vector2 = gerenciador_25d.call("_origem_local_regiao", chave_jogador_25d)
	var centro_regiao_jogador_25d := Vector2(local_jogador_25d.x, local_jogador_25d.z) - origem_regiao_jogador_25d
	if centro_regiao_jogador_25d.distance_to(Vector2(12.0, 12.0)) > 0.05:
		_falhar("O jogador não está centralizado na região 2.5D; a câmera pode enxergar fora da janela carregada.")
		mundo.free()
		return
	var quantidade_regioes_25d := int(gerenciador_25d.call("obter_quantidade_regioes_carregadas"))
	if quantidade_regioes_25d < 9:
		_falhar("O streaming regional 2.5D não carregou a janela 3x3 ao redor do jogador.")
		mundo.free()
		return
	var fogueira_25d := gerenciador_25d.find_child("Fogueira_Clareira_Inicial", true, false) as Node3D
	if fogueira_25d == null or fogueira_25d.get_node_or_null("Luz_Fogueira") == null:
		_falhar("A fogueira de descanso não possui representação 3D visível na Clareira Inicial.")
		mundo.free()
		return
	var posicao_visual_25d: Vector2 = apresentacao_25d.call("obter_posicao_visual_jogador")
	if posicao_visual_25d.distance_to(jogador_25d.global_position) > 0.001:
		_falhar("O avatar 2.5D não está na mesma coordenada do jogador autoritativo.")
		mundo.free()
		return

	if not mundo.is_inside_tree() or not mundo.is_visible_in_tree():
		_falhar("O mundo principal não ficou visível dentro da árvore de cenas.")
		mundo.free()
		return

	var jogador := mundo.get_node_or_null("Jogador") as CharacterBody2D
	if jogador == null:
		_falhar("O jogador não foi criado ao entrar no mundo.")
		mundo.free()
		return
	var rede_multiplayer := root.get_node_or_null("RedeMultiplayer")
	var perfil_personagem: Dictionary = rede_multiplayer.get("perfil_personagem_atual") if is_instance_valid(rede_multiplayer) else {}
	if perfil_personagem.is_empty() and jogador.global_position.distance_to(Vector2(1190.0, 1520.0)) > 0.01:
		_falhar("O nascimento padrão não respeita a coordenada canônica da Clareira Inicial.")
		mundo.free()
		return

	var avatar := jogador.get_node_or_null("AvatarPersonagem")
	if avatar == null or not avatar is Node2D:
		_falhar("O avatar do jogador não foi criado ao iniciar a partida.")
		mundo.free()
		return

	var camera := jogador.get_node_or_null("Camera2D") as Camera2D
	if camera == null or not camera.is_current():
		_falhar("A câmera do jogador não foi ativada; isso pode produzir uma tela vazia.")
		mundo.free()
		return

	var mapa := mundo.get_node_or_null("VegetacaoMapaTiled") as Node2D
	if mapa == null:
		_falhar("A camada visual Tiled da Clareira Inicial não foi adicionada ao mundo.")
		mundo.free()
		return
	if not bool(mapa.get("esta_carregado")):
		_falhar("O mapa Tiled não confirmou o carregamento: " + str(mapa.get("erro_carregamento")))
		mundo.free()
		return
	if int(mapa.get("quantidade_objetos")) < 50:
		_falhar("O mapa entrou na cena, mas carregou poucos objetos de ambiente.")
		mundo.free()
		return
	if int(mapa.get("quantidade_celulas_terreno")) < 180:
		_falhar("A camada de terreno não foi carregada como TileMapLayer.")
		mundo.free()
		return
	var terreno := mapa.get_node_or_null("Detalhes_do_terreno") as TileMapLayer
	if terreno == null or terreno.get_used_cells().size() < 180:
		_falhar("O TileMapLayer do terreno está vazio ou ausente.")
		mundo.free()
		return

	var inventario := mundo.get_node_or_null("InterfaceInventarioEquipamentos")
	if inventario == null:
		_falhar("A interface de inventário/equipamentos não foi integrada à partida.")
		mundo.free()
		return
	var botao_mochila := inventario.get("botao_abrir") as Button
	if botao_mochila == null:
		_falhar("O botão de acesso à mochila não foi criado.")
		mundo.free()
		return
	if botao_mochila.anchor_top != 0.0 or botao_mochila.offset_top < 160.0 or botao_mochila.custom_minimum_size.distance_to(Vector2(32.0, 32.0)) > 0.01 or botao_mochila.text != "▤":
		_falhar("O atalho da mochila voltou a ocupar o centro ou a cobrir a área de exploração.")
		mundo.free()
		return
	var painel_coleta := mundo.get("painel_coleta_recursos") as PanelContainer
	var botao_coletar := mundo.get("botao_coletar_recurso") as Button
	var texto_coleta := mundo.get("texto_coleta_recursos") as Label
	if painel_coleta == null or botao_coletar == null or texto_coleta == null:
		_falhar("A interface compacta de coleta não foi integrada ao mundo.")
		mundo.free()
		return
	var nos_coleta: Array = SistemaColetaRecursos.listar_nos()
	if nos_coleta.is_empty():
		_falhar("O mundo jogável não possui recursos visuais disponíveis para coleta.")
		mundo.free()
		return
	var posicao_original_coleta := jogador.global_position
	var primeiro_recurso: Dictionary = nos_coleta[0]
	jogador.global_position = Vector2(float(primeiro_recurso["x"]), float(primeiro_recurso["y"]))
	mundo.call("_atualizar_interface_coleta_recursos")
	if not painel_coleta.visible or botao_coletar.disabled or not texto_coleta.text.contains(str(primeiro_recurso["nome"])):
		_falhar("A aproximação de um recurso não abriu o aviso contextual de coleta.")
		mundo.free()
		return
	jogador.global_position = posicao_original_coleta
	mundo.call("_atualizar_interface_coleta_recursos")

	var painel_contratos := mundo.get("painel_contratos_guilda") as PanelContainer
	var botao_contratos := mundo.get("botao_contratos_guilda") as Button
	var lista_contratos := mundo.get("lista_contratos_guilda") as VBoxContainer
	if painel_contratos == null or botao_contratos == null or lista_contratos == null:
		_falhar("A interface de contratos opcionais de Orven não foi integrada ao mundo.")
		mundo.free()
		return
	if mundo.get("painel_viajante_clareira") != null or mundo.get("botao_missoes_viajante") != null or mundo.get("lista_missoes_viajante") != null:
		_falhar("A interface removida de Iren ainda está presente no mundo.")
		mundo.free()
		return

	var mercador := mundo.get_node_or_null("MercadorAurelia") as Node2D
	if mercador == null or mercador.get_node_or_null("AvatarMercador") == null or mercador.visible:
		_falhar("O antigo ponto de comércio externo deve permanecer oculto; o atendimento agora ocorre dentro do mercado.")
		mundo.free()
		return
	var painel_loja := mundo.get_node_or_null("InterfaceLojaAurelia/PainelMercador") as PanelContainer
	if painel_loja == null or painel_loja.visible:
		_falhar("O painel de comércio deve existir e permanecer oculto longe do mercador.")
		mundo.free()
		return
	if painel_loja.anchor_left != 0.0 or painel_loja.anchor_top != 0.0 or painel_loja.offset_right > 220.0 or painel_loja.offset_bottom > 230.0:
		_falhar("O painel da loja não está compacto no canto e pode cobrir o centro explorável.")
		mundo.free()
		return
	var linhas_loja := painel_loja.get_child(0) as VBoxContainer
	if linhas_loja == null:
		_falhar("O painel de Aurélia não criou a lista de produtos.")
		mundo.free()
		return
	var alternar_modo := linhas_loja.get_node_or_null("AlternarModoLoja") as Button
	var lista_itens_loja := linhas_loja.get_node_or_null("RolagemItensLoja/ListaItensLoja") as VBoxContainer
	if alternar_modo == null or lista_itens_loja == null:
		_falhar("O mercado não criou o seletor de compra/venda e sua lista de itens.")
		mundo.free()
		return
	var posicao_original := jogador.global_position
	jogador.global_position = mercador.global_position
	await process_frame
	if painel_loja.visible:
		_falhar("O painel de comércio abriu na rua, fora do estabelecimento.")
		mundo.free()
		return
	mundo.set("estabelecimento_atual_id", "aurelia_mercado_armas")
	jogador.global_position = Vector2(120.0, 78.0)
	mundo.call("_ao_interacao_servico_interior", "aurelia_mercado_armas")
	await process_frame
	if not painel_loja.visible:
		_falhar("O painel da loja não abriu após interagir com o armeiro dentro do mercado.")
		mundo.free()
		return

	var quantidade_botoes_compra := 0
	for linha in lista_itens_loja.get_children():
		if linha is HBoxContainer:
			for controle in linha.get_children():
				if controle is Button:
					quantidade_botoes_compra += 1
	var quantidade_armas_catalogo := 0
	for produto_catalogo in SistemaLojaAurelia.listar_produtos():
		if str(produto_catalogo.get("categoria", "")) == "arma":
			quantidade_armas_catalogo += 1
	if quantidade_botoes_compra != quantidade_armas_catalogo:
		_falhar("O mercado de armas não exibiu todos os produtos de sua categoria.")
		mundo.free()
		return

	var rede_multiplayer := root.get_node_or_null("RedeMultiplayer")
	if rede_multiplayer == null:
		_falhar("O singleton de multiplayer não está disponível para o teste da loja.")
		mundo.free()
		return
	var perfil_original_loja: Dictionary = rede_multiplayer.get("perfil_personagem_atual").duplicate(true)
	rede_multiplayer.set("perfil_personagem_atual", {
		"inventario":[
			{"itemId":"madeira_arcana","nome":"Madeira Arcana","categoria":"material","raridade":"incomum","quantidade":4},
			{"itemId":"erva_lunar","nome":"Erva Lunar","categoria":"material","raridade":"incomum","quantidade":2}
		]
	})
	mundo.call("_alternar_modo_loja_aurelia")
	if not modo_venda_aberto(alternar_modo):
		_falhar("O mercador não alternou para o modo de venda.")
		mundo.free()
		return
	var quantidade_botoes_venda := 0
	var encontrou_madeira := false
	for linha in lista_itens_loja.get_children():
		if linha is HBoxContainer:
			for controle in linha.get_children():
				if controle is Button:
					quantidade_botoes_venda += 1
			for controle in linha.get_children():
				if controle is Label and str(controle.text).contains("Madeira Arcana ×4 • 2 b/un"):
					encontrou_madeira = true
	if quantidade_botoes_venda != 2 or not encontrou_madeira:
		_falhar("O modo de venda não listou os materiais existentes com quantidade e preço corretos.")
		mundo.free()
		return
	rede_multiplayer.set("perfil_personagem_atual", perfil_original_loja)
	mundo.call("_alternar_modo_loja_aurelia")
	var quantidade_botoes_restaurados := 0
	for linha_compra in lista_itens_loja.get_children():
		if linha_compra is HBoxContainer:
			for controle_compra in linha_compra.get_children():
				if controle_compra is Button:
					quantidade_botoes_restaurados += 1
	if alternar_modo.text != "Vender materiais" or quantidade_botoes_restaurados != quantidade_armas_catalogo:
		_falhar("O mercador não restaurou corretamente o catálogo de compra.")
		mundo.free()
		return

	mundo.set("estabelecimento_atual_id", "")
	jogador.global_position = posicao_original
	await process_frame
	if painel_loja.visible:
		_falhar("O painel da loja permaneceu aberto depois que o jogador se afastou.")
		mundo.free()
		return

	var guarda := mundo.get_node_or_null("GuardaAurelia") as Node2D
	if guarda == null or guarda.get_node_or_null("AvatarGuarda") == null:
		_falhar("O guarda do portão sul de Aurélia não foi criado com seu avatar.")
		mundo.free()
		return
	if guarda.global_position.distance_to(SistemaGuardaAurelia.POSICAO_GUARDA) > 0.1:
		_falhar("O guarda visual não está alinhado à posição de colisão autoritativa.")
		mundo.free()
		return
	var painel_guarda := mundo.get("painel_guarda_aurelia") as PanelContainer
	var texto_guarda := mundo.get("texto_guarda_aurelia") as Label
	var botao_guarda := mundo.get("botao_guarda_aurelia") as Button
	if painel_guarda == null or painel_guarda.visible or texto_guarda == null or botao_guarda == null:
		_falhar("A interface do guarda deve existir e ficar oculta quando o jogador está longe.")
		mundo.free()
		return
	jogador.global_position = guarda.global_position
	await process_frame
	if not painel_guarda.visible:
		_falhar("A conversa do guarda não apareceu dentro do alcance.")
		mundo.free()
		return
	mundo.call("_conversar_com_guarda_aurelia")
	if not texto_guarda.text.contains("Bem-vindo a Aurélia"):
		_falhar("O guarda não apresentou sua primeira fala de boas-vindas.")
		mundo.free()
		return
	mundo.call("_conversar_com_guarda_aurelia")
	if not texto_guarda.text.contains("mercado"):
		_falhar("O guarda não orientou o jogador até o comércio da cidade.")
		mundo.free()
		return
	mundo.call("_conversar_com_guarda_aurelia")
	if not texto_guarda.text.contains("opcionais"):
		_falhar("O diálogo do guarda não informou que as missões são opcionais.")
		mundo.free()
		return
	jogador.global_position = posicao_original
	await process_frame
	if painel_guarda.visible:
		_falhar("A interface do guarda permaneceu aberta depois que o jogador se afastou.")
		mundo.free()
		return

	print("MUNDO JOGAVEL OK: cena visível, jogador, avatar, câmera ativa, Tiled com %d objetos e %d células, mochila compacta, comércio interno e guarda de Aurélia interativos." % [
		int(mapa.get("quantidade_objetos")),
		int(mapa.get("quantidade_celulas_terreno"))
	])
	mundo.free()
	quit(0)


func modo_venda_aberto(botao: Button) -> bool:
	return botao.text == "Comprar itens"


func _falhar(mensagem: String) -> void:
	push_error("TESTE DE MUNDO JOGÁVEL: " + mensagem)
	quit(1)
