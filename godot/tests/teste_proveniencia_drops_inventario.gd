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
		"tabelaDrops":[{"itemId":"couro_teste","nome":"Couro de teste","categoria":"material","familiaMaterialId":"couro","raridade":"comum","chance":0.35,"quantidadeMinima":1,"quantidadeMaxima":2}]
	}])
	if fontes.size() != 1 or str(fontes[0].get("criaturaNome", "")) != "Lobo Arcano" or float(fontes[0].get("chanceBasePercentual", -1.0)) != 35.0:
		_falhar("O catálogo não apresentou a fonte, a região e a chance-base do drop.")
		return

	var drops := [
		{"itemId":"couro_teste","familiaMaterialId":"couro","nome":"Couro de teste","categoria":"material","raridade":"comum","quantidade":2,"origemCriaturaId":"lobo_arcano_teste","chanceFinal":0.35},
		{"itemId":"couro_teste","familiaMaterialId":"couro","nome":"Couro de teste","categoria":"material","raridade":"comum","quantidade":3,"origemCriaturaId":"lobo_arcano_teste","chanceFinal":0.35},
		{"itemId":"couro_teste","familiaMaterialId":"couro","nome":"Couro de teste","categoria":"material","raridade":"comum","quantidade":1,"origemCriaturaId":"urso_arcano_teste","chanceFinal":0.125}
	]
	var criatura_lobo := {"id":"lobo_arcano_teste","nome":"Lobo Arcano","ecossistemaId":"floresta_arcana","bioma":"clareira_inicial","habitat":"clareira"}
	var criatura_urso := {"id":"urso_arcano_teste","nome":"Urso Arcano","ecossistemaId":"floresta_arcana","bioma":"mata_fechada","habitat":"mata_fechada"}
	SistemaDrops.anexar_metadados_origem(drops.slice(0, 2), criatura_lobo)
	SistemaDrops.anexar_metadados_origem(drops.slice(2, 3), criatura_urso)

	var id_encontro := "encontro_origem_" + sufixo
	var recompensa: Dictionary = repositorio.conceder_recompensa_encontro(uid, id_encontro, 0, drops, 100, 50)
	if not bool(recompensa.get("ok", false)):
		_falhar("O servidor recusou drops válidos de duas criaturas.")
		return

	var perfil: Dictionary = repositorio.carregar_ou_criar(uid)
	var inventario: Array = perfil.get("inventario", [])
	if inventario.size() != 2:
		_falhar("Materiais de criaturas diferentes foram agrupados e perderam a proveniência.")
		return

	var quantidades_por_origem := {}
	for item in inventario:
		quantidades_por_origem[str(item.get("origemCriaturaId", ""))] = int(item.get("quantidade", 0))
	if int(quantidades_por_origem.get("lobo_arcano_teste", 0)) != 5:
		_falhar("Drops repetidos da mesma criatura não foram empilhados corretamente.")
		return
	if int(quantidades_por_origem.get("urso_arcano_teste", 0)) != 1:
		_falhar("O material da segunda criatura perdeu sua origem.")
		return
	var lobo := inventario.filter(func(item: Dictionary) -> bool: return str(item.get("origemCriaturaId", "")) == "lobo_arcano_teste")
	var urso := inventario.filter(func(item: Dictionary) -> bool: return str(item.get("origemCriaturaId", "")) == "urso_arcano_teste")
	if lobo.size() != 1 or str(lobo[0].get("familiaMaterialId", "")) != "couro" or str(lobo[0].get("origemCriaturaNome", "")) != "Lobo Arcano" or str(lobo[0].get("origemBioma", "")) != "clareira_inicial" or float(lobo[0].get("chanceDropPercentual", -1.0)) != 35.0:
		_falhar("O inventário não preservou o nome, bioma ou chance do drop.")
		return
	if urso.size() != 1 or str(urso[0].get("familiaMaterialId", "")) != "couro" or str(urso[0].get("origemCriaturaNome", "")) != "Urso Arcano" or str(urso[0].get("origemBioma", "")) != "mata_fechada":
		_falhar("A segunda origem não preservou seus próprios metadados ecológicos.")
		return

	var repetida: Dictionary = Repositorio.new().conceder_recompensa_encontro(uid, id_encontro, 0, drops, 100, 50)
	var perfil_final: Dictionary = Repositorio.new().carregar_ou_criar(uid)
	if not bool(repetida.get("ok", false)) or not bool(repetida.get("duplicada", false)):
		_falhar("O recibo de encontro não impediu uma segunda entrega.")
		return
	if (perfil_final.get("inventario", []) as Array).size() != 2:
		_falhar("A retomada duplicou os materiais.")
		return

	print("OK: materiais preservam a origem da criatura e continuam idempotentes.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
