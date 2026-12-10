extends SceneTree

const COMBATE = preload("res://scripts/sistema_combate.gd")
const LUNAR = preload("res://scripts/sistema_ecologia_lunar.gd")
const VisualCriatura = preload("res://scripts/criatura_errante_visual.gd")
const PalcoCombate = preload("res://scripts/palco_combate.gd")

var _falhou := false

func _initialize() -> void:
	_validar_catalogo_por_fenomeno()
	_validar_telegrago_e_resolucao()
	_validar_fases_do_chefe()
	_validar_identidade_tatica_por_fenomeno()
	_validar_perfis_de_arena()
	_validar_barra_de_quebra()
	_validar_quebra_seletiva_por_poder()
	_validar_integracao_palco_quebra()
	_validar_familias_anatomicas_quebra()
	if _falhou:
		quit(1)
		return
	print("OK: padrões lunares, telegráficos, fases e ruptura seletiva.")
	quit(0)


func _validar_familias_anatomicas_quebra() -> void:
	var perfis := [
		{"dados":{"especieId":"aranha_gigante","tipoCorpo":"aracnideo"},"esperado":"inseto"},
		{"dados":{"especieId":"wyvern","tipoCorpo":"reptiliano"},"esperado":"reptil"},
		{"dados":{"especieId":"ave_lunar","tipoCorpo":"alado"},"esperado":"ave"},
		{"dados":{"especieId":"golem_cristal","tipoCorpo":"mineral"},"esperado":"mineral"},
		{"dados":{"especieId":"slime_ancestral","tipoCorpo":"gelatinoso"},"esperado":"gelatinoso"},
		{"dados":{"especieId":"fungo_colossal","tipoCorpo":"vegetal"},"esperado":"vegetal_fungico"},
		{"dados":{"especieId":"sapo_trovao","tipoCorpo":"anfibio"},"esperado":"anfibio"},
		{"dados":{"especieId":"lobo_arcano","tipoCorpo":"quadrupede"},"esperado":"quadrupede"}
	]
	for perfil in perfis:
		var familia := VisualCriatura.obter_familia_visual_dados(perfil.dados)
		if familia != str(perfil.esperado):
			_falhar("Família anatômica incorreta para a ruptura: esperado %s, recebido %s." % [perfil.esperado, familia])
			return

func _validar_catalogo_por_fenomeno() -> void:
	for evento_id in LUNAR.PERFIS_LUNARES.keys():
		var perfil: Dictionary = LUNAR.PERFIS_LUNARES[evento_id]
		var contexto := {"noturno":true,"periodo":"noite","eventosAtivos":[str(evento_id)]}
		var criaturas: Array = LUNAR.listar_criaturas_lunares(str(perfil.ecossistemas[0]),str(perfil.biomas[0]),contexto)
		if criaturas.size() != 4:
			_falhar("Fenômeno deve oferecer três espécies e um chefe: "+str(evento_id))
			return
		for criatura in criaturas:
			var padroes: Array = criatura.get("padroesAtaque",[])
			if padroes.size() < 2:
				_falhar("Criatura lunar sem padrões de ataque utilizáveis: "+str(criatura.get("id","")))
				return
			for padrao in padroes:
				if not padrao is Dictionary or str(padrao.get("aviso","")).is_empty() or float(padrao.get("danoMultiplicador",0.0)) < 1.0:
					_falhar("Padrão lunar precisa ter telegráfico e multiplicador válido.")
					return

func _validar_telegrago_e_resolucao() -> void:
	var inimigo := {
		"id":"teste_lunar",
		"nome":"Predador Lunar",
		"vida":1000,
		"vidaMaxima":1000,
		"rank":"SS",
		"ataque":100,
		"poderMagico":0,
		"mana":0,
		"padroesAtaque":[{"id":"rasgo_lunar","nome":"Rasgo Lunar","danoMultiplicador":1.5,"aviso":"O predador prepara um rasgo luminoso!","parteAtaque":"nucleo","animacaoId":"lunar_rasgo"}],
		"turnoAtaqueEspecial":0
	}
	var historico: Array = []
	var primeiro: Dictionary = COMBATE._obter_ataque_especial_para_impacto(inimigo,historico)
	if bool(primeiro.get("preparando",false)):
		_falhar("Ataque especial não deve ignorar o intervalo inicial.")
		return
	var segundo: Dictionary = COMBATE._obter_ataque_especial_para_impacto(inimigo,historico)
	if not bool(segundo.get("preparando",false)) or str(segundo.get("id","")) != "rasgo_lunar":
		_falhar("Ataque especial não foi anunciado no turno previsto.")
		return
	if historico.is_empty() or not str(historico.back()).contains("prepara"):
		_falhar("O jogador não recebeu aviso antes do golpe.")
		return
	inimigo["ataqueEspecialPreparando"] = segundo.duplicate(true)
	var terceiro: Dictionary = COMBATE._obter_ataque_especial_para_impacto(inimigo,historico)
	if bool(terceiro.get("preparando",true)) or str(terceiro.get("id","")) != "rasgo_lunar":
		_falhar("O golpe anunciado não foi resolvido após a janela defensiva.")
		return

func _validar_fases_do_chefe() -> void:
	var chefe := {
		"id":"chefe_lunar_teste",
		"nome":"Soberano do Véu",
		"vida":650,
		"vidaMaxima":1000,
		"rank":"SSS",
		"ataque":200,
		"poderMagico":0,
		"mana":0,
		"chefeMundial":true,
		"eventoCelesteExclusivo":"lua_negra",
		"faseLunarChefe":1,
		"padroesAtaque":[{"id":"corte_do_veu","nome":"Corte do Véu","danoMultiplicador":1.5,"aviso":"O véu se abre!","parteAtaque":"nucleo"}],
		"turnoAtaqueEspecial":0
	}
	var historico: Array = []
	COMBATE._obter_ataque_especial_para_impacto(chefe,historico)
	if int(chefe.get("faseLunarChefe",1)) != 2:
		_falhar("Chefe não entrou na segunda fase ao perder 35% da vida.")
		return
	chefe["vida"] = 300
	COMBATE._obter_ataque_especial_para_impacto(chefe,historico)
	if int(chefe.get("faseLunarChefe",1)) != 3:
		_falhar("Chefe não entrou na fase final abaixo de 35% da vida.")
		return
	if not historico.any(func(item): return str(item).contains("Apogeu")):
		_falhar("Transição para a fase final não foi anunciada.")
		return

func _validar_identidade_tatica_por_fenomeno() -> void:
	var perfis_esperados := {
		"lua_cheia":["rastreador","anti_esquiva"],
		"superlua":["impacto","anti_defesa"],
		"lua_azul":["interrupcao","anti_magia"],
		"aurora_arcana":["perseguicao","anti_esquiva"],
		"lua_negra":["area","anti_esquiva"],
		"lua_de_sangue":["quebra_guarda","anti_defesa"],
		"eclipse":["anti_magia","anti_magia"],
		"chuva_de_estrelas":["impacto","anti_defesa"]
	}
	for evento_id in perfis_esperados:
		var perfil: Dictionary = LUNAR.PERFIS_LUNARES[evento_id]
		var contexto := {"noturno":true,"periodo":"noite","eventosAtivos":[evento_id]}
		var criaturas: Array = LUNAR.listar_criaturas_lunares(str(perfil.ecossistemas[0]),str(perfil.biomas[0]),contexto)
		var chefe: Dictionary = criaturas.back()
		var padroes: Array = chefe.get("padroesAtaque",[])
		if padroes.is_empty():
			_falhar("Chefe lunar sem padrões táticos: "+evento_id)
			return
		var padrao: Dictionary = padroes[0]
		if int(padrao.get("turnosCarga", 0)) < (3 if evento_id == "eclipse" else 2):
			_falhar("Chefe lunar não recebeu uma janela de ruptura prolongada: "+evento_id)
			return
		if int(padrao.get("resistenciaQuebra", 0)) <= 0:
			_falhar("Chefe lunar sem resistência configurada para a barra de ruptura: "+evento_id)
			return
		if str(padrao.get("perfilTatico","")) != str(perfis_esperados[evento_id][0]):
			_falhar("Perfil tático incorreto para "+evento_id)
			return
		var tags: Array = padrao.get("tagsTaticas",[])
		if not tags.has(str(perfis_esperados[evento_id][1])):
			_falhar("Chefe não recebeu a resposta tática esperada: "+evento_id)
			return
		var acao_contrariada := COMBATE.ACAO_ESQUIVAR if str(perfis_esperados[evento_id][1]) == "anti_esquiva" else (COMBATE.ACAO_DEFENDER if str(perfis_esperados[evento_id][1]) == "anti_defesa" else COMBATE.ACAO_MAGIA)
		var criatura_memoria := {"memoriaTaticaJogador":{"acoesRecentes":[acao_contrariada,acao_contrariada,acao_contrariada]}}
		if float(COMBATE._obter_bonus_tatico_ataque(criatura_memoria,padrao)) <= 0.0:
			_falhar("O chefe não reconheceu o hábito repetido do jogador: "+evento_id)
			return
		if padroes.size() > 1 and float(COMBATE._obter_bonus_tatico_ataque(criatura_memoria,padroes[1])) != 0.0:
			_falhar("O contra-ataque deve ser exclusivo do golpe-assinatura: "+evento_id)
			return


func _validar_perfis_de_arena() -> void:
	var ids_arena: Array = []
	for evento_id in LUNAR.PERFIS_LUNARES.keys():
		var arena: Dictionary = LUNAR.obter_perfil_arena_lunar(str(evento_id))
		for campo in ["id", "tema", "perigo", "sinal", "contrajogo", "alvo"]:
			if str(arena.get(campo, "")).is_empty():
				_falhar("Arena lunar sem campo obrigatório " + campo + ": " + str(evento_id))
				return
		if int(arena.get("duracaoAvisoTurnos", 0)) < 1:
			_falhar("Perigo de arena precisa de aviso prévio: " + str(evento_id))
			return
		if ids_arena.has(str(arena.id)):
			_falhar("Duas luas compartilham a mesma identidade de arena: " + str(evento_id))
			return
		ids_arena.append(str(arena.id))
		var perfil: Dictionary = LUNAR.PERFIS_LUNARES[evento_id]
		var contexto := {"noturno": true, "periodo": "noite", "eventosAtivos": [str(evento_id)]}
		var criaturas: Array = LUNAR.listar_criaturas_lunares(str(perfil.ecossistemas[0]), str(perfil.biomas[0]), contexto)
		if criaturas.is_empty() or criaturas.back().get("perfilArenaLunar", {}).get("id", "") != arena.id:
			_falhar("Chefe não recebeu o contrato da arena correspondente: " + str(evento_id))
			return
		var chefe: Dictionary = criaturas.back().duplicate(true)
		chefe["turnoAtaqueEspecial"] = 1
		var historico: Array = []
		var telegrago: Dictionary = COMBATE._obter_ataque_especial_para_impacto(chefe, historico)
		if not bool(telegrago.get("preparando", false)) or str(telegrago.get("perfilArenaLunar", {}).get("id", "")) != str(arena.id):
			_falhar("O aviso de combate não transportou o perfil de arena: " + str(evento_id))
			return
		if int(telegrago.get("turnosCarga", 0)) < (3 if evento_id == "eclipse" else 2) or int(telegrago.get("resistenciaQuebra", 0)) <= 0:
			_falhar("O telegráfico do chefe não transportou a duração e a resistência da barra: " + str(evento_id))
			return


func _validar_barra_de_quebra() -> void:
	var chefe := {"id":"chefe_barra","nome":"Chefe de Teste","rank":"SS","vida":1000,"vidaMaxima":1000,"ataque":100,"mana":0,"padroesAtaque":[]}
	var especial := {"id":"impacto_carregado","nome":"Impacto Carregado","multiplicador":2.0,"preparando":true,"permiteQuebra":true,"resistenciaQuebra":80,"turnosCarga":1}
	var barra: Dictionary = COMBATE._iniciar_barra_quebra(especial, chefe)
	if int(barra.get("barraQuebraMaxima", 0)) <= 0 or int(barra.get("barraQuebraAtual", 0)) != int(barra.get("barraQuebraMaxima", -1)):
		_falhar("Ataque carregado não iniciou sua barra de ruptura.")
		return
	chefe["ataqueEspecialPreparando"] = barra
	var historico: Array = []
	var barra_antes_dano_zero := int(chefe["ataqueEspecialPreparando"].get("barraQuebraAtual", 0))
	COMBATE._aplicar_dano_barra_quebra(chefe, 0, historico)
	if int(chefe["ataqueEspecialPreparando"].get("barraQuebraAtual", -1)) != barra_antes_dano_zero or not historico.is_empty():
		_falhar("Dano zero não pode reduzir a barra nem gerar evento de ruptura.")
		return
	COMBATE._aplicar_dano_barra_quebra(chefe, 1000, historico)
	if int(chefe["ataqueEspecialPreparando"].get("barraQuebraAtual", 1)) != 0:
		_falhar("Dano suficiente não quebrou a barra de preparação.")
		return
	var resolucao: Dictionary = COMBATE._obter_ataque_especial_para_impacto(chefe, historico)
	if not bool(resolucao.get("interrompido", false)) or chefe.has("ataqueEspecialPreparando"):
		_falhar("Ataque com barra quebrada não foi cancelado.")
		return
	if not historico.any(func(item): return str(item).contains("interrompido")):
		_falhar("Interrupção não foi comunicada no histórico de combate.")
		return
	var evento_gerado: Variant = resolucao.get("eventoQuebraVisual", null)
	if not evento_gerado is Dictionary or evento_gerado.is_empty():
		_falhar("A interrupção não gerou o evento visual autoritativo de ruptura.")
		return
	if int(evento_gerado.get("criadoEmUnixMs", 0)) <= 0:
		_falhar("O evento de ruptura não registrou o instante autoritativo de criação.")
		return
	if str(evento_gerado.get("eventoId", "")).is_empty() or str(evento_gerado.get("estilo", "")) != "debatendo_chao" or float(evento_gerado.get("duracao", 0.0)) <= 0.0:
		_falhar("O evento de ruptura precisa transportar ID único, estilo de queda e duração válida.")
		return
	if chefe.get("eventoQuebraVisual", {}) != evento_gerado:
		_falhar("O evento retornado pelo combate divergiu do evento persistido na criatura.")
		return
	var visual_quebra := VisualCriatura.new()
	visual_quebra.configurar_visual_combate(chefe, 1.0)
	if not visual_quebra.reagir_a_quebra(evento_gerado):
		_falhar("A criatura visual não aceitou o evento produzido pelo combate.")
		visual_quebra.free()
		return
	if str(visual_quebra.get("_estilo_queda_visual")) != "debatendo_chao" or float(visual_quebra.get("_tempo_quebra_visual")) <= 0.0:
		_falhar("O evento real do combate não iniciou a reação de queda e debate.")
		visual_quebra.free()
		return
	var tempo_evento_recebido := float(visual_quebra.get("_tempo_quebra_visual"))
	if visual_quebra.reagir_a_quebra(evento_gerado) or not is_equal_approx(float(visual_quebra.get("_tempo_quebra_visual")), tempo_evento_recebido):
		_falhar("A repetição do evento autoritativo reiniciou a animação de ruptura.")
		visual_quebra.free()
		return
	visual_quebra.free()
	var agora_quebra_ms := int(Time.get_unix_time_from_system() * 1000.0)
	var evento_recente: Dictionary = evento_gerado.duplicate(true)
	evento_recente["eventoId"] = "teste_palco_quebra_atrasada"
	evento_recente["criadoEmUnixMs"] = agora_quebra_ms - 1000
	var visual_atrasado := VisualCriatura.new()
	visual_atrasado.configurar_visual_combate(chefe, 1.0)
	if not visual_atrasado.reagir_a_quebra(evento_recente):
		_falhar("O cliente rejeitou uma ruptura recente recebida com atraso.")
		visual_atrasado.free()
		return
	var tempo_restante_atrasado := float(visual_atrasado.get("_tempo_quebra_visual"))
	if tempo_restante_atrasado >= float(evento_recente.get("duracao", 0.0)) or tempo_restante_atrasado <= 0.0:
		_falhar("A ruptura atrasada não iniciou com apenas o tempo restante.")
		visual_atrasado.free()
		return
	visual_atrasado.free()
	var evento_expirado: Dictionary = evento_gerado.duplicate(true)
	evento_expirado["eventoId"] = "teste_palco_quebra_expirada"
	evento_expirado["criadoEmUnixMs"] = agora_quebra_ms - int(float(evento_expirado.get("duracao", 2.4)) * 1000.0) - 250
	var visual_expirado := VisualCriatura.new()
	visual_expirado.configurar_visual_combate(chefe, 1.0)
	if visual_expirado.reagir_a_quebra(evento_expirado) or float(visual_expirado.get("_tempo_quebra_visual")) > 0.0:
		_falhar("Uma reconexão reproduziu uma ruptura cujo tempo já expirou.")
		visual_expirado.free()
		return
	visual_expirado.free()
	var impossivel := COMBATE._iniciar_barra_quebra({"id":"suprema_inevitavel","naoInterrompivel":true}, chefe)
	if int(impossivel.get("barraQuebraMaxima", -1)) != 0:
		_falhar("Ataque marcado como não interrompível recebeu barra de ruptura.")
	var alvo_pet := {"id":"alvo_pet","nome":"Alvo do Companheiro","vida":1000,"vidaMaxima":1000,"defesa":0,"rank":"SS","ataqueEspecialPreparando":COMBATE._iniciar_barra_quebra({"id":"golpe_carregado","nome":"Golpe Carregado","permiteQuebra":true,"resistenciaQuebra":120}, chefe)}
	var estado_pet := {"jogador":{"nome":"Invocador","vida":100,"vidaMaxima":100},"invocacao":{"id":"pet_teste","nome":"Lobo Companheiro","ativa":true,"vida":200,"ataque":100,"nivel":10,"mana":0,"habilidades":[]},"modoCompanheiro":"agressivo","ordemCompanheiro":"","contadorTurnosCompanheiro":0,"cargaCombo":0}
	var barra_pet_antes := int(alvo_pet["ataqueEspecialPreparando"]["barraQuebraAtual"])
	var rng_pet := RandomNumberGenerator.new()
	rng_pet.seed = 17
	alvo_pet = COMBATE._ataque_automatico_invocacao(estado_pet, alvo_pet, historico, rng_pet)
	if int(alvo_pet["ataqueEspecialPreparando"].get("barraQuebraAtual", barra_pet_antes)) >= barra_pet_antes:
		_falhar("Ataque básico do companheiro não contribuiu para romper a carga.")
		return
	var alvo_habilidade_pet := {"id":"alvo_pet_habilidade","nome":"Alvo da Habilidade","vida":1000,"vidaMaxima":1000,"defesa":0,"rank":"SS","ataqueEspecialPreparando":COMBATE._iniciar_barra_quebra({"id":"golpe_carregado","nome":"Golpe Carregado","permiteQuebra":true,"resistenciaQuebra":120}, chefe)}
	var estado_habilidade_pet := {"jogador":{"nome":"Invocador","vida":100,"vidaMaxima":100},"invocacao":{"id":"pet_habilidade","nome":"Lobo Arcano","ativa":true,"vida":200,"ataque":100,"poderMagico":60,"nivel":10,"mana":30,"habilidades":[{"id":"rasgo","nome":"Rasgo Arcano","categoria":"fisica","custoMana":0,"multiplicadorDano":1.5}]},"modoCompanheiro":"agressivo","ordemCompanheiro":"habilidade","contadorTurnosCompanheiro":0,"cargaCombo":0}
	var barra_habilidade_antes := int(alvo_habilidade_pet["ataqueEspecialPreparando"]["barraQuebraAtual"])
	alvo_habilidade_pet = COMBATE._ataque_automatico_invocacao(estado_habilidade_pet, alvo_habilidade_pet, historico, rng_pet)
	if int(alvo_habilidade_pet["ataqueEspecialPreparando"].get("barraQuebraAtual", barra_habilidade_antes)) >= barra_habilidade_antes:
		_falhar("Habilidade ofensiva do companheiro não contribuiu para romper a carga.")
		return
	var chefe_multiturno := chefe.duplicate(true)
	chefe_multiturno.erase("ataqueEspecialPreparando")
	var especial_longo := {"id":"suprema_lunar","nome":"Suprema Lunar","multiplicador":2.5,"preparando":true,"permiteQuebra":true,"resistenciaQuebra":150,"turnosCarga":2}
	chefe_multiturno["ataqueEspecialPreparando"] = COMBATE._iniciar_barra_quebra(especial_longo, chefe_multiturno)
	var primeiro_avanco: Dictionary = COMBATE._obter_ataque_especial_para_impacto(chefe_multiturno, historico)
	if not bool(primeiro_avanco.get("preparando", false)) or int(chefe_multiturno["ataqueEspecialPreparando"].get("turnosCargaRestantes", 0)) != 1:
		_falhar("Ataque de dois turnos não manteve a preparação durante a primeira rodada.")
		return
	var barra_preservada := int(chefe_multiturno["ataqueEspecialPreparando"].get("barraQuebraAtual", 0))
	if barra_preservada != int(chefe_multiturno["ataqueEspecialPreparando"].get("barraQuebraMaxima", -1)):
		_falhar("A barra de ruptura foi reiniciada durante a carga prolongada.")
		return
	var segunda_resolucao: Dictionary = COMBATE._obter_ataque_especial_para_impacto(chefe_multiturno, historico)
	if bool(segunda_resolucao.get("preparando", false)) or str(segunda_resolucao.get("id", "")) != "suprema_lunar" or chefe_multiturno.has("ataqueEspecialPreparando"):
		_falhar("Ataque de dois turnos não foi liberado ao fim da carga.")
		return

func _validar_quebra_seletiva_por_poder() -> void:
	var criatura := {
		"id":"criatura_seletiva",
		"nome":"Predador de Teste",
		"rank":"A",
		"vida":1000,
		"vidaMaxima":1000,
		"ataque":100,
		"mana":0,
		"turnoAtaqueEspecial":1,
		"indicePadraoAtaque":0,
		"padroesAtaque":[
			{"id":"mordida_comum","nome":"Mordida","danoMultiplicador":1.1,"aviso":"A criatura prepara uma mordida."},
			{"id":"garra_forte","nome":"Garra Forte","danoMultiplicador":1.4,"aviso":"A criatura prepara um golpe de garra."},
			{"id":"impacto_devastador","nome":"Impacto Devastador","multiplicadorDano":2.2,"turnosCarga":2,"resistenciaQuebra":130,"aviso":"A criatura reúne força para um impacto devastador."}
		]
	}
	var historico: Array = []
	var ataque_comum: Dictionary = COMBATE._obter_ataque_especial_para_impacto(criatura, historico)
	if not bool(ataque_comum.get("preparando", false)) or bool(ataque_comum.get("permiteQuebra", false)):
		_falhar("Ataque carregado comum recebeu indevidamente a barra de quebra.")
		return
	criatura["indicePadraoAtaque"] = 2
	criatura["turnoAtaqueEspecial"] = 1
	var ataque_forte: Dictionary = COMBATE._obter_ataque_especial_para_impacto(criatura, historico)
	if not bool(ataque_forte.get("preparando", false)) or not bool(ataque_forte.get("permiteQuebra", false)):
		_falhar("O ataque mais forte da criatura não recebeu a barra de quebra.")
		return
	if float(ataque_forte.get("multiplicador", 0.0)) <= 2.2:
		_falhar("O multiplicador alternativo dos padrões de monstros não foi aplicado ao golpe forte.")
		return
	var barra_comum := COMBATE._iniciar_barra_quebra(ataque_comum, criatura)
	var barra_forte := COMBATE._iniciar_barra_quebra(ataque_forte, criatura)
	if int(barra_comum.get("barraQuebraMaxima", -1)) != 0 or int(barra_forte.get("barraQuebraMaxima", 0)) <= 0:
		_falhar("A barra de quebra não respeitou a seleção do golpe mais forte.")
		return


func _validar_integracao_palco_quebra() -> void:
	var agora_unix_ms := int(Time.get_unix_time_from_system() * 1000.0)
	var evento := {"eventoId":"teste_palco_quebra:1","estilo":"debatendo_chao","duracao":2.6,"direcao":-1.0,"criadoEmUnixMs":agora_unix_ms}
	var criatura := {"id":"criatura_palco_quebra","nome":"Predador de Integração","rank":"SS","vida":900,"vidaMaxima":1000,"chefe":false,"eventoQuebraVisual":evento}

	# Um cliente atrasado entra na fase atual; não recebe a duração integral novamente.
	var visual_atrasado := VisualCriatura.new()
	root.add_child(visual_atrasado)
	visual_atrasado.configurar_visual_combate({"id":"criatura_atrasada","vida":100,"vidaMaxima":100})
	var evento_atrasado := evento.duplicate(true)
	evento_atrasado["eventoId"] = "teste_palco_quebra:atrasado"
	evento_atrasado["criadoEmUnixMs"] = agora_unix_ms - 600
	if not visual_atrasado.reagir_a_quebra(evento_atrasado):
		_falhar("O ator atrasado rejeitou uma ruptura ainda dentro da duração.")
	elif float(visual_atrasado.get("_tempo_quebra_visual")) >= 2.6 or float(visual_atrasado.get("_tempo_quebra_visual")) <= 1.5:
		_falhar("O ator atrasado não recebeu somente o tempo restante da ruptura.")
	visual_atrasado.free()

	# Snapshots antigos não podem ressuscitar uma queda já encerrada.
	var visual_expirado := VisualCriatura.new()
	root.add_child(visual_expirado)
	visual_expirado.configurar_visual_combate({"id":"criatura_expirada","vida":100,"vidaMaxima":100})
	var evento_expirado := evento.duplicate(true)
	evento_expirado["eventoId"] = "teste_palco_quebra:expirado"
	evento_expirado["criadoEmUnixMs"] = agora_unix_ms - 4000
	if visual_expirado.reagir_a_quebra(evento_expirado) or float(visual_expirado.get("_tempo_quebra_visual")) > 0.0:
		_falhar("Uma ruptura expirada foi reproduzida após o recebimento do snapshot.")
	visual_expirado.free()
	var palco = PalcoCombate.new()
	palco.name = "PalcoTesteIntegracaoQuebra"
	palco.size = Vector2(800, 600)
	root.add_child(palco)
	palco.inimigos = [criatura]
	palco.call("_atualizar_visuais_compartilhados")
	var visuais: Dictionary = palco.get("_visuais_criaturas_compartilhados")
	var ator := visuais.get("criatura_palco_quebra") as Node
	if not is_instance_valid(ator):
		_falhar("O palco não criou o ator visual da criatura ativa.")
		palco.free()
		return
	if str(ator.get("_estilo_queda_visual")) != "debatendo_chao" or float(ator.get("_tempo_quebra_visual")) <= 0.0:
		_falhar("O palco não encaminhou a ruptura autoritativa ao ator visual.")
		palco.free()
		return
	var tempo_inicial := float(ator.get("_tempo_quebra_visual"))
	criatura["vida"] = 850
	palco.inimigos = [criatura]
	palco.call("_atualizar_visuais_compartilhados")
	if not is_equal_approx(float(ator.get("_tempo_quebra_visual")), tempo_inicial):
		_falhar("Uma atualização repetida do palco reiniciou o debate no chão.")
		palco.free()
		return
	criatura["vida"] = 0
	palco.inimigos = [criatura]
	palco.call("_atualizar_visuais_compartilhados")
	visuais = palco.get("_visuais_criaturas_compartilhados")
	if visuais.has("criatura_palco_quebra"):
		_falhar("O palco manteve uma criatura morta no conjunto de atores ativos.")
	palco.free()

func _falhar(mensagem: String) -> void:
	_falhou = true
	push_error("TESTE DE COMBATE LUNAR: "+mensagem)
