extends SceneTree

const Selecao = preload("res://scripts/sistema_selecao_encontros.gd")

func _initialize() -> void:
	var criaturas := [
		{"id":"lobo_comum","nome":"Lobo","ecossistemaId":"floresta_arcana","bioma":"bosque","perigo":20,"raridade":"comum","chefe":false},
		{"id":"lobo_raro","nome":"Lobo Raro","ecossistemaId":"floresta_arcana","bioma":"bosque","perigo":50,"raridade":"raro","chefe":false},
		{"id":"chefe_bosque","nome":"Chefe","ecossistemaId":"floresta_arcana","bioma":"bosque","perigo":90,"raridade":"lendario","chefe":true},
		{"id":"deserto","nome":"Criatura do Deserto","ecossistemaId":"deserto_ancestral","bioma":"dunas","perigo":10,"raridade":"comum","chefe":false}
	]
	var escolhida := Selecao.selecionar(criaturas,"floresta_arcana","bosque",50,false,12345)
	if escolhida.is_empty() or not ["lobo_comum","lobo_raro"].has(str(escolhida.get("id",""))):
		_falhar("Selecionou criatura fora do perigo permitido ou chefe bloqueado.")
		return
	var repetida := Selecao.selecionar(criaturas,"floresta_arcana","bosque",50,false,12345)
	if str(escolhida.get("id","")) != str(repetida.get("id","")):
		_falhar("A mesma semente não reproduziu a seleção.")
		return
	if not Selecao.selecionar(criaturas,"deserto_ancestral","dunas",20,false,4).has("id"):
		_falhar("Não encontrou criatura do ecossistema correto.")
		return
	if not Selecao.selecionar(criaturas,"floresta_arcana","bosque",100,true,4).has("id"):
		_falhar("Não selecionou criatura quando havia candidatas.")
		return
	var diurna := {"id":"criatura_diurna","ecossistemaId":"floresta_arcana","bioma":"bosque","perigo":10,"raridade":"comum","atividade":"diurna"}
	var noturna := {"id":"criatura_noturna","ecossistemaId":"floresta_arcana","bioma":"bosque","perigo":10,"raridade":"comum","atividade":"noturna"}
	var encontro_noturno := Selecao.selecionar([diurna, noturna],"floresta_arcana","bosque",20,false,77,"noite")
	if str(encontro_noturno.get("id","")) not in ["criatura_diurna","criatura_noturna"]:
		_falhar("Não selecionou criatura compatível com o período noturno.")
		return
	var encontro_dia := Selecao.selecionar([noturna],"floresta_arcana","bosque",20,false,77,"dia")
	if not encontro_dia.is_empty():
		_falhar("Uma criatura exclusivamente noturna apareceu durante o dia.")
		return
	if not Selecao.selecionar(criaturas,"floresta_arcana","clareira",100,true,4).is_empty():
		_falhar("Selecionou criatura de bioma diferente.")
		return
	var aquatica := {"id":"peixe_rio","ecossistemaId":"central","bioma":"rio","habitat":"rio","perigo":10,"raridade":"comum"}
	var terrestre := {"id":"lobo_planicie","ecossistemaId":"central","bioma":"rio","habitat":"planicie","perigo":10,"raridade":"comum"}
	var encontro_rio := Selecao.selecionar([terrestre, aquatica], "central", "rio", 20, false, 88, "dia", Vector2(-1, -1), [], -1, "rio")
	if str(encontro_rio.get("id", "")) != "peixe_rio":
		_falhar("Um encontro no leito do rio deve selecionar apenas espécies aquáticas daquele habitat.")
		return
	var sea_beast := {"id":"sea_beast_teste","nome":"Sea Beast","ecossistemaId":"mar_eternal","bioma":"oceano","habitat":"mar_aberto","perigo":50,"raridade":"raro"}
	var encontro_marinho := Selecao.selecionar([sea_beast], "mar_eternal", "oceano", 60, false, 91, "noite", Vector2(1300.0, 1000.0), [], -1, "mar_aberto")
	if str(encontro_marinho.get("id", "")) != "sea_beast_teste":
		_falhar("Uma travessia no Mar Eterno precisa selecionar criaturas do habitat mar_aberto.")
		return
	var especie_pantano := {"id":"guardiao_lama","ecossistemaId":"sombras","bioma":"pantano","habitat":"lama","perigo":10,"raridade":"comum","ecologia":{"habitatsAlternativos":["agua_pantanosa"]}}
	if not Selecao.selecionar([especie_pantano], "sombras", "pantano", 20, false, 89, "dia", Vector2(-1, -1), [], -1, "agua_pantanosa").has("id"):
		_falhar("Uma espécie deve aparecer em outro habitat somente quando o declarou como alternativo.")
		return
	var marca_ativa := [{"x":100.0,"y":100.0,"raio":100.0,"intensidade":1.0,"criadoUnix":1000,"expiraUnix":2800}]
	if Selecao.calcular_influencia_destruicao(marca_ativa, Vector2(100.0, 100.0), 1000) < 0.99:
		_falhar("Cicatriz ativa não produziu influência máxima no centro."); return
	if Selecao.calcular_influencia_destruicao(marca_ativa, Vector2(100.0, 100.0), 2800) != 0.0:
		_falhar("Cicatriz expirada ainda afeta a fauna."); return
	var direcao_fuga := Selecao.calcular_direcao_fuga_cicatriz(marca_ativa, Vector2(150.0,100.0), 1000)
	if direcao_fuga.x < 0.99 or absf(direcao_fuga.y) > 0.01:
		_falhar("A criatura não recebeu uma direção de fuga para fora da cicatriz."); return
	if Selecao.calcular_direcao_fuga_cicatriz(marca_ativa, Vector2(500.0,500.0), 1000) != Vector2.ZERO:
		_falhar("A cicatriz enviou direção de fuga para criatura fora do raio."); return
	var longe := Selecao.selecionar(criaturas,"floresta_arcana","bosque",50,false,12345,"dia",Vector2(500.0,500.0),marca_ativa,1000)
	if longe.is_empty():
		_falhar("Cicatriz distante afetou encontros fora do raio."); return
	var no_impacto := Selecao.selecionar(criaturas,"floresta_arcana","bosque",50,false,12345,"dia",Vector2(100.0,100.0),marca_ativa,1000)
	if not no_impacto.is_empty():
		_falhar("Fauna comum apareceu no núcleo de uma cicatriz ativa."); return
	var chefe_protegido := Selecao.selecionar([criaturas[2]],"floresta_arcana","bosque",100,true,12345,"dia",Vector2(100.0,100.0),marca_ativa,1000)
	if str(chefe_protegido.get("id","")) != "chefe_bosque":
		_falhar("Cicatriz local bloqueou indevidamente um chefe/evento especial."); return
	var marca_recuperando := [{"x":100.0,"y":100.0,"raio":100.0,"intensidade":0.2,"criadoUnix":1000,"expiraUnix":2800}]
	if Selecao.calcular_influencia_destruicao(marca_recuperando, Vector2(100.0,100.0), 1900) >= 0.85:
		_falhar("A fauna não começou a retornar durante a recuperação gradual."); return

	var especie_grupal := {"id":"lobos_teste","ecologia":{"formacaoCombate":{"tipo":"matilha","minimo":2,"maximo":5}}}
	var grupo_persistido := {"grupoId":"matilha_teste","especieId":"lobos_teste","liderAtual":{"individuoId":"lobo_02"},"individuos":[
		{"individuoId":"lobo_01","vivo":true,"atributos":{"vidaMaxima":80},"mutacoes":[]},
		{"individuoId":"lobo_02","vivo":true,"atributos":{"vidaMaxima":110},"mutacoes":[{"id":"pelagem_cristalina"}]},
		{"individuoId":"lobo_03","vivo":true,"atributos":{"vidaMaxima":75}},
		{"individuoId":"lobo_04","vivo":false,"atributos":{"vidaMaxima":75}},
		{"individuoId":"lobo_05","vivo":true,"atributos":{"vidaMaxima":90}}
	]}
	var formacao := Selecao.montar_encontro_grupo(grupo_persistido, especie_grupal, 20261207)
	if not bool(formacao.get("ok", false)) or int(formacao.get("quantidade", 0)) < 2 or int(formacao.get("quantidade", 0)) > 4:
		_falhar("A formação não respeitou o intervalo declarado e os indivíduos vivos."); return
	var ids_encontro := {}
	var encontrou_lider := false
	var encontrou_mutacao := false
	for combatente in formacao.get("individuos", []):
		var id_combatente := str(combatente.get("individuoId", ""))
		if ids_encontro.has(id_combatente):
			_falhar("O mesmo indivíduo entrou duas vezes no encontro."); return
		ids_encontro[id_combatente] = true
		encontrou_lider = encontrou_lider or bool(combatente.get("liderDoGrupo", false))
		encontrou_mutacao = encontrou_mutacao or not combatente.get("mutacoes", []).is_empty()
	if not encontrou_lider or not encontrou_mutacao or ids_encontro.has("lobo_04"):
		_falhar("A formação perdeu líder/mutação ou incluiu indivíduo morto."); return
	var repeticao_formacao := Selecao.montar_encontro_grupo(grupo_persistido, especie_grupal, 20261207)
	if formacao.get("individuos", []) != repeticao_formacao.get("individuos", []):
		_falhar("A mesma semente não reproduziu a formação persistida."); return
	var formacao_invalida := Selecao.montar_encontro_grupo(
		{"grupoId":"grupo_invalido","especieId":"lobos_teste","individuos":[{"individuoId":"lobo_x","vivo":true}]},
		{"id":"lobos_teste","ecologia":{"formacaoCombate":{"tipo":"solitario","minimo":1,"maximo":1}}},
		7
	)
	if bool(formacao_invalida.get("ok", false)):
		_falhar("A seleção aceitou um tipo de formação social não reconhecido."); return
	var especie_solitaria := {"id":"dragao_teste","ecologia":{}}
	var grupo_dragao := {"grupoId":"dragao_solitario","especieId":"dragao_teste","individuos":[{"individuoId":"dragao_01","vivo":true},{"individuoId":"dragao_02","vivo":true}]}
	var encontro_dragao := Selecao.montar_encontro_grupo(grupo_dragao, especie_solitaria, 5)
	if not bool(encontro_dragao.get("ok", false)) or int(encontro_dragao.get("quantidade", 0)) != 1:
		_falhar("Espécie sem formação social declarada deve permanecer solitária."); return
	print("TESTE DE SELEÇÃO DE ENCONTROS: aprovado.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE SELEÇÃO DE ENCONTROS: " + mensagem)
	quit(1)
