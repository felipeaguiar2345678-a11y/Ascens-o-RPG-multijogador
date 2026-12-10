extends SceneTree
## Valida a ponte dos registros autoritativos de fauna para entidades 3D interagíveis.

const SCRIPT_GERENCIADOR = preload("res://scripts/gerenciador_criaturas_25d.gd")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var gerenciador := Node3D.new()
	gerenciador.name = "GerenciadorCriaturasTeste"
	gerenciador.set_script(SCRIPT_GERENCIADOR)
	root.add_child(gerenciador)
	await process_frame

	var especie := {
		"id":"criatura_teste_001",
		"nome":"Lobo Arcano",
		"especieId":"lobo_arcano",
		"posicao":Vector2(1210.0, 1420.0),
		"porte":"grande",
		"chefe":false,
		"comportamento":"vagando"
	}
	gerenciador.call("receber_criaturas_persistentes", [especie])
	await process_frame
	if int(gerenciador.call("obter_quantidade_entidades")) != 1:
		_falhar("O registro persistente não gerou uma entidade espacial.")
		return
	var ator: Area3D = gerenciador.call("obter_entidade", "criatura_teste_001")
	if ator == null:
		_falhar("A entidade 3D não pode ser recuperada pelo ID persistente.")
		return
	if str(ator.get("identificador_persistente")) != "criatura_teste_001" or str(ator.get("tipo_interacao")) != "criatura":
		_falhar("A identidade persistente ou o tipo de interação foi alterado.")
		return
	if ator.get_node_or_null("FormaInteracao") == null:
		_falhar("A criatura 3D não recebeu volume de interação.")
		return
	var viewport_criatura := ator.get_node_or_null("ViewportCriatura25D") as SubViewport
	var projecao_criatura := ator.get_node_or_null("ProjecaoCriatura2D") as Sprite3D
	if viewport_criatura == null or projecao_criatura == null:
		_falhar("A espécie sem modelo 3D não recebeu projeção anatômica 2D.")
		return
	if bool(ator.get_meta("visual_provisorio", true)):
		_falhar("A projeção anatômica foi marcada incorretamente como cápsula provisória.")
		return
	var origem_2d := projecao_criatura.get_meta("origem_visual_2d") as Node2D
	if origem_2d == null or origem_2d.get_script() != load("res://scripts/criatura_errante_visual.gd"):
		_falhar("A projeção não reutiliza o desenho anatômico oficial da criatura.")
		return
	if not viewport_criatura.transparent_bg or projecao_criatura.texture == null:
		_falhar("A projeção não preserva transparência ou textura viva do SubViewport.")
		return
	if ator.position.distance_to(Vector3(1.0, 0.0, 1.0)) > 0.0001:
		_falhar("A posição 2D não foi projetada corretamente no plano X/Z.")
		return

	gerenciador.call("receber_posicoes_criaturas", [{
		"id":"criatura_teste_001",
		"posicao":Vector2(1230.0, 1440.0),
		"comportamento":"perseguindo"
	}])
	if ator.position.distance_to(Vector3(2.0, 0.0, 2.0)) > 0.0001:
		_falhar("A atualização de posição do servidor não chegou ao ator 3D.")
		return
	if str(ator.get("dados_publicos").get("comportamento", "")) != "perseguindo":
		_falhar("O estado público de comportamento não foi atualizado.")
		return

	# Uma atualização espacial nativa deve preservar a altura recebida, sem
	# reprojetar X/Z a partir do mapa legado nem achatar o ator no terreno.
	gerenciador.call("receber_posicoes_criaturas", [{
		"id":"criatura_teste_001",
		"posicao3D":Vector3(7.5, 3.25, -4.0),
		"comportamento":"saltando"
	}])
	if ator.position.distance_to(Vector3(7.5, 3.25, -4.0)) > 0.0001:
		_falhar("A posição 3D autoritativa perdeu sua altura ou suas coordenadas X/Z.")
		return
	if str(ator.get("dados_publicos").get("comportamento", "")) != "saltando":
		_falhar("O comportamento não acompanhou a atualização espacial 3D.")
		return

	gerenciador.call("receber_posicoes_criaturas", [{
		"id":"criatura_teste_001",
		"posicao3D":{"worldX":8.0,"worldY":4.5,"worldZ":-2.0},
		"comportamento":"voando"
	}])
	if ator.position.distance_to(Vector3(8.0, 4.5, -2.0)) > 0.0001:
		_falhar("O formato de coordenadas espaciais worldX/worldY/worldZ não foi preservado.")
		return
	# O snapshot atualiza a aparência sem destruir o ator visual ou sua animação.
	var perfil_mutado := especie.duplicate(true)
	perfil_mutado["mutacoes"] = [{"id":"olhos_arcanos"}]
	perfil_mutado["identidadeVisual"] = {"corBase":"#55aadd"}
	gerenciador.call("receber_criaturas_persistentes", [perfil_mutado])
	await process_frame
	var projecao_apos_snapshot := ator.get_node_or_null("ProjecaoCriatura2D") as Sprite3D
	if projecao_apos_snapshot == null or projecao_apos_snapshot.get_meta("origem_visual_2d") != origem_2d:
		_falhar("A atualização do perfil recriou indevidamente o ator visual 2D.")
		return
	var identidade_atualizada: Dictionary = origem_2d.get("identidade_visual")
	if str(identidade_atualizada.get("corBase", "")) != "#55aadd":
		_falhar("A mutação visual autoritativa não chegou à projeção anatômica.")

	# Um recurso 3D aprovado continua prioritário sobre a projeção 2D.
	var especie_com_modelo := {
		"id":"criatura_modelo_003",
		"nome":"Guardião de Teste",
		"especieId":"guardiao_teste",
		"posicao":Vector2(1260.0, 1470.0),
		"modelo3D":"res://assets/criaturas/teste_modelo_criatura_25d.tscn"
	}
	gerenciador.call("receber_criaturas_persistentes", [perfil_mutado, especie_com_modelo])
	await process_frame
	var ator_modelado: Area3D = gerenciador.call("obter_entidade", "criatura_modelo_003")
	if ator_modelado == null or ator_modelado.get_node_or_null("ModeloEspecie3D") == null:
		_falhar("O modelo 3D local aprovado deixou de ser carregado.")
		return
	if ator_modelado.get_node_or_null("ProjecaoCriatura2D") != null or ator_modelado.get_node_or_null("ViewportCriatura25D") != null:
		_falhar("A projeção 2D substituiu indevidamente um modelo 3D aprovado.")

	var individuo := {
		"id":"individuo_teste_002",
		"especieId":"aranha_arcana",
		"posicao":Vector2(1250.0, 1460.0),
		"porte":"medio",
		"lider":true,
		"morto":false
	}
	gerenciador.call("receber_grupos_selvagens", [individuo])
	await process_frame
	if int(gerenciador.call("obter_quantidade_entidades")) != 3:
		_falhar("O indivíduo de grupo selvagem não foi projetado ou um registro persistente foi perdido.")
		return
	var lider: Area3D = gerenciador.call("obter_entidade", "individuo_teste_002")
	if lider == null or not bool(lider.get("dados_publicos").get("lider", false)):
		_falhar("A identidade de liderança do indivíduo não foi preservada.")
		return
	if str(lider.get_meta("familia_visual_id", "")) != "aracnideo":
		_falhar("A espécie aracnídea não recebeu sua família anatômica aracnídea.")
		return
	var perfil_aracnideo: Dictionary = lider.get_meta("perfil_visual_criatura", {})
	if str(perfil_aracnideo.get("rig", "")) != "aracnideo_oito_membros":
		_falhar("O contrato visual da espécie não preservou o rig de oito membros.")
		return

	gerenciador.call("receber_criaturas_persistentes", [])
	await process_frame
	if gerenciador.call("obter_entidade", "criatura_teste_001") != null:
		_falhar("Uma criatura removida da lista autoritativa permaneceu no mundo.")
		return
	if gerenciador.call("obter_entidade", "individuo_teste_002") == null:
		_falhar("A atualização de espécies removeu indevidamente um indivíduo selvagem.")
		return

	gerenciador.queue_free()
	print("OK: fauna persistente e grupos selvagens ligados ao espaço 3D com IDs e interações preservados.")
	quit(0)


func _falhar(mensagem: String) -> void:
	push_error("TESTE FAUNA 25D: " + mensagem)
	quit(1)
