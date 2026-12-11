extends Node3D
class_name AvatarPersonagem3D

## Avatar espacial com base humanoide Innerscene. A interface de criação continua 2D;
## o personagem renderizado no mundo e no preview usa malha 3D esquelética.
var perfil_aplicado: Dictionary = {}

const BASES_HUMANOIDES := {
	"masculino": preload("res://assets/characters/innerscene/base_humanoide/base_masculina.glb"),
	"feminino": preload("res://assets/characters/innerscene/base_humanoide/base_feminina.glb")
}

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
		remove_child(filho)
		filho.free()
	var raca := str(perfil.get("racaId", "humano"))
	var anatomia: Dictionary = perfil.get("anatomiaRacial", {})
	var altura := clampf(float(anatomia.get("altura", 1.0)), 0.65, 1.5)
	var porte := str(anatomia.get("porte", "medio"))
	var largura := 1.0
	match raca:
		"gigante":
			largura = 1.32
			altura = 1.35
		"anao":
			largura = 1.28
		"orc", "draconiano":
			largura = 1.18
		"elfo":
			largura = 0.86
		"silvestre":
			largura = 0.9
	var fator_porte := 1.0
	match porte:
		"esguio", "leve":
			fator_porte = 0.88
		"baixo_robusto", "muito_forte", "colossal":
			fator_porte = 1.18
		"atletico", "robusto":
			fator_porte = 1.08
	scale = Vector3(largura, altura, largura)
	var pele: Color = PELES.get(raca, PELES["humano"])
	var aparencia := str(perfil.get("aparenciaId", ""))
	var cabelo := _cor_cabelo(aparencia, pele)
	var sexo := str(perfil.get("sexo", "masculino"))
	var tecido := Color("#75634a") if sexo == "masculino" else Color("#806b55")
	var couro := Color("#60442f")
	var metal := Color("#87949e")
	# Usa a malha humanoide real com rig de 163 ossos; a camada inicial de roupa permanece obrigatória.
	_adicionar_base_humanoide(sexo, fator_porte, pele)
	_parte_caixa("RoupaIntimaInferior", Vector3(0, 0.76, -0.015), Vector3(0.34 * fator_porte, 0.16, 0.25), tecido)
	if sexo == "feminino":
		_parte_caixa("RoupaIntimaSuperior", Vector3(0, 1.12, -0.015), Vector3(0.43 * fator_porte, 0.16, 0.28), tecido)
	if not ("careca" in aparencia):
		_parte_capsula("Cabelo", Vector3(0, 1.82, -0.015), Vector3(0.18, 0.075, 0.17), cabelo)
	if "longo" in aparencia or "rabo_cavalo" in aparencia:
		_parte_capsula("CabeloLongo", Vector3(0, 1.57, 0.105), Vector3(0.13, 0.27, 0.12), cabelo)
	if "trancas" in aparencia:
		_parte_capsula("TrancaE", Vector3(-0.17, 1.48, 0.015), Vector3(0.035, 0.25, 0.035), cabelo)
		_parte_capsula("TrancaD", Vector3(0.17, 1.48, 0.015), Vector3(0.035, 0.25, 0.035), cabelo)
	if "cicatriz" in aparencia:
		_parte_caixa("Cicatriz", Vector3(0.045, 1.68, -0.158), Vector3(0.018, 0.09, 0.012), Color("#8e4d48"), Vector3(0, 0, -0.35))
	if raca == "umbral":
		for olho in ["OlhoE", "OlhoD"]:
			var malha_olho := get_node_or_null(olho) as MeshInstance3D
			if malha_olho != null:
				malha_olho.material_override = _material(Color("#8de4e6"))
	if raca == "draconiano":
		_parte_capsula("EscamasOmbroE", Vector3(-0.22, 1.32, -0.08), Vector3(0.07, 0.12, 0.06), Color("#62564f"))
		_parte_capsula("EscamasOmbroD", Vector3(0.22, 1.32, -0.08), Vector3(0.07, 0.12, 0.06), Color("#62564f"))
	_aplicar_tracos_raciais(raca, anatomia, pele, couro)
	_aplicar_equipamentos(perfil.get("equipamentos", {}), metal, couro)

func _adicionar_base_humanoide(sexo: String, fator_porte: float, tom_pele: Color) -> void:
	var cena: PackedScene = BASES_HUMANOIDES.get(sexo, BASES_HUMANOIDES["masculino"])
	var base := cena.instantiate() as Node3D
	if base == null:
		push_error("A base humanoide Innerscene precisa ter raiz Node3D.")
		return
	base.name = "BaseHumanoide"
	_aplicar_tom_pele(base, tom_pele)
	base.scale = Vector3(fator_porte, 1.0, fator_porte)
	add_child(base)
	var limites := _obter_limites_locais(base)
	if limites.size.length_squared() > 0.0001:
		base.position = Vector3(
			-limites.position.x - limites.size.x * 0.5,
			-limites.position.y,
			-limites.position.z - limites.size.z * 0.5
		)


func _aplicar_tom_pele(no: Node, tom_pele: Color) -> void:
	if no is MeshInstance3D and (no as MeshInstance3D).skin != null:
		var material_pele := StandardMaterial3D.new()
		material_pele.albedo_color = tom_pele
		material_pele.roughness = 0.86
		(no as MeshInstance3D).material_override = material_pele
	for filho in no.get_children():
		_aplicar_tom_pele(filho, tom_pele)


func _obter_limites_locais(raiz: Node3D) -> AABB:
	var acumulador := {"tem": false, "limites": AABB()}
	_acumular_limites(raiz, Transform3D.IDENTITY, acumulador)
	return acumulador["limites"]


func _acumular_limites(no: Node, transformacao_pai: Transform3D, acumulador: Dictionary) -> void:
	var transformacao_atual := transformacao_pai
	if no is Node3D:
		transformacao_atual = transformacao_pai * (no as Node3D).transform
	if no is MeshInstance3D and (no as MeshInstance3D).mesh != null:
		var limites_malha := (no as MeshInstance3D).get_aabb() * transformacao_atual
		if not acumulador["tem"]:
			acumulador["limites"] = limites_malha
			acumulador["tem"] = true
		else:
			var limites_atuais: AABB = acumulador["limites"]
			acumulador["limites"] = limites_atuais.merge(limites_malha)
	for filho in no.get_children():
		_acumular_limites(filho, transformacao_atual, acumulador)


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
	if str(anatomia.get("chifres", "nenhum")) == "draconicos":
		_parte_caixa("ChifreE", Vector3(-0.11, 1.88, 0), Vector3(0.055, 0.2, 0.06), escuro, Vector3(0, 0, 0.3))
		_parte_caixa("ChifreD", Vector3(0.11, 1.88, 0), Vector3(0.055, 0.2, 0.06), escuro, Vector3(0, 0, -0.3))
	if str(anatomia.get("cauda", "nenhuma")) != "nenhuma":
		_parte_capsula("Cauda", Vector3(0, 0.76, 0.22), Vector3(0.07, 0.32, 0.07), pele)
	if str(anatomia.get("asas", "nenhuma")) == "draconicas_recolhidas":
		_parte_caixa("AsaE", Vector3(-0.27, 1.22, 0.16), Vector3(0.28, 0.48, 0.07), escuro, Vector3(0, 0, -0.3))
		_parte_caixa("AsaD", Vector3(0.27, 1.22, 0.16), Vector3(0.28, 0.48, 0.07), escuro, Vector3(0, 0, 0.3))
	if raca == "orc":
		_parte_caixa("PresaE", Vector3(-0.07, 1.53, -0.14), Vector3(0.035, 0.09, 0.035), Color("#eee4cf"))
		_parte_caixa("PresaD", Vector3(0.07, 1.53, -0.14), Vector3(0.035, 0.09, 0.035), Color("#eee4cf"))

func _aplicar_equipamentos(equipamentos: Variant, metal: Color, couro: Color) -> void:
	if not equipamentos is Dictionary:
		return
	if not str(equipamentos.get("cabeca", "")).is_empty():
		_parte_capsula("Elmo", Vector3(0, 1.78, 0), Vector3(0.2, 0.11, 0.19), metal)
	if not str(equipamentos.get("torso", "")).is_empty():
		_parte_caixa("ArmaduraTorso", Vector3(0, 1.08, -0.015), Vector3(0.58, 0.65, 0.36), metal)
	if not str(equipamentos.get("pernas", "")).is_empty():
		_parte_caixa("ArmaduraPernas", Vector3(0, 0.42, -0.015), Vector3(0.34, 0.48, 0.25), metal)
	if not str(equipamentos.get("pes", "")).is_empty():
		_parte_caixa("Calcados", Vector3(0, 0.08, -0.025), Vector3(0.34, 0.16, 0.42), couro)
	if not str(equipamentos.get("costas", "")).is_empty():
		_parte_caixa("EquipamentoCostas", Vector3(0, 1.08, 0.22), Vector3(0.28, 0.52, 0.12), metal)
	if not str(equipamentos.get("mao_principal", "")).is_empty():
		_parte_caixa("ArmaPrincipal", Vector3(-0.42, 0.82, -0.02), Vector3(0.07, 0.72, 0.07), metal, Vector3(0, 0, -0.18))
	if not str(equipamentos.get("mao_secundaria", "")).is_empty():
		_parte_caixa("ArmaSecundaria", Vector3(0.42, 0.82, -0.02), Vector3(0.07, 0.72, 0.07), metal, Vector3(0, 0, 0.18))
