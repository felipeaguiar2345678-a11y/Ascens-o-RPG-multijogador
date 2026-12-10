extends SceneTree

const Catalogo = preload("res://scripts/catalogo_armas_one_piece.gd")
const Identidade = preload("res://scripts/sistema_identidade_armas_one_piece.gd")
const Apresentacao = preload("res://scripts/apresentacao_arma.gd")

func _initialize() -> void:
	var armas := Catalogo.listar_todas()
	var apresentacao := Apresentacao.new()
	var tecnicas_usadas := {}
	var passivas_usadas := {}
	var especiais := 0

	if armas.size() != 49:
		_falhar("O catálogo One Piece deve manter as 49 armas cadastradas.")
		return

	for arma in armas:
		var id := str(arma.get("id", ""))
		var perfil := Identidade.obter_perfil(id)
		if perfil.is_empty():
			_falhar("Arma sem identidade visual/de combate: " + id)
			return
		if str(perfil.get("armaId", "")) != id:
			_falhar("O perfil não preservou o ID da arma: " + id)
			return
		if str(perfil.get("cor", "")).is_empty() or str(perfil.get("acabamento", "")).is_empty() or str(perfil.get("material", "")).is_empty():
			_falhar("Arma sem assinatura de cor, acabamento ou material: " + id)
			return
		if str(perfil.get("passiva", "")).is_empty() or str(perfil.get("tecnica", "")).is_empty():
			_falhar("Arma sem passiva ou técnica exclusiva: " + id)
			return
		var tecnica := str(perfil.get("tecnica", ""))
		var passiva := str(perfil.get("passiva", ""))
		if tecnicas_usadas.has(tecnica):
			_falhar("Técnica repetida entre armas: " + tecnica)
			return
		if passivas_usadas.has(passiva):
			_falhar("Passiva repetida entre armas: " + passiva)
			return
		tecnicas_usadas[tecnica] = id
		passivas_usadas[passiva] = id

		if not apresentacao.possui_arte_equipada(id):
			_falhar("Arma sem arte equipada válida: " + id)
			return
		var caminho_miniatura := Apresentacao.obter_caminho_miniatura(id)
		if caminho_miniatura.is_empty() or not ResourceLoader.exists(caminho_miniatura):
			_falhar("Arma sem miniatura válida: " + id)
			return
		if Apresentacao.obter_escala_visual(id) <= 0.0:
			_falhar("Escala visual inválida: " + id)
			return

		var raridade := str(arma.get("raridade", "comum"))
		var tecnica_suprema := Identidade.obter_tecnica_suprema(id)
		var deve_ser_especial := raridade in ["lendaria", "mitica", "suprema"]
		if deve_ser_especial:
			especiais += 1
			if tecnica_suprema.is_empty():
				_falhar("Arma especial sem ficha de técnica exclusiva: " + id)
				return
			if str(tecnica_suprema.get("nome", "")) != tecnica:
				_falhar("A técnica suprema não corresponde à identidade da arma: " + id)
				return
			if float(tecnica_suprema.get("multiplicador", 0.0)) <= 0.0:
				_falhar("Multiplicador da técnica inválido: " + id)
				return
		elif not tecnica_suprema.is_empty():
			_falhar("Arma comum/rara recebeu técnica suprema indevidamente: " + id)
			return

	if especiais != 24:
		_falhar("A progressão de raridade especial mudou: esperado 24, recebido %d." % especiais)
		return

	var yoru := Identidade.obter_tecnica_suprema("yoru")
	var murakumogiri := Identidade.obter_tecnica_suprema("murakumogiri")
	var kikoku := Identidade.obter_tecnica_suprema("kikoku")
	if str(yoru.get("efeito", "")) != "corte_negro" or str(murakumogiri.get("efeito", "")) != "tremor" or str(kikoku.get("efeito", "")) != "energia_espacial":
		_falhar("As armas supremas perderam suas assinaturas de combate distintas.")
		return

	print("TESTE DE IDENTIDADE ONE PIECE: 49 armas, 49 artes, passivas e técnicas exclusivas, raridades e assinaturas supremas aprovadas.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE IDENTIDADE ONE PIECE: " + mensagem)
	quit(1)
