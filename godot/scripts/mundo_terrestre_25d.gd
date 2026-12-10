extends Node3D
## Cena vertical de migração: terreno com colisão real e ator CharacterBody3D.
## Ainda não substitui o mundo de produção nem ativa RPCs 3D.

const CENA_JOGADOR: PackedScene = preload("res://scenes/jogador_exploracao_25d.tscn")
const SCRIPT_ATORES_REMOTOS = preload("res://scripts/gerenciador_atores_remotos_25d.gd")
const SCRIPT_GERENCIADOR_CRIATURAS = preload("res://scripts/gerenciador_criaturas_25d.gd")
const SCRIPT_GERENCIADOR_NPCS = preload("res://scripts/gerenciador_npcs_25d.gd")

signal pedido_interacao_autoritativo(payload: Dictionary)
signal snapshot_jogador_3d_pronto(snapshot: Dictionary)
signal jogador_remoto_atualizado_3d(id_jogador: int, snapshot: Dictionary)

@onready var terreno: Node3D = $GerenciadorRegioesTerreno25D
@onready var camera: Camera3D = $Camera3D
@onready var interacoes: Node3D = $GerenciadorInteracoes3D

var jogador: CharacterBody3D
var rede_multiplayer: Node
var atores_remotos: Node3D
var criaturas_3d: Node3D
var npcs_3d: Node3D


func _ready() -> void:
	# A cena também precisa funcionar isolada, sem autoloads, nos testes e prévias.
	rede_multiplayer = get_node_or_null("/root/RedeMultiplayer")
	atores_remotos = Node3D.new()
	atores_remotos.name = "GerenciadorAtoresRemotos25D"
	atores_remotos.set_script(SCRIPT_ATORES_REMOTOS)
	add_child(atores_remotos)
	criaturas_3d = Node3D.new()
	criaturas_3d.name = "GerenciadorCriaturas25D"
	criaturas_3d.set_script(SCRIPT_GERENCIADOR_CRIATURAS)
	add_child(criaturas_3d)
	criaturas_3d.call("configurar_terreno", terreno)
	npcs_3d = Node3D.new()
	npcs_3d.name = "GerenciadorNPCs25D"
	npcs_3d.set_script(SCRIPT_GERENCIADOR_NPCS)
	npcs_3d.call("configurar_terreno", terreno)
	add_child(npcs_3d)
	# A fauna reavalia seus nós visuais somente quando a janela muda,
	# evitando percorrer todo o catálogo de indivíduos a cada frame.
	if terreno.has_signal("janela_regional_atualizada"):
		terreno.connect("janela_regional_atualizada", criaturas_3d.atualizar_streaming_regional)
	# Carrega primeiro o piso ao redor do ponto de entrada 3D.
	terreno.call("atualizar_regioes_3d", Vector3.ZERO)
	var altura: float = float(terreno.call("obter_altura_mundo_3d", Vector3.ZERO))
	jogador = CENA_JOGADOR.instantiate() as CharacterBody3D
	if jogador == null:
		push_error("A cena de exploração não contém CharacterBody3D.")
		return
	jogador.name = "Jogador3D"
	add_child(jogador)
	jogador.position = Vector3(0.0, altura + 0.18, 0.0)
	jogador.call("definir_camera_movimento", camera)
	if rede_multiplayer != null:
		var perfil_atual: Dictionary = rede_multiplayer.get("perfil_personagem_atual")
		if not perfil_atual.is_empty():
			jogador.call("configurar_por_perfil", perfil_atual)
			terreno.call("atualizar_disponibilidade_recursos", perfil_atual)
		if rede_multiplayer.has_signal("perfil_personagem_recebido"):
			rede_multiplayer.connect("perfil_personagem_recebido", _configurar_perfil_jogador)
	jogador.connect("snapshot_espacial_produzido", _repassar_snapshot_jogador)
	if rede_multiplayer != null:
		if rede_multiplayer.has_method("enviar_snapshot_posicao_3d"):
			snapshot_jogador_3d_pronto.connect(rede_multiplayer.enviar_snapshot_posicao_3d)
		if rede_multiplayer.has_signal("jogador_atualizou_posicao_3d"):
			rede_multiplayer.connect("jogador_atualizou_posicao_3d", _receber_snapshot_rede_3d)
		if rede_multiplayer.has_signal("jogador_saiu_do_mundo"):
			rede_multiplayer.connect("jogador_saiu_do_mundo", _remover_jogador_remoto)
		if rede_multiplayer.has_signal("jogador_entrou_com_perfil_visual"):
			rede_multiplayer.connect("jogador_entrou_com_perfil_visual", _receber_perfil_visual_remoto)
		if rede_multiplayer.has_signal("jogador_atualizou_perfil_visual"):
			rede_multiplayer.connect("jogador_atualizou_perfil_visual", _receber_perfil_visual_remoto)
		if rede_multiplayer.has_signal("criaturas_persistentes_recebidas"):
			rede_multiplayer.connect("criaturas_persistentes_recebidas", criaturas_3d.receber_criaturas_persistentes)
		if rede_multiplayer.has_signal("posicoes_criaturas_atualizadas"):
			rede_multiplayer.connect("posicoes_criaturas_atualizadas", criaturas_3d.receber_posicoes_criaturas)
		if rede_multiplayer.has_signal("grupos_selvagens_recebidos"):
			rede_multiplayer.connect("grupos_selvagens_recebidos", criaturas_3d.receber_grupos_selvagens)
		if rede_multiplayer.has_signal("posicoes_grupos_selvagens_atualizadas"):
			rede_multiplayer.connect("posicoes_grupos_selvagens_atualizadas", criaturas_3d.receber_posicoes_grupos_selvagens)
		if rede_multiplayer.has_method("obter_criaturas_persistentes_publicas"):
			criaturas_3d.call("receber_criaturas_persistentes", rede_multiplayer.call("obter_criaturas_persistentes_publicas"))
		if rede_multiplayer.has_method("obter_grupos_selvagens_publicos"):
			criaturas_3d.call("receber_grupos_selvagens", rede_multiplayer.call("obter_grupos_selvagens_publicos"))
	interacoes.call("definir_jogador", jogador)
	jogador.interacao_solicitada.connect(_solicitar_interacao)
	interacoes.connect("pedido_interacao_autoritativo", _repassar_pedido_interacao)
	camera.current = true
	_atualizar_camera(1.0)


func _process(delta: float) -> void:
	if not is_instance_valid(jogador):
		return
	terreno.call("atualizar_regioes_3d", jogador.global_position)
	_atualizar_camera(delta)


func _configurar_perfil_jogador(perfil: Dictionary) -> void:
	if is_instance_valid(jogador):
		jogador.call("configurar_por_perfil", perfil)
	terreno.call("atualizar_disponibilidade_recursos", perfil)


func _receber_snapshot_rede_3d(id_jogador: int, snapshot: Dictionary) -> void:
	if id_jogador == multiplayer.get_unique_id():
		if is_instance_valid(jogador):
			jogador.call("aplicar_snapshot_espacial_3d", snapshot)
	else:
		atores_remotos.call("receber_snapshot", id_jogador, snapshot)
		jogador_remoto_atualizado_3d.emit(id_jogador, snapshot.duplicate(true))


func _receber_perfil_visual_remoto(id_jogador: int, perfil: Dictionary) -> void:
	if is_instance_valid(atores_remotos):
		atores_remotos.call("aplicar_perfil_visual", id_jogador, perfil)

func _remover_jogador_remoto(id_jogador: int) -> void:
	if is_instance_valid(atores_remotos):
		atores_remotos.call("remover_jogador", id_jogador)


func _repassar_snapshot_jogador(snapshot: Dictionary) -> void:
	snapshot_jogador_3d_pronto.emit(snapshot)


func _solicitar_interacao() -> void:
	interacoes.call("solicitar_interacao")


func _repassar_pedido_interacao(payload: Dictionary) -> void:
	# Encaminha apenas IDs persistentes para os validadores que já existem no servidor.
	# Nenhum diálogo, item, dano ou recompensa é concedido pelo cliente.
	var entidade: Dictionary = payload.get("entity", {})
	var id := str(entidade.get("entityId", ""))
	if id.is_empty():
		return
	match str(entidade.get("entityType", "")):
		"recurso":
			if rede_multiplayer != null: rede_multiplayer.call("solicitar_coleta_recurso", id)
		"criatura":
			if rede_multiplayer != null: rede_multiplayer.call("solicitar_interacao_criatura", id)
		"npc":
			if rede_multiplayer != null: rede_multiplayer.call("solicitar_dados_missoes_npc", id)
		"estabelecimento":
			if rede_multiplayer != null: rede_multiplayer.call("solicitar_entrar_estabelecimento", id)
		_:
			pedido_interacao_autoritativo.emit(payload)


func _atualizar_camera(delta: float) -> void:
	if not is_instance_valid(jogador):
		return
	var alvo := jogador.global_position + Vector3(0.0, 0.8, 0.0)
	var posicao_desejada := jogador.global_position + Vector3(0.0, 16.0, 20.0)
	camera.global_position = camera.global_position.lerp(posicao_desejada, clampf(delta * 5.0, 0.0, 1.0))
	camera.look_at(alvo, Vector3.UP)
