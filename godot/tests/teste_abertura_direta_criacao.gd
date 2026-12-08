extends SceneTree

const AVATAR = preload("res://scripts/avatar_personagem.gd")
const CATALOGO = preload("res://scripts/catalogo_criacao_personagem.gd")
## Garante que a criação de personagem pode ser aberta diretamente como primeira tela,
## sem depender da interface de login.

func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	print("CRIACAO_DIRETA_DIAG 01: carregando cena")
	var packed := load("res://scenes/criacao_personagem.tscn") as PackedScene
	if packed == null:
		_falhar("A cena de criação não pôde ser carregada diretamente.")
		return

	var tela := packed.instantiate() as Control
	if tela == null:
		_falhar("A cena de criação não gerou um Control.")
		return
	root.add_child(tela)
	current_scene = tela
	await process_frame

	if current_scene != tela or tela.name != "CriacaoPersonagem":
		_falhar("A criação direta não permaneceu como cena atual.")
		return
	print("CRIACAO_DIRETA_DIAG 02: cena montada")

	for propriedade in ["campo_nome", "escolha_sexo", "escolha_aparencia", "escolha_raca", "escolha_classe", "texto_estado", "botao_criar", "preview_avatar"]:
		if tela.get(propriedade) == null:
			_falhar("A interface direta não criou o controle: " + propriedade)
			return

	var botao := tela.get("botao_criar") as Button
	if botao == null or botao.text != "CRIAR PERSONAGEM E ENTRAR NO MUNDO":
		_falhar("O botão principal de criação não está disponível.")
		return

	# Em --headless não há garantia de frame_post_draw; a primeira process_frame
	# já confirmou a entrada em SceneTree. Validamos a visibilidade sem aguardar GPU.
	if not tela.is_visible_in_tree() or tela.get_viewport().get_visible_rect().size.x <= 0.0:
		_falhar("A tela direta não ficou visível após a primeira renderização.")
		return

	var avatar_previa := tela.get("preview_avatar") as Node2D
	if avatar_previa == null or avatar_previa.get_child_count() == 0:
		_falhar("A prévia visual do personagem não foi montada.")
		return
	var opcoes_aparencia := tela.get("escolha_aparencia") as OptionButton
	for indice in range(opcoes_aparencia.item_count):
		if "elmo" in str(opcoes_aparencia.get_item_metadata(indice)):
			_falhar("A criação ainda oferece elmo como aparência inicial.")
			return
	var avatar_teste := AVATAR.new() as Node2D
	root.add_child(avatar_teste)
	for raca_id in CATALOGO.RACAS.keys():
		for sexo_id in ["masculino", "feminino"]:
			var aparencias: Array = CATALOGO.opcoes_aparencia(sexo_id)
			var perfil: Dictionary = CATALOGO.montar_perfil(sexo_id, str(aparencias[0]), str(raca_id), "espadachim")
			perfil["equipamentos"] = {}
			avatar_teste.call("configurar", perfil)
			await process_frame
			if not avatar_teste.equipamentos.is_empty():
				_falhar("Um personagem novo recebeu equipamento inicial: " + str(raca_id))
				return
			var apresentacao := avatar_teste.get_node_or_null("ApresentacaoArmaEquipada")
			if apresentacao != null:
				_falhar("A prévia criou uma arma sem ela estar equipada: " + str(raca_id))
				return
	# Silhuetas raciais devem alterar proporções dos membros, não só a cor.
	var perfil_elfo: Dictionary = CATALOGO.montar_perfil("masculino", str(CATALOGO.opcoes_aparencia("masculino")[0]), "elfo", "espadachim")
	avatar_teste.call("configurar", perfil_elfo)
	var perna_elfo := (avatar_teste.get_node("PernaEsquerda") as Node2D).scale
	var perfil_anao: Dictionary = CATALOGO.montar_perfil("masculino", str(CATALOGO.opcoes_aparencia("masculino")[0]), "anao", "espadachim")
	avatar_teste.call("configurar", perfil_anao)
	var perna_anao := (avatar_teste.get_node("PernaEsquerda") as Node2D).scale
	if perna_elfo.y <= perna_anao.y or perna_anao.x <= perna_elfo.x:
		_falhar("Elfo e anão não receberam proporções corporais distintas.")
		return
	var perfil_orc: Dictionary = CATALOGO.montar_perfil("masculino", str(CATALOGO.opcoes_aparencia("masculino")[0]), "orc", "espadachim")
	avatar_teste.call("configurar", perfil_orc)
	var braco_orc := (avatar_teste.get_node("BracoEsquerdo") as Node2D).scale
	var perfil_humano: Dictionary = CATALOGO.montar_perfil("masculino", str(CATALOGO.opcoes_aparencia("masculino")[0]), "humano", "espadachim")
	avatar_teste.call("configurar", perfil_humano)
	var braco_humano := (avatar_teste.get_node("BracoEsquerdo") as Node2D).scale
	if braco_orc.x <= braco_humano.x:
		_falhar("Os braços do orc não receberam uma proporção mais robusta.")
		return
	# Todos os penteados disponíveis devem criar uma simulação própria;
	# somente a opção careca deve dispensar mechas.
	for sexo_teste in ["masculino", "feminino"]:
		for aparencia_teste in CATALOGO.opcoes_aparencia(sexo_teste):
			var perfil_cabelo: Dictionary = CATALOGO.montar_perfil(sexo_teste, str(aparencia_teste), "humano", "espadachim")
			perfil_cabelo["equipamentos"] = {}
			avatar_teste.call("configurar", perfil_cabelo)
			await process_frame
			var fisica_cabelo := avatar_teste.get_node_or_null("FisicaCabelo")
			if "careca" in str(aparencia_teste):
				if fisica_cabelo != null:
					_falhar("A opção careca criou mechas físicas.")
					return
			elif fisica_cabelo == null or fisica_cabelo.get_child_count() < 2:
				_falhar("O penteado não criou mechas físicas: " + str(aparencia_teste))
				return
	# Restaura uma aparência com cabelo antes dos testes de orientação e dano.
	var perfil_validacao: Dictionary = CATALOGO.montar_perfil("feminino", "fem_cabelo_longo", "humano", "espadachim")
	perfil_validacao["equipamentos"] = {}
	avatar_teste.call("configurar", perfil_validacao)
	await process_frame
	# O corpo usa juntas próprias para braços e pernas, com passada alternada.
	for nome_membro in ["PernaEsquerda", "PernaDireita", "BracoEsquerdo", "BracoDireito"]:
		var junta := avatar_teste.get_node_or_null(nome_membro) as Node2D
		if junta == null:
			_falhar("O avatar não criou a junta articulada: " + nome_membro)
			return
	avatar_teste.call("definir_movimento", 1.0, Vector2.DOWN)
	var rotacao_perna_inicial := (avatar_teste.get_node("PernaEsquerda") as Node2D).rotation
	for quadro in range(8):
		avatar_teste.call("_process", 0.1)
		avatar_teste.call("_animar_membros_articulados", 0.1)
		await process_frame
	var rotacao_perna_final := (avatar_teste.get_node("PernaEsquerda") as Node2D).rotation
	if absf(rotacao_perna_final - rotacao_perna_inicial) <= 0.0001:
		_falhar("A perna não oscilou durante a animação de caminhada.")
		return
	# O corpo também precisa reagir ao impacto, não apenas o cabelo.
	avatar_teste.call("definir_movimento", 0.0, Vector2.ZERO)
	var braco_antes_impacto := (avatar_teste.get_node("BracoDireito") as Node2D).rotation
	avatar_teste.call("reagir_a_dano", 1.5, Vector2.RIGHT)
	for quadro in range(3):
		await process_frame
	var braco_apos_impacto := (avatar_teste.get_node("BracoDireito") as Node2D).rotation
	if absf(braco_apos_impacto - braco_antes_impacto) <= 0.0001:
		_falhar("Os membros não reagiram fisicamente ao receber dano.")
		return
	# A orientação cardinal permanece estável para a câmera superior.
	for caso in [
		{"vetor":Vector2(0, -1), "esperado":"costas"},
		{"vetor":Vector2(0, 1), "esperado":"frente"},
		{"vetor":Vector2(-1, 0), "esperado":"esquerda"},
		{"vetor":Vector2(1, 0), "esperado":"direita"},
		{"vetor":Vector2(-1, -1), "esperado":"costas"}
	]:
		avatar_teste.call("definir_movimento", 1.0, caso.vetor)
		if str(avatar_teste.call("obter_direcao_atual")) != str(caso.esperado):
			_falhar("A orientação cardinal do avatar divergiu para " + str(caso.vetor))
	avatar_teste.call("definir_movimento", 0.0, Vector2.ZERO)
	if str(avatar_teste.call("obter_direcao_atual")) != "costas":
		_falhar("O avatar perdeu a última orientação ao parar de andar.")
	var rosto := avatar_teste.get_node_or_null("CamadaRostoFrontal") as Node2D
	var costas := avatar_teste.get_node_or_null("CamadaCostas") as Node2D
	if rosto == null or rosto.visible:
		_falhar("Os traços frontais não foram ocultados quando o personagem está de costas.")
	if costas == null or not costas.visible or costas.get_node_or_null("MassaCabeloTraseiro") == null:
		_falhar("A vista traseira não recebeu sua própria silhueta de cabelo/nuca.")
	avatar_teste.call("definir_movimento", 1.0, Vector2.DOWN)
	if not rosto.visible:
		_falhar("Os traços faciais não reapareceram ao voltar para a frente.")
	if costas.visible:
		_falhar("A silhueta traseira permaneceu visível na vista frontal.")
	avatar_teste.call("definir_movimento", 1.0, Vector2.RIGHT)
	var perfil_lateral := avatar_teste.get_node_or_null("CamadaPerfilLateral") as Node2D
	if perfil_lateral == null or not perfil_lateral.visible:
		_falhar("A vista lateral não ativou sua apresentação facial de perfil.")
	if rosto.visible:
		_falhar("A vista lateral manteve os dois olhos frontais.")
	avatar_teste.call("definir_movimento", 1.0, Vector2.DOWN)
	if not rosto.visible or perfil_lateral.visible or costas.visible:
		_falhar("As camadas direcionais não retornaram corretamente à vista frontal.")
	# Cabelo com física secundária: as mechas devem existir e receber impulso
	# quando o personagem sofre dano, sem alterar o perfil/equipamentos.
	if not ("careca" in avatar_teste.aparencia_id):
		var cabelo_fisico := avatar_teste.get_node_or_null("FisicaCabelo") as Node2D
		if cabelo_fisico == null or cabelo_fisico.get_child_count() == 0:
			_falhar("A aparência com cabelo não criou mechas com física.")
			return
		avatar_teste.call("reagir_a_dano", 1.5, Vector2(1, -0.5))
		var impulso_cabelo: Vector2 = avatar_teste.get("_impulso_cabelo")
		if impulso_cabelo.length() <= 0.0:
			_falhar("O dano não transmitiu impulso físico às mechas.")
			return
		var primeira_mecha := cabelo_fisico.get_child(0) as Node2D
		var cadeias: Array = avatar_teste.get("_mechas_fisicas")
		if cadeias.is_empty():
			_falhar("O avatar não registrou suas cadeias articuladas de cabelo.")
			return
		for cadeia_registro in cadeias:
			var segmentos: Array = cadeia_registro.get("segmentos", [])
			if segmentos.size() < 2:
				_falhar("Uma mecha não possui segmentos articulados suficientes.")
				return
			for segmento_registro in segmentos:
				if not is_instance_valid(segmento_registro.get("no") as Node2D):
					_falhar("Um segmento físico perdeu sua articulação visual.")
					return
		for quadro in range(12):
			await process_frame
		if absf(primeira_mecha.rotation) <= 0.0001:
			_falhar("As mechas não responderam fisicamente após receber impulso.")
			return
		var primeira_cadeia: Array = cadeias[0].get("segmentos", [])
		var angulo_raiz := float((primeira_cadeia[0].get("no") as Node2D).rotation)
		var angulo_ponta := float((primeira_cadeia[primeira_cadeia.size() - 1].get("no") as Node2D).rotation)
		if absf(angulo_raiz - angulo_ponta) <= 0.00001:
			_falhar("A ponta do cabelo não apresentou atraso independente da raiz.")
			return
		# A colisão com ombros/costas deve considerar a soma das juntas:
		# impulsos fortes não podem empurrar a ponta através do tronco.
		avatar_teste.call("reagir_a_dano", 3.0, Vector2(0, 1))
		for quadro in range(24):
			await process_frame
		for cadeia_registro in cadeias:
			var segmentos_colisao: Array = cadeia_registro.get("segmentos", [])
			var angulo_global := 0.0
			for segmento_registro in segmentos_colisao:
				angulo_global += float((segmento_registro.get("no") as Node2D).rotation)
			var lado_mecha := float(segmentos_colisao[0].get("lado", 1.0))
			var limite_colisao := 0.30 if segmentos_colisao.size() <= 2 else 0.16
			if lado_mecha < 0.0 and angulo_global < -limite_colisao - 0.015:
				_falhar("Uma mecha atravessou o envelope do ombro esquerdo.")
				return
			if lado_mecha > 0.0 and angulo_global > limite_colisao + 0.015:
				_falhar("Uma mecha atravessou o envelope do ombro direito.")
				return
	avatar_teste.queue_free()
	print("CRIACAO_DIRETA_DIAG 03: controles, prévia, nove raças, dois sexos, orientações e física capilar validados")
	print("ABERTURA DIRETA OK: criação de personagem abriu sem depender do login.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE CRIACAO DIRETA: " + mensagem)
	quit(1)
