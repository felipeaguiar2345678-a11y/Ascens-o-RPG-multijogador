extends SceneTree

const AVATAR = preload("res://scripts/avatar_personagem.gd")
const CATALOGO = preload("res://scripts/catalogo_criacao_personagem.gd")


func _initialize() -> void:
	if not _validar_raca("humano", false, false, false):
		return
	if not _validar_raca("anao", false, false, true):
		return
	if not _validar_raca("orc", false, false, true):
		return
	if not _validar_raca("fera", true, false, true):
		return
	if not _validar_raca("draconiano", true, true, true):
		return
	if not _validar_raca("silvestre", false, false, true):
		return
	if not _validar_raca("umbral", false, true, true):
		return
	if not _validar_raca("gigante", false, false, false):
		return

	# A aparência deve obedecer ao dado anatômico recebido, não apenas ao ID racial.
	var perfil_fera: Dictionary = CATALOGO.montar_perfil("masculino", "masc_cabelo_curto", "fera", "guerreiro")
	perfil_fera["anatomiaRacial"]["cauda"] = "nenhuma"
	perfil_fera["anatomiaRacial"]["marcas"] = []
	var avatar_fera := AVATAR.new() as Node2D
	root.add_child(avatar_fera)
	avatar_fera.configurar(perfil_fera)
	if avatar_fera.get_node_or_null("CaudaRacial") != null:
		_falhar("A cauda bestial permaneceu mesmo após o perfil anatômico removê-la.")
		return
	if avatar_fera.get_node_or_null("GarrasRaciais") != null:
		_falhar("As garras permaneceram após a lista de marcas anatômicas ser esvaziada.")
		return
	avatar_fera.free()

	var perfil_umbral: Dictionary = CATALOGO.montar_perfil("feminino", "fem_cabelo_longo", "umbral", "mago")
	perfil_umbral["anatomiaRacial"]["asas"] = "nenhuma"
	perfil_umbral["anatomiaRacial"]["marcas"] = []
	var avatar_umbral := AVATAR.new() as Node2D
	root.add_child(avatar_umbral)
	avatar_umbral.configurar(perfil_umbral)
	if avatar_umbral.get_node_or_null("AsasRaciais") != null:
		_falhar("Asas sombrias permaneceram após a anatomia recebida desativá-las.")
		return
	if avatar_umbral.get_node_or_null("MarcasArcanas") != null:
		_falhar("As runas permaneceram após a lista de marcas anatômicas ser esvaziada.")
		return
	avatar_umbral.free()

	print("OK: anatomia 2.5D respeita caudas, asas, orelhas e variações raciais do perfil.")
	quit(0)


func _validar_raca(raca: String, espera_cauda: bool, espera_asas: bool, espera_orelhas: bool) -> bool:
	var perfil: Dictionary = CATALOGO.montar_perfil("masculino", "masc_cabelo_curto", raca, "guerreiro")
	if perfil.is_empty():
		_falhar("O catálogo não montou o perfil da raça " + raca + ".")
		return false
	var avatar := AVATAR.new() as Node2D
	root.add_child(avatar)
	avatar.configurar(perfil)
	var tem_cauda := avatar.get_node_or_null("CaudaRacial") != null
	var tem_asas := avatar.get_node_or_null("AsasRaciais") != null
	var tem_orelhas := avatar.get_node_or_null("OrelhasRaciais") != null
	if tem_cauda != espera_cauda:
		_falhar("%s: presença de cauda incompatível com ANATOMIA_RACAS." % raca)
		return false
	if tem_asas != espera_asas:
		_falhar("%s: presença de asas incompatível com ANATOMIA_RACAS." % raca)
		return false
	if tem_orelhas != espera_orelhas:
		_falhar("%s: presença de orelhas incompatível com ANATOMIA_RACAS." % raca)
		return false
	if raca in ["orc", "draconiano", "silvestre", "umbral"] and avatar.get_node_or_null("ChifresRaciais") == null:
		_falhar("%s: os traços de cabeça definidos pela anatomia não foram renderizados." % raca)
		return false
	if raca == "fera" and avatar.get_node_or_null("GarrasRaciais") == null:
		_falhar("A raça Fera não recebeu garras visíveis no avatar.")
		return false
	if raca == "umbral" and avatar.get_node_or_null("MarcasArcanas") == null:
		_falhar("A raça Umbral não recebeu as runas sombrias do perfil.")
		return false
	avatar.free()
	return true


func _falhar(mensagem: String) -> void:
	push_error("TESTE ANATOMIA AVATAR 2.5D: " + mensagem)
	quit(1)
