extends SceneTree

const Gerador = preload("res://scripts/gerador_equipamentos_criaturas.gd")
const Catalogo = preload("res://scripts/catalogo_equipamentos_gerados.gd")
const SistemaEquipamentos = preload("res://scripts/sistema_equipamentos.gd")

func _initialize() -> void:
	var dragao := {"id":"dragao_chama_azul","nome":"Dragão da Chama Azul","especieId":"dragao","elemento":"fogo","rank":"S"}
	var espada := Gerador.criar_projeto(dragao, 12, 445, "arma")
	if espada.is_empty():
		_falhar("O gerador não criou arma para criatura válida.")
		return
	if str(espada.get("origemCriaturaId", "")) != "dragao_chama_azul" or str(espada.get("elemento", "")) != "fogo":
		_falhar("O equipamento perdeu a identidade elemental/origem da criatura.")
		return
	if str(espada.get("efeitoEspecial", "")) != "brasas" or not str(espada.get("nome", "")).contains("Flamejante"):
		_falhar("O tema visual e o efeito não acompanharam a criatura.")
		return
	var catalogado := Catalogo.obter(str(espada.get("id", "")))
	if catalogado.is_empty() or str(catalogado.get("origemCriaturaId", "")) != "dragao_chama_azul":
		_falhar("O projeto não foi persistido no catálogo do servidor.")
		return
	var definicao_equipar := SistemaEquipamentos.obter(str(espada.get("id", "")))
	if definicao_equipar.is_empty() or int(definicao_equipar.get("dano", 0)) != int(espada.get("dano", -1)):
		_falhar("O sistema de equipamentos não reconheceu o item gerado.")
		return
	var repetido := Gerador.criar_projeto(dragao, 12, 445, "arma")
	if espada != repetido:
		_falhar("A mesma semente não reproduziu o mesmo projeto.")
		return
	var gelo := Gerador.criar_projeto({"id":"lobo_nevasca","nome":"Lobo da Nevasca","elemento":"gelo","rank":"C"}, 12, 445, "armadura")
	if str(gelo.get("materialOrigem", "")) != "cristal glacial" or str(gelo.get("slot", "")) != "torso":
		_falhar("A armadura não herdou material e forma corretos.")
		return
	if int(espada.get("dano", 0)) < 1 or int(espada.get("dano", 0)) > 250:
		_falhar("O dano gerado saiu dos limites de balanceamento.")
		return
	if not Gerador.criar_projeto(dragao, 12, 445, "forma_invalida").is_empty():
		_falhar("O gerador aceitou uma forma de equipamento inválida.")
		return

	var slime := {"id":"slime_azul","nome":"Slime Azul","especieId":"slime","familia":"slimes","rank":"E"}
	var espada_slime := Gerador.criar_projeto(slime, 5, 912, "arma", "world")
	if str(espada_slime.get("elemento", "")) != "gelatina" or str(espada_slime.get("materialOrigem", "")) != "gel viscoso de slime":
		_falhar("Equipamento de Slime não herdou sua matéria gelatinosa.")
		return
	if str(espada_slime.get("efeitoEspecial", "")) != "lentidao_viscosa" or not bool(espada_slime.get("propriedadesAnatomicas", {}).get("absorveForma", false)):
		_falhar("A propriedade gelatinosa World não foi aplicada.")
		return
	if not str(espada_slime.get("nome", "")).begins_with("World:"):
		_falhar("Equipamento World não recebeu identidade de raridade.")
		return
	var armadura_slime := Gerador.criar_projeto(slime, 5, 913, "armadura", "raro")
	if str(armadura_slime.get("familiaVisual", "")) != "gel_translucido" or not bool(armadura_slime.get("propriedadesAnatomicas", {}).get("translucidez", false)):
		_falhar("A armadura gelatinosa perdeu sua família visual/material.")
		return

	var chance_world_e := Gerador.chance_raridade(slime, "world")
	var chance_world_a := Gerador.chance_raridade({"id":"slime_raro","rank":"A"}, "world")
	var chance_world_sss := Gerador.chance_raridade({"id":"boss_ancestral","rank":"SSS"}, "world")
	if not is_equal_approx(chance_world_e, 0.002) or not is_equal_approx(chance_world_a, 0.005):
		_falhar("Chance World de criatura fraca deve iniciar em 0,2% e chegar a 0,5% no rank A.")
		return
	if chance_world_sss <= chance_world_a:
		_falhar("Criaturas de rank SSS precisam ter chance World maior que criaturas fracas.")
		return
	var drop_a := Gerador.criar_drop(slime, 5, 12001, "arma")
	var drop_b := Gerador.criar_drop(slime, 5, 12001, "arma")
	if drop_a != drop_b or not bool(drop_a.get("dropGeradoNoServidor", false)):
		_falhar("A rolagem de raridade não foi determinística/identificada como autoritativa.")
		return
	if not Gerador.criar_projeto(slime, 5, 914, "forma_invalida", "world").is_empty():
		_falhar("O gerador aceitou forma inválida com raridade forçada.")
		return
	print("TESTE DE EQUIPAMENTOS GERADOS POR CRIATURAS: origem, identidade gelatinosa, raridade World, chances por rank, determinismo e limites aprovados.")
	quit(0)

func _falhar(mensagem: String) -> void:
	push_error("TESTE DE EQUIPAMENTOS GERADOS: " + mensagem)
	quit(1)
