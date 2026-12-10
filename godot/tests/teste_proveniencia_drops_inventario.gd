extends SceneTree

const Repositorio = preload("res://scripts/repositorio_personagem_servidor.gd")
const SistemaDrops = preload("res://scripts/sistema_drops.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var repositorio = Repositorio.new()
	var sufixo := str(Time.get_ticks_usec())
	var uid := "teste_origem_drop_" + sufixo
	var criado: Dictionary = repositorio.criar_personagem(uid, "Teste Origem", "masculino", "masc_cabelo_curto", "humano", "guerreiro")
	if criado.is_empty():
		_falhar("Não criou o personagem para testar a origem dos materiais.")
		return

	var fontes := SistemaDrops.catalogar_fontes_materiais([{
		"id":"lobo_arcano_teste", "nome":"Lobo Arcano", "ecossistemaId":"floresta_arcana",
		"bioma":"clareira_inicial", "habitat":"clareira", "rank":"E", "nivel":3,
		"tabelaDrops":[{"itemId":"couro_teste","nome":"Couro de teste","categoria":"material","familiaMaterialId":"couro","parteCorporal":"pele","raridade":"comum","chance":0.35,"quantidadeMinima":1,"quantidadeMaxima":2}]
	}])
	if fontes.size() != 1 or str(fontes[0].get("criaturaNome", "")) != "Lobo Arcano" or str(fontes[0].get("parteCorporal", "")) != "pele" or float(fontes[0].get("chanceBasePercentual", -1.0)) != 35.0:
		_falhar("O catálogo não apresentou a fonte, a região e a chance-base do drop.")
		return

	var drops := [
		{"itemId":"couro_teste","familiaMaterialId":"couro","parteCorporal":"pele","nome":"Couro de teste","categoria":"material","raridade":"comum","quantidade":2,"origemCriaturaId":"lobo_arcano_teste","chanceFinal":0.35},
		{"itemId":"couro_teste","familiaMaterialId":"couro","parteCorporal":"pele","nome":"Couro de teste","categoria":"material","raridade":"comum","quantidade":3,"origemCriaturaId":"lobo_arcano_teste","chanceFinal":0.35},
		{"itemId":"couro_teste","familiaMaterialId":"couro","parteCorporal":"pele","nome":"Couro de teste","categoria":"material","raridade":"comum","quantidade":1,"origemCriaturaId":"urso_arcano_teste","chanceFinal":0.125},
		{"itemId":"couro_teste","familiaMaterialId":"couro","parteCorporal":"garras","nome":"Couro de teste","categoria":"material","raridade":"comum","quantidade":1,"origemCriaturaId":"lobo_arcano_teste","chanceFinal":0.2}
	]
	var criatura_lobo := {"id":"lobo_arcano_teste","nome":"Lobo Arcano","ecossistemaId":"floresta_arcana","bioma":"clareira_inicial","habitat":"clareira"}
	var criatura_urso := {"id":"urso_arcano_teste","nome":"Urso Arcano","ecossistemaId":"floresta_arcana","bioma":"mata_fechada","habitat":"mata_fechada"}
	SistemaDrops.anexar_metadados_origem(drops.slice(0, 2), criatura_lobo)
	SistemaDrops.anexar_metadados_origem(drops.slice(2, 3), criatura_urso)
	SistemaDrops.anexar_metadados_origem(drops.slice(3, 4), criatura_lobo)

	var id_encontro := "encontro_origem_" + sufixo
	var recompensa: Dictionary = repositorio.conceder_recompensa_encontro(uid, id_encontro, 0, drops, 100, 50)
	if not bool(recompensa.get("ok", false)):
		_falhar("O servidor recusou drops válidos de duas criaturas.")
		return

	var perfil: Dictionary = repositorio.carregar_ou_criar(uid)
	var inventario: Array = perfil.get("inventario", [])
	if inventario.size() != 3:
		_falhar("Materiais de origens ou partes corporais diferentes foram agrupados e perderam a proveniência.")
		return

	var quantidades_por_origem := {}
	for item in inventario:
		var origem_item := str(item.get("origemCriaturaId", ""))
		quantidades_por_origem[origem_item] = int(quantidades_por_origem.get(origem_item, 0)) + int(item.get("quantidade", 0))
	if int(quantidades_por_origem.get("lobo_arcano_teste", 0)) != 6:
		_falhar("Drops repetidos da mesma criatura não foram empilhados corretamente.")
		return
	if int(quantidades_por_origem.get("urso_arcano_teste", 0)) != 1:
		_falhar("O material da segunda criatura perdeu sua origem.")
		return
	var lobo_pele := inventario.filter(func(item: Dictionary) -> bool: return str(item.get("origemCriaturaId", "")) == "lobo_arcano_teste" and str(item.get("parteCorporal", "")) == "pele")
	var lobo_garras := inventario.filter(func(item: Dictionary) -> bool: return str(item.get("origemCriaturaId", "")) == "lobo_arcano_teste" and str(item.get("parteCorporal", "")) == "garras")
	var urso := inventario.filter(func(item: Dictionary) -> bool: return str(item.get("origemCriaturaId", "")) == "urso_arcano_teste")
	if lobo_pele.size() != 1 or int(lobo_pele[0].get("quantidade", 0)) != 5 or str(lobo_pele[0].get("familiaMaterialId", "")) != "couro" or str(lobo_pele[0].get("origemCriaturaNome", "")) != "Lobo Arcano" or str(lobo_pele[0].get("origemBioma", "")) != "clareira_inicial" or float(lobo_pele[0].get("chanceDropPercentual", -1.0)) != 35.0:
		_falhar("O inventário não preservou a parte corporal, nome, bioma ou chance do drop.")
		return
	if lobo_garras.size() != 1 or int(lobo_garras[0].get("quantidade", 0)) != 1:
		_falhar("Materiais do mesmo monstro mas de partes diferentes foram empilhados incorretamente.")
		return
	if urso.size() != 1 or str(urso[0].get("familiaMaterialId", "")) != "couro" or str(urso[0].get("origemCriaturaNome", "")) != "Urso Arcano" or str(urso[0].get("origemBioma", "")) != "mata_fechada" or str(urso[0].get("parteCorporal", "")) != "pele":
		_falhar("A segunda origem não preservou seus próprios metadados ecológicos.")
		return

	var repetida: Dictionary = Repositorio.new().conceder_recompensa_encontro(uid, id_encontro, 0, drops, 100, 50)
	var perfil_final: Dictionary = Repositorio.new().carregar_ou_criar(uid)
	if not bool(repetida.get("ok", false)) or not bool(repetida.get("duplicada", false)):
		_falhar("O recibo de encontro não impediu uma segunda entrega.")
		return
	if (perfil_final.get("inventario", []) as Array).size() != 3:
		_falhar("A retomada duplicou os materiais.")
		return

	var uid_drops_diretos := "teste_origem_drop_direto_" + sufixo
	var repositorio_direto = Repositorio.new()
	if repositorio_direto.criar_personagem(uid_drops_diretos, "Teste Drop Direto", "masculino", "masc_cabelo_curto", "humano", "guerreiro").is_empty():
		_falhar("Não criou o personagem para testar a concessão direta de drops.")
		return
	if not repositorio_direto.conceder_drops(uid_drops_diretos, drops):
		_falhar("A concessão direta de drops falhou.")
		return
	var perfil_direto: Dictionary = repositorio_direto.carregar_ou_criar(uid_drops_diretos)
	var inventario_direto: Array = perfil_direto.get("inventario", [])
	if inventario_direto.size() != 3:
		_falhar("A concessão direta agrupou materiais de partes ou origens diferentes.")
		return
	var garras_direto := inventario_direto.filter(func(item: Dictionary) -> bool: return str(item.get("origemCriaturaId", "")) == "lobo_arcano_teste" and str(item.get("parteCorporal", "")) == "garras")
	if garras_direto.size() != 1 or int(garras_direto[0].get("quantidade", 0)) != 1:
		_falhar("A concessão direta não preservou a parte corporal do drop.")
		return
	var uid_ferraria := "teste_ciclo_ferraria_" + sufixo
	var repositorio_ferraria = Repositorio.new()
	if repositorio_ferraria.criar_personagem(uid_ferraria, "Teste Ferraria", "masculino", "masc_cabelo_curto", "humano", "guerreiro").is_empty():
		_falhar("Não criou o personagem para testar a fabricação ponta a ponta.")
		return
	var drops_ferraria := [
		{"itemId":"osso_ferraria_teste","nome":"Osso de teste","categoria":"material","familiaMaterialId":"osso","parteCorporal":"ossos","raridade":"comum","quantidade":4,"origemCriaturaId":"fera_ferraria_teste","origemCriaturaNome":"Fera da Ferraria","origemBioma":"bosque","origemHabitat":"clareira"},
		{"itemId":"couro_ferraria_teste","nome":"Couro de teste","categoria":"material","familiaMaterialId":"couro","parteCorporal":"pele","raridade":"comum","quantidade":1,"origemCriaturaId":"fera_ferraria_teste","origemCriaturaNome":"Fera da Ferraria","origemBioma":"bosque","origemHabitat":"clareira"}
	]
	if not repositorio_ferraria.conceder_drops(uid_ferraria, drops_ferraria):
		_falhar("Não concedeu os materiais de monstro para o teste de ferraria.")
		return
	var perfil_antes_falha: Dictionary = repositorio_ferraria.carregar_ou_criar(uid_ferraria)
	var inventario_antes_falha: Array = perfil_antes_falha.get("inventario", [])
	var fabricacao_insuficiente: Dictionary = repositorio_ferraria.fabricar_item(uid_ferraria, "espada_madeira")
	if bool(fabricacao_insuficiente.get("ok", false)):
		_falhar("A ferraria fabricou a espada sem a quantidade necessária de ossos.")
		return
	var perfil_apos_falha: Dictionary = repositorio_ferraria.carregar_ou_criar(uid_ferraria)
	var inventario_apos_falha: Array = perfil_apos_falha.get("inventario", [])
	if _quantidade_familia(inventario_apos_falha, "osso") != _quantidade_familia(inventario_antes_falha, "osso") or _quantidade_familia(inventario_apos_falha, "couro") != 1:
		_falhar("Uma tentativa de fabricação inválida consumiu materiais.")
		return
	if not repositorio_ferraria.conceder_drops(uid_ferraria, [{"itemId":"osso_ferraria_teste","nome":"Osso de teste","categoria":"material","familiaMaterialId":"osso","parteCorporal":"ossos","raridade":"comum","quantidade":1,"origemCriaturaId":"fera_ferraria_teste","origemCriaturaNome":"Fera da Ferraria","origemBioma":"bosque","origemHabitat":"clareira"}]):
		_falhar("Não concedeu o osso restante para completar a receita.")
		return
	var fabricacao: Dictionary = repositorio_ferraria.fabricar_item(uid_ferraria, "espada_madeira")
	if not bool(fabricacao.get("ok", false)) or str(fabricacao.get("item", {}).get("itemId", "")) != "espada_madeira":
		_falhar("O servidor não fabricou a espada após receber os drops exigidos.")
		return
	var perfil_fabricado: Dictionary = repositorio_ferraria.carregar_ou_criar(uid_ferraria)
	var inventario_fabricado: Array = perfil_fabricado.get("inventario", [])
	if _quantidade_familia(inventario_fabricado, "osso") != 0 or _quantidade_familia(inventario_fabricado, "couro") != 0:
		_falhar("A fabricação concluída não consumiu exatamente os materiais da receita.")
		return
	var espada_fabricada: Array = inventario_fabricado.filter(func(item: Dictionary) -> bool: return str(item.get("itemId", "")) == "espada_madeira")
	if espada_fabricada.size() != 1:
		_falhar("O item fabricado não foi persistido no inventário.")
		return
	print("OK: materiais preservam a origem da criatura e continuam idempotentes.")
	quit(0)

func _quantidade_familia(inventario: Array, familia: String) -> int:
	var total := 0
	for item in inventario:
		if str(item.get("categoria", "")) == "material" and str(item.get("familiaMaterialId", "")) == familia:
			total += int(item.get("quantidade", 0))
	return total

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
