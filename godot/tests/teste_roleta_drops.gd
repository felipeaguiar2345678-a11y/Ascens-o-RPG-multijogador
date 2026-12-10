extends SceneTree

const SistemaDrops = preload("res://scripts/sistema_drops.gd")

func _initialize() -> void:
	var criatura := {
		"id": "criatura_teste_roleta",
		"tabelaDrops": [
			{"itemId":"gema_garantida","nome":"Gema garantida","categoria":"material","familiaMaterialId":"cristal","raridade":"comum","chance":1.0,"quantidadeMinima":2,"quantidadeMaxima":2},
			{"itemId":"ovo_impossivel","nome":"Ovo impossível","categoria":"ovo","raridade":"comum","chance":0.0,"quantidadeMinima":1,"quantidadeMaxima":1}
		]
	}
	if not SistemaDrops.validar_tabela(criatura["tabelaDrops"]):
		_falhar("A tabela de teste deveria ser válida.")
		return
	var tabela_criatura := [
		{"itemId":"osso_lobo","categoria":"material","familiaMaterialId":"osso","raridade":"comum","chance":0.4,"quantidadeMinima":1,"quantidadeMaxima":2},
		{"itemId":"couro_lobo","categoria":"material","familiaMaterialId":"couro","raridade":"comum","chance":0.3,"quantidadeMinima":1,"quantidadeMaxima":1},
		{"itemId":"presa_lobo","categoria":"material","familiaMaterialId":"presa","raridade":"incomum","chance":0.2,"quantidadeMinima":1,"quantidadeMaxima":1},
		{"itemId":"amuleto_lobo","categoria":"equipamento","raridade":"raro","chance":0.05,"quantidadeMinima":1,"quantidadeMaxima":1}
	]
	if not SistemaDrops.validar_tabela_criatura(tabela_criatura):
		_falhar("Uma tabela de criatura com três materiais e famílias distintas deveria ser válida.")
		return
	var sem_familia := tabela_criatura.duplicate(true)
	sem_familia[0].erase("familiaMaterialId")
	if SistemaDrops.validar_tabela_criatura(sem_familia):
		_falhar("Aceitou material sem família canônica.")
		return
	var familia_unica := tabela_criatura.duplicate(true)
	familia_unica[1]["familiaMaterialId"] = "osso"
	familia_unica[2]["familiaMaterialId"] = "osso"
	if SistemaDrops.validar_tabela_criatura(familia_unica):
		_falhar("Aceitou criatura com apenas uma família material.")
		return
	var id_repetido := tabela_criatura.duplicate(true)
	id_repetido[2]["itemId"] = id_repetido[0]["itemId"]
	if SistemaDrops.validar_tabela_criatura(id_repetido):
		_falhar("Aceitou IDs de drops repetidos na mesma criatura.")
		return
	var categoria_invalida := tabela_criatura.duplicate(true)
	categoria_invalida[3]["categoria"] = "recurso_desconhecido"
	if SistemaDrops.validar_tabela_criatura(categoria_invalida):
		_falhar("Aceitou uma categoria de drop que o contrato da criatura não permite.")
		return
	if not SistemaDrops.familia_compativel_com_parte("couro", "pele") or SistemaDrops.familia_compativel_com_parte("couro", "garras"):
		_falhar("A compatibilidade entre família material e origem anatômica está incorreta.")
		return
	var parte_invalida := tabela_criatura.duplicate(true)
	parte_invalida[0]["parteCorporal"] = "asa_inexistente"
	if SistemaDrops.validar_tabela_criatura(parte_invalida):
		_falhar("Aceitou uma parte corporal fora do vocabulário anatômico.")
		return
	var material_anatomico := {"itemId":"escama_teste","categoria":"material","familiaMaterialId":"escama","parteCorporal":"escamas","raridade":"comum","chance":1.0,"quantidadeMinima":1,"quantidadeMaxima":1}
	var resultado_danificado := SistemaDrops.resolver_tabela([material_anatomico], "fera_teste", {"semente":77,"partesDanificadas":["escamas"]})
	if resultado_danificado.size() != 1 or bool(resultado_danificado[0].get("obtido", true)) or str(resultado_danificado[0].get("parteCorporal", "")) != "escamas":
		_falhar("Material anatômico deveria ser preservado no recibo e não cair quando a parte foi danificada.")
		return
	var resultado_intacto := SistemaDrops.resolver_tabela([material_anatomico], "fera_teste", {"semente":77,"partesIntactas":["escamas"]})
	if resultado_intacto.size() != 1 or not bool(resultado_intacto[0].get("obtido", false)):
		_falhar("Parte corporal intacta deveria aplicar o bônus de chance ao material correspondente.")
		return
	var resultados := SistemaDrops.resolver_tabela(criatura["tabelaDrops"], "atividade_teste", {"semente":12345,"periodo":"dia"})
	if resultados.size() != 2:
		_falhar("A roleta não registrou todas as tentativas elegíveis.")
		return
	var sucesso: Dictionary = resultados[0]
	var falha: Dictionary = resultados[1]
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
	if recompensas_atividade.size() != 2 or str(recompensas_atividade[0].get("origemCriaturaId", "")) != "baú_teste":
		_falhar("A tabela universal não preservou a origem da atividade.")
		return
	if apenas_obtidos.size() != 1 or str(apenas_obtidos[0].get("itemId", "")) != "gema_garantida":
		_falhar("A função de compatibilidade não filtrou somente recompensas obtidas.")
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
	if tabela_ovo.size() != 1 or str(tabela_ovo[0].get("categoria", "")) != "ovo":
		_falhar("Classes não Invocador devem receber tentativa de ovo.")
		return
	if not tabela_invocador.is_empty():
		_falhar("Invocador não deve receber tentativa de ovo.")
		return
	print("TESTE DA ROLETA DE DROPS: probabilidades, proveniência, famílias e diversidade material aprovadas.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DA ROLETA DE DROPS: " + mensagem)
	quit(1)
