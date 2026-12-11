extends Node3D
class_name AvatarPersonagem3D

## Avatar espacial procedural inicial. A interface de criação continua 2D;
## o personagem renderizado no mundo e no preview é composto por geometria 3D.
var perfil_aplicado: Dictionary = {}

const PELES := {
	"humano": Color("#c9956d"), "elfo": Color("#d6b58f"),
	"anao": Color("#a97858"), "orc": Color("#668b55"),
	"fera": Color("#b98565"), "draconiano": Color("#817568"),
	"silvestre": Color("#c6c99a"), "umbral": Color("#75658e"),
	"gigante": Color("#b58b68")
}

func configurar(perfil: Dictionary) -> void:
	perfil_aplicado = perfil.duplicate(true)
	for filho in get_children():
		filho.queue_free()
	var raca := str(perfil.get("racaId", "humano"))
	var anatomia: Dictionary = perfil.get("anatomiaRacial", {})
	var altura := clampf(float(anatomia.get("altura", 1.0)), 0.65, 1.5)
	var porte := str(anatomia.get("porte", "medio"))
	var largura := 1.0
	if porte in ["baixo_robusto", "robusto", "muito_forte", "colossal"]:
		largura = 1.18
	elif porte in ["esguio", "leve"]:
		largura = 0.9
	scale = Vector3(largura, altura, largura)
	var pele: Color = PELES.get(raca, PELES["humano"])
	var cabelo := _cor_cabelo(str(perfil.get("aparenciaId", "")), pele)
	var tecido := Color("#75634a")
	var couro := Color("#60442f")
	var metal := Color("#87949e")
	_parte_capsula("Torso", Vector3(0, 1.08, 0), Vector3(0.27, 0.42, 0.17), tecido)
	_parte_capsula("Quadril", Vector3(0, 0.76, 0), Vector3(0.22, 0.2, 0.15), couro)
	_parte_capsula("Cabeca", Vector3(0, 1.66, 0), Vector3(0.17, 0.2, 0.16), pele)
	_parte_capsula("BracoE", Vector3(-0.34, 1.12, 0), Vector3(0.085, 0.31, 0.085), pele)
	_parte_capsula("BracoD", Vector3(0.34, 1.12, 0), Vector3(0.085, 0.31, 0.085), pele)
	_parte_capsula("PernaE", Vector3(-0.12, 0.39, 0), Vector3(0.105, 0.34, 0.11), couro)
	_parte_capsula("PernaD", Vector3(0.12, 0.39, 0), Vector3(0.105, 0.34, 0.11), couro)
	_parte_capsula("Cabelo", Vector3(0, 1.82, -0.015), Vector3(0.18, 0.075, 0.17), cabelo)
	_aplicar_tracos_raciais(raca, anatomia, pele, couro)
	_aplicar_equipamentos(perfil.get("equipamentos", {}), metal)

func _material(cor: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	material.roughness = 0.82
	return material

func _parte_capsula(nome: String, posicao: Vector3, dimensoes: Vector3, cor: Color) -> MeshInstance3D:
	var parte := MeshInstance3D.new()
	parte.name = nome
	var malha := CapsuleMesh.new()
	malha.radius = dimensoes.x
	malha.height = maxf(dimensoes.y * 2.0, dimensoes.x * 2.0)
	parte.mesh = malha
	parte.position = posicao
	parte.material_override = _material(cor)
	add_child(parte)
	return parte

func _parte_caixa(nome: String, posicao: Vector3, dimensoes: Vector3, cor: Color, rotacao: Vector3 = Vector3.ZERO) -> void:
	var parte := MeshInstance3D.new()
	parte.name = nome
	var malha := BoxMesh.new()
	malha.size = dimensoes
	parte.mesh = malha
	parte.position = posicao
	parte.rotation = rotacao
	parte.material_override = _material(cor)
	add_child(parte)

func _cor_cabelo(aparencia: String, pele: Color) -> Color:
	if "prateado" in aparencia or "cor_de_lua" in aparencia:
		return Color("#d5d7df")
	if "ruivo" in aparencia:
		return Color("#a94e2f")
	if "careca" in aparencia:
		return pele
	if "trancas" in aparencia:
		return Color("#5a3929")
	return Color("#382b27")

func _aplicar_tracos_raciais(raca: String, anatomia: Dictionary, pele: Color, escuro: Color) -> void:
	var orelhas := str(anatomia.get("orelhas", ""))
	if orelhas in ["elficas_pontudas", "alongadas", "pontudas_sutis", "orc", "bestiais", "draconicas"]:
		_parte_caixa("OrelhaE", Vector3(-0.2, 1.68, 0), Vector3(0.16, 0.055, 0.045), pele, Vector3(0, 0, -0.25))
		_parte_caixa("OrelhaD", Vector3(0.2, 1.68, 0), Vector3(0.16, 0.055, 0.045), pele, Vector3(0, 0, 0.25))
	if str(anatomia.get("chifres", "nenhum")) in ["draconicos", "variavel", "galhos_opcionais", "sombrios_opcionais"]:
		_parte_caixa("ChifreE", Vector3(-0.11, 1.88, 0), Vector3(0.055, 0.2, 0.06), escuro, Vector3(0, 0, 0.3))
		_parte_caixa("ChifreD", Vector3(0.11, 1.88, 0), Vector3(0.055, 0.2, 0.06), escuro, Vector3(0, 0, -0.3))
	if str(anatomia.get("cauda", "nenhuma")) != "nenhuma":
		_parte_capsula("Cauda", Vector3(0, 0.76, 0.22), Vector3(0.07, 0.32, 0.07), pele)
	if str(anatomia.get("asas", "nenhuma")) != "nenhuma":
		_parte_caixa("AsaE", Vector3(-0.27, 1.22, 0.16), Vector3(0.28, 0.48, 0.07), escuro, Vector3(0, 0, -0.3))
		_parte_caixa("AsaD", Vector3(0.27, 1.22, 0.16), Vector3(0.28, 0.48, 0.07), escuro, Vector3(0, 0, 0.3))
	if raca == "orc":
		_parte_caixa("PresaE", Vector3(-0.07, 1.53, -0.14), Vector3(0.035, 0.09, 0.035), Color("#eee4cf"))
		_parte_caixa("PresaD", Vector3(0.07, 1.53, -0.14), Vector3(0.035, 0.09, 0.035), Color("#eee4cf"))

func _aplicar_equipamentos(equipamentos: Variant, metal: Color) -> void:
	if not equipamentos is Dictionary:
		return
	if not str(equipamentos.get("cabeca", "")).is_empty():
		_parte_capsula("Elmo", Vector3(0, 1.78, 0), Vector3(0.2, 0.11, 0.19), metal)
	if not str(equipamentos.get("torso", "")).is_empty():
		_parte_caixa("ArmaduraTorso", Vector3(0, 1.08, -0.015), Vector3(0.58, 0.65, 0.36), metal)
