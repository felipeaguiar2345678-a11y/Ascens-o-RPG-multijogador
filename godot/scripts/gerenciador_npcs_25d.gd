extends Node3D
## NPCs 3D da migração terrestre, usando os mesmos IDs e posições do mundo existente.
## A cena 2D ainda é a autoridade temporária; este nó não cria missões nem serviços locais.

const ENTIDADE_INTERAGIVEL = preload("res://scripts/entidade_interagivel_3d.gd")
const AVATAR_PERSONAGEM = preload("res://scripts/avatar_personagem.gd")
const PERFIS_NPCS_INTERIORES = preload("res://scripts/apresentacao_interior_estabelecimento.gd")
const PONTE_COORDENADAS = preload("res://scripts/ponte_coordenadas_25d.gd")
const GUARDA = preload("res://scripts/sistema_guarda_aurelia.gd")
const LOJA = preload("res://scripts/sistema_loja_aurelia.gd")
const ESTABELECIMENTOS = preload("res://scripts/sistema_estabelecimentos_aurelia.gd")

@export var pixels_por_unidade := 20.0
@export var origem_mundo := Vector2(1190.0, 1400.0)

var terreno: Node3D
var entidades: Dictionary = {}


func _ready() -> void:
	_criar_npc("iren_viajante", "Iren • Viajante", Vector2(1370.0, 1510.0), "npc", "viajante", Color("#9a6248"))
	_criar_npc("guarda_aurelia", "Guarda • Aurélia", GUARDA.POSICAO_GUARDA, "objeto", "guarda", Color("#71849b"))
	_criar_npc("aurelia_mercado_armas", "Mercador • Mercado", LOJA.POSICAO_MERCADOR, "estabelecimento", "comerciante", Color("#a47a45"))
	var guilda := ESTABELECIMENTOS.obter_posicao_porta_mundo_2d("aurelia_guilda")
	if is_finite(guilda.x) and is_finite(guilda.y):
		_criar_npc("orven_guilda", "Orven • Guilda", guilda, "npc", "guilda", Color("#786a9b"))
	_criar_representantes_servicos_aurelia()


## Os representantes usam as entradas calculadas pelo catálogo oficial da cidade.
## A interação continua sendo a entrada autoritativa do estabelecimento no servidor.
func _criar_representantes_servicos_aurelia() -> void:
	var representantes: Array[Dictionary] = [
		{"id":"aurelia_ferraria", "nome":"Ferreiro • Ferraria", "funcao":"ferreiro", "cor":Color("#8b6951")},
		{"id":"aurelia_clinica", "nome":"Curandeira • Clínica", "funcao":"curandeira", "cor":Color("#739b82")},
		{"id":"aurelia_mercado_armaduras", "nome":"Armadureiro • Mercado", "funcao":"armadureiro", "cor":Color("#697d9a")},
		{"id":"aurelia_alquimia", "nome":"Alquimista • Aurélia", "funcao":"alquimista", "cor":Color("#8a719f")},
		{"id":"aurelia_biblioteca", "nome":"Bibliotecária • Aurélia", "funcao":"bibliotecaria", "cor":Color("#9b865e")},
		{"id":"aurelia_estalagem", "nome":"Estalajadeira • Aurélia", "funcao":"estalajadeira", "cor":Color("#a87558")}
	]
	for representante in representantes:
		var id := str(representante.get("id", ""))
		var posicao := ESTABELECIMENTOS.obter_posicao_porta_mundo_2d(id)
		if not is_finite(posicao.x) or not is_finite(posicao.y):
			push_warning("Entrada de estabelecimento sem posição válida para NPC: " + id)
			continue
		_criar_npc(
			id,
			str(representante.get("nome", id)),
			posicao,
			"estabelecimento",
			str(representante.get("funcao", "servico")),
			representante.get("cor", Color.WHITE)
		)


func configurar_terreno(gerenciador: Node3D) -> void:
	terreno = gerenciador


func obter_quantidade_npcs() -> int:
	return entidades.size()


func obter_npc(id: String) -> Area3D:
	return entidades.get(id) as Area3D


## Aplica atualizações já validadas pela autoridade multiplayer.
## Posições 3D são absolutas no espaço do mundo e preservam altura; o formato
## 2D antigo continua aceito durante a migração.
func receber_posicoes_npcs(atualizacoes: Array) -> void:
	for bruto in atualizacoes:
		if not bruto is Dictionary:
			continue
		var dados: Dictionary = bruto
		var id := str(dados.get("id", dados.get("npcId", ""))).strip_edges()
		var npc := obter_npc(id)
		if not is_instance_valid(npc):
			continue
		var posicao_3d: Variant = _ler_posicao_3d(dados)
		if posicao_3d is Vector3:
			npc.position = posicao_3d
			continue
		var posicao_2d: Variant = dados.get("posicao", null)
		if posicao_2d is Vector2:
			_aplicar_posicao_legada(npc, posicao_2d)
		elif posicao_2d is Dictionary:
			_aplicar_posicao_legada(npc, Vector2(float(posicao_2d.get("x", NAN)), float(posicao_2d.get("y", NAN))))


func _ler_posicao_3d(dados: Dictionary) -> Variant:
	var bruta: Variant = dados.get("posicao3D", dados.get("position3D", null))
	if bruta is Vector3:
		return bruta if is_finite(bruta.x) and is_finite(bruta.y) and is_finite(bruta.z) else null
	if bruta is Dictionary:
		var x := float(bruta.get("worldX", bruta.get("x", NAN)))
		var y := float(bruta.get("worldY", bruta.get("y", NAN)))
		var z := float(bruta.get("worldZ", bruta.get("z", NAN)))
		if is_finite(x) and is_finite(y) and is_finite(z):
			return Vector3(x, y, z)
	return null


func _aplicar_posicao_legada(npc: Node3D, posicao_mundo: Vector2) -> void:
	if not is_finite(posicao_mundo.x) or not is_finite(posicao_mundo.y):
		return
	var local := PONTE_COORDENADAS.mundo_2d_para_local_3d(posicao_mundo, origem_mundo, pixels_por_unidade)
	if is_instance_valid(terreno) and terreno.has_method("obter_altura_mundo_3d"):
		local.y = float(terreno.call("obter_altura_mundo_3d", local)) + 0.04
	npc.position = local


func _obter_perfil_visual_npc(id: String, nome: String, funcao: String) -> Dictionary:
	var perfil: Dictionary = PERFIS_NPCS_INTERIORES.obter_perfil_visual_npc(id)
	if perfil.is_empty():
		var perfis_especiais := {
			"iren_viajante": {"racaId":"humano", "sexo":"feminino", "aparenciaId":"trancas_castanhas", "anatomiaRacial":{"altura":1.02,"porte":"esguio"}},
			"guarda_aurelia": {"racaId":"humano", "sexo":"masculino", "aparenciaId":"cabelo_curto", "anatomiaRacial":{"altura":1.08,"porte":"forte"}},
			"orven_guilda": {"racaId":"anao", "sexo":"masculino", "aparenciaId":"barba_trancada", "anatomiaRacial":{"altura":0.9,"porte":"robusto"}}
		}
		perfil = (perfis_especiais.get(id, {"racaId":"humano","sexo":"masculino","aparenciaId":"cabelo_curto"}) as Dictionary).duplicate(true)
	perfil["nome"] = nome
	perfil["funcao"] = funcao
	return perfil


func _criar_avatar_2d_billboard(npc: Area3D, perfil: Dictionary) -> void:
	# O ator 2D mantém o mesmo desenho/camadas do personagem jogável.
	# O SubViewport só converte a imagem para uma textura transparente no espaço 3D.
	var viewport := SubViewport.new()
	viewport.name = "ViewportAvatar25D"
	viewport.size = Vector2i(192, 256)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.gui_disable_input = true
	npc.add_child(viewport)
	var palco := Node2D.new()
	palco.name = "PalcoAvatar2D"
	viewport.add_child(palco)
	var avatar := AVATAR_PERSONAGEM.new() as Node2D
	avatar.name = "AvatarPersonagem"
	avatar.call("configurar", perfil.duplicate(true))
	avatar.position = Vector2(96.0, 218.0)
	avatar.scale = Vector2(1.0, 1.0)
	palco.add_child(avatar)
	var billboard := Sprite3D.new()
	billboard.name = "AvatarProjetado25D"
	billboard.texture = viewport.get_texture()
	billboard.pixel_size = 0.008
	billboard.position = Vector3(0.0, 1.02, 0.0)
	billboard.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	billboard.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	billboard.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	billboard.shaded = true
	billboard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	billboard.set_meta("origem_visual_2d", avatar)
	npc.add_child(billboard)
	npc.set_meta("perfil_visual_npc", perfil.duplicate(true))
	npc.set_meta("avatar_2d", avatar)


func _criar_npc(id: String, nome: String, posicao_mundo: Vector2, tipo_interacao: String, funcao: String, cor: Color) -> void:
	if id.is_empty() or entidades.has(id):
		return
	if not is_finite(posicao_mundo.x) or not is_finite(posicao_mundo.y):
		return
	var npc := Area3D.new()
	npc.name = "NPC3D_" + id.validate_node_name()
	npc.set_script(ENTIDADE_INTERAGIVEL)
	npc.set("identificador_persistente", id)
	npc.set("tipo_interacao", tipo_interacao)
	npc.set("raio_interacao", 2.0)
	npc.set("prioridade_interacao", 10)
	npc.set("dados_publicos", {"nome":nome,"funcao":funcao,"cidade":"Aurelia" if id != "iren_viajante" else "Floresta Arcana"})
	npc.set_meta("npc_id", id)
	npc.set_meta("visual_provisorio", false)
	var perfil_visual := _obter_perfil_visual_npc(id, nome, funcao)
	_criar_avatar_2d_billboard(npc, perfil_visual)

	var etiqueta := Label3D.new()
	etiqueta.name = "NomeNPC"
	etiqueta.text = nome
	etiqueta.position.y = 2.2
	etiqueta.font_size = 32
	etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiqueta.no_depth_test = true
	npc.add_child(etiqueta)

	var local := PONTE_COORDENADAS.mundo_2d_para_local_3d(posicao_mundo, origem_mundo, pixels_por_unidade)
	if is_instance_valid(terreno) and terreno.has_method("obter_altura_mundo_3d"):
		local.y = float(terreno.call("obter_altura_mundo_3d", local)) + 0.04
	npc.position = local
	add_child(npc)
	entidades[id] = npc
