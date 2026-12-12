extends Node3D
class_name AvatarGirush3D

## Adaptador experimental do Girush para o MMORPG.
## Mantém o GLB original intacto e expõe rig, animações e pontos de equipamento.
const CENA_GIRUSH: PackedScene = preload("res://assets/characters/girush_stylized_humanoid/prepared/girush_human_yw.glb")

const OSSOS_ANEXOS := {
	"cabeca": "head",
	"torso": "Spine2",
	"costas": "Spine2",
	"mao_principal": "hand001.R",
	"mao_secundaria": "hand001.L",
	"arma_montada": "right_sword_mount",
	"pe_esquerdo": "Foot.L",
	"pe_direito": "Foot.R"
}

var perfil_aplicado: Dictionary = {}
var modelo: Node3D
var esqueleto: Skeleton3D
var animacoes: AnimationPlayer
var _anexos: Dictionary = {}
var _itens_equipados: Dictionary = {}

func configurar(perfil: Dictionary) -> bool:
	perfil_aplicado = perfil.duplicate(true)
	_limpar_instancia_anterior()

	modelo = CENA_GIRUSH.instantiate() as Node3D
	if modelo == null:
		push_error("Girush: o GLB não instanciou uma raiz Node3D.")
		return false
	modelo.name = "ModeloGirush"
	add_child(modelo)

	esqueleto = _buscar_no_tipo(modelo, Skeleton3D) as Skeleton3D
	animacoes = _buscar_no_tipo(modelo, AnimationPlayer) as AnimationPlayer
	if esqueleto == null:
		push_error("Girush: Skeleton3D não encontrado no GLB.")
		return false
	if animacoes == null:
		push_error("Girush: AnimationPlayer não encontrado no GLB.")
		return false

	_aplicar_escala_racial(perfil)
	_criar_pontos_de_anexo()
	tocar_animacao("stand_free")
	return true

func tocar_animacao(nome: String, mistura: float = 0.12) -> bool:
	if animacoes == null or not animacoes.has_animation(nome):
		return false
	animacoes.play(nome, mistura)
	return true

func possui_animacao(nome: String) -> bool:
	return animacoes != null and animacoes.has_animation(nome)

func obter_ponto_anexo(slot: String) -> BoneAttachment3D:
	return _anexos.get(slot) as BoneAttachment3D

func equipar(slot: String, item: Node3D) -> bool:
	var ponto := obter_ponto_anexo(slot)
	if ponto == null or item == null:
		return false
	if _itens_equipados.has(slot):
		var anterior := _itens_equipados[slot] as Node3D
		if is_instance_valid(anterior):
			var pai_anterior := anterior.get_parent()
			if pai_anterior != null:
				pai_anterior.remove_child(anterior)
			anterior.queue_free()
	var pai_atual := item.get_parent()
	if pai_atual != null:
		pai_atual.remove_child(item)
	item.transform = Transform3D.IDENTITY
	ponto.add_child(item)
	_itens_equipados[slot] = item
	return true

func remover_equipamento(slot: String) -> void:
	if not _itens_equipados.has(slot):
		return
	var item := _itens_equipados[slot] as Node3D
	if is_instance_valid(item):
		item.queue_free()
	_itens_equipados.erase(slot)

func _limpar_instancia_anterior() -> void:
	_anexos.clear()
	_itens_equipados.clear()
	esqueleto = null
	animacoes = null
	if is_instance_valid(modelo):
		remove_child(modelo)
		modelo.queue_free()
	modelo = null

func _criar_pontos_de_anexo() -> void:
	for slot in OSSOS_ANEXOS:
		var nome_osso: String = OSSOS_ANEXOS[slot]
		if esqueleto.find_bone(nome_osso) < 0:
			continue
		var anexo := BoneAttachment3D.new()
		anexo.name = "Anexo_" + slot
		anexo.bone_name = nome_osso
		esqueleto.add_child(anexo)
		_anexos[slot] = anexo

func _aplicar_escala_racial(perfil: Dictionary) -> void:
	var raca := str(perfil.get("racaId", "humano"))
	var anatomia: Dictionary = perfil.get("anatomiaRacial", {})
	var altura := clampf(float(anatomia.get("altura", 1.0)), 0.65, 1.5)
	var largura := 1.0
	match raca:
		"gigante":
			largura = 1.28
		"anao", "orc":
			largura = 1.16
		"draconiano":
			largura = 1.12
		"elfo", "silvestre", "umbral":
			largura = 0.92
	var porte := str(anatomia.get("porte", "medio"))
	if porte in ["baixo_robusto", "muito_forte", "colossal", "robusto"]:
		largura *= 1.08
	elif porte in ["esguio", "leve"]:
		largura *= 0.94
	modelo.scale = Vector3(largura, altura, largura)

func _buscar_no_tipo(raiz: Node, tipo: Variant) -> Node:
	if is_instance_of(raiz, tipo):
		return raiz
	for filho in raiz.get_children():
		var encontrado := _buscar_no_tipo(filho, tipo)
		if encontrado != null:
			return encontrado
	return null
