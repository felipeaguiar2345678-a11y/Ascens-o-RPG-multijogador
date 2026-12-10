extends SceneTree

const APRESENTACAO = preload("res://scripts/apresentacao_interior_estabelecimento.gd")
const IDS := [
	"aurelia_ferraria", "aurelia_clinica", "aurelia_mercado_armas",
	"aurelia_mercado_armaduras", "aurelia_alquimia", "aurelia_guilda",
	"aurelia_biblioteca", "aurelia_estalagem"
]

func _initialize() -> void:
	var identidades := {}
	var racas := {}
	var sexos := {}
	var vestimentas := {}
	for id in IDS:
		var perfil: Dictionary = APRESENTACAO.obter_perfil_visual_npc(id)
		if perfil.is_empty():
			_falhar("NPC sem perfil visual: " + id)
			return
		if str(perfil.get("aparenciaId", "")).is_empty():
			_falhar("NPC sem identidade de cabelo/aparência: " + id)
			return
		if not perfil.get("equipamentos", {}).has("torso"):
			_falhar("NPC sem conjunto visual de vestuário: " + id)
			return
		var anatomia: Dictionary = perfil.get("anatomiaRacial", {})
		var orelhas := str(anatomia.get("orelhas", ""))
		if orelhas not in ["humanas", "elficas_pontudas", "alongadas", "orc", "pontudas_sutis"]:
			_falhar("NPC usa anatomia de orelhas não suportada: " + id)
			return
		# Instancia o avatar real para validar que o perfil é aceito pelo renderizador.
		var avatar := load("res://scripts/avatar_personagem.gd").new() as Node2D
		avatar.configurar(perfil)
		if avatar.get_child_count() == 0:
			_falhar("Avatar do NPC não gerou anatomia visual: " + id)
			return
		avatar.free()
		var equipamentos: Dictionary = perfil.get("equipamentos", {})
		var visual_roupa := str(equipamentos.get("torso", "")) + "|" + str(equipamentos.get("pernas", "")) + "|" + str(equipamentos.get("pes", "")) + "|" + str(equipamentos.get("costas", "")) + "|" + str(equipamentos.get("maos", ""))
		identidades[str(perfil.get("racaId", "")) + "|" + str(perfil.get("sexo", "")) + "|" + str(perfil.get("aparenciaId", ""))] = true
		vestimentas[visual_roupa] = true
		racas[str(perfil.get("racaId", ""))] = true
		sexos[str(perfil.get("sexo", ""))] = true
	if identidades.size() != 8 or racas.size() < 4 or sexos.size() != 2 or vestimentas.size() < 6:
		_falhar("Os oito NPCs não possuem diversidade de aparência e vestimentas suficiente.")
		return
	if not APRESENTACAO.obter_perfil_visual_npc("id_invalido").is_empty():
		_falhar("ID inválido recebeu perfil de NPC.")
		return
	print("OK: oito NPCs com perfis visuais próprios, diversidade racial e de sexo.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)
