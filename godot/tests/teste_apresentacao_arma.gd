extends SceneTree

const Apresentacao = preload("res://scripts/apresentacao_arma.gd")
const PalcoCombate = preload("res://scripts/palco_combate.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var arma := Apresentacao.new()
	root.add_child(arma)
	await process_frame
	if not is_instance_valid(arma.sprite_arma):
		_falhar("O sprite da arma não foi inicializado.")
		return
	arma.configurar("kikoku", "frente")
	if Apresentacao.obter_caminho_miniatura("kikoku") != "res://assets/armas_one_piece/kikoku.svg":
		_falhar("A Kikoku não aponta para a miniatura oficial do inventário.")
		return
	if not Apresentacao.CATALOGO_VISUAL.has("gryphon") or not Apresentacao.CATALOGO_VISUAL.has("murakumogiri"):
		_falhar("Faltam entradas visuais das armas de Law, Shanks ou Barba Branca.")
		return
	if Apresentacao.obter_escala_visual("murakumogiri") <= Apresentacao.obter_escala_visual("wado_ichimonji"):
		_falhar("A Murakumogiri precisa ter escala visual maior que uma espada comum.")
		return
	var santoryu := Apresentacao.obter_configuracao_santoryu("tripla_katana")
	if santoryu != {"mao_principal":"enma","mao_secundaria":"sandai_kitetsu","boca":"wado_ichimonji"}:
		_falhar("Santoryu precisa distribuir Enma, Sandai Kitetsu e Wado Ichimonji entre as duas mãos e a boca.")
		return
	if not Apresentacao.obter_configuracao_santoryu("wado_ichimonji").is_empty():
		_falhar("Uma katana comum não pode ativar a apresentação Santoryu.")
		return

	var ponto_boca := PalcoCombate.obter_ponto_boca_santoryu(Vector2(100.0, 80.0), 1.5)
	if ponto_boca.distance_to(Vector2(110.5, 47.0)) > 0.001:
		_falhar("A Wado Ichimonji não está ancorada na posição anatômica da boca.")
		return
	var pose_uma_espada := PalcoCombate.obter_pose_membros_batalha(0.0, 0.24, 99.0, 0.0, "neutro", false)
	var pose_santoryu := PalcoCombate.obter_pose_membros_batalha(0.0, 0.24, 99.0, 0.0, "neutro", true)
	if float(pose_santoryu.braco_esquerdo) >= float(pose_uma_espada.braco_esquerdo):
		_falhar("A mão esquerda não participa do corte coordenado da Santoryu.")
		return

	var tracos_santoryu := PalcoCombate.obter_geometria_tracos_santoryu(Vector2(120.0, 90.0), 0.5, 1.0)
	if tracos_santoryu.size() != 3:
		_falhar("A Santoryu precisa desenhar três rastros de lâmina independentes.")
		return
	var fins_unicos: Array[Vector2] = []
	for traco in tracos_santoryu:
		var fim: Vector2 = traco["fim"]
		if fins_unicos.has(fim):
			_falhar("Os três cortes da Santoryu não podem compartilhar a mesma trajetória.")
			return
		fins_unicos.append(fim)
	if float(tracos_santoryu[0]["espessura"]) <= float(tracos_santoryu[2]["espessura"]):
		_falhar("Os rastros precisam ter hierarquia visual entre as três lâminas.")
		return

	# As três lâminas precisam carregar artes próprias, não caminhos PNG ausentes.
	for id_katana in ["enma", "sandai_kitetsu", "wado_ichimonji"]:
		if not arma.possui_arte_equipada(id_katana):
			_falhar("A arte equipada da katana " + id_katana + " não foi encontrada.")
			return
		var caminho_arte := Apresentacao.obter_caminho_miniatura(id_katana)
		if caminho_arte.is_empty() or not ResourceLoader.exists(caminho_arte):
			_falhar("A miniatura da katana " + id_katana + " não foi encontrada.")
			return
		arma.configurar(id_katana, "frente")
		if not arma.sprite_arma.visible or arma.sprite_arma.texture == null:
			_falhar("A katana " + id_katana + " não carregou no sprite de combate.")
			return
		if not is_equal_approx(Apresentacao.obter_escala_visual(id_katana), 0.23):
			_falhar("A katana " + id_katana + " perdeu a escala de batalha.")
			return
	if not is_equal_approx(Apresentacao.obter_escala_visual("tripla_katana"), 0.34):
		_falhar("A Tripla Katana perdeu sua escala visual própria.")
		return

	# As famílias devem resolver um ponto de pega coerente mesmo sem ajuste por ID.
	var casos_pivo := {
		"wado_ichimonji": Vector2(0.5, 0.89),
		"kikoku": Vector2(0.5, 0.88),
		"murakumogiri": Vector2(0.47, 0.83),
		"bruiser_axe": Vector2(0.48, 0.88),
		"nonosama_bo": Vector2(0.5, 0.88),
		"mogura": Vector2(0.5, 0.88),
		"punishers": Vector2(0.5, 0.78),
		"patas_de_gato": Vector2(0.5, 0.78)
	}
	for id_arma in casos_pivo:
		if Apresentacao.obter_pivo_empunhadura(id_arma) != casos_pivo[id_arma]:
			_falhar("A família de arma não resolveu o pivô esperado para " + id_arma + ".")
			return
	if Apresentacao.obter_pivo_empunhadura("espada_madeira") != Vector2(0.46, 0.68):
		_falhar("O ajuste específico da espada inicial foi substituído pelo padrão da família.")
		return
	if Apresentacao.obter_pivo_empunhadura("machado_carvalho") != Vector2(0.40, 0.64):
		_falhar("O pivô do machado não acompanha o cabo diagonal da arte.")
		return
	if Apresentacao.obter_pivo_empunhadura("arma_sem_arte") != Vector2(0.5, 0.5):
		_falhar("Uma arma sem categoria conhecida precisa usar o pivô neutro seguro.")
		return
	if Apresentacao.obter_escala_visual("bruiser_axe") <= Apresentacao.obter_escala_visual("wado_ichimonji"):
		_falhar("O machado precisa ter escala maior que uma espada comum.")
		return
	if Apresentacao.obter_escala_visual("mogura") <= Apresentacao.obter_escala_visual("wado_ichimonji"):
		_falhar("O tridente precisa preservar sua proporção alongada.")
		return
	if Apresentacao.obter_escala_visual("murakumogiri") <= Apresentacao.obter_escala_visual("yoru"):
		_falhar("A Bisento perdeu sua escala colossal.")
		return
	arma.definir_direcao("esquerda")
	if arma.direcao != "esquerda":
		_falhar("A apresentação não aceitou orientação lateral.")
		return

	# Ao ancorar o nó na mão, o antigo offset do sprite não pode ser aplicado
	# novamente. A rotação deve acompanhar o ângulo articulado do braço.
	var ponto_mao := Vector2(31.0, 47.0)
	arma.ancorar_na_mao(ponto_mao, 0.72)
	if arma.position.distance_to(ponto_mao) > 0.001:
		_falhar("O nó da arma não foi posicionado exatamente na mão.")
		return
	var pivo_katana := Apresentacao.obter_pivo_empunhadura(arma.arma_id)
	var deslocamento_pivo_katana := (pivo_katana - Vector2(0.5, 0.5)) * Vector2(arma.sprite_arma.texture.get_size()) * arma.sprite_arma.scale
	var deslocamento_ancora_esperado := -deslocamento_pivo_katana.rotated(arma.sprite_arma.rotation)
	if arma.sprite_arma.position.distance_to(deslocamento_ancora_esperado) > 0.001:
		_falhar("A correção do pivô afastou a empunhadura do ponto correto da mão.")
		return
	var rotacao_esperada := float(Apresentacao.ROTACOES["esquerda"]) + (0.72 - 0.12)
	if not is_equal_approx(arma.sprite_arma.rotation, rotacao_esperada):
		_falhar("A rotação da arma não acompanhou o ângulo do braço.")
		return
	arma.ancorar_na_mao(Vector2(42.0, 58.0), -0.31)
	if arma.position.distance_to(Vector2(42.0, 58.0)) > 0.001:
		_falhar("A arma não acompanhou a segunda posição da mão.")
		return
	var deslocamento_ancora_segundo := -deslocamento_pivo_katana.rotated(arma.sprite_arma.rotation)
	if arma.sprite_arma.position.distance_to(deslocamento_ancora_segundo) > 0.001:
		_falhar("A correção do pivô mudou indevidamente durante o movimento da mão.")
		return

	# Uma textura de teste permite verificar o pivô real sem depender de arte
	# externa: a empunhadura da espada de madeira deve coincidir com a mão.
	var imagem_teste := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	arma.configurar("espada_madeira", "frente")
	arma.sprite_arma.texture = ImageTexture.create_from_image(imagem_teste)
	arma.ancorar_na_mao(Vector2(20.0, 30.0), 0.12)
	var pivo_espada := Apresentacao.obter_pivo_empunhadura("espada_madeira")
	var deslocamento_esperado := -((pivo_espada - Vector2(0.5, 0.5)) * Vector2(96, 96) * arma.sprite_arma.scale).rotated(arma.sprite_arma.rotation)
	if arma.sprite_arma.position.distance_to(deslocamento_esperado) > 0.001:
		_falhar("A empunhadura da espada de madeira não foi alinhada ao ponto de mão.")
		return
	arma.configurar("arma_sem_arte", "costas")
	if arma.sprite_arma.visible:
		_falhar("Uma arma sem textura final não pode exibir um placeholder.")
		return
	arma.configurar("yoru", "frente")
	arma.definir_durabilidade(20)
	var material_desgaste := arma.sprite_arma.material as ShaderMaterial
	if material_desgaste == null or int(material_desgaste.get_shader_parameter("perfil_dano_especial")) != 2:
		_falhar("A Yoru não recebeu sua assinatura de desgaste sombrio.")
		return
	if material_desgaste == null or not is_equal_approx(float(material_desgaste.get_shader_parameter("desgaste")), 0.8):
		_falhar("A arte da arma especial não refletiu riscos e desgaste conforme a durabilidade.")
		return
	arma.definir_durabilidade(100)
	if not is_equal_approx(float((arma.sprite_arma.material as ShaderMaterial).get_shader_parameter("desgaste")), 0.0):
		_falhar("A arma reparada continuou exibindo deterioração.")
		return
	arma.configurar("enma", "frente")
	if int((arma.sprite_arma.material as ShaderMaterial).get_shader_parameter("perfil_dano_especial")) != 1:
		_falhar("A Enma não recebeu suas fissuras de energia próprias.")
		return
	arma.configurar("bisento_gura_gura", "frente")
	if int((arma.sprite_arma.material as ShaderMaterial).get_shader_parameter("perfil_dano_especial")) != 3:
		_falhar("A Bisento não recebeu suas fissuras de impacto próprias.")
		return
	print("TESTE APRESENTAÇÃO DE ARMAS: catálogo, miniatura, orientação, desgaste visual individual, assinaturas especiais e ausência de placeholder aprovados.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE APRESENTAÇÃO DE ARMAS: " + mensagem)
	quit(1)
