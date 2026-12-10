extends SceneTree

const AVATAR = preload("res://scripts/avatar_personagem.gd")


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	var ator := CharacterBody2D.new()
	ator.name = "AtorAutoritativoTeste"
	root.add_child(ator)
	var avatar := AVATAR.new() as Node2D
	avatar.name = "AvatarPersonagem"
	ator.add_child(avatar)
	var perfil := {
		"racaId": "elfo",
		"sexo": "feminino",
		"aparenciaId": "cabelo_longo_prateado",
		"anatomiaRacial": {"altura": 1.12, "porte": "esguio", "orelhas": "elficas_pontudas"},
		"equipamentos": {"torso": "peitoral_malha", "arma": "espada_longa"},
		"durabilidadeEquipamentos": {"torso": 73, "arma": 41}
	}
	avatar.call("configurar", perfil)
	var pai_original := avatar.get_parent()
	var snapshot: Dictionary = avatar.call("obter_perfil_visual_snapshot")
	snapshot["anatomiaRacial"]["altura"] = 9.0
	var snapshot_preservado: Dictionary = avatar.call("obter_perfil_visual_snapshot")
	if not is_equal_approx(float(snapshot_preservado["anatomiaRacial"]["altura"]), 1.12):
		_falhar("O snapshot visual expôs referências mutáveis do perfil.")
		return

	var projecao := avatar.call("criar_projecao_visual") as Node2D
	if not is_instance_valid(projecao):
		_falhar("O avatar não conseguiu criar uma projeção visual.")
		return
	var camada := Node2D.new()
	camada.name = "CamadaDeProjecaoTeste"
	root.add_child(camada)
	camada.add_child(projecao)
	if avatar.get_parent() != pai_original or avatar.get_parent() != ator:
		_falhar("A criação da projeção alterou o parent do avatar autoritativo.")
		return
	if projecao == avatar or projecao.get_instance_id() == avatar.get_instance_id():
		_falhar("A projeção reutilizou a instância autoritativa.")
		return
	if not _contem_colisao(projecao):
		pass
	else:
		_falhar("A projeção visual contém um CollisionObject2D.")
		return

	avatar.call("definir_movimento", 0.85, Vector2.RIGHT)
	avatar.call("definir_expressao", "raiva")
	avatar.set("_tempo_animacao", 2.75)
	avatar.set("_duracao_expressao", 0.6)
	avatar.call("sincronizar_projecao_visual", projecao)
	if str(projecao.get("direcao_atual")) != "direita":
		_falhar("A orientação do protagonista não foi sincronizada.")
		return
	if str(projecao.get("_expressao_atual")) != "raiva":
		_falhar("A expressão do protagonista não foi sincronizada.")
		return
	if not is_equal_approx(float(projecao.get("_tempo_animacao")), 2.75):
		_falhar("O relógio de animação não foi sincronizado.")
		return
	if not is_equal_approx(float(projecao.get("_intensidade_movimento")), 0.85):
		_falhar("A intensidade de movimento não foi sincronizada.")
		return
	if avatar.get_parent() != ator:
		_falhar("A sincronização moveu o avatar autoritativo.")
		return

	var perfil_atualizado := perfil.duplicate(true)
	perfil_atualizado["racaId"] = "anao"
	avatar.call("configurar", perfil_atualizado)
	avatar.call("sincronizar_projecao_visual", projecao)
	if str(projecao.get("raca_id")) != "anao":
		_falhar("A projeção não reconstruiu a aparência após alteração de perfil.")
		return
	if avatar.get_parent() != ator:
		_falhar("A atualização de aparência alterou o parent autoritativo.")
		return

	print("TESTE DE PROJEÇÃO DE AVATAR 2.5D: snapshot isolado, instância independente, ausência de colisão, sincronização e parent invariável aprovados.")
	projecao.queue_free()
	camada.queue_free()
	ator.queue_free()
	await process_frame
	quit(0)


func _contem_colisao(no: Node) -> bool:
	if no is CollisionObject2D:
		return true
	for filho in no.get_children():
		if _contem_colisao(filho):
			return true
	return false


func _falhar(mensagem: String) -> void:
	push_error("TESTE DE PROJEÇÃO DE AVATAR 2.5D: " + mensagem)
	quit(1)
