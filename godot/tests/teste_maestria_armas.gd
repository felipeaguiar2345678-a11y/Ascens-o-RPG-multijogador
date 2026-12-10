extends SceneTree

const Maestria = preload("res://scripts/sistema_maestria_armas.gd")
const Equipamentos = preload("res://scripts/sistema_equipamentos.gd")
const Combate = preload("res://scripts/sistema_combate.gd")

func _initialize() -> void:
	_testar_progressao_individual()
	_testar_bonus_de_dano()
	_testar_marcos_de_tecnica()
	_testar_progressao_assinatura_one_piece()
	_testar_todas_as_raridades()
	_testar_compatibilidade_de_classes()
	_testar_efeito_e_maestria_em_grupo()
	print("TESTE DE MAESTRIA DE ARMAS: aprovado")
	quit(0)

func _testar_progressao_individual() -> void:
	var maestrias := {}
	for i in range(10):
		var resultado: Dictionary = Maestria.registrar_acerto(maestrias, "espada_ferro")
		maestrias = resultado["maestrias"]
	var ferro: Dictionary = Maestria.progresso(maestrias, "espada_ferro")
	assert(int(ferro["nivel"]) == 2)
	assert(int(ferro["experiencia"]) == 100)
	assert(int(ferro["experienciaNoNivel"]) == 0)
	assert(bool(Maestria.registrar_acerto(maestrias, "espada_ferro")["maestrias"].has("espada_ferro")))
	assert(int(Maestria.progresso(maestrias, "machado_batalha")["nivel"]) == 1)
	assert(int(Maestria.progresso(maestrias, "espada_ferro")["nivel"]) == 2)

func _testar_bonus_de_dano() -> void:
	assert(Maestria.aplicar_bonus_dano(100, 1) == 100)
	assert(Maestria.aplicar_bonus_dano(100, 2) == 101)
	assert(Maestria.aplicar_bonus_dano(100, 50) == 129)
	assert(is_equal_approx(Maestria.multiplicador_dano(50), 1.294))

func _testar_progressao_assinatura_one_piece() -> void:
	var inicial := Maestria.progresso({}, "yoru")
	assert(str(inicial.get("acabamentoArma", "")) == "kokuto_mihawk")
	assert(str(inicial.get("passivaArma", "")) == "Kokuto Permanente")
	assert(not bool(inicial["desbloqueiosArma"][2]["desbloqueado"]))
	var mestre := Maestria.progresso({"yoru":{"nivel":20,"experiencia":0}}, "yoru")
	assert(bool(mestre["desbloqueiosArma"][2]["desbloqueado"]))
	assert(str(mestre.get("tecnicaArma", "")) == "Corte do Horizonte Negro")
	assert(str(mestre.get("corAssinatura", "")) == "#c6a4f4")

func _testar_marcos_de_tecnica() -> void:
	var antes_do_primeiro: Dictionary = Maestria.obter_marco(4)
	assert(str(antes_do_primeiro["atual"]["nome"]) == "Aprendiz")
	assert(int(antes_do_primeiro["proximo"]["nivel"]) == 5)
	var golpe_refinado: Dictionary = Maestria.obter_marco(5)
	assert(str(golpe_refinado["atual"]["nome"]) == "Golpe Refinado")
	assert(int(golpe_refinado["desbloqueados"].size()) == 2)
	var tecnica_dominada: Dictionary = Maestria.obter_marco(20)
	assert(str(tecnica_dominada["atual"]["id"]) == "tecnica_dominada")
	var absoluta: Dictionary = Maestria.obter_marco(50)
	assert(str(absoluta["atual"]["id"]) == "maestria_absoluta")
	assert(absoluta["proximo"].is_empty())


func _testar_efeito_e_maestria_em_grupo() -> void:
	var perfil := {
		"personagemCriado":true,"nome":"Mestre de Armas",
		"vida":100,"vidaMaxima":100,"mana":20,"manaMaxima":20,
		"forca":12,"inteligencia":8,"agilidade":8,"vitalidade":8,"espirito":8,
		"equipamentos":{"mao_principal":"espada_ferro"}
	}
	var criatura := {
		"id":"alvo_maestria","nome":"Alvo de Treino","vida":1000,"vidaMaxima":1000,
		"ataque":1,"defesa":0,"agilidade":0,"manaMaxima":0,"poderMagico":0,
		"experienciaBase":1
	}
	var estado := Combate.criar_estado_grupo(perfil, [criatura, criatura.duplicate(true)])
	assert(not estado.is_empty(), "O combate em grupo para maestria deve iniciar.")
	var alvo_id := str(estado.get("alvoSelecionadoId", ""))
	var resultado: Dictionary = Combate.executar_rodada(estado, Combate.ACAO_ATAQUE, 54321, alvo_id)
	assert(bool(resultado.get("ok", false)), "O ataque básico em grupo deve ser aceito.")
	var estado_resultante: Dictionary = resultado.get("estado", {})
	assert(not estado_resultante.get("efeitoAtaqueArma", {}).is_empty(), "O ataque básico em grupo deve enviar o efeito visual da arma.")
	assert(str(estado_resultante.get("efeitoAtaqueArma", {}).get("armaId", "")) == "espada_ferro", "O efeito visual deve corresponder à arma equipada.")
	assert(int(estado_resultante.get("jogador", {}).get("armaMaestria", {}).get("experiencia", 0)) > 0, "Acertar no grupo deve conceder experiência de maestria.")
	assert(int(estado_resultante.get("jogador", {}).get("armaMaestria", {}).get("bonusDanoPercentual", 0)) == 0, "A primeira experiência não deve conceder bônus antes de subir de nível.")
	var primeiro_evento := int(estado_resultante.get("efeitoAtaqueArma", {}).get("eventoId", 0))
	assert(primeiro_evento > 0, "Cada ataque deve receber um identificador visual único do servidor.")
	var segundo_resultado: Dictionary = Combate.executar_rodada(estado_resultante, Combate.ACAO_ATAQUE, 54322, alvo_id)
	assert(bool(segundo_resultado.get("ok", false)), "O segundo ataque em grupo deve ser aceito.")
	var segundo_evento := int(segundo_resultado.get("estado", {}).get("efeitoAtaqueArma", {}).get("eventoId", 0))
	assert(segundo_evento > primeiro_evento, "Ataques consecutivos devem ter IDs visuais diferentes.")

func _testar_todas_as_raridades() -> void:
	var comum := Equipamentos.obter("espada_ferro")
	var rara := Equipamentos.obter("sandai_kitetsu")
	var lendaria := Equipamentos.obter("wado_ichimonji")
	var mitica := Equipamentos.obter("gryphon")
	var suprema := Equipamentos.obter("yoru")
	assert(not comum.is_empty() and int(comum.get("dano", 0)) > 0)
	assert(not rara.is_empty() and int(rara.get("dano", 0)) > 0)
	assert(not lendaria.is_empty() and int(lendaria.get("dano", 0)) > 0)
	assert(not mitica.is_empty() and int(mitica.get("dano", 0)) > 0)
	assert(not suprema.is_empty() and int(suprema.get("dano", 0)) > 0)
	var efeito_comum: Dictionary = Combate._obter_efeito_ataque_arma("espada_ferro", {"nivel":1})
	var efeito_comum_mestre: Dictionary = Combate._obter_efeito_ataque_arma("espada_ferro", {"nivel":50})
	assert(not efeito_comum.is_empty())
	assert(float(efeito_comum_mestre["intensidadeVisual"]) > float(efeito_comum["intensidadeVisual"]))
	assert(int(efeito_comum_mestre["bonusDanoPercentual"]) == 29)
	var efeito_raro: Dictionary = Combate._obter_efeito_ataque_arma("sandai_kitetsu", {"nivel":1})
	var efeito_lendario: Dictionary = Combate._obter_efeito_ataque_arma("wado_ichimonji", {"nivel":1})
	var efeito_mitico: Dictionary = Combate._obter_efeito_ataque_arma("gryphon", {"nivel":1})
	var efeito_supremo: Dictionary = Combate._obter_efeito_ataque_arma("yoru", {"nivel":1})
	assert(str(efeito_comum.get("raridade", "")) == "comum")
	assert(str(efeito_raro.get("raridade", "")) == "rara")
	assert(str(efeito_lendario.get("raridade", "")) == "lendaria")
	assert(str(efeito_mitico.get("raridade", "")) == "mitica")
	assert(str(efeito_supremo.get("raridade", "")) == "suprema")
	assert(float(efeito_comum["intensidadeVisual"]) < float(efeito_raro["intensidadeVisual"]), "Armas raras devem ter efeitos mais intensos que as comuns.")
	assert(float(efeito_raro["intensidadeVisual"]) < float(efeito_lendario["intensidadeVisual"]), "Armas lendárias devem ter efeitos mais intensos que as raras.")
	assert(float(efeito_lendario["intensidadeVisual"]) < float(efeito_mitico["intensidadeVisual"]), "Armas míticas devem ter efeitos mais intensos que as lendárias.")
	assert(float(efeito_mitico["intensidadeVisual"]) < float(efeito_supremo["intensidadeVisual"]), "Armas supremas devem ter efeitos mais intensos que as míticas.")
	assert(str(Combate._obter_efeito_ataque_arma("gryphon", {"nivel":1}).get("efeito", "")) == "haki_do_rei")
	assert(str(Combate._obter_efeito_ataque_arma("murakumogiri", {"nivel":1}).get("efeito", "")) == "tremor")
	assert(str(Combate._obter_efeito_ataque_arma("yoru", {"nivel":1}).get("efeito", "")) == "corte_negro")


func _testar_compatibilidade_de_classes() -> void:
	var arma_guerreiro := Equipamentos.obter("espada_ferro")
	assert(Equipamentos.multiplicador_compatibilidade_classe(arma_guerreiro, "guerreiro") == 1.0)
	assert(Equipamentos.multiplicador_compatibilidade_classe(arma_guerreiro, "mago") == 0.5)
	var arma_magica := Equipamentos.obter("cajado_runico")
	assert(Equipamentos.multiplicador_compatibilidade_classe(arma_magica, "mago") == 1.0)
	assert(Equipamentos.multiplicador_compatibilidade_classe(arma_magica, "guerreiro") == 0.5)
	var katana := Equipamentos.obter("sandai_kitetsu")
	assert(Equipamentos.multiplicador_compatibilidade_classe(katana, "espadachim") == 1.0)
	assert(Equipamentos.multiplicador_compatibilidade_classe(katana, "mago") == 0.5)
	assert(Equipamentos.multiplicador_compatibilidade_classe(arma_guerreiro, "espadachim") == 1.0)
	var escudo_teste := Equipamentos.validar_equipar({}, "escudo_aco", "mago")
	assert(bool(escudo_teste.get("ok", false)), "Todas as classes devem poder equipar escudos; a limitação deve ser de afinidade, não de bloqueio.")

	var equipamentos := {"mao_principal":"espada_ferro"}
	var base := {"forca":10,"inteligencia":10,"agilidade":10,"vitalidade":10,"espirito":10}
	var perfil_guerreiro := {"personagemCriado":true,"classeId":"guerreiro","vida":100,"vidaMaxima":100,"mana":20,"manaMaxima":20,"forca":10,"inteligencia":10,"agilidade":10,"vitalidade":10,"espirito":10,"equipamentos":equipamentos}
	var perfil_mago := perfil_guerreiro.duplicate(true)
	perfil_mago["classeId"] = "mago"
	var criatura := {"id":"alvo_classe","nome":"Alvo","vida":500,"vidaMaxima":500,"ataque":1,"defesa":0,"agilidade":0,"experienciaBase":0}
	var estado_guerreiro := Combate.criar_estado(perfil_guerreiro, criatura)
	var estado_mago := Combate.criar_estado(perfil_mago, criatura)
	assert(int(estado_guerreiro["jogador"]["armaDano"]) == int(arma_guerreiro["dano"]))
	assert(int(estado_mago["jogador"]["armaDano"]) == int(round(float(arma_guerreiro["dano"]) * 0.5)))
	assert(bool(Combate.executar_rodada(estado_mago, Combate.ACAO_ATAQUE, 78901).get("ok", false)), "Classe incompatível continua podendo atacar.")
