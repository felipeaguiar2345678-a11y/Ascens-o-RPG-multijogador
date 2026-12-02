
extends SceneTree

const Duelo = preload("res://scripts/sistema_duelo_pvp.gd")

func _initialize() -> void:
	var perfil_a := _perfil("Aventureiro A", 100, 100, 30)
	var perfil_b := _perfil("Aventureiro B", 100, 100, 30)
	perfil_a["habilidades"] = [{"id":"golpe_secreto"}]
	perfil_b["habilidades"] = [{"id":"magia_secreta"}]
	perfil_a["racaId"] = "elfo"
	perfil_a["sexo"] = "feminino"
	perfil_a["aparenciaId"] = "cabelo_prateado"
	perfil_a["anatomiaRacial"] = {"orelhas": "elficas_pontudas", "asas": "nenhuma", "cauda": "nenhuma"}
	perfil_a["equipamentos"] = {"mao_principal": "espada_madeira", "torso": "peitoral_placas"}
	perfil_b["racaId"] = "draconiano"
	perfil_b["sexo"] = "masculino"
	perfil_b["aparenciaId"] = "cabelo_ruivo"
	perfil_b["anatomiaRacial"] = {"orelhas": "draconicas", "asas": "draconicas_recolhidas", "cauda": "draconica", "chifres": "draconicos"}
	perfil_b["equipamentos"] = {"mao_principal": "cajado_raiz", "costas": "manto_arcano", "cinto": "cinto_viajante"}
	var duelo: Dictionary = Duelo.criar_duelo("duelo_teste", 11, 12, perfil_a, perfil_b)
	if duelo.is_empty():
		_falhar("O sistema não criou um duelo com dois personagens válidos.")
		return
	if str(Duelo.estado_para_peer(duelo, 11).get("turno", "")) != "jogador" or str(Duelo.estado_para_peer(duelo, 12).get("turno", "")) != "inimigo":
		_falhar("A orientação do turno inicial não foi publicada corretamente.")
		return
	var estado_privado_a: Dictionary = Duelo.estado_para_peer(duelo, 11)
	var inimigo_a: Dictionary = estado_privado_a.get("inimigo", {})
	var jogador_a: Dictionary = estado_privado_a.get("jogador", {})
	if str(inimigo_a.get("id", "")) != "adversario" or inimigo_a.has("peerId"):
		_falhar("O snapshot PvP revelou o identificador interno ou peer_id do adversário.")
		return
	for campo_privado in ["habilidades", "forca", "inteligencia", "agilidade", "vitalidade", "espirito", "defesa", "ataque", "poderMagico", "armaDano", "mana", "manaMaxima", "peerId", "padroesAtaque", "turnoAtaqueEspecial"]:
		if inimigo_a.has(campo_privado):
			_falhar("O snapshot PvP revelou o campo privado do adversário: " + campo_privado)
			return
	var campos_publicos_esperados := ["id","nome","racaId","classeId","sexo","aparenciaId","equipamentos","anatomiaRacial","vida","vidaMaxima","rank","defendendo","esquivando"]
	for campo_publico in inimigo_a.keys():
		if not campos_publicos_esperados.has(str(campo_publico)):
			_falhar("O snapshot PvP publicou um campo fora da lista permitida: " + str(campo_publico))
			return
	if not inimigo_a.has("vida") or not inimigo_a.has("vidaMaxima") or str(inimigo_a.get("nome", "")) != "Aventureiro B":
		_falhar("O snapshot PvP removeu dados necessários para exibir o adversário.")
		return
	if inimigo_a.get("equipamentos", {}) != perfil_b.get("equipamentos", {}) or inimigo_a.get("anatomiaRacial", {}) != perfil_b.get("anatomiaRacial", {}):
		_falhar("O snapshot visual PvP não preservou os equipamentos e a anatomia do adversário.")
		return
	if jogador_a.get("equipamentos", {}) != perfil_a.get("equipamentos", {}):
		_falhar("O snapshot visual PvP não preservou os equipamentos do próprio jogador.")
		return
	var habilidade_propria_preservada := false
	for habilidade_propria in jogador_a.get("habilidades", []):
		if habilidade_propria is Dictionary and str(habilidade_propria.get("id", "")) == "golpe_secreto":
			habilidade_propria_preservada = true
			break
	if not habilidade_propria_preservada:
		_falhar("O snapshot PvP removeu as habilidades do próprio jogador.")
		return
	var acao_fora_de_turno := Duelo.executar_acao(duelo, 12, "ataque", "", 123)
	if bool(acao_fora_de_turno.get("ok", false)):
		_falhar("O adversário conseguiu agir fora do próprio turno.")
		return
	var primeiro_ataque := Duelo.executar_acao(duelo, 11, "ataque", "", 456)
	if not bool(primeiro_ataque.get("ok", false)):
		_falhar("O primeiro ataque válido foi recusado.")
		return
	duelo = primeiro_ataque["duelo"]
	if int(duelo.get("turnoPeer", -1)) != 12:
		_falhar("O turno não passou ao segundo participante.")
		return
	if str(Duelo.estado_para_peer(duelo, 12).get("turno", "")) != "jogador":
		_falhar("O segundo participante não recebeu seu turno.")
		return
	var perfil_forte := _perfil("Vencedor", 100, 100, 10000)
	var perfil_fraco := _perfil("Derrotado", 1, 1, 1)
	var duelo_rapido: Dictionary = Duelo.criar_duelo("duelo_final", 21, 22, perfil_forte, perfil_fraco)
	var final := Duelo.executar_acao(duelo_rapido, 21, "ataque", "", 789)
	if not bool(final.get("ok", false)) or str(final.get("duelo", {}).get("status", "")) != "vitoria" or int(final.get("duelo", {}).get("vencedorPeer", -1)) != 21:
		_falhar("O servidor não registrou corretamente a vitória quando a vida do adversário chegou a zero.")
		return
	print("Teste PvP: turnos, orientação e vitória verificados.")
	quit(0)

func _perfil(nome: String, vida: int, vida_maxima: int, forca: int) -> Dictionary:
	return {"personagemCriado":true,"nome":nome,"vida":vida,"vidaMaxima":vida_maxima,"mana":30,"manaMaxima":30,"forca":forca,"inteligencia":10,"agilidade":10,"vitalidade":10,"espirito":10,"equipamentos":{"mao_principal":""},"habilidades":[]}

func _falhar(mensagem: String) -> void:
	push_error(mensagem)
	quit(1)

