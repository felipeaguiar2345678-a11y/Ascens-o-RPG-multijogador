extends SceneTree
## Garante que cada família de equipamento produz detalhes próprios no avatar,
## sem alterar a regra de personagem recém-criado sem itens.

const AVATAR = preload("res://scripts/avatar_personagem.gd")
const SISTEMA = preload("res://scripts/sistema_equipamentos.gd")

func _initialize() -> void:
	call_deferred("_executar")

func _executar() -> void:
	var avatar := AVATAR.new() as Node2D
	root.add_child(avatar)
	var perfil := {
		"racaId":"humano",
		"sexo":"masculino",
		"aparenciaId":"cabelo_curto",
		"anatomiaRacial":{},
		"equipamentos":{}
	}
	avatar.configurar(perfil)
	var quantidade_base := _contar_poligonos(avatar)
	if not avatar.equipamentos.is_empty():
		_falhar("O personagem inicial recebeu equipamento visual.")
		return

	var verificados := 0
	for item_id in SISTEMA.CATALOGO.keys():
		var item: Dictionary = SISTEMA.obter(str(item_id))
		var tipo := str(item.get("tipo", ""))
		if tipo not in ["armadura", "escudo", "acessorio"]:
			continue
		var slot := str(item.get("slot", ""))
		var perfil_item := perfil.duplicate(true)
		perfil_item["equipamentos"] = {slot:str(item_id)}
		avatar.configurar(perfil_item)
		var quantidade := _contar_poligonos(avatar)
		if quantidade <= quantidade_base:
			_falhar("O item %s não acrescentou acabamento visual no slot %s." % [item_id, slot])
			return
		verificados += 1

	avatar.queue_free()
	await process_frame
	print("IDENTIDADE VISUAL DE EQUIPAMENTOS OK: %d peças equipáveis renderizam detalhes próprios; personagem inicial permanece sem itens." % verificados)
	quit(0)

func _contar_poligonos(no: Node) -> int:
	var total := 1 if no is Polygon2D else 0
	for filho in no.get_children():
		total += _contar_poligonos(filho)
	return total

func _falhar(mensagem: String) -> void:
	push_error("TESTE IDENTIDADE VISUAL EQUIPAMENTOS: " + mensagem)
	quit(1)
