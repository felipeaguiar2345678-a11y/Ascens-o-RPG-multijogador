extends SceneTree

const SistemaDrops = preload("res://scripts/sistema_drops.gd")

func _initialize() -> void:
	var criatura := {
		"id": "criatura_teste_roleta",
		"tabelaDrops": [
			{"itemId":"gema_garantida","nome":"Gema garantida","categoria":"material","raridade":"comum","chance":1.0,"quantidadeMinima":2,"quantidadeMaxima":2},
			{"itemId":"ovo_impossivel","nome":"Ovo impossível","categoria":"ovo","raridade":"comum","chance":0.0,"quantidadeMinima":1,"quantidadeMaxima":1},
			{"itemId":"lamina_world_slime","nome":"Lâmina World do Slime","categoria":"equipamento","raridade":"world","chance":1.0,"quantidadeMinima":1,"quantidadeMaxima":1}
		]
	}
	if not SistemaDrops.validar_tabela(criatura["tabelaDrops"]):
		_falhar("A tabela de teste deveria ser válida.")
		return
	var resultados := SistemaDrops.resolver_tabela(criatura["tabelaDrops"], "atividade_teste", {"semente":12345,"periodo":"dia"})
	if resultados.size() != 3:
		_falhar("A roleta não registrou todas as tentativas elegíveis.")
		return
	var sucesso: Dictionary = resultados[0]
	var falha: Dictionary = resultados[1]
	var item_world: Dictionary = resultados[2]
	if not bool(item_world.get("obtido", false)) or str(item_world.get("raridade", "")) != "world":
		_falhar("A roleta rejeitou ou perdeu a raridade World.")
		return
	if not bool(sucesso.get("obtido", false)) or str(sucesso.get("resultadoVisual", "")) != "sucesso":
		_falhar("Uma recompensa com chance de 100% não foi concedida.")
		return
	if int(sucesso.get("quantidade", 0)) != 2:
		_falhar("A quantidade garantida não foi preservada.")
		return
	if bool(falha.get("obtido", true)) or str(falha.get("resultadoVisual", "")) != "falha":
		_falhar("Uma recompensa com chance de 0% foi concedida.")
		return
	if int(falha.get("quantidade", -1)) != 0:
		_falhar("Uma tentativa fracassada recebeu quantidade de item.")
		return
	var apenas_obtidos := SistemaDrops.gerar_drops(criatura, {"semente":12345,"periodo":"dia","classeId":"invocador"})
	var recompensas_atividade := SistemaDrops.resolver_tabela(criatura["tabelaDrops"], "baú_teste", {"semente":12345,"periodo":"dia"})
	if recompensas_atividade.size() != 3 or str(recompensas_atividade[0].get("origemCriaturaId", "")) != "baú_teste":
		_falhar("A tabela universal não preservou a origem da atividade.")
		return
	var encontrou_gema := false
	var encontrou_world := false
	for item_obtido in apenas_obtidos:
		encontrou_gema = encontrou_gema or str(item_obtido.get("itemId", "")) == "gema_garantida"
		encontrou_world = encontrou_world or str(item_obtido.get("itemId", "")) == "lamina_world_slime"
	if not encontrou_gema or not encontrou_world:
		_falhar("A função de compatibilidade não filtrou corretamente as recompensas obtidas, incluindo World.")
		return
	var criatura_ovo := {"id":"lobo_arcano_gerado","nome":"Lobo Arcano","rank":"D","raridade":"raro","vidaMaxima":400,"ataque":80,"defesa":40,"agilidade":60,"poderMagico":20,"especieId":"lobo_arcano","imagemId":"lobo_arcano_visual","habilidades":[{"id":"mordida_arcana"}]}
	var entrada_ovo := SistemaDrops.criar_entrada_ovo(criatura_ovo)
	if entrada_ovo.is_empty() or str(entrada_ovo.get("categoria", "")) != "ovo":
		_falhar("Criatura válida não gerou entrada de ovo.")
		return
	if not is_equal_approx(float(entrada_ovo.get("chance", 0.0)), 0.04):
		_falhar("Ovos de criaturas rank D devem ter chance-base de 4%.")
		return
	var modelo: Dictionary = entrada_ovo.get("modeloCompanheiro", {})
	if str(modelo.get("criaturaOrigemId", "")) != "lobo_arcano_gerado" or str(modelo.get("imagemId", "")) != "lobo_arcano_visual":
		_falhar("O ovo não preservou a origem e a identidade visual da criatura.")
		return
	var tabela_ovo := SistemaDrops.resolver_tentativas(criatura_ovo, {"semente":9876,"periodo":"dia","classeId":"guerreiro"})
	var tabela_invocador := SistemaDrops.resolver_tentativas(criatura_ovo, {"semente":9876,"periodo":"dia","classeId":"invocador"})
	if tabela_ovo.size() != 2 or str(tabela_ovo[0].get("categoria", "")) != "ovo":
		_falhar("Classes não Invocador devem receber tentativa de ovo e equipamento da criatura.")
		return
	if tabela_invocador.size() != 1 or str(tabela_invocador[0].get("categoria", "")) not in ["equipamento_gerado", "equipamento"]:
		_falhar("Invocador não deve receber ovo, mas deve receber tentativa de equipamento.")
		return
	var probabilidades_bau := {"comum":0.70,"raro":0.20,"epico":0.05}
	if not SistemaDrops.validar_probabilidades_bau(probabilidades_bau):
		_falhar("A tabela configurável de raridades do baú deveria ser válida.")
		return
	var raridade_bau_a := SistemaDrops.sortear_raridade_bau(probabilidades_bau, 44221)
	var raridade_bau_b := SistemaDrops.sortear_raridade_bau(probabilidades_bau, 44221)
	if raridade_bau_a != raridade_bau_b:
		_falhar("O servidor não reproduziu a mesma raridade de baú para a mesma semente.")
		return
	if not ["comum","raro","epico",""].has(raridade_bau_a):
		_falhar("A rolagem escolheu uma raridade de baú que não estava configurada.")
		return
	if SistemaDrops.sortear_raridade_bau({"comum":0.8,"raro":0.3}, 44221) != "":
		_falhar("A rolagem aceitou probabilidades cuja soma ultrapassa 100%.")
		return
	if SistemaDrops.sortear_raridade_bau({"comum":0.0,"raro":0.0}, 44221) != "":
		_falhar("A rolagem gerou baú mesmo quando todas as chances eram zero.")
		return
	var contexto_sem_bonus := {"semente":12345,"periodo":"dia"}
	var contexto_bonus_bau := {"semente":12345,"periodo":"dia","multiplicadorChanceBau":2.0}
	var tabela_bonus := [{"itemId":"teste_bau","nome":"Teste","categoria":"material","raridade":"comum","chance":0.25,"quantidadeMinima":1,"quantidadeMaxima":1}]
	var resultado_sem_bonus := SistemaDrops.resolver_tabela(tabela_bonus, "criatura_bau", contexto_sem_bonus)
	var resultado_com_bonus := SistemaDrops.resolver_tabela(tabela_bonus, "criatura_bau", contexto_bonus_bau)
	if not is_equal_approx(float(resultado_sem_bonus[0].get("chanceFinal", 0.0)), 0.25) or not is_equal_approx(float(resultado_com_bonus[0].get("chanceFinal", 0.0)), 0.5):
		_falhar("O multiplicador configurável do baú não foi aplicado às rolagens individuais.")
		return
	print("TESTE DA ROLETA DE DROPS: sucessos, falhas, probabilidades, elegibilidade de raridade do baú e bônus individual aprovados.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DA ROLETA DE DROPS: " + mensagem)
	quit(1)
