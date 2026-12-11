extends SceneTree

const Combate = preload("res://scripts/sistema_combate_cooperativo.gd")
const Repositorio = preload("res://scripts/repositorio_personagem_servidor.gd")
const Drops = preload("res://scripts/sistema_drops.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var estado := {
		"status":Combate.VITORIA,
		"participantes":[
			{"uid":"uid-recompensa-a","danoCausado":12,"vida":0,"conectado":false,"elegivelRecompensas":true},
			{"uid":"uid-recompensa-b","danoCausado":40,"vida":25,"conectado":true,"elegivelRecompensas":true},
			{"uid":"uid-recompensa-c","danoCausado":20,"vida":10,"conectado":true,"elegivelRecompensas":true}
		]
	}
	var distribuicao: Array = Combate.calcular_distribuicao_recompensas(estado, 101)
	if distribuicao.size() != 3:
		_falhar("Não calculou a distribuição de recompensa para os três integrantes.")
		return
	if int(distribuicao[0].get("experiencia", -1)) != 34 or int(distribuicao[1].get("experiencia", -1)) != 34 or int(distribuicao[2].get("experiencia", -1)) != 33:
		_falhar("A experiência não foi dividida igualmente com o restante distribuído de forma determinística.")
		return
	if not bool(distribuicao[0].get("receberDrops", false)) or not bool(distribuicao[1].get("receberDrops", false)) or not bool(distribuicao[2].get("receberDrops", false)):
		_falhar("Todos os participantes devem receber drops quando a equipe vence, inclusive quem foi derrotado durante a luta.")
		return
	var estado_com_inelegivel := estado.duplicate(true)
	estado_com_inelegivel["participantes"][1]["elegivelRecompensas"] = false
	var distribuicao_inelegivel: Array = Combate.calcular_distribuicao_recompensas(estado_com_inelegivel, 90)
	if distribuicao_inelegivel.size() != 3 or bool(distribuicao_inelegivel[1].get("receberDrops", true)):
		_falhar("O cálculo deve respeitar a elegibilidade individual para drops.")
		return
	var tabela_teste := [
		{"itemId":"material_teste_cooperativo","nome":"Material de teste","categoria":"material","raridade":"comum","chance":0.5,"quantidadeMinima":1,"quantidadeMaxima":3}
	]
	var semente_encontro := int("encontro-recompensa-teste".hash()) & 0x7fffffff
	var rolagem_inicial: Array = Drops.resolver_tabela(tabela_teste, "criatura_teste", {"semente":semente_encontro})
	var rolagem_repetida: Array = Drops.resolver_tabela(tabela_teste, "criatura_teste", {"semente":semente_encontro})
	if rolagem_inicial != rolagem_repetida:
		_falhar("A mesma batalha gerou resultados de drop diferentes ao repetir a rolagem.")
		return
	var repositorio = Repositorio.new()
	var sufixo := str(Time.get_ticks_usec())
	var uids := ["ci_recompensa_a_" + sufixo, "ci_recompensa_b_" + sufixo, "ci_recompensa_c_" + sufixo]
	for i in range(3):
		var criado: Dictionary = repositorio.criar_personagem(uids[i], "Teste Coop %d" % (i + 1), "masculino", "masc_cabelo_curto", "humano", "guerreiro")
		if criado.is_empty():
			_falhar("Não criou um perfil para testar as recompensas.")
			return
	var id_encontro := "encontro-recompensa-" + sufixo
	var drop_garantido := [{"itemId":"material_teste_cooperativo","nome":"Material de teste","categoria":"material","raridade":"comum","quantidade":2,"origemCriaturaId":"criatura_teste"}]
	# Simula uma interrupção depois de apenas dois integrantes receberem a recompensa.
	for i in range(2):
		var drops_parciais: Array = drop_garantido if bool(distribuicao[i].get("receberDrops", false)) else []
		var parcial: Dictionary = repositorio.conceder_recompensa_encontro(uids[i], id_encontro, int(distribuicao[i].get("experiencia", 0)), drops_parciais, 80, 20)
		if not bool(parcial.get("ok", false)) or bool(parcial.get("duplicada", true)):
			_falhar("Não persistiu a etapa parcial de recompensas.")
			return
	# Um novo objeto de repositório representa a retomada após reinício do servidor.
	var repositorio_recuperado = Repositorio.new()
	for i in range(3):
		var drops: Array = drop_garantido if bool(distribuicao[i].get("receberDrops", false)) else []
		var concessao: Dictionary = repositorio_recuperado.conceder_recompensa_encontro(uids[i], id_encontro, int(distribuicao[i].get("experiencia", 0)), drops, 80, 20)
		if not bool(concessao.get("ok", false)):
			_falhar("Não retomou a liquidação parcial das recompensas.")
			return
		if i < 2 and not bool(concessao.get("duplicada", false)):
			_falhar("A recuperação reaplicou recompensa já confirmada.")
			return
		if i == 2 and bool(concessao.get("duplicada", true)):
			_falhar("A recuperação não concluiu a recompensa que estava pendente.")
			return
		var perfil: Dictionary = repositorio_recuperado.carregar_ou_criar(uids[i])
		if int(perfil.get("experiencia", -1)) != int(distribuicao[i].get("experiencia", 0)):
			_falhar("A experiência individual não foi persistida corretamente.")
			return
		var inventario: Array = perfil.get("inventario", [])
		var deve_receber := bool(distribuicao[i].get("receberDrops", false))
		if deve_receber and (inventario.size() != 1 or int(inventario[0].get("quantidade", 0)) != 2):
			_falhar("Um participante elegível não recebeu exatamente o drop garantido.")
			return
		if not deve_receber and not inventario.is_empty():
			_falhar("Um participante inelegível recebeu o drop.")
			return
		var perfil_final: Dictionary = repositorio_recuperado.carregar_ou_criar(uids[i])
		if int(perfil_final.get("experiencia", -1)) != int(distribuicao[i].get("experiencia", 0)) or (perfil_final.get("inventario", []) as Array).size() != inventario.size():
			_falhar("A retomada duplicou XP ou itens.") 
			return
	var dados_equipamento := {
		"id":"gerado_slime_gelatina_arma_world_n5_s999",
		"nome":"World: Espada Gelatinosa",
		"raridade":"world",
		"dano":30,
		"materialOrigem":"gel viscoso de slime",
		"familiaVisual":"gel_translucido",
		"propriedadesAnatomicas":{"elasticidade":3.1,"viscosidade":2.48,"translucidez":true}
	}
	var drop_equipamento := [{
		"itemId":str(dados_equipamento.get("id", "")),
		"nome":str(dados_equipamento.get("nome", "")),
		"categoria":"equipamento",
		"raridade":"world",
		"quantidade":1,
		"origemCriaturaId":"slime_azul",
		"dadosEquipamento":dados_equipamento
	}]
	var uid_equipamento_direto := "ci_equip_direto_" + sufixo
	if repositorio_recuperado.criar_personagem(uid_equipamento_direto, "Teste Equipamento Direto", "masculino", "masc_cabelo_curto", "humano", "guerreiro").is_empty():
		_falhar("Não criou perfil para testar persistência de equipamento direto.")
		return
	if not repositorio_recuperado.conceder_drops(uid_equipamento_direto, drop_equipamento):
		_falhar("Não concedeu equipamento World pelo fluxo direto de drops.")
		return
	var perfil_equipamento_direto: Dictionary = repositorio_recuperado.carregar_ou_criar(uid_equipamento_direto)
	var inventario_direto: Array = perfil_equipamento_direto.get("inventario", [])
	if inventario_direto.size() != 1 or str(inventario_direto[0].get("dadosEquipamento", {}).get("materialOrigem", "")) != "gel viscoso de slime":
		_falhar("O inventário não persistiu os dados anatômicos do equipamento gerado.")
		return
	var uid_equipamento_coop := "ci_equip_coop_" + sufixo
	if repositorio_recuperado.criar_personagem(uid_equipamento_coop, "Teste Equipamento Coop", "masculino", "masc_cabelo_curto", "humano", "guerreiro").is_empty():
		_falhar("Não criou perfil para testar persistência cooperativa de equipamento.")
		return
	var concessao_equipamento_coop := repositorio_recuperado.conceder_recompensa_encontro(uid_equipamento_coop, "encontro-equip-" + sufixo, 0, drop_equipamento, 100, 50)
	if not bool(concessao_equipamento_coop.get("ok", false)):
		_falhar("Não concedeu equipamento World no fluxo de combate cooperativo.")
		return
	var perfil_equipamento_coop: Dictionary = repositorio_recuperado.carregar_ou_criar(uid_equipamento_coop)
	var inventario_coop: Array = perfil_equipamento_coop.get("inventario", [])
	if inventario_coop.size() != 1 or str(inventario_coop[0].get("dadosEquipamento", {}).get("familiaVisual", "")) != "gel_translucido":
		_falhar("A recompensa cooperativa perdeu os dados visuais do equipamento.")
		return
	# A penalidade de derrota também precisa ser idempotente após uma retomada.
	var uid_derrota := "ci_recompensa_derrota_" + sufixo
	var perfil_derrota: Dictionary = repositorio_recuperado.criar_personagem(uid_derrota, "Teste Derrota", "masculino", "masc_cabelo_curto", "humano", "guerreiro")
	if perfil_derrota.is_empty():
		_falhar("Não criou o perfil para testar a penalidade de derrota.")
		return
	perfil_derrota["experiencia"] = 200
	if not repositorio_recuperado.salvar(uid_derrota, perfil_derrota):
		_falhar("Não preparou a experiência inicial do teste de derrota.")
		return
	var id_derrota := "derrota-cooperativa-" + sufixo
	var primeira_penalidade: Dictionary = repositorio_recuperado.processar_derrota_cooperativa(uid_derrota, id_derrota)
	var segunda_penalidade: Dictionary = Repositorio.new().processar_derrota_cooperativa(uid_derrota, id_derrota)
	var perfil_apos_derrota: Dictionary = repositorio_recuperado.carregar_ou_criar(uid_derrota)
	if not bool(primeira_penalidade.get("ok", false)) or bool(primeira_penalidade.get("duplicada", true)):
		_falhar("A primeira derrota cooperativa não foi registrada.")
		return
	if not bool(segunda_penalidade.get("ok", false)) or not bool(segunda_penalidade.get("duplicada", false)):
		_falhar("A repetição da derrota não foi reconhecida como duplicada.")
		return
	if int(perfil_apos_derrota.get("experiencia", -1)) != 100:
		_falhar("A repetição da derrota aplicou a perda de experiência mais de uma vez.")
		return
	# Simula interrupção no meio da derrota total: o primeiro membro já foi
	# penalizado, o segundo ainda não. A retomada deve concluir só o pendente.
	var uid_derrota_a := "ci_derrota_parcial_a_" + sufixo
	var uid_derrota_b := "ci_derrota_parcial_b_" + sufixo
	for dados_perfil in [{"uid":uid_derrota_a,"xp":200},{"uid":uid_derrota_b,"xp":300}]:
		var perfil_parcial: Dictionary = repositorio_recuperado.criar_personagem(str(dados_perfil["uid"]), "Teste Retomada", "masculino", "masc_cabelo_curto", "humano", "guerreiro")
		if perfil_parcial.is_empty():
			_falhar("Não criou perfil para testar retomada parcial da derrota.")
			return
		perfil_parcial["experiencia"] = int(dados_perfil["xp"])
		if not repositorio_recuperado.salvar(str(dados_perfil["uid"]), perfil_parcial):
			_falhar("Não preparou perfil para testar retomada parcial da derrota.")
			return
	var id_derrota_parcial := "derrota-parcial-" + sufixo
	var penalidade_a_inicial: Dictionary = repositorio_recuperado.processar_derrota_cooperativa(uid_derrota_a, id_derrota_parcial)
	if not bool(penalidade_a_inicial.get("ok", false)) or bool(penalidade_a_inicial.get("duplicada", true)):
		_falhar("Não registrou o primeiro membro antes da interrupção simulada.")
		return
	var repositorio_derrota_recuperado = Repositorio.new()
	var penalidade_a_retomada: Dictionary = repositorio_derrota_recuperado.processar_derrota_cooperativa(uid_derrota_a, id_derrota_parcial)
	var penalidade_b_retomada: Dictionary = repositorio_derrota_recuperado.processar_derrota_cooperativa(uid_derrota_b, id_derrota_parcial)
	if not bool(penalidade_a_retomada.get("ok", false)) or not bool(penalidade_a_retomada.get("duplicada", false)):
		_falhar("A retomada reaplicou a penalidade do primeiro membro.")
		return
	if not bool(penalidade_b_retomada.get("ok", false)) or bool(penalidade_b_retomada.get("duplicada", true)):
		_falhar("A retomada não aplicou a penalidade que estava pendente.")
		return
	var perfil_a_final: Dictionary = repositorio_derrota_recuperado.carregar_ou_criar(uid_derrota_a)
	var perfil_b_final: Dictionary = repositorio_derrota_recuperado.carregar_ou_criar(uid_derrota_b)
	if int(perfil_a_final.get("experiencia", -1)) != 100 or int(perfil_b_final.get("experiencia", -1)) != 150:
		_falhar("A retomada parcial deixou experiência inconsistente ou aplicou penalidade duplicada.")
		return
	print("OK: XP e drops para todos os participantes após vitória, incluindo derrotados, com retomada idempotente.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
