extends SceneTree
## Verifica que a identidade escolhida na criação chega intacta às duas apresentações:
## exploração (avatar do mundo) e combate (palco com enquadramento próprio).

const CATALOGO = preload("res://scripts/catalogo_criacao_personagem.gd")
const AVATAR = preload("res://scripts/avatar_personagem.gd")
const PALCO_COMBATE = preload("res://scripts/palco_combate.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var avatar := AVATAR.new() as Node2D
	root.add_child(avatar)
	var palco := PALCO_COMBATE.new() as Control
	root.add_child(palco)
	await process_frame

	# A escala do corpo na arena precisa preservar as diferenças raciais
	# percebidas na exploração: elfo alto/esguio, anão compacto e orc robusto.
	var escala_elfo: Vector2 = PALCO_COMBATE.obter_escala_corporal_batalha("elfo")
	var escala_anao: Vector2 = PALCO_COMBATE.obter_escala_corporal_batalha("anao")
	var escala_orc: Vector2 = PALCO_COMBATE.obter_escala_corporal_batalha("orc")
	var escala_humano: Vector2 = PALCO_COMBATE.obter_escala_corporal_batalha("humano")
	var escala_gigante: Vector2 = PALCO_COMBATE.obter_escala_corporal_batalha("gigante")
	if escala_elfo.y <= escala_humano.y or escala_elfo.x >= escala_humano.x:
		_falhar("A arena não preservou a silhueta alta e esguia do elfo.")
		return
	if escala_anao.y >= escala_humano.y or escala_anao.x <= escala_elfo.x:
		_falhar("A arena não preservou a silhueta compacta do anão.")
		return
	if escala_orc.x <= escala_humano.x or escala_gigante.y <= escala_orc.y:
		_falhar("A arena não preservou as proporções robustas de orc e gigante.")
		return
	if escala_humano != Vector2.ONE:
		_falhar("A escala neutra do humano foi alterada.")
		return

	# A pose da arena deve respirar em repouso e reagir ao impacto sem
	# deslocar inimigos nem alterar qualquer dado lógico do combate.
	var pose_repouso: Dictionary = PALCO_COMBATE.obter_pose_corporal_batalha(0.0, 0.0, "inimigo", "fisico")
	var pose_em_movimento: Dictionary = PALCO_COMBATE.obter_pose_corporal_batalha(1.2, 0.0, "inimigo", "fisico")
	var pose_impacto: Dictionary = PALCO_COMBATE.obter_pose_corporal_batalha(1.2, 1.0, "heroi", "fisico")
	var pose_critico: Dictionary = PALCO_COMBATE.obter_pose_corporal_batalha(1.2, 1.0, "heroi", "critico")
	if pose_repouso.get("escala", Vector2.ONE) == pose_em_movimento.get("escala", Vector2.ONE):
		_falhar("A pose de batalha não apresenta respiração sutil em repouso.")
		return
	if pose_impacto.get("deslocamento", Vector2.ZERO) == pose_em_movimento.get("deslocamento", Vector2.ZERO):
		_falhar("O herói não reage visualmente ao receber impacto.")
		return
	if pose_em_movimento.get("deslocamento", Vector2.ZERO) != pose_repouso.get("deslocamento", Vector2.ZERO) and pose_em_movimento.get("deslocamento", Vector2.ZERO).x != 0.0:
		_falhar("A oscilação de espera deslocou o herói lateralmente sem impacto.")
		return
	if absf(float(pose_critico.get("rotacao", 0.0))) <= absf(float(pose_impacto.get("rotacao", 0.0))):
		_falhar("O impacto crítico não produz reação visual mais intensa.")
		return

	# A leitura traseira usa coluna, ombros e cabeça como linguagem principal:
	# impactos críticos precisam comprimir/inclinar mais; ataques e Supremas
	# preparam o eixo corporal, e esquivas deslocam o centro de equilíbrio.
	var costas_neutras: Dictionary = PALCO_COMBATE.obter_pose_costas_batalha(1.0, 0.0, "inimigo", "fisico")
	var costas_impacto: Dictionary = PALCO_COMBATE.obter_pose_costas_batalha(1.0, 0.8, "heroi", "fisico")
	var costas_critico: Dictionary = PALCO_COMBATE.obter_pose_costas_batalha(1.0, 0.8, "heroi", "critico")
	var costas_ataque: Dictionary = PALCO_COMBATE.obter_pose_costas_batalha(1.0, 0.0, "inimigo", "fisico", 0.24)
	var costas_suprema: Dictionary = PALCO_COMBATE.obter_pose_costas_batalha(1.0, 0.0, "inimigo", "fisico", 99.0, 0.42)
	var costas_esquiva: Dictionary = PALCO_COMBATE.obter_pose_costas_batalha(1.0, 0.0, "heroi", "esquiva")
	if is_equal_approx(float(costas_neutras.get("inclinacao_tronco", 0.0)), float(costas_impacto.get("inclinacao_tronco", 0.0))):
		_falhar("O tronco traseiro não inclina ao receber dano.")
		return
	if float(costas_critico.get("recuo", 0.0)) <= float(costas_impacto.get("recuo", 0.0)):
		_falhar("O impacto crítico não amplia o recuo corporal traseiro.")
		return
	if costas_neutras.get("ombros", Vector2.ZERO) == costas_ataque.get("ombros", Vector2.ZERO):
		_falhar("A preparação do golpe não altera a linha dos ombros.")
		return
	if costas_neutras.get("cabeca", Vector2.ZERO) == costas_suprema.get("cabeca", Vector2.ZERO):
		_falhar("A Suprema não prepara a cabeça e o eixo superior do personagem.")
		return
	var pose_tronco_repouso: Dictionary = PALCO_COMBATE.obter_pose_corporal_batalha(1.0, 0.0, "heroi", "fisico")
	var pose_tronco_santoryu: Dictionary = PALCO_COMBATE.obter_pose_corporal_batalha(1.0, 0.0, "heroi", "fisico", 0.19, 99.0, "espada")
	if is_equal_approx(float(pose_tronco_repouso.get("rotacao", 0.0)), float(pose_tronco_santoryu.get("rotacao", 0.0))):
		_falhar("O tronco não transfere o peso durante a execução da katana.")
		return
	var ombros_altura_repouso: Vector2 = costas_neutras.get("altura_ombros", Vector2.ZERO)
	var ombros_altura_ataque: Vector2 = costas_ataque.get("altura_ombros", Vector2.ZERO)
	if ombros_altura_repouso == ombros_altura_ataque:
		_falhar("Os ombros não acompanham a antecipação do golpe.")
		return
	if is_zero_approx(float(costas_ataque.get("rotacao_cabeca", 0.0))):
		_falhar("A nuca não compensa discretamente a inclinação do golpe.")
		return
	if is_equal_approx(float(costas_neutras.get("inclinacao_tronco", 0.0)), float(costas_esquiva.get("inclinacao_tronco", 0.0))):
		_falhar("A esquiva não muda a inclinação do tronco.")
		return

	# A arma altera a biomecânica: armas pesadas exigem arco maior e
	# deslocamento de pernas; armas rápidas preservam uma guarda compacta.
	var familia_bisento := PALCO_COMBATE.obter_familia_arma_batalha("murakumogiri")
	var familia_machado := PALCO_COMBATE.obter_familia_arma_batalha("bruiser_axe")
	var familia_katana := PALCO_COMBATE.obter_familia_arma_batalha("enma")
	var familia_arco := PALCO_COMBATE.obter_familia_arma_batalha("arco_teixo")
	if familia_bisento != "bisento" or familia_machado != "machado" or familia_katana != "espada" or familia_arco != "arco":
		_falhar("O identificador da arma não foi convertido para sua família biomecânica.")
		return

	# O golpe tem quatro fases temporais reais no relógio visual, com
	# recuperação mais longa para armas pesadas e retorno rápido para adagas.
	var duracao_pesada := PALCO_COMBATE.obter_duracao_golpe_visual("bisento")
	var duracao_katana := PALCO_COMBATE.obter_duracao_golpe_visual("espada")
	var duracao_adaga := PALCO_COMBATE.obter_duracao_golpe_visual("adaga")
	if not (duracao_pesada > duracao_katana and duracao_katana > duracao_adaga):
		_falhar("A duração do golpe não respeita peso e velocidade da família de arma.")
		return
	var fase_antecipacao := PALCO_COMBATE.obter_fase_ataque_visual(duracao_katana * 0.10, "espada")
	var fase_execucao := PALCO_COMBATE.obter_fase_ataque_visual(duracao_katana * 0.38, "espada")
	var fase_contato := PALCO_COMBATE.obter_fase_ataque_visual(duracao_katana * 0.60, "espada")
	var fase_recuperacao := PALCO_COMBATE.obter_fase_ataque_visual(duracao_katana * 0.84, "espada")
	var fase_repouso := PALCO_COMBATE.obter_fase_ataque_visual(duracao_katana, "espada")
	if str(fase_antecipacao.get("fase", "")) != "antecipacao" or str(fase_execucao.get("fase", "")) != "execucao":
		_falhar("A preparação e a execução do golpe não têm janelas distintas.")
		return
	if str(fase_contato.get("fase", "")) != "contato" or str(fase_recuperacao.get("fase", "")) != "recuperacao":
		_falhar("O contato e a recuperação do golpe não têm janelas distintas.")
		return
	if str(fase_repouso.get("fase", "")) != "repouso" or float(fase_repouso.get("intensidade", 1.0)) != 0.0:
		_falhar("A animação não retorna à guarda depois do ciclo completo.")
		return
	if float(fase_contato.get("intensidade", 0.0)) < float(fase_execucao.get("intensidade", 0.0)):
		_falhar("O contato não mantém a pose de impacto do golpe.")
		return
	var costas_bisento_em_movimento := PALCO_COMBATE.obter_pose_costas_batalha(0.0, 0.0, "inimigo", "fisico", 0.20, 99.0, "bisento")
	var costas_adaga_em_movimento := PALCO_COMBATE.obter_pose_costas_batalha(0.0, 0.0, "inimigo", "fisico", 0.20, 99.0, "adaga")
	if costas_bisento_em_movimento.get("ombros", Vector2.ZERO) == costas_adaga_em_movimento.get("ombros", Vector2.ZERO):
		_falhar("O tronco e os ombros ignoram a duração própria de cada família de arma.")
		return
	var pose_peso := PALCO_COMBATE.obter_pose_membros_batalha(1.0, 0.24, 99.0, 0.0, "fisico", false, "bisento")
	var pose_katana := PALCO_COMBATE.obter_pose_membros_batalha(1.0, 0.24, 99.0, 0.0, "fisico", false, "espada")
	var pose_arco := PALCO_COMBATE.obter_pose_membros_batalha(1.0, 0.24, 99.0, 0.0, "fisico", false, "arco")
	if absf(float(pose_peso.get("braco_direito", 0.0))) <= absf(float(pose_katana.get("braco_direito", 0.0))):
		_falhar("O bisento não exige um arco de golpe mais amplo que a katana.")
		return
	if absf(float(pose_arco.get("braco_direito", 0.0))) >= absf(float(pose_katana.get("braco_direito", 0.0))):
		_falhar("A postura do arco não preserva uma amplitude própria de disparo.")
		return

	# Golpes e esquivas precisam produzir poses distintas nos quatro membros.
	var pose_neutra: Dictionary = PALCO_COMBATE.obter_pose_membros_batalha(0.0, 99.0, 99.0, 0.0, "neutro")
	var pose_golpe: Dictionary = PALCO_COMBATE.obter_pose_membros_batalha(0.0, 0.24, 99.0, 0.0, "neutro")
	var pose_suprema: Dictionary = PALCO_COMBATE.obter_pose_membros_batalha(0.0, 99.0, 0.42, 0.0, "neutro")
	var pose_esquiva: Dictionary = PALCO_COMBATE.obter_pose_membros_batalha(0.0, 99.0, 99.0, 0.0, "esquiva")
	if is_equal_approx(float(pose_neutra.get("braco_direito", 0.0)), float(pose_golpe.get("braco_direito", 0.0))):
		_falhar("O golpe não articula o braço de ataque.")
		return
	if is_equal_approx(float(pose_neutra.get("perna_esquerda", 0.0)), float(pose_esquiva.get("perna_esquerda", 0.0))):
		_falhar("A esquiva não altera a postura das pernas.")
		return
	if is_equal_approx(float(pose_neutra.get("braco_esquerdo", 0.0)), float(pose_suprema.get("braco_esquerdo", 0.0))):
		_falhar("A Suprema não produz uma pose corporal própria.")
		return

	# A geometria compartilhada mantém luvas e braceletes presos ao membro,
	# inclusive quando o braço gira durante a animação.
	var raiz_braco := Vector2(8, -7)
	var geometria_repouso: Dictionary = PALCO_COMBATE.obter_geometria_membro_articulado(raiz_braco, 0.12, 17.0)
	var geometria_golpe: Dictionary = PALCO_COMBATE.obter_geometria_membro_articulado(raiz_braco, float(pose_golpe.get("braco_direito", 0.12)), 17.0)
	if geometria_repouso.get("extremidade", Vector2.ZERO).distance_to(geometria_golpe.get("extremidade", Vector2.ZERO)) < 1.0:
		_falhar("A mão não acompanha a rotação do braço durante o golpe.")
		return
	var ponto_pulso: Vector2 = geometria_golpe.get("pulso", Vector2.ZERO)
	var ponto_mao: Vector2 = geometria_golpe.get("extremidade", Vector2.ZERO)
	var ancoragem_neutra := PALCO_COMBATE.obter_geometria_membro_articulado(raiz_braco, float(pose_neutra.get("braco_direito", 0.12)), 17.0)
	var ancoragem_golpe := PALCO_COMBATE.obter_geometria_membro_articulado(raiz_braco, float(pose_golpe.get("braco_direito", 0.12)), 17.0)
	var mao_neutra: Vector2 = ancoragem_neutra["extremidade"]
	var mao_golpe: Vector2 = ancoragem_golpe["extremidade"]
	if mao_neutra.distance_to(mao_golpe) < 1.0:
		_falhar("A ancoragem da arma não acompanha a mão durante o golpe.")
		return
	var distancia_pulso := ponto_pulso.distance_to(raiz_braco)
	var distancia_mao := ponto_mao.distance_to(raiz_braco)
	if distancia_pulso <= 0.0 or distancia_pulso >= distancia_mao:
		_falhar("O ponto de fixação do bracelete saiu do segmento do antebraço.")
		return

	# Grevas e calçados reutilizam os mesmos pontos do joelho e do pé:
	# uma esquiva deve deslocar a canela e a extremidade sem soltar o acessório.
	var raiz_perna := Vector2(3, 10)
	var geometria_perna_neutra: Dictionary = PALCO_COMBATE.obter_geometria_membro_articulado(raiz_perna, 0.0, 18.0)
	var geometria_perna_esquiva: Dictionary = PALCO_COMBATE.obter_geometria_membro_articulado(raiz_perna, float(pose_esquiva.get("perna_direita", 0.0)), 18.0)
	var joelho: Vector2 = geometria_perna_esquiva.get("cotovelo", Vector2.ZERO)
	var pe: Vector2 = geometria_perna_esquiva.get("extremidade", Vector2.ZERO)
	var centro_caneleira := joelho.lerp(pe, 0.54)
	if geometria_perna_neutra.get("extremidade", Vector2.ZERO).distance_to(pe) < 1.0:
		_falhar("A perna não acompanha a postura de esquiva.")
		return
	var eixo_canela := pe - joelho
	var projecao_caneleira := (centro_caneleira - joelho).dot(eixo_canela) / maxf(eixo_canela.length_squared(), 0.001)
	var desvio_caneleira := absf((centro_caneleira - joelho).cross(eixo_canela.normalized()))
	if projecao_caneleira < 0.20 or projecao_caneleira > 0.88 or desvio_caneleira > 0.1:
		_falhar("A greva não permanece alinhada ao segmento da canela.")
		return

	var combinacoes := 0
	for raca_id in CATALOGO.RACAS.keys():
		for sexo_id in ["masculino", "feminino"]:
			var aparencias: Array = CATALOGO.opcoes_aparencia(sexo_id)
			var perfil: Dictionary = CATALOGO.montar_perfil(sexo_id, str(aparencias[0]), str(raca_id), "espadachim")
			perfil["nome"] = "Teste"
			perfil["personagemCriado"] = true
			perfil["equipamentos"] = {}
			avatar.call("configurar", perfil)
			if str(avatar.raca_id) != raca_id or str(avatar.sexo) != sexo_id:
				_falhar("A exploração perdeu a identidade racial/sexual de %s (%s)." % [raca_id, sexo_id])
				return
			if not avatar.equipamentos.is_empty():
				_falhar("A exploração adicionou equipamento inicial a %s." % raca_id)
				return

			var inimigo := {
				"id":"alvo_teste", "nome":"Alvo de teste", "vida":30, "vidaMaxima":30,
				"chefe":false, "porte":"medio", "anatomia":{}, "eventosAnatomicos":[]
			}
			palco.configurar(perfil, inimigo)
			if str(palco.dados_visuais_jogador.get("racaId", "")) != raca_id:
				_falhar("O combate perdeu a raça %s." % raca_id)
				return
			if str(palco.dados_visuais_jogador.get("sexo", "")) != sexo_id:
				_falhar("O combate perdeu o sexo visual de %s." % raca_id)
				return
			if str(palco.dados_visuais_jogador.get("aparenciaId", "")) != str(aparencias[0]):
				_falhar("O combate perdeu a aparência selecionada de %s." % raca_id)
				return
			if not palco.equipamentos_visuais_jogador.is_empty():
				_falhar("O combate inventou equipamento inicial para %s." % raca_id)
				return
			combinacoes += 1

	# O cabelo longo precisa ter mechas simuladas na exploração e reagir
	# ao dano sem tocar na vida ou no estado autoritativo do personagem.
	var perfil_cabelo: Dictionary = CATALOGO.montar_perfil("masculino", "masc_cabelo_longo", "humano", "espadachim")
	perfil_cabelo["equipamentos"] = {}
	avatar.call("configurar", perfil_cabelo)
	if avatar.get_node_or_null("FisicaCabelo") == null or avatar.get("_mechas_fisicas").is_empty():
		_falhar("O cabelo longo não criou cadeias físicas de mechas na exploração.")
		return
	avatar.call("reagir_a_dano", 1.0, Vector2(1.0, 0.0))
	var impulso_cabelo: Vector2 = avatar.get("_impulso_cabelo")
	if impulso_cabelo.length() <= 0.0:
		_falhar("O cabelo não recebeu impulso ao sofrer dano.")
		return

	# O rosto frontal possui olhos, sobrancelhas e boca animáveis; as
	# expressões não devem exigir trocar o perfil ou recriar o avatar.
	var camada_rosto := avatar.get_node_or_null("CamadaRostoFrontal")
	if camada_rosto == null or camada_rosto.get_node_or_null("OlhoEsquerdo") == null or camada_rosto.get_node_or_null("BocaExpressao") == null:
		_falhar("A camada facial não criou olhos e boca independentes.")
		return
	avatar.call("definir_expressao", "raiva")
	var sobrancelhas: Array = avatar.get("_sobrancelhas_expressao")
	if str(avatar.get("_expressao_atual")) != "raiva" or sobrancelhas.size() != 2 or is_equal_approx(float(sobrancelhas[0].rotation), float(sobrancelhas[1].rotation)):
		_falhar("A expressão de raiva não articula as sobrancelhas.")
		return
	avatar.call("definir_expressao", "surpresa")
	var olhos: Array = avatar.get("_olhos_expressao")
	if olhos.size() != 2 or float(olhos[0].scale.y) <= 1.0:
		_falhar("A expressão de surpresa não amplia os olhos.")
		return
	avatar.call("definir_expressao", "neutra")
	if str(avatar.get("_expressao_atual")) != "neutra":
		_falhar("O avatar não retorna à expressão neutra.")
		return

	# Eventos contextuais acionam expressões temporárias e retornam à neutralidade.
	avatar.call("reagir_a_evento", "jogador sofre dano", 1.2)
	if str(avatar.get("_expressao_atual")) != "dor" or float(avatar.get("_duracao_expressao")) <= 0.0:
		_falhar("Receber dano não dispara uma expressão temporária de dor.")
		return
	avatar.call("_atualizar_expressao", 1.0)
	if str(avatar.get("_expressao_atual")) != "neutra":
		_falhar("A expressão de dor não termina após sua duração.")
		return
	avatar.call("reagir_a_evento", "ativou habilidade suprema")
	if str(avatar.get("_expressao_atual")) != "esforco":
		_falhar("Ativar uma habilidade não dispara a expressão de esforço.")
		return
	avatar.call("_atualizar_expressao", 1.0)
	avatar.call("reagir_a_evento", "descoberta surpresa")
	if str(avatar.get("_expressao_atual")) != "surpresa":
		_falhar("Uma descoberta não dispara a expressão de surpresa.")
		return
	avatar.call("_atualizar_expressao", 1.0)
	if str(avatar.get("_expressao_atual")) != "neutra":
		_falhar("A expressão contextual de surpresa não retorna à neutralidade.")
		return

	# Na arena, cada mecha tem três segmentos com atraso. Um crítico deve
	# produzir reação maior que um impacto comum; tranças amortecem o balanço.
	var cabelo_neutro: Array = PALCO_COMBATE.obter_angulos_mecha_batalha(1.0, 0.0, "fisico", "", 0)
	var cabelo_impacto: Array = PALCO_COMBATE.obter_angulos_mecha_batalha(1.0, 0.8, "fisico", "impacto_pesado", 0)
	var cabelo_critico: Array = PALCO_COMBATE.obter_angulos_mecha_batalha(1.0, 0.8, "critico", "impacto_pesado", 0)
	var cabelo_trancas: Array = PALCO_COMBATE.obter_angulos_mecha_batalha(1.0, 0.8, "fisico", "impacto_pesado", 0, true)
	if cabelo_impacto.size() != 3 or cabelo_neutro == cabelo_impacto:
		_falhar("As mechas da arena não têm movimento segmentado ou resposta ao impacto.")
		return
	if is_equal_approx(float(cabelo_impacto[0]), float(cabelo_impacto[1])) or is_equal_approx(float(cabelo_impacto[1]), float(cabelo_impacto[2])):
		_falhar("Raiz, meio e ponta da mecha receberam o mesmo ângulo; a inércia segmentada se perdeu.")
		return
	if absf(float(cabelo_critico[2])) <= absf(float(cabelo_impacto[2])):
		_falhar("O cabelo não reage com mais força a um golpe crítico.")
		return
	if absf(float(cabelo_trancas[2])) >= absf(float(cabelo_impacto[2])):
		_falhar("As tranças não têm balanço amortecido próprio.")
		return
	var cabelo_sem_golpe: Array = PALCO_COMBATE.obter_angulos_mecha_batalha(1.0, 0.0, "fisico", "", 0, false, 99.0, "espada")
	var cabelo_em_golpe: Array = PALCO_COMBATE.obter_angulos_mecha_batalha(1.0, 0.0, "fisico", "", 0, false, 0.19, "espada")
	if cabelo_sem_golpe == cabelo_em_golpe:
		_falhar("O cabelo não absorve a aceleração e o arrasto do golpe.")
		return
	var capa_repouso: Dictionary = PALCO_COMBATE.obter_movimento_capa_batalha(1.0, 99.0, "espada")
	var capa_golpe: Dictionary = PALCO_COMBATE.obter_movimento_capa_batalha(1.0, 0.19, "espada")
	if is_equal_approx(float(capa_repouso.get("deslocamento", 0.0)), float(capa_golpe.get("deslocamento", 0.0))):
		_falhar("A capa não acompanha a aceleração do golpe.")
		return
	if float(capa_golpe.get("arrasto", 0.0)) <= 0.0:
		_falhar("A capa não recebe inércia residual no contato da arma.")
		return
	var acessorio_leve: Dictionary = PALCO_COMBATE.obter_inercia_acessorio_batalha(1.0, 0.19, "espada", 0.35, "mao")
	var acessorio_pesado: Dictionary = PALCO_COMBATE.obter_inercia_acessorio_batalha(1.0, 0.19, "espada", 1.8, "cintura")
	var acessorio_reposto: Dictionary = PALCO_COMBATE.obter_inercia_acessorio_batalha(1.0, 99.0, "espada", 1.8, "cintura")
	if acessorio_leve == acessorio_pesado:
		_falhar("Acessórios leves e pesados estão usando a mesma resposta física.")
		return
	if acessorio_pesado == acessorio_reposto:
		_falhar("Cinto e bolsa não reagem à aceleração e ao arrasto do golpe.")
		return
	if absf(float(acessorio_pesado.get("angulo", 0.0))) > 0.32:
		_falhar("A inércia de um acessório ultrapassou o limite visual seguro.")
		return

	# Escudos, placas rígidas e arma secundária têm respostas próprias,
	# diferentes da inércia flexível de cabelo/capa/acessórios.
	var escudo_neutro := PALCO_COMBATE.obter_resposta_escudo_batalha(1.0, 99.0, 0.0, 2.0)
	var escudo_impacto := PALCO_COMBATE.obter_resposta_escudo_batalha(1.0, 99.0, 0.9, 2.0)
	var escudo_leve := PALCO_COMBATE.obter_resposta_escudo_batalha(1.0, 0.19, 0.0, 1.0)
	var escudo_pesado := PALCO_COMBATE.obter_resposta_escudo_batalha(1.0, 0.19, 0.0, 3.0)
	if escudo_neutro == escudo_impacto or escudo_leve == escudo_pesado:
		_falhar("O escudo não distingue absorção de impacto e massa.")
		return
	if absf(float(escudo_impacto.get("angulo", 0.0))) > 0.12 or float(escudo_impacto.get("travamento", 0.0)) < 0.72:
		_falhar("O escudo perde a linha de guarda ou gira como tecido.")
		return
	var placa_ombro := PALCO_COMBATE.obter_resposta_armadura_rigida_batalha(1.0, 0.8, "ombro")
	var placa_peitoral := PALCO_COMBATE.obter_resposta_armadura_rigida_batalha(1.0, 0.8, "peitoral")
	var placa_greva := PALCO_COMBATE.obter_resposta_armadura_rigida_batalha(1.0, 0.8, "greva")
	if placa_ombro == placa_peitoral or placa_greva == placa_peitoral:
		_falhar("Ombreiras, peitoral e grevas não preservam massas próprias.")
		return
	for placa in [placa_ombro, placa_peitoral, placa_greva]:
		if absf(float(placa.get("angulo", 1.0))) > 0.035 or Vector2(placa.get("deslocamento", Vector2.ZERO)).length() > 0.3:
			_falhar("Uma peça rígida de armadura está oscilando além da folga física permitida.")
			return
	var arma_secundaria_leve := PALCO_COMBATE.obter_trajetoria_arma_secundaria_batalha(0.19, "adaga", "adagas_galho")
	var arma_secundaria_pesada := PALCO_COMBATE.obter_trajetoria_arma_secundaria_batalha(0.19, "bisento", "murakumogiri")
	var arma_principal := PALCO_COMBATE.obter_trajetoria_arma_visual(0.19, "espada")
	if arma_secundaria_leve == arma_secundaria_pesada or arma_secundaria_leve == arma_principal:
		_falhar("A arma secundária está copiando o arco principal ou ignorando sua própria massa.")
		return
	if float(arma_secundaria_pesada.get("massa", 0.0)) <= float(arma_secundaria_leve.get("massa", 0.0)):
		_falhar("A arma secundária pesada não apresenta atraso/inércia maior que a leve.")
		return

	# Bloqueio, impacto lateral e golpe pesado transferem forças diferentes
	# para o escudo e para as placas, sem quebrar a ligação às articulações.
	var escudo_bloqueio := PALCO_COMBATE.obter_resposta_escudo_batalha(1.0, 99.0, 0.45, 2.0, "defesa", "espada")
	var escudo_lateral := PALCO_COMBATE.obter_resposta_escudo_batalha(1.0, 99.0, 0.45, 2.0, "impacto_lateral", "espada")
	var escudo_golpe_pesado := PALCO_COMBATE.obter_resposta_escudo_batalha(1.0, 99.0, 0.45, 2.0, "impacto_lateral", "bisento")
	if escudo_bloqueio == escudo_lateral or escudo_lateral == escudo_golpe_pesado:
		_falhar("O escudo não diferencia bloqueio, impacto lateral e golpe pesado.")
		return
	if not bool(escudo_bloqueio.get("bloqueio", false)) or float(escudo_bloqueio.get("travamento", 0.0)) <= 0.72:
		_falhar("A postura de bloqueio não mantém o escudo firme.")
		return
	var braco_guarda := PALCO_COMBATE.obter_geometria_membro_articulado(Vector2(-8, -7), -0.48, 17.0)
	var ancora := PALCO_COMBATE.obter_ancora_escudo_batalha(braco_guarda, -0.48, escudo_bloqueio)
	var mao_guarda: Vector2 = braco_guarda["extremidade"]
	if Vector2(ancora.get("mao", Vector2.ZERO)).distance_to(mao_guarda) > 0.001:
		_falhar("O escudo perdeu a referência da mão durante o bloqueio.")
		return
	if Vector2(ancora.get("posicao", Vector2.ZERO)).distance_to(mao_guarda) > 5.0:
		_falhar("O escudo se desprende visualmente do antebraço.")
		return
	var placa_lateral := PALCO_COMBATE.obter_resposta_armadura_rigida_batalha(1.0, 0.8, "ombro", "impacto_lateral", "bisento")
	var placa_defesa := PALCO_COMBATE.obter_resposta_armadura_rigida_batalha(1.0, 0.8, "ombro", "defesa", "espada")
	if placa_lateral == placa_defesa:
		_falhar("As placas rígidas ignoram a direção do impacto e a postura defensiva.")
		return
	if float(ancora.get("folga", 0.0)) < 2.9:
		_falhar("O escudo não mantém folga física mínima da mão.")
		return
	var ombreira_esquerda := PALCO_COMBATE.obter_ancora_placa_ombro_batalha(Vector2(-8, -7), -0.48, placa_defesa, "esquerdo")
	var ombreira_direita := PALCO_COMBATE.obter_ancora_placa_ombro_batalha(Vector2(8, -7), 0.48, placa_lateral, "direito")
	if float(ombreira_esquerda.get("folga_pescoco", 0.0)) < 7.49 or float(ombreira_direita.get("folga_pescoco", 0.0)) < 7.49:
		_falhar("Uma ombreira invade a zona de folga do pescoço.")
		return
	if Vector2(ombreira_esquerda.get("posicao", Vector2.ZERO)).distance_to(Vector2(-8, -7)) < 1.0:
		_falhar("A ombreira esquerda deixou de acompanhar a raiz do braço.")
		return
	var pose_bloqueio := PALCO_COMBATE.obter_pose_membros_batalha(1.0, 99.0, 99.0, 0.0, "defesa")
	var pose_neutra_bloqueio := PALCO_COMBATE.obter_pose_membros_batalha(1.0, 99.0, 99.0, 0.0, "neutro")
	if is_equal_approx(float(pose_bloqueio.get("braco_esquerdo", 0.0)), float(pose_neutra_bloqueio.get("braco_esquerdo", 0.0))):
		_falhar("O braço esquerdo não assume postura própria de bloqueio.")
		return

	# A lâmina deve descrever um arco com atraso de massa, e não apenas
	# girar de forma uniforme junto do braço.
	var lamina_antecipacao := PALCO_COMBATE.obter_trajetoria_arma_visual(0.06, "espada")
	var lamina_execucao := PALCO_COMBATE.obter_trajetoria_arma_visual(0.19, "espada")
	var lamina_contato := PALCO_COMBATE.obter_trajetoria_arma_visual(0.29, "espada")
	var lamina_recuperacao := PALCO_COMBATE.obter_trajetoria_arma_visual(0.40, "espada")
	var lamina_repouso := PALCO_COMBATE.obter_trajetoria_arma_visual(0.50, "espada")
	if str(lamina_antecipacao.get("fase", "")) != "antecipacao" or float(lamina_antecipacao.get("rotacao", 0.0)) >= 0.0:
		_falhar("A lâmina não recua na preparação do golpe.")
		return
	if str(lamina_execucao.get("fase", "")) != "execucao" or float(lamina_execucao.get("rotacao", 0.0)) <= 0.0:
		_falhar("A lâmina não acelera pelo arco de execução.")
		return
	if str(lamina_contato.get("fase", "")) != "contato" or float(lamina_contato.get("arrasto", 0.0)) <= 0.0:
		_falhar("O contato não preserva a inércia da arma.")
		return
	if str(lamina_recuperacao.get("fase", "")) != "recuperacao" or float(lamina_recuperacao.get("rotacao", 0.0)) <= 0.0:
		_falhar("A arma não apresenta retorno amortecido.")
		return
	if str(lamina_repouso.get("fase", "")) != "repouso" or not is_zero_approx(float(lamina_repouso.get("rotacao", 1.0))):
		_falhar("A lâmina não se estabiliza na guarda ao fim do golpe.")
		return
	var lamina_pesada := PALCO_COMBATE.obter_trajetoria_arma_visual(0.34, "bisento")
	var lamina_leve := PALCO_COMBATE.obter_trajetoria_arma_visual(0.18, "adaga")
	if absf(float(lamina_pesada.get("rotacao", 0.0))) <= absf(float(lamina_leve.get("rotacao", 0.0))):
		_falhar("O arco da arma pesada não demonstra maior inércia que o da adaga.")
		return
	var deslocamento_lamina_teste: Vector2 = lamina_execucao.get("deslocamento", Vector2.ZERO)
	if deslocamento_lamina_teste.length() <= 0.0:
		_falhar("A trajetória da lâmina não desloca a ponta durante a execução.")
		return

	# Santoryu: Enma conduz o arco, Sandai cruza em apoio e Wado acompanha
	# a cabeça com deslocamento curto. Os três movimentos permanecem sincronizados.
	var trajetoria_enma := PALCO_COMBATE.obter_trajetoria_santoryu_visual(0.19, "enma")
	var trajetoria_sandai := PALCO_COMBATE.obter_trajetoria_santoryu_visual(0.19, "sandai")
	var trajetoria_wado := PALCO_COMBATE.obter_trajetoria_santoryu_visual(0.19, "wado")
	if str(trajetoria_enma.get("fase", "")) != "execucao" or str(trajetoria_sandai.get("fase", "")) != "execucao" or str(trajetoria_wado.get("fase", "")) != "execucao":
		_falhar("As três lâminas Santoryu perderam a sincronização da fase de execução.")
		return
	if is_equal_approx(float(trajetoria_enma.get("rotacao", 0.0)), float(trajetoria_sandai.get("rotacao", 0.0))) or is_equal_approx(float(trajetoria_enma.get("rotacao", 0.0)), float(trajetoria_wado.get("rotacao", 0.0))):
		_falhar("As três lâminas Santoryu repetem o mesmo arco angular.")
		return
	var deslocamento_enma: Vector2 = trajetoria_enma.get("deslocamento", Vector2.ZERO)
	var deslocamento_sandai: Vector2 = trajetoria_sandai.get("deslocamento", Vector2.ZERO)
	var deslocamento_wado: Vector2 = trajetoria_wado.get("deslocamento", Vector2.ZERO)
	if deslocamento_enma.distance_to(deslocamento_sandai) < 0.5 or deslocamento_enma.distance_to(deslocamento_wado) < 0.5:
		_falhar("As três lâminas Santoryu não têm deslocamentos independentes.")
		return
	if deslocamento_wado.length() >= deslocamento_enma.length():
		_falhar("A Wado na boca não preserva um movimento curto e controlado.")
		return

	avatar.queue_free()
	palco.queue_free()
	print("PERSPECTIVAS E CABELO OK: %d combinações raciais preservadas; física de mechas reage a movimento e dano na exploração e na arena." % combinacoes)
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE PERSPECTIVAS: " + mensagem)
	quit(1)
