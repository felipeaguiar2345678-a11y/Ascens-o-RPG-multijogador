extends CanvasLayer
## Camada de renderização do mundo 2.5D, acima do canvas antigo e abaixo do HUD.
## Começa oculta: não cobre o mapa principal nem altera a simulação até ativação explícita.

const CAMINHO_PILOTO_25D := "res://scenes/prototipo_clareira_25d.tscn"

# Renderiza acima da resolução lógica para evitar ampliar terreno e vegetação
# de 640x360 na tela final. O fator é configurável para aparelhos mais modestos.
@export_range(1.0, 2.0, 0.25) var escala_renderizacao := 2.0
@export var iniciar_oculta := true

var viewport_mundo: SubViewport
var _container_visual_25d: SubViewportContainer
var piloto: Node3D
var _ator_autoritativo: Node2D
var _jogadores_remotos_pendentes: Dictionary = {}
var _criaturas_persistentes_pendentes: Dictionary = {}
var _contexto_visual_pendente: Dictionary = {}
var _tem_contexto_visual_pendente := false


func _ready() -> void:
	name = "ApresentacaoMundo25D"
	layer = 1
	visible = not iniciar_oculta
	var container := SubViewportContainer.new()
	container.name = "ContainerVisual25D"
	# CanvasLayer não é Control: o tamanho explícito evita que o filho fique
	# com retângulo zero ao herdar somente âncoras sem pai Control.
	container.set_anchors_preset(Control.PRESET_TOP_LEFT)
	container.position = Vector2.ZERO
	container.stretch = true
	# A imagem é apenas apresentação; toques devem continuar chegando ao
	# joystick, HUD, interações e controles da simulação 2D autoritativa.
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.focus_mode = Control.FOCUS_NONE
	add_child(container)
	_container_visual_25d = container
	if not get_viewport().size_changed.is_connected(_ao_redimensionar_viewport_principal):
		get_viewport().size_changed.connect(_ao_redimensionar_viewport_principal)

	viewport_mundo = SubViewport.new()
	viewport_mundo.name = "ViewportMundo25D"
	viewport_mundo.transparent_bg = false
	viewport_mundo.render_target_update_mode = SubViewport.UPDATE_ALWAYS if visible else SubViewport.UPDATE_DISABLED
	container.add_child(viewport_mundo)
	_ao_redimensionar_viewport_principal()

	if visible and not _criar_piloto():
		visible = false
		_aplicar_estado_visual(false)


func _ao_redimensionar_viewport_principal() -> void:
	if not is_instance_valid(_container_visual_25d):
		return
	var tamanho_logico := get_viewport().get_visible_rect().size
	if tamanho_logico.x <= 0.0 or tamanho_logico.y <= 0.0:
		return
	var fator := clampf(escala_renderizacao, 1.0, 2.0)
	var tamanho_render := Vector2i(
		maxi(1, ceili(tamanho_logico.x * fator)),
		maxi(1, ceili(tamanho_logico.y * fator))
	)
	_container_visual_25d.position = Vector2.ZERO
	_container_visual_25d.pivot_offset = Vector2.ZERO
	_container_visual_25d.size = Vector2(tamanho_render)
	# A textura é renderizada em alta resolução e reduzida somente na composição,
	# mantendo a mesma área lógica e a mesma posição dos controles de toque.
	_container_visual_25d.scale = Vector2.ONE / fator
	if is_instance_valid(viewport_mundo):
		viewport_mundo.size = tamanho_render


func _process(_delta: float) -> void:
	# A camada pode permanecer oculta até a ativação; descarte referências
	# inválidas mesmo nesse período, antes de tentar registrar os atores.
	for id_remoto in _jogadores_remotos_pendentes.keys():
		var registro: Dictionary = _jogadores_remotos_pendentes[id_remoto]
		var origem_objeto: Object = instance_from_id(int(registro.get("origem_id", 0)))
		if not is_instance_valid(origem_objeto) or not (origem_objeto is Node2D):
			_jogadores_remotos_pendentes.erase(id_remoto)
	for id_criatura in _criaturas_persistentes_pendentes.keys():
		var origem_criatura: Object = instance_from_id(int(_criaturas_persistentes_pendentes[id_criatura]))
		if not is_instance_valid(origem_criatura) or not (origem_criatura is Node2D):
			_criaturas_persistentes_pendentes.erase(id_criatura)


func _criar_piloto() -> bool:
	if is_instance_valid(piloto):
		return true
	if not is_instance_valid(viewport_mundo):
		return false
	var cena_piloto := load(CAMINHO_PILOTO_25D) as PackedScene
	if cena_piloto == null:
		push_error("A cena do piloto 2.5D não pôde ser carregada.")
		return false
	var nova_instancia := cena_piloto.instantiate() as Node3D
	if nova_instancia == null:
		push_error("A apresentação 2.5D não conseguiu instanciar o piloto Node3D.")
		return false
	viewport_mundo.add_child(nova_instancia)
	# Não permitir que uma camada opaca cubra o mapa 2D se a cena não
	# disponibilizar sua câmera. A ativação só é confirmada após validar renderização.
	if viewport_mundo.get_camera_3d() == null:
		nova_instancia.queue_free()
		push_error("A apresentação 2.5D não possui câmera ativa; mantendo o mapa 2D.")
		return false
	piloto = nova_instancia
	if _tem_contexto_visual_pendente:
		piloto.call("atualizar_contexto_visual", _contexto_visual_pendente)
	_aplicar_estado_visual(visible)
	if is_instance_valid(_ator_autoritativo):
		if not conectar_ator_jogador_2d(_ator_autoritativo):
			push_error("Não foi possível conectar o personagem autoritativo à apresentação 2.5D.")
	for id in _jogadores_remotos_pendentes.keys():
		var registro: Dictionary = _jogadores_remotos_pendentes[id]
		var origem_objeto: Object = instance_from_id(int(registro.get("origem_id", 0)))
		if is_instance_valid(origem_objeto) and origem_objeto is Node2D:
			piloto.call("registrar_jogador_remoto_2d", str(id), origem_objeto, registro.get("perfil", {}))
		else:
			_jogadores_remotos_pendentes.erase(id)
	for id in _criaturas_persistentes_pendentes.keys():
		var origem_objeto: Object = instance_from_id(int(_criaturas_persistentes_pendentes[id]))
		if is_instance_valid(origem_objeto) and origem_objeto is Node2D:
			piloto.call("registrar_criatura_persistente_2d", str(id), origem_objeto)
		else:
			_criaturas_persistentes_pendentes.erase(id)
	return true

func conectar_ator_jogador_2d(ator: Node2D) -> bool:
	if not is_instance_valid(ator):
		return false
	_ator_autoritativo = ator
	if not is_instance_valid(piloto):
		return true
	return bool(piloto.call("conectar_ator_jogador_2d", ator))



func registrar_jogador_remoto_2d(id_jogador: String, ator: Node2D, perfil: Dictionary = {}) -> bool:
	var id := id_jogador.strip_edges()
	if id.is_empty() or not is_instance_valid(ator):
		return false
	var origem_id := ator.get_instance_id()
	_jogadores_remotos_pendentes[id] = {"origem_id": origem_id, "perfil": perfil.duplicate(true)}
	# A remoção é acionada pela própria origem; o ID evita que a saída de
	# uma conexão antiga apague o registro de uma reconexão mais recente.
	ator.tree_exiting.connect(_ao_sair_origem_jogador_remoto.bind(id, origem_id), CONNECT_ONE_SHOT)
	if not is_instance_valid(piloto):
		return true
	return bool(piloto.call("registrar_jogador_remoto_2d", id, ator, perfil))


func _ao_sair_origem_jogador_remoto(id_jogador: String, origem_id: int) -> void:
	var registro: Dictionary = _jogadores_remotos_pendentes.get(id_jogador, {})
	if int(registro.get("origem_id", 0)) != origem_id:
		return
	_jogadores_remotos_pendentes.erase(id_jogador)
	if is_instance_valid(piloto):
		piloto.call("remover_jogador_remoto_2d", id_jogador)


func _ao_sair_origem_criatura(id_criatura: String, origem_id: int) -> void:
	if int(_criaturas_persistentes_pendentes.get(id_criatura, 0)) != origem_id:
		return
	_criaturas_persistentes_pendentes.erase(id_criatura)
	if is_instance_valid(piloto):
		piloto.call("remover_criatura_persistente_2d", id_criatura)


func atualizar_perfil_jogador_remoto_2d(id_jogador: String, perfil: Dictionary) -> bool:
	var id := id_jogador.strip_edges()
	if id.is_empty() or not _jogadores_remotos_pendentes.has(id):
		return false
	var registro: Dictionary = _jogadores_remotos_pendentes[id]
	registro["perfil"] = perfil.duplicate(true)
	_jogadores_remotos_pendentes[id] = registro
	if not is_instance_valid(piloto):
		return true
	return bool(piloto.call("atualizar_perfil_jogador_remoto_2d", id, perfil))


func remover_jogador_remoto_2d(id_jogador: String) -> void:
	var id := id_jogador.strip_edges()
	if id.is_empty():
		return
	_jogadores_remotos_pendentes.erase(id)
	if is_instance_valid(piloto):
		piloto.call("remover_jogador_remoto_2d", id)


func registrar_criatura_persistente_2d(id_criatura: String, origem: Node2D) -> bool:
	var id := id_criatura.strip_edges()
	if id.is_empty() or not is_instance_valid(origem):
		return false
	var origem_id := origem.get_instance_id()
	_criaturas_persistentes_pendentes[id] = origem_id
	origem.tree_exiting.connect(_ao_sair_origem_criatura.bind(id, origem_id), CONNECT_ONE_SHOT)
	if not is_instance_valid(piloto):
		return true
	return bool(piloto.call("registrar_criatura_persistente_2d", id, origem))


func atualizar_criatura_persistente_2d(id_criatura: String) -> bool:
	if not _criaturas_persistentes_pendentes.has(id_criatura):
		return false
	if not is_instance_valid(piloto):
		return true
	return bool(piloto.call("atualizar_criatura_persistente_2d", id_criatura))


func remover_criatura_persistente_2d(id_criatura: String) -> void:
	_criaturas_persistentes_pendentes.erase(id_criatura)
	if is_instance_valid(piloto):
		piloto.call("remover_criatura_persistente_2d", id_criatura)


func registrar_npc_2d(id_npc: String, origem: Node2D, avatar: Node2D, titulo: String = "") -> bool:
	if not is_instance_valid(piloto) or not piloto.has_method("registrar_npc_2d"):
		return false
	return bool(piloto.call("registrar_npc_2d", id_npc, origem, avatar, titulo))


func atualizar_contexto_visual(contexto: Dictionary) -> void:
	# Guarda o último estado global mesmo quando o piloto ainda não foi criado.
	# Ao ativar a camada, o cenário recebe imediatamente o mesmo ciclo do servidor.
	_contexto_visual_pendente = contexto.duplicate(true)
	_tem_contexto_visual_pendente = true
	if is_instance_valid(piloto):
		piloto.call("atualizar_contexto_visual", _contexto_visual_pendente)


func desconectar_ator_jogador_2d() -> void:
	if is_instance_valid(piloto):
		piloto.call("desconectar_ator_jogador_2d")
	_ator_autoritativo = null


func definir_apresentacao_ativa(ativa: bool) -> void:
	if ativa:
		# Primeiro valida a cena e a câmera; só depois revela a camada.
		# Em caso de falha, o mapa 2D permanece visível e funcional.
		if not _criar_piloto():
			visible = false
			_aplicar_estado_visual(false)
			return
		visible = true
		_aplicar_estado_visual(true)
	else:
		visible = false
		_aplicar_estado_visual(false)


func _aplicar_estado_visual(ativa: bool) -> void:
	if is_instance_valid(viewport_mundo):
		viewport_mundo.render_target_update_mode = SubViewport.UPDATE_ALWAYS if ativa else SubViewport.UPDATE_DISABLED
	if is_instance_valid(piloto) and piloto.has_method("definir_simulacao_visual_ativa"):
		piloto.call("definir_simulacao_visual_ativa", ativa)


## Habilita o terreno por regiões apenas após a cena 2.5D estar pronta.
func definir_mapa_regional_25d(ativo: bool) -> bool:
	if not is_instance_valid(piloto):
		return false
	if not piloto.has_method("ativar_mapa_regional_25d"):
		return false
	return bool(piloto.call("ativar_mapa_regional_25d", ativo))


func obter_posicao_visual_jogador() -> Vector2:
	if not is_instance_valid(piloto):
		return Vector2.ZERO
	return piloto.call("obter_posicao_mundo_2d_do_avatar")
