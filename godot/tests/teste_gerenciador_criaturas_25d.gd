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
	if ator.get_node_or_null("VisualProvisorio3D") == null or not bool(ator.get_meta("visual_provisorio", false)):
		_falhar("O marcador 3D não está identificado como provisório.")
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
	if int(gerenciador.call("obter_quantidade_entidades")) != 2:
		_falhar("O indivíduo de grupo selvagem não foi projetado.")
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
