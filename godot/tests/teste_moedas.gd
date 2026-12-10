extends SceneTree

const Repositorio = preload("res://scripts/repositorio_personagem_servidor.gd")
const SistemaMoedas = preload("res://scripts/sistema_moedas.gd")
const SistemaLojaAurelia = preload("res://scripts/sistema_loja_aurelia.gd")
const SistemaEquipamentos = preload("res://scripts/sistema_equipamentos.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var repositorio = Repositorio.new()
	var uid := "ci_moedas_%s" % str(Time.get_ticks_usec())
	var perfil: Dictionary = repositorio.carregar_ou_criar(uid)
	if perfil.is_empty():
		_falhar("Não criou perfil para teste de moedas.")
		return
	var criado := repositorio.criar_personagem(uid, "Teste Moedas", "masculino", "masc_cabelo_curto", "humano", "guerreiro")
	if criado.is_empty():
		_falhar("Não criou personagem para teste de moedas.")
		return
	var saldo_inicial: Dictionary = criado.get("moedas", {})
	for moeda in SistemaMoedas.DENOMINACOES:
		if SistemaMoedas.nome_exibicao(moeda).is_empty() or SistemaMoedas.simbolo(moeda).is_empty():
			_falhar("Toda denominação precisa de nome e símbolo próprios.")
			return
		if int(saldo_inicial.get(moeda, -1)) != 0:
			_falhar("O saldo inicial deve começar zerado.")
			return
	var credito := repositorio.conceder_moedas(uid, "bronze", 250)
	var credito_ankhar := repositorio.conceder_moedas(uid, "ankhar", 7)
	if not bool(credito_ankhar.get("ok", false)):
		_falhar("Não concedeu a moeda ancestral especial pelo servidor.")
		return
	if not bool(credito.get("ok", false)):
		_falhar("Não concedeu moedas pelo servidor.")
		return
	var conversao := repositorio.converter_moedas(uid, "bronze", 200)
	if not bool(conversao.get("ok", false)):
		_falhar("Não converteu 200 moedas de bronze.")
		return
	var saldo: Dictionary = conversao.get("moedas", {})
	if int(saldo.get("bronze", -1)) != 50 or int(saldo.get("ferro", -1)) != 2 or int(saldo.get("ankhar", -1)) != 7:
		_falhar("A conversão não preservou o valor e o troco.")
		return
	if SistemaMoedas.valor_total_em_bronze(saldo) != 250:
		_falhar("A conversão alterou o valor econômico total.")
		return
	if repositorio.converter_moedas(uid, "bronze", 50).get("ok", false):
		_falhar("Aceitou conversão que não é múltipla de 100.")
		return
	if repositorio.converter_moedas(uid, "ferro", 100).get("ok", false):
		_falhar("Aceitou conversão sem saldo suficiente.")
		return
	if repositorio.converter_moedas(uid, "ankhar", 100).get("ok", false):
		_falhar("Permitiu converter Ankhar, que é uma moeda ancestral especial.")
		return
	if repositorio.converter_moedas(uid, "jade", 100).get("ok", false):
		_falhar("Permitiu converter Jaderys para uma moeda comum superior.")
		return
	var conversao_superior := SistemaMoedas.converter({"diamante":250,"ankhar":7}, "diamante", 200)
	if not bool(conversao_superior.get("ok", false)):
		_falhar("Não converteu Diamyr para Jaderys.")
		return
	var saldo_superior: Dictionary = conversao_superior.get("moedas", {})
	if int(saldo_superior.get("diamante", -1)) != 50 or int(saldo_superior.get("jade", -1)) != 2 or int(saldo_superior.get("ankhar", -1)) != 7 or SistemaMoedas.valor_total_em_bronze(saldo_superior) != 250000000:
		_falhar("A conversão comum alterou Ankhar ou o valor econômico.")
		return
	var saldo_maximo := SistemaMoedas.criar_saldo_vazio()
	for denominacao in SistemaMoedas.DENOMINACOES:
		saldo_maximo[denominacao] = SistemaMoedas.LIMITE_SALDO
	if SistemaMoedas.valor_total_em_bronze(saldo_maximo) <= 0:
		_falhar("A carteira não calculou o valor das cinco moedas conversíveis.")
		return
	var recarregado: Dictionary = repositorio.carregar_ou_criar(uid)
	var saldo_salvo: Dictionary = recarregado.get("moedas", {})
	if int(saldo_salvo.get("bronze", -1)) != 50 or int(saldo_salvo.get("ferro", -1)) != 2 or int(saldo_salvo.get("ankhar", -1)) != 7:
		_falhar("O saldo convertido não foi persistido.")
		return

	# A loja fixa usa os preços do servidor e registra moedas + inventário juntos.
	if not SistemaLojaAurelia.esta_perto_da_loja(SistemaLojaAurelia.POSICAO_MERCADOR):
		_falhar("O mercador não reconhece a própria posição.")
		return
	if SistemaLojaAurelia.esta_perto_da_loja(SistemaLojaAurelia.POSICAO_MERCADOR + Vector2(150.0, 0.0)):
		_falhar("O mercador permite negociar fora do alcance.")
		return
	if SistemaLojaAurelia.esta_perto_da_loja(Vector2(INF, 0.0)):
		_falhar("O mercador aceitou coordenada inválida.")
		return
	for produto in SistemaLojaAurelia.listar_produtos():
		var item_id := str(produto.get("itemId", ""))
		var categoria := str(produto.get("categoria", ""))
		if item_id.is_empty() or int(produto.get("precoBronze", 0)) <= 0:
			_falhar("O catálogo possui item ou preço inválido.")
			return
		if categoria in ["arma", "equipamento", "escudo", "acessorio"] and SistemaEquipamentos.obter(item_id).is_empty():
			_falhar("O mercador oferece equipamento sem definição: " + item_id)
			return
		if categoria == "consumivel" and str(produto.get("efeito", "")) not in ["cura", "mana"]:
			_falhar("O mercador oferece consumível sem efeito válido: " + item_id)
			return

	var compra_pocoes := repositorio.comprar_item_loja(uid, "pocao_cura", 2)
	if not bool(compra_pocoes.get("ok", false)) or int(compra_pocoes.get("precoTotalBronze", 0)) != 70:
		_falhar("Não concluiu duas poções pelo preço fixo do catálogo.")
		return
	var perfil_apos_pocoes: Dictionary = repositorio.carregar_ou_criar(uid)
	var moedas_apos_pocoes: Dictionary = perfil_apos_pocoes.get("moedas", {})
	if SistemaMoedas.valor_total_em_bronze(moedas_apos_pocoes) != 180:
		_falhar("A compra das poções não debitou exatamente 70 bronzes.")
		return
	var pocao_encontrada := false
	for item in perfil_apos_pocoes.get("inventario", []):
		if str(item.get("itemId", "")) == "pocao_cura" and int(item.get("quantidade", 0)) == 2:
			pocao_encontrada = true
	if not pocao_encontrada:
		_falhar("A quantidade comprada não foi registrada no inventário.")
		return

	var compra_espada := repositorio.comprar_item_loja(uid, "espada_madeira", 1)
	if not bool(compra_espada.get("ok", false)):
		_falhar("Não comprou a espada inicial da loja.")
		return
	var equipamento := repositorio.equipar_item(uid, "espada_madeira")
	if not bool(equipamento.get("ok", false)):
		_falhar("O equipamento comprado na loja não pode ser equipado.")
		return

	# Simula a coleta real de madeira arcana e confere a venda pelo preço fixo.
	var coleta := repositorio.registrar_coleta_recurso(
		uid,
		"madeira_teste_auralia",
		{"itemId":"madeira_arcana","nome":"Madeira Arcana","raridade":"incomum","quantidade":5},
		900,
		int(Time.get_unix_time_from_system())
	)
	if not bool(coleta.get("ok", false)):
		_falhar("Não adicionou material de coleta para o teste de venda: " + str(coleta.get("erro", "")))
		return
	var perfil_com_madeira: Dictionary = repositorio.carregar_ou_criar(uid)
	var itens_vendaveis := SistemaLojaAurelia.listar_itens_venda(perfil_com_madeira.get("inventario", []))
	var madeira_listada := false
	for vendavel in itens_vendaveis:
		if str(vendavel.get("itemId", "")) == "madeira_arcana":
			madeira_listada = int(vendavel.get("quantidade", 0)) == 5 and int(vendavel.get("precoUnitarioBronze", 0)) == 2
	if not madeira_listada:
		_falhar("A madeira arcana coletada não apareceu no catálogo de venda.")
		return
	var saldo_antes_venda := SistemaMoedas.valor_total_em_bronze(perfil_com_madeira.get("moedas", {}))
	var venda := repositorio.vender_item_loja(uid, "madeira_arcana", 3)
	if not bool(venda.get("ok", false)) or int(venda.get("valorRecebidoBronze", 0)) != 6:
		_falhar("Não vendeu três madeiras pelo valor fixo de seis bronzes.")
		return
	var perfil_apos_venda: Dictionary = repositorio.carregar_ou_criar(uid)
	if SistemaMoedas.valor_total_em_bronze(perfil_apos_venda.get("moedas", {})) != saldo_antes_venda + 6:
		_falhar("A venda não creditou exatamente seis bronzes.")
		return
	var madeira_restante := 0
	for item in perfil_apos_venda.get("inventario", []):
		if str(item.get("itemId", "")) == "madeira_arcana":
			madeira_restante = int(item.get("quantidade", 0))
	if madeira_restante != 2:
		_falhar("A venda removeu quantidade diferente da solicitada; restavam %d madeiras." % madeira_restante)
		return
	var saldo_antes_venda_invalida := SistemaMoedas.valor_total_em_bronze(perfil_apos_venda.get("moedas", {}))
	if bool(repositorio.vender_item_loja(uid, "espada_madeira", 1).get("ok", false)):
		_falhar("O mercador aceitou vender um equipamento fora da lista de materiais.")
		return
	if bool(repositorio.vender_item_loja(uid, "madeira_arcana", 99).get("ok", false)):
		_falhar("O mercador aceitou vender mais materiais do que o inventário possui.")
		return
	var perfil_apos_venda_invalida: Dictionary = repositorio.carregar_ou_criar(uid)
	if SistemaMoedas.valor_total_em_bronze(perfil_apos_venda_invalida.get("moedas", {})) != saldo_antes_venda_invalida:
		_falhar("Uma venda inválida alterou a carteira.")
		return

	var antes_compra_invalida: Dictionary = repositorio.carregar_ou_criar(uid)
	var saldo_antes_invalida: Dictionary = antes_compra_invalida.get("moedas", {}).duplicate(true)
	if bool(repositorio.comprar_item_loja(uid, "produto_inventado", 1).get("ok", false)):
		_falhar("A loja aceitou produto fora do catálogo fixo.")
		return
	if bool(repositorio.comprar_item_loja(uid, "pocao_mana", 0).get("ok", false)):
		_falhar("A loja aceitou quantidade zero.")
		return
	if bool(repositorio.comprar_item_loja(uid, "pocao_mana", 3).get("ok", false)):
		_falhar("A loja permitiu compra sem saldo suficiente.")
		return
	var depois_compra_invalida: Dictionary = repositorio.carregar_ou_criar(uid)
	if depois_compra_invalida.get("moedas", {}) != saldo_antes_invalida:
		_falhar("Compra inválida alterou o saldo do personagem.")
		return
	print("TESTE DE MOEDAS/LOJA: conversão, compras, venda de materiais, saldo, equipamento e persistência aprovados.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE MOEDAS: " + mensagem)
	quit(1)
