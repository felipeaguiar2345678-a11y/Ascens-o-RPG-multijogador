extends SceneTree
const Ambientes = preload("res://scripts/sistema_ambientes_mundo.gd")
const Geometria = preload("res://scripts/sistema_geometria_mundo.gd")

func _initialize() -> void:
	var lago := Ambientes.obter_contexto(Vector2(1530, 820))
	if str(lago.get("habitat", "")) != "agua_doce" or str(lago.get("ecossistemaId", "")) != "central":
		_falhar("O lago não foi identificado como habitat de água doce.")
		return
	var montanha := Ambientes.obter_contexto(Vector2(1780, 580))
	if str(montanha.get("ecossistemaId", "")) != "montanhas_gelidas" or int(montanha.get("altitude", 0)) <= 0:
		_falhar("A altitude e o ecossistema das montanhas não foram reconhecidos.")
		return
	var pantano := Ambientes.obter_contexto(Vector2(1815, 1450))
	if str(pantano.get("habitat", "")) != "agua_pantanosa":
		_falhar("A lagoa do pântano não foi reconhecida como ambiente aquático.")
		return
	var floresta := Ambientes.obter_contexto(Vector2(400, 900))
	if str(floresta.get("ecossistemaId", "")) != "floresta_arcana":
		_falhar("A floresta não foi identificada no ecossistema correto.")
		return
	var deserto := Ambientes.obter_contexto(Vector2(650, 1740))
	if str(deserto.get("ecossistemaId", "")) != "deserto_ancestral":
		_falhar("As dunas não foram identificadas no ecossistema correto.")
		return
	var rio := Ambientes.obter_contexto(Vector2(1430, 1220))
	if str(rio.get("ecossistemaId", "")) != "central" or str(rio.get("bioma", "")) != "rio" or str(rio.get("habitat", "")) != "rio" or not bool(rio.get("agua", false)):
		_falhar("O leito do rio não foi identificado como habitat aquático.")
		return

	# O leito usa os mesmos pontos de controle, mas a classificação consulta
	# uma curva pré-calculada para não formar cotovelos entre os segmentos.
	var eixo_rio := Ambientes.obter_pontos_centro_rio()
	if eixo_rio.size() < Ambientes.PONTOS_RIO.size() * 3:
		_falhar("O eixo do rio não foi subdividido para acompanhar meandros suaves.")
		return
	if eixo_rio[0].distance_to(Ambientes.PONTOS_RIO[0]) > 0.01 or eixo_rio[eixo_rio.size() - 1].distance_to(Ambientes.PONTOS_RIO[Ambientes.PONTOS_RIO.size() - 1]) > 0.01:
		_falhar("A suavização não pode deslocar as nascentes nem a foz do rio.")
		return
	for ponto_controle in Ambientes.PONTOS_RIO:
		if Ambientes.distancia_ao_rio(ponto_controle) > 1.0:
			_falhar("Um ponto de controle geográfico deixou de pertencer ao leito suavizado.")
			return
	for indice in range(1, eixo_rio.size() - 1):
		var direcao_anterior := (eixo_rio[indice] - eixo_rio[indice - 1]).normalized()
		var direcao_seguinte := (eixo_rio[indice + 1] - eixo_rio[indice]).normalized()
		if absf(direcao_anterior.angle_to(direcao_seguinte)) > deg_to_rad(40.0):
			_falhar("O eixo do rio ainda possui uma mudança angular abrupta.")
			return
	var amostra_meandro: Vector2 = eixo_rio[mini(eixo_rio.size() - 1, int(float(eixo_rio.size()) * 0.55))]
	# O eixo suavizado continua no retângulo legado; converter para a geografia
	# atual antes de consultar o classificador do mundo, que espera +400 em Y.
	var amostra_meandro_mundo := Geometria.migrar_posicao_legada(amostra_meandro)
	var contexto_meandro := Ambientes.obter_contexto(amostra_meandro_mundo)
	if str(contexto_meandro.get("habitat", "")) != "rio":
		_falhar("O habitat aquático não acompanha o novo eixo suavizado do rio.")
		return
	var aurelia := Ambientes.obter_contexto(Vector2(1260, 1010))
	if str(aurelia.get("ecossistemaId", "")) != "imperio" or str(aurelia.get("habitat", "")) != "urbano":
		_falhar("A área urbana de Aurelia não foi identificada.")
		return
	var mar := Ambientes.obter_contexto(Vector2(1200, 100))
	if str(mar.get("ecossistemaId", "")) != "mar_eternal" or str(mar.get("habitat", "")) != "mar_aberto" or not bool(mar.get("agua", false)):
		_falhar("A faixa oceânica navegável não foi reconhecida como Mar Eterno.")
		return
	var especie_base := {"ecossistemaId":"floresta_arcana","bioma":"bosque","habitat":"floresta"}
	if not Ambientes.contexto_corresponde_a_especie(floresta, especie_base):
		_falhar("Uma espécie deve reconhecer seu habitat de origem.")
		return
	var especie_habitat_errado := especie_base.duplicate(true)
	especie_habitat_errado["habitat"] = "rio"
	if Ambientes.contexto_corresponde_a_especie(floresta, especie_habitat_errado):
		_falhar("Uma espécie não pode aparecer fora de seu habitat sem autorização.")
		return
	var especie_alternativa := especie_habitat_errado.duplicate(true)
	especie_alternativa["ecologia"] = {"habitatsAlternativos":["floresta"]}
	if not Ambientes.contexto_corresponde_a_especie(floresta, especie_alternativa):
		_falhar("A espécie deve poder ocupar um habitat alternativo declarado.")
		return
	var bioma_incorreto := especie_base.duplicate(true)
	bioma_incorreto["bioma"] = "dunas"
	if Ambientes.contexto_corresponde_a_especie(floresta, bioma_incorreto):
		_falhar("A declaração de habitat alternativo não pode ignorar o bioma.")
		return
	var clareira_visual := Ambientes.obter_contexto(Vector2(400, 900))
	if str(clareira_visual.get("zonaVisual", "")) != "clareiras_ocidentais":
		_falhar("A sub-região visual das clareiras ocidentais não foi identificada.")
		return
	if str(clareira_visual.get("ecossistemaId", "")) != "floresta_arcana" or str(clareira_visual.get("bioma", "")) != "bosque" or str(clareira_visual.get("habitat", "")) != "floresta":
		_falhar("A identidade visual não pode alterar a ecologia autoritativa da floresta.")
		return
	var bosque_alto := Ambientes.obter_contexto(Vector2(700, 900))
	if str(bosque_alto.get("zonaVisual", "")) != "bosques_altos":
		_falhar("A sub-região de bosques altos não foi identificada.")
		return
	var campos_imperiais := Ambientes.obter_contexto(Vector2(1200, 1520))
	if str(campos_imperiais.get("zonaVisual", "")) != "campos_imperiais":
		_falhar("Os campos imperiais não foram identificados visualmente.")
		return
	# Cada nova zona visual precisa continuar ligada a um conjunto ecológico
	# válido. A aparência não libera espécies de outro bioma.
	var especie_floresta := {"ecossistemaId":"floresta_arcana","bioma":"bosque","habitat":"floresta"}
	var especie_planicie := {"ecossistemaId":"central","bioma":"planicie","habitat":"planicie"}
	for amostra in [Vector2(400, 900), Vector2(700, 900)]:
		var contexto_visual: Dictionary = Ambientes.obter_contexto(amostra)
		if not Ambientes.contexto_corresponde_a_especie(contexto_visual, especie_floresta):
			_falhar("Uma sub-região visual da floresta perdeu a compatibilidade com sua fauna.")
			return
		if Ambientes.contexto_corresponde_a_especie(contexto_visual, especie_planicie):
			_falhar("Uma criatura de planície foi autorizada a nascer na floresta.")
			return
	var contexto_campo_imperial: Dictionary = Ambientes.obter_contexto(Vector2(1200, 1520))
	if not Ambientes.contexto_corresponde_a_especie(contexto_campo_imperial, especie_planicie):
		_falhar("Os campos imperiais não mantiveram a fauna de planície correspondente.")
		return
	if Ambientes.contexto_corresponde_a_especie(contexto_campo_imperial, especie_floresta):
		_falhar("Uma criatura exclusiva da floresta foi autorizada a nascer nos campos imperiais.")
		return
	var planicie := Ambientes.obter_contexto(Vector2(1200, 1520))
	if str(planicie.get("ecossistemaId", "")) != "central":
		_falhar("A região central/sul não foi classificada como planície.")
		return
	if not Ambientes.obter_contexto(Vector2(-1, 10)).is_empty():
		_falhar("Uma posição fora do mundo recebeu ambiente.")
		return
	if not Ambientes.obter_contexto(Vector2(1200, -1)).is_empty():
		_falhar("Uma posição fora do limite circular do mundo recebeu habitat.")
		return
	print("TESTE DE AMBIENTES DO MUNDO: aprovado.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE AMBIENTES DO MUNDO: " + mensagem)
	quit(1)
