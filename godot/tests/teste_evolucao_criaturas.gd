extends SceneTree

const Evolucao = preload("res://scripts/sistema_evolucao_criaturas.gd")

func _initialize() -> void:
	var agora := 2000000000
	var criatura := {
		"id":"fera_persistente_ci",
		"vidaMaxima":1000,"ataque":100,"defesa":80,
		"manaMaxima":200,"agilidade":60,"poderMagico":50
	}
	criatura = Evolucao.preparar(criatura, agora)
	var original_ataque := int(criatura["ataque"])
	var primeira_vitoria := Evolucao.registrar_vitoria(criatura, "jogador_a", agora + 10)
	if not bool(primeira_vitoria.get("ok", false)):
		_falhar("Não registrou vitória da criatura sobre o jogador.")
		return
	criatura = primeira_vitoria["criatura"]
	if int(criatura["evolucao"]["vitoriasSobreJogadores"]) != 1:
		_falhar("Não guardou o histórico de vitórias sobre jogadores.")
		return
	if not (criatura["evolucao"]["jogadoresDerrotados"] as Array).has("jogador_a"):
		_falhar("Não identificou o jogador derrotado.")
		return
	var depois_de_um_dia := Evolucao.aplicar_tempo(criatura, agora + 86400)
	if not bool(depois_de_um_dia.get("alterou", false)):
		_falhar("A criatura não evoluiu após um dia.")
		return
	criatura = depois_de_um_dia["criatura"]
	if int(criatura["ataque"]) <= original_ataque:
		_falhar("Os atributos não aumentaram com a evolução temporal.")
		return
	var sem_repetir := Evolucao.aplicar_tempo(criatura, agora + 86400)
	if bool(sem_repetir.get("alterou", true)):
		_falhar("Aplicou a mesma evolução temporal duas vezes.")
		return
	for i in range(14):
		var resultado := Evolucao.registrar_vitoria(criatura, "jogador_%d" % i, agora + 86400)
		criatura = resultado["criatura"]
	if (criatura["evolucao"]["mutacoes"] as Array).is_empty():
		_falhar("Não gerou mutação após vitórias suficientes.")
		return
	var mutacoes_antes := (criatura["evolucao"]["mutacoes"] as Array).size()
	for i in range(100):
		var resultado := Evolucao.registrar_vitoria(criatura, "outro_%d" % i, agora + 86400)
		criatura = resultado["criatura"]
	if (criatura["evolucao"]["mutacoes"] as Array).size() > Evolucao.MAX_MUTACOES:
		_falhar("Ultrapassou o limite de mutações.")
		return
	var limite := Evolucao.aplicar_tempo(criatura, agora + 365 * 86400)
	criatura = limite["criatura"]
	if int(criatura["evolucao"]["diasAplicados"]) > Evolucao.MAX_DIAS_EVOLUCAO:
		_falhar("A evolução temporal ultrapassou o limite configurado.")
		return
	var aranha_boss := {
		"id":"aranha_ancestral", "individuoId":"aranha_individuo_001", "nome":"Aranha Ancestral",
		"vida":420, "vidaMaxima":900, "ataque":85, "defesa":30,
		"formasCombate":[{
			"id":"aranha_abissal", "nome":"Aranha Abissal", "vidaMaxima":1400,
			"ataque":145, "defesa":65, "agilidade":90, "poderMagico":70,
			"tipoCorpo":"inseto", "porte":"colossal",
			"identidadeVisual":{"corBase":"#51243f","mutacao":"espinhos_abissais"},
			"anatomia":{"partesCorporais":["queliceras","patas_abissais","abdomen_cristalino"]},
			"padroesAtaque":[{"id":"teia_abissal"},{"id":"chuva_de_espinhos"},{"id":"mergulho_predatorio"}],
			"sequenciaTransformacao":{
				"id":"casulo_aranha_abissal",
				"estadoInicial":"tecendo_casulo",
				"eventoInicio":"aranha_tece_casulo",
				"eventoContinua":"aranha_se_recolhe_no_casulo",
				"eventoFinal":"casulo_se_rompe_aranha_abissal_emerge",
				"animacaoId":"aranha_casulo_abissal",
				"bloqueiaAcao":true,
				"faseBloqueante":"tecendo_casulo",
				"turnos":2,
				"efeitosVisuais":["fios_de_teia","casulo_pulsante","ruptura_de_teia"]
			}
		}]
	}
	var inicio_casulo := Evolucao.iniciar_transformacao_batalha(aranha_boss, "aranha_abissal", 2)
	if not bool(inicio_casulo.get("ok", false)):
		_falhar("A aranha não iniciou o casulo para uma forma registrada.")
		return
	var aranha_casulo: Dictionary = inicio_casulo["criatura"]
	if Evolucao.criatura_pode_agir_na_batalha(aranha_casulo) or int(aranha_casulo["transformacaoBatalha"]["turnosRestantes"]) != 2:
		_falhar("O início do casulo precisa registrar dois turnos sem ataque.")
		return
	var casulo_turno_um := Evolucao.avancar_transformacao_batalha(aranha_casulo)
	aranha_casulo = casulo_turno_um["criatura"]
	if str(casulo_turno_um.get("evento", "")) != "aranha_se_recolhe_no_casulo" or int(casulo_turno_um.get("turnosRestantes", 0)) != 1 or bool(casulo_turno_um.get("criaturaPodeAtacar", true)):
		_falhar("A criatura precisa permanecer protegida e sem atacar durante o primeiro turno do casulo.")
		return
	var casulo_turno_dois := Evolucao.avancar_transformacao_batalha(aranha_casulo)
	var aranha_abissal: Dictionary = casulo_turno_dois.get("criatura", {})
	if str(casulo_turno_dois.get("evento", "")) != "casulo_se_rompe_aranha_abissal_emerge" or not bool(casulo_turno_dois.get("criaturaPodeAtacar", false)):
		_falhar("A ruptura deve acontecer somente ao terminar o segundo turno.")
		return
	if str(aranha_abissal.get("formaAtualId", "")) != "aranha_abissal" or str(aranha_abissal.get("nome", "")) != "Aranha Abissal" or int(aranha_abissal.get("ataque", 0)) != 145 or aranha_abissal.get("padroesAtaque", []).size() != 3:
		_falhar("A nova forma precisa substituir nome, atributos, anatomia e conjunto de ataques pelo registro da espécie.")
		return
	if not Evolucao.criatura_pode_agir_na_batalha(aranha_abissal):
		_falhar("A forma transformada deve voltar a agir após a ruptura.")
		return
	var repeticao_transformacao := Evolucao.iniciar_transformacao_batalha(aranha_abissal, "aranha_abissal", 1)
	if bool(repeticao_transformacao.get("ok", true)):
		_falhar("A mesma transformação não pode ser iniciada novamente.")
		return
	var dragao := {
		"id":"dragao_ancestral", "individuoId":"dragao_individuo_007",
		"vida":600, "vidaMaxima":1000, "ataque":120,
		"formasCombate":[{
			"id":"dragao_desperto", "nome":"Dragão do Núcleo Desperto",
			"vidaMaxima":1500, "ataque":190, "tipoCorpo":"draconico",
			"padroesAtaque":[{"id":"sopro_estelar"},{"id":"asa_incandescente"}],
			"sequenciaTransformacao":{
				"id":"despertar_elemental",
				"estadoInicial":"concentrando_energia",
				"eventoInicio":"nucleo_comeca_a_brilhar",
				"eventoContinua":"energia_elemental_expande",
				"eventoFinal":"despertar_do_dragao",
				"animacaoId":"dragao_nucleo_elemental",
				"bloqueiaAcao":true,
				"faseBloqueante":"concentrando_energia",
				"turnos":2,
				"efeitosVisuais":["luz_no_peito","ondas_de_calor"]
			}
		}]
	}
	var inicio_despertar := Evolucao.iniciar_transformacao_batalha(dragao, "dragao_desperto")
	if not bool(inicio_despertar.get("ok", false)):
		_falhar("O dragão não iniciou sua sequência elemental própria.")
		return
	var dragao_em_despertar: Dictionary = inicio_despertar["criatura"]
	if str(dragao_em_despertar["transformacaoBatalha"].get("estado", "")) != "concentrando_energia" or str(inicio_despertar.get("animacaoId", "")) != "dragao_nucleo_elemental":
		_falhar("A sequência do dragão não preservou seu estado e animação específicos.")
		return
	var despertar_intermediario := Evolucao.avancar_transformacao_batalha(dragao_em_despertar)
	dragao_em_despertar = despertar_intermediario["criatura"]
	if str(despertar_intermediario.get("evento", "")) != "energia_elemental_expande" or Evolucao.criatura_pode_agir_na_batalha(dragao_em_despertar):
		_falhar("O dragão deve seguir sua própria etapa e ficar impedido de agir durante a concentração.")
		return
	var despertar_final := Evolucao.avancar_transformacao_batalha(dragao_em_despertar)
	var dragao_desperto: Dictionary = despertar_final.get("criatura", {})
	if str(despertar_final.get("evento", "")) != "despertar_do_dragao" or str(dragao_desperto.get("formaAtualId", "")) != "dragao_desperto" or int(dragao_desperto.get("ataque", 0)) != 190:
		_falhar("A conclusão deve aplicar a forma e os atributos registrados para o dragão.")
		return
	var criatura_sem_evolucao := {"id":"besouro_comum","nome":"Besouro"}
	if bool(Evolucao.iniciar_transformacao_batalha(criatura_sem_evolucao, "forma_inexistente").get("ok", false)):
		_falhar("Uma criatura sem formas registradas não pode receber evolução inventada.")
		return
	print("TESTE DE EVOLUÇÃO PERSISTENTE DE CRIATURAS: aprovado.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE EVOLUÇÃO PERSISTENTE DE CRIATURAS: " + mensagem)
	quit(1)
