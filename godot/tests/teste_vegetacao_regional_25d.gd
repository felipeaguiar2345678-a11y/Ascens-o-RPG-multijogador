extends SceneTree

const Gerenciador = preload("res://scripts/gerenciador_regioes_terreno_25d.gd")


func _initialize() -> void:
	var gerenciador := Gerenciador.new()
	gerenciador.deslocamento_grade_regional_3d = Vector2(12.0, 0.0)
	var origem_grade_central: Vector2 = gerenciador._origem_local_regiao(Vector2i.ZERO)
	var posicao_central := Vector2(0.0, 12.0) - origem_grade_central
	if posicao_central.distance_to(Vector2(12.0, 12.0)) > 0.001:
		_falhar("O spawn não ficou centralizado na região após o deslocamento da grade.")
		gerenciador.free()
		return
	var uv_borda_leste := gerenciador._uv_solo_regional(Vector2i(0, 0), Vector3(24.0, 0.0, 12.0))
	var uv_borda_oeste_vizinha := gerenciador._uv_solo_regional(Vector2i(1, 0), Vector3(0.0, 0.0, 12.0))
	var uv_borda_sul := gerenciador._uv_solo_regional(Vector2i(0, 0), Vector3(12.0, 0.0, 24.0))
	var uv_borda_norte_vizinha := gerenciador._uv_solo_regional(Vector2i(0, 1), Vector3(12.0, 0.0, 0.0))
	if uv_borda_leste.distance_to(uv_borda_oeste_vizinha) > 0.0001 or uv_borda_sul.distance_to(uv_borda_norte_vizinha) > 0.0001:
		_falhar("O padrão procedural de solo não manteve UVs contínuos entre regiões vizinhas.")
		gerenciador.free()
		return
	var shader_solo := load("res://shaders/piso_floresta_25d.gdshader") as Shader
	if shader_solo == null:
		_falhar("O shader de solo procedural do piloto não pôde ser carregado.")
		gerenciador.free()
		return
	var floresta := {
		"ecossistemaId": "floresta_arcana",
		"bioma": "bosque",
		"habitat": "floresta",
		"terreno": "terrestre",
		"agua": false
	}
	var rio := {
		"ecossistemaId": "central",
		"bioma": "rio",
		"habitat": "rio",
		"terreno": "aquatico",
		"agua": true
	}
	var cidade := {
		"ecossistemaId": "imperio",
		"bioma": "aurelia",
		"habitat": "urbano",
		"terreno": "urbano",
		"agua": false
	}
	var montanha := {
		"ecossistemaId": "montanhas_gelidas",
		"bioma": "cordilheira",
		"habitat": "altitude",
		"terreno": "terrestre",
		"agua": false
	}
	if not gerenciador.contexto_permite_vegetacao(floresta):
		_falhar("Floresta terrestre válida foi rejeitada.")
		gerenciador.free()
		return
	if gerenciador.contexto_permite_vegetacao(rio):
		_falhar("Vegetação foi permitida dentro do rio.")
		gerenciador.free()
		return
	if gerenciador.contexto_permite_vegetacao(cidade):
		_falhar("Vegetação foi permitida no centro urbano.")
		gerenciador.free()
		return
	if not gerenciador.contexto_permite_vegetacao(montanha):
		_falhar("A superfície terrestre das montanhas geladas foi rejeitada para composição de rochas.")
		gerenciador.free()
		return
	if gerenciador.contexto_permite_cobertura_verde(montanha):
		_falhar("As montanhas geladas receberam permissão para cobertura verde genérica.")
		gerenciador.free()
		return
	if gerenciador.contexto_permite_superficie_agua(floresta):
		_falhar("Uma região terrestre recebeu superfície de água.")
		gerenciador.free()
		return
	if not gerenciador._regiao_cruza_corredor_agua(Vector2i(0, -2)):
		_falhar("A região do lago de Aurélia não foi identificada para amostragem fina.")
		gerenciador.free()
		return
	if not gerenciador._regiao_cruza_corredor_agua(Vector2i(0, 0)):
		_falhar("A região do rio principal não foi identificada para amostragem fina.")
		gerenciador.free()
		return
	if not gerenciador._regiao_cruza_corredor_agua(Vector2i(1, 0)):
		_falhar("A região das lagoas do pântano não foi identificada para amostragem fina.")
		gerenciador.free()
		return
	if gerenciador._regiao_cruza_corredor_agua(Vector2i(0, 5)):
		_falhar("Uma região distante recebeu amostragem fina desnecessária.")
		gerenciador.free()
		return
	if not gerenciador.contexto_permite_superficie_agua(rio):
		_falhar("O contexto aquático do rio não habilitou a superfície de água.")
		gerenciador.free()
		return
	var lago := {
		"ecossistemaId": "central",
		"bioma": "lago_agua_doce",
		"habitat": "agua_doce",
		"terreno": "aquatico",
		"agua": true
	}
	var pantano := {
		"ecossistemaId": "sombras",
		"bioma": "pantano",
		"habitat": "agua_pantanosa",
		"terreno": "aquatico",
		"agua": true
	}
	if not gerenciador.contexto_permite_superficie_agua(lago) or not gerenciador.contexto_permite_superficie_agua(pantano):
		_falhar("Lago ou pântano não habilitou a superfície de água.")
		gerenciador.free()
		return
	# O corredor visual urbano deve excluir toda vegetação natural até o limite,
	# mas liberar a floresta imediatamente além dele.
	var centro_aurelia := Vector2(1260.0, 1010.0)
	if gerenciador.cidade_permite_vegetacao_natural(centro_aurelia):
		_falhar("O centro de Aurélia permitiu vegetação natural.")
		gerenciador.free()
		return
	if gerenciador.cidade_permite_vegetacao_natural(centro_aurelia + Vector2(520.0, 0.0)):
		_falhar("A borda de 520 unidades do corredor urbano permitiu vegetação.")
		gerenciador.free()
		return
	if not gerenciador.cidade_permite_vegetacao_natural(centro_aurelia + Vector2(520.1, 0.0)):
		_falhar("A floresta além do corredor urbano continuou bloqueada.")
		gerenciador.free()
		return
	var densidade_visual := gerenciador.gerar_pontos_candidatos(Vector2i(12, -4), 44)
	if densidade_visual.size() != 44:
		_falhar("A amostragem ampliada da composição 2.5D não gerou a quantidade solicitada.")
		gerenciador.free()
		return
	var perfil_floresta := gerenciador.obter_perfil_vegetacao_visual({
		"ecossistemaId": "floresta_arcana", "terreno": "terrestre",
		"habitat": "floresta", "densidadeVegetacaoVisual": 0.62
	})
	var perfil_clareira := gerenciador.obter_perfil_vegetacao_visual({
		"ecossistemaId": "central", "terreno": "terrestre",
		"habitat": "planicie", "densidadeVegetacaoVisual": 0.18
	})
	if int(perfil_floresta.get("arvores", 0)) < 16 or int(perfil_floresta.get("cobertura", 0)) < 23:
		_falhar("A Floresta Arcana não recebeu orçamento visual de mata densa.")
		gerenciador.free()
		return
	if int(perfil_floresta.get("arvores", 0)) <= int(perfil_clareira.get("arvores", 0)):
		_falhar("A clareira e a floresta receberam a mesma densidade de árvores.")
		gerenciador.free()
		return
	if int(gerenciador.obter_perfil_vegetacao_visual(montanha).get("cobertura", -1)) != 0:
		_falhar("A composição de montanha recebeu cobertura verde genérica.")
		gerenciador.free()
		return
	var a := gerenciador.gerar_pontos_candidatos(Vector2i(12, -4), 24)
	var b := gerenciador.gerar_pontos_candidatos(Vector2i(12, -4), 24)
	var c := gerenciador.gerar_pontos_candidatos(Vector2i(13, -4), 24)
	if a != b:
		_falhar("A mesma região não reproduziu a distribuição determinística.")
		gerenciador.free()
		return
	if a == c:
		_falhar("Regiões diferentes receberam a mesma sequência de pontos.")
		gerenciador.free()
		return
	for ponto in a:
		if ponto.x < 1.2 or ponto.y < 1.2 or ponto.x > gerenciador.tamanho_regiao_3d - 1.2 or ponto.y > gerenciador.tamanho_regiao_3d - 1.2:
			_falhar("Ponto candidato saiu dos limites da região.")
			gerenciador.free()
			return
	var copas: Array[Vector2] = [Vector2(4.0, 4.0), Vector2(15.0, 15.0)]
	if gerenciador.respeita_espacamento_visual(Vector2(8.0, 4.0), copas, 5.6):
		_falhar("Árvores próximas demais foram aceitas e podem sobrepor suas copas.")
		gerenciador.free()
		return
	if not gerenciador.respeita_espacamento_visual(Vector2(10.0, 4.0), copas, 5.6):
		_falhar("Árvores com espaçamento suficiente foram rejeitadas.")
		gerenciador.free()
		return
	# A prioridade espacial e a arbitragem no halo não podem depender da
	# ordem de carregamento das regiões vizinhas.
	var posicao_global := Vector2(18.25, 7.75)
	var prioridade_1 := gerenciador.obter_prioridade_arvore_global(posicao_global)
	var prioridade_2 := gerenciador.obter_prioridade_arvore_global(posicao_global)
	if prioridade_1 != prioridade_2 or prioridade_1 < 0.0 or prioridade_1 >= 1.0:
		_falhar("A prioridade espacial das árvores não é estável ou está fora do intervalo esperado.")
		gerenciador.free()
		return
	if gerenciador.arvore_candidata_elegivel(posicao_global, prioridade_1):
		_falhar("Uma árvore com chance igual à própria prioridade foi considerada elegível.")
		gerenciador.free()
		return
	if not gerenciador.arvore_candidata_elegivel(posicao_global, prioridade_1 + 0.001):
		_falhar("A elegibilidade determinística não aceitou uma árvore acima do limiar.")
		gerenciador.free()
		return
	if gerenciador.arvore_candidata_elegivel(posicao_global, 0.0):
		_falhar("Uma árvore sem chance ecológica foi considerada elegível.")
		gerenciador.free()
		return
	var candidatos_halo := gerenciador._obter_candidatos_arvores_vizinhas(Vector2i(0, 0))
	var arbitragem_1 := gerenciador.respeita_espacamento_visual_regional(Vector2i(0, 0), Vector2(22.0, 12.0), 5.6, candidatos_halo)
	var arbitragem_2 := gerenciador.respeita_espacamento_visual_regional(Vector2i(0, 0), Vector2(22.0, 12.0), 5.6, candidatos_halo)
	if arbitragem_1 != arbitragem_2:
		_falhar("A arbitragem de copas nas fronteiras mudou entre consultas idênticas.")
		gerenciador.free()
		return
	# Disputa explícita entre duas árvores candidatas em lados opostos da
	# fronteira X=12 da grade deslocada. Prioridade e posição dos candidatos
	# usam coordenadas locais globais; o argumento ponto continua local ao chunk.
	var arvore_esquerda := Vector2(11.5, 12.0)
	var arvore_direita := Vector2(12.5, 12.0)
	var prioridade_esquerda := gerenciador.obter_prioridade_arvore_global(arvore_esquerda)
	var prioridade_direita := gerenciador.obter_prioridade_arvore_global(arvore_direita)
	var candidato_esquerdo: Dictionary = {
		"posicao": arvore_esquerda,
		"prioridade": prioridade_esquerda,
		"chance": 1.0
	}
	var candidato_direito: Dictionary = {
		"posicao": arvore_direita,
		"prioridade": prioridade_direita,
		"chance": 1.0
	}
	var esquerda_aceita := gerenciador.respeita_espacamento_visual_regional(
		Vector2i(0, 0), Vector2(23.5, 12.0), 5.6, [candidato_direito]
	)
	var direita_aceita := gerenciador.respeita_espacamento_visual_regional(
		Vector2i(1, 0), Vector2(0.5, 12.0), 5.6, [candidato_esquerdo]
	)
	if prioridade_esquerda < prioridade_direita:
		if not esquerda_aceita or direita_aceita:
			_falhar("A disputa de copas na fronteira não preservou a árvore de menor prioridade espacial.")
			gerenciador.free()
			return
	else:
		if esquerda_aceita or not direita_aceita:
			_falhar("A disputa de copas na fronteira não preservou a árvore de menor prioridade espacial.")
			gerenciador.free()
			return
	# Uma candidata de prioridade menor, mas abaixo do próprio limiar de
	# elegibilidade, não pode bloquear a árvore elegível do outro lado.
	var posicao_baixa := arvore_esquerda if prioridade_esquerda < prioridade_direita else arvore_direita
	var prioridade_baixa := minf(prioridade_esquerda, prioridade_direita)
	var posicao_alta := arvore_direita if prioridade_esquerda < prioridade_direita else arvore_esquerda
	var candidato_nao_elegivel: Dictionary = {
		"posicao": posicao_baixa,
		"prioridade": prioridade_baixa,
		"chance": prioridade_baixa * 0.5
	}
	var alta_aceita := gerenciador.respeita_espacamento_visual_regional(
		Vector2i(1, 0) if posicao_alta == arvore_direita else Vector2i(0, 0),
		Vector2(0.5, 12.0) if posicao_alta == arvore_direita else Vector2(23.5, 12.0),
		5.6,
		[candidato_nao_elegivel]
	)
	if not alta_aceita:
		_falhar("Uma árvore não elegível bloqueou uma candidata válida na fronteira regional.")
		gerenciador.free()
		return
	var arbustos: Array[Vector2] = [Vector2(4.0, 4.0)]
	if gerenciador.respeita_espacamento_visual(Vector2(6.5, 4.0), arbustos, 3.0):
		_falhar("Arbustos próximos demais foram aceitos e podem formar um bloco visual.")
		gerenciador.free()
		return
	if not gerenciador.respeita_espacamento_visual(Vector2(7.1, 4.0), arbustos, 3.0):
		_falhar("Arbustos com espaçamento suficiente foram rejeitados.")
		gerenciador.free()
		return
	gerenciador.free()
	print("OK: vegetação determinística, espaçamento de copas/arbustos, corredor visual urbano de 520 unidades, exclusão de água/cidade e classificação das superfícies de rio/lago/pântano.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
