extends CharacterBody3D
## Primeiro controlador físico de exploração 2.5D.
## Ainda não substitui o jogador de produção: a rede e os sistemas do mundo
## continuam usando coordenadas persistidas Vector2 até a migração do protocolo.

const COORDENADAS_25D = preload("res://scripts/ponte_coordenadas_25d.gd")
const CONTRATO_ESPACIAL = preload("res://scripts/contrato_coordenadas_mundo_25d.gd")
const SISTEMA_EQUIPAMENTOS = preload("res://scripts/sistema_equipamentos.gd")

signal interacao_solicitada
signal esquiva_executada(direcao: Vector3)
signal snapshot_espacial_produzido(snapshot: Dictionary)

@export var velocidade_metros_por_segundo := 8.25
@export var gravidade := 24.0
@export var altura_capsula := 1.65
@export var raio_capsula := 0.34
@export_range(1.0, 30.0, 0.5) var velocidade_esquiva := 14.0
@export_range(0.05, 0.5, 0.01) var duracao_esquiva := 0.18
@export_range(0.2, 2.0, 0.05) var recarga_esquiva := 0.75
@export var origem_mundo_2d := Vector2(1190.0, 1400.0)
@export_range(1.0, 100.0, 0.5) var pixels_por_unidade := 20.0
@export_flags_3d_physics var camada_colisao := 1
@export_flags_3d_physics var mascara_colisao := 2

var direcao_virtual := Vector2.ZERO
var controle_ativo := true
var gravidade_ativa := true
var camera_movimento: Camera3D
var _joystick_virtual: Node
var _rede_multiplayer: Node
var _snapshot_autoritativo_pendente: Dictionary = {}
var _ha_snapshot_autoritativo_pendente := false
var _tempo_snapshot := 0.0
var _tempo_esquiva := 0.0
var _recarga_esquiva_restante := 0.0
var _direcao_esquiva := Vector3.ZERO
const INTERVALO_SNAPSHOT_ESPACIAL := 0.1
@export_range(0.01, 1.0, 0.01) var fator_correcao_posicao := 0.35
@export_range(0.01, 1.0, 0.01) var fator_correcao_rotacao := 0.3
@export_range(0.01, 1.0, 0.01) var fator_correcao_velocidade := 0.2
@export_range(0.5, 20.0, 0.5) var distancia_correcao_imediata := 2.5


func _ready() -> void:
	_configurar_acao_interacao()
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	floor_snap_length = 0.28
	safe_margin = 0.04
	collision_layer = camada_colisao
	collision_mask = mascara_colisao
	_criar_colisor_capsula()


func _configurar_acao_interacao() -> void:
	# A mesma ação pode ser chamada pela tecla, pelo controle ou pelo botão de interação móvel.
	if not InputMap.has_action("interagir_mundo"):
		InputMap.add_action("interagir_mundo")
		var tecla := InputEventKey.new()
		tecla.physical_keycode = KEY_F
		InputMap.action_add_event("interagir_mundo", tecla)


func solicitar_interacao() -> void:
	if controle_ativo:
		interacao_solicitada.emit()


## Esquiva curta de exploração: usa a direção do joystick ou a orientação atual.
## A janela e a recarga pertencem ao controlador físico, não à interface.
func solicitar_esquiva() -> bool:
	if not controle_ativo or _recarga_esquiva_restante > 0.0 or _tempo_esquiva > 0.0:
		return false
	var direita := Vector3.RIGHT
	var frente := Vector3.FORWARD
	if is_instance_valid(camera_movimento):
		direita = camera_movimento.global_basis.x
		frente = -camera_movimento.global_basis.z
		direita.y = 0.0
		frente.y = 0.0
		direita = direita.normalized()
		frente = frente.normalized()
	var direcao := (direita * direcao_virtual.x + frente * -direcao_virtual.y).limit_length(1.0)
	if direcao.length_squared() < 0.0001:
		direcao = -global_basis.z
		direcao.y = 0.0
		direcao = direcao.normalized()
	_direcao_esquiva = direcao
	_tempo_esquiva = duracao_esquiva
	_recarga_esquiva_restante = recarga_esquiva
	velocity.x = direcao.x * velocidade_esquiva
	velocity.z = direcao.z * velocidade_esquiva
	esquiva_executada.emit(direcao)
	return true


## Liga o joystick de toque ao mesmo vetor de movimento usado pelo controlador.
## O joystick não possui física própria: ele apenas alimenta a entrada virtual.
func conectar_joystick_virtual(joystick: Node) -> bool:
	if not is_instance_valid(joystick) or not joystick.has_signal("direcao_alterada"):
		return false
	desconectar_joystick_virtual()
	_joystick_virtual = joystick
	var callback := Callable(self, "_receber_direcao_joystick")
	if not joystick.is_connected("direcao_alterada", callback):
		joystick.connect("direcao_alterada", callback)
	return true


func desconectar_joystick_virtual() -> void:
	if is_instance_valid(_joystick_virtual):
		var callback := Callable(self, "_receber_direcao_joystick")
		if _joystick_virtual.is_connected("direcao_alterada", callback):
			_joystick_virtual.disconnect("direcao_alterada", callback)
	_joystick_virtual = null
	definir_direcao_virtual(Vector2.ZERO)


## Liga o botão de toque à mesma ação de interação usada pelo teclado.
func conectar_botao_interacao(botao: BaseButton) -> bool:
	if not is_instance_valid(botao):
		return false
	var callback := Callable(self, "solicitar_interacao")
	if not botao.pressed.is_connected(callback):
		botao.pressed.connect(callback)
	return true


## Conecta o fluxo de snapshots ao transporte existente sem ativar a migração por padrão.
## A chamada é opt-in: a cena de produção 2D permanece intacta até a troca completa.
func conectar_rede_multiplayer(rede: Node) -> bool:
	if not is_instance_valid(rede) or not rede.has_method("enviar_snapshot_posicao_3d") or not rede.has_signal("jogador_atualizou_posicao_3d"):
		return false
	desconectar_rede_multiplayer()
	_rede_multiplayer = rede
	var callback_envio := Callable(rede, "enviar_snapshot_posicao_3d")
	var callback_retorno := Callable(self, "_receber_snapshot_autoritativo_rede")
	if not snapshot_espacial_produzido.is_connected(callback_envio):
		snapshot_espacial_produzido.connect(callback_envio)
	if not rede.is_connected("jogador_atualizou_posicao_3d", callback_retorno):
		rede.connect("jogador_atualizou_posicao_3d", callback_retorno)
	return true


## Só aplica a confirmação/correção do próprio peer; snapshots remotos pertencem aos avatares remotos.
func _receber_snapshot_autoritativo_rede(id_jogador: int, snapshot: Dictionary) -> void:
	if not is_instance_valid(_rede_multiplayer) or _rede_multiplayer.multiplayer == null:
		return
	if id_jogador != _rede_multiplayer.multiplayer.get_unique_id():
		return
	var leitura: Dictionary = CONTRATO_ESPACIAL.decodificar_posicao(snapshot)
	if not bool(leitura.get("ok", false)) or bool(leitura.get("migrado", false)):
		return
	# Mantém apenas a confirmação mais recente; a correção física ocorre no tick de física.
	_snapshot_autoritativo_pendente = snapshot.duplicate(true)
	_ha_snapshot_autoritativo_pendente = true


func _processar_snapshot_autoritativo_pendente() -> void:
	if not _ha_snapshot_autoritativo_pendente:
		return
	var leitura: Dictionary = CONTRATO_ESPACIAL.decodificar_posicao(_snapshot_autoritativo_pendente)
	_snapshot_autoritativo_pendente.clear()
	_ha_snapshot_autoritativo_pendente = false
	if not bool(leitura.get("ok", false)) or bool(leitura.get("migrado", false)):
		return
	var posicao_local: Vector3 = leitura.get("posicao", Vector3.ZERO)
	var posicao_global := _local_mapa_para_global(posicao_local)
	var erro := global_position.distance_to(posicao_global)
	if erro > distancia_correcao_imediata:
		# Divergência grande: prioriza a autoridade do servidor sem arrastar o jogador.
		global_position = posicao_global
	else:
		# Divergência pequena: converge gradualmente para evitar trancos a cada pacote.
		global_position = global_position.lerp(posicao_global, clampf(fator_correcao_posicao, 0.01, 1.0))
	var rotacao_autoritativa := float(leitura.get("rotacao_y", rotation.y))
	rotation.y = lerp_angle(rotation.y, rotacao_autoritativa, clampf(fator_correcao_rotacao, 0.01, 1.0))
	var velocidade_autoritativa: Vector3 = leitura.get("velocidade", velocity)
	# X/Z continuam sob o controlador de movimento local; só reconciliamos a componente vertical.
	# Isso evita que um eco de rede antigo anule a entrada atual do joystick.
	velocity.y = lerpf(velocity.y, velocidade_autoritativa.y, clampf(fator_correcao_velocidade, 0.01, 1.0))


func desconectar_rede_multiplayer() -> void:
	if is_instance_valid(_rede_multiplayer):
		var callback_envio := Callable(_rede_multiplayer, "enviar_snapshot_posicao_3d")
		if snapshot_espacial_produzido.is_connected(callback_envio):
			snapshot_espacial_produzido.disconnect(callback_envio)
		var callback_retorno := Callable(self, "_receber_snapshot_autoritativo_rede")
		if _rede_multiplayer.is_connected("jogador_atualizou_posicao_3d", callback_retorno):
			_rede_multiplayer.disconnect("jogador_atualizou_posicao_3d", callback_retorno)
	_rede_multiplayer = null


func _exit_tree() -> void:
	desconectar_rede_multiplayer()
	desconectar_joystick_virtual()


func _receber_direcao_joystick(direcao: Vector2) -> void:
	if not controle_ativo:
		definir_direcao_virtual(Vector2.ZERO)
		return
	definir_direcao_virtual(direcao)


func _criar_colisor_capsula() -> void:
	if get_node_or_null("ColisaoCorpo25D") != null:
		return
	var forma := CapsuleShape3D.new()
	forma.radius = maxf(0.12, raio_capsula)
	forma.height = maxf(forma.radius * 2.0, altura_capsula)
	var colisao := CollisionShape3D.new()
	colisao.name = "ColisaoCorpo25D"
	colisao.position.y = forma.height * 0.5
	colisao.shape = forma
	add_child(colisao)


func definir_direcao_virtual(direcao: Vector2) -> void:
	if not is_finite(direcao.x) or not is_finite(direcao.y):
		direcao_virtual = Vector2.ZERO
		return
	direcao_virtual = direcao.limit_length(1.0)


func definir_controle_ativo(ativo: bool) -> void:
	controle_ativo = ativo
	if not ativo:
		direcao_virtual = Vector2.ZERO
		velocity.x = 0.0
		velocity.z = 0.0


func definir_camera_movimento(camera: Camera3D) -> void:
	camera_movimento = camera


func configurar_por_perfil(perfil: Dictionary) -> void:
	if perfil.is_empty():
		return
	var base := {
		"forca": int(perfil.get("forca", 5)),
		"inteligencia": int(perfil.get("inteligencia", 5)),
		"agilidade": int(perfil.get("agilidade", 5)),
		"vitalidade": int(perfil.get("vitalidade", 5)),
		"espirito": int(perfil.get("espirito", 5)),
		"vidaMaxima": int(perfil.get("vidaMaxima", 100)),
		"manaMaxima": int(perfil.get("manaMaxima", 50))
	}
	var equipamentos: Variant = perfil.get("equipamentos", {})
	var efetivos: Dictionary = SISTEMA_EQUIPAMENTOS.calcular_atributos_efetivos(base, equipamentos)
	var modificador_racial := float(perfil.get("velocidadePercentual", 100)) / 100.0
	var velocidade_pixels := 165.0 * float(efetivos.get("velocidadePercentual", 100)) / 100.0 * modificador_racial
	definir_velocidade_por_pixels(velocidade_pixels)


func definir_velocidade_por_pixels(velocidade_pixels_segundo: float) -> void:
	if not is_finite(velocidade_pixels_segundo):
		return
	velocidade_metros_por_segundo = maxf(0.0, velocidade_pixels_segundo) / maxf(pixels_por_unidade, 0.001)


func definir_posicao_mundo_2d(posicao_mundo: Vector2, altura_terreno: float = 0.0) -> bool:
	if not is_finite(posicao_mundo.x) or not is_finite(posicao_mundo.y) or not is_finite(altura_terreno):
		return false
	var local := COORDENADAS_25D.mundo_2d_para_local_3d(
		posicao_mundo,
		origem_mundo_2d,
		pixels_por_unidade,
		altura_terreno
	)
	global_position = _local_mapa_para_global(local)
	velocity = Vector3.ZERO
	return true


func obter_posicao_mundo_2d() -> Vector2:
	var local := _global_para_local_mapa(global_position)
	return COORDENADAS_25D.local_3d_para_mundo_2d(local, origem_mundo_2d, pixels_por_unidade)


## API nativa da migração: aplica uma posição espacial sem projetá-la para 2D.
func definir_posicao_autoritativa_3d(posicao: Vector3) -> bool:
	if not CONTRATO_ESPACIAL.posicao_valida(posicao):
		return false
	global_position = _local_mapa_para_global(posicao)
	velocity = Vector3.ZERO
	return true


func criar_snapshot_espacial_3d() -> Dictionary:
	var posicao := _global_para_local_mapa(global_position)
	var velocidade_local := velocity
	return CONTRATO_ESPACIAL.criar_snapshot(posicao, rotation.y, velocidade_local)


func aplicar_snapshot_espacial_3d(snapshot: Dictionary) -> bool:
	var resultado: Dictionary = CONTRATO_ESPACIAL.decodificar_posicao(snapshot)
	if not bool(resultado.get("ok", false)) or bool(resultado.get("migrado", false)):
		return false
	var posicao: Vector3 = resultado.get("posicao", Vector3.ZERO)
	if not definir_posicao_autoritativa_3d(posicao):
		return false
	rotation.y = float(resultado.get("rotacao_y", 0.0))
	velocity = resultado.get("velocidade", Vector3.ZERO)
	return true


func definir_altura_terreno(altura_terreno: float) -> bool:
	if not is_finite(altura_terreno):
		return false
	var local := _global_para_local_mapa(global_position)
	local.y = altura_terreno
	global_position = _local_mapa_para_global(local)
	return true


func _local_mapa_para_global(posicao_local: Vector3) -> Vector3:
	var pai := get_parent_node_3d()
	return pai.to_global(posicao_local) if is_instance_valid(pai) else posicao_local


func _global_para_local_mapa(posicao_global: Vector3) -> Vector3:
	var pai := get_parent_node_3d()
	return pai.to_local(posicao_global) if is_instance_valid(pai) else posicao_global


func _physics_process(delta: float) -> void:
	_processar_snapshot_autoritativo_pendente()
	if controle_ativo and Input.is_action_just_pressed("interagir_mundo"):
		solicitar_interacao()
	_recarga_esquiva_restante = maxf(0.0, _recarga_esquiva_restante - delta)
	var direcao := Vector2.ZERO
	if controle_ativo:
		var teclado := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		direcao = teclado if teclado.length_squared() > 0.0001 else direcao_virtual
	direcao = direcao.limit_length(1.0)
	var direita := Vector3.RIGHT
	var frente := Vector3.FORWARD
	if is_instance_valid(camera_movimento):
		direita = camera_movimento.global_basis.x
		frente = -camera_movimento.global_basis.z
		direita.y = 0.0
		frente.y = 0.0
		direita = direita.normalized()
		frente = frente.normalized()
	var direcao_mundo := (direita * direcao.x + frente * -direcao.y).limit_length(1.0)
	if _tempo_esquiva > 0.0:
		_tempo_esquiva = maxf(0.0, _tempo_esquiva - delta)
		velocity.x = _direcao_esquiva.x * velocidade_esquiva
		velocity.z = _direcao_esquiva.z * velocidade_esquiva
	else:
		velocity.x = direcao_mundo.x * velocidade_metros_por_segundo
		velocity.z = direcao_mundo.z * velocidade_metros_por_segundo
	if gravidade_ativa and not is_on_floor():
		velocity.y -= gravidade * delta
	elif is_on_floor() and velocity.y < 0.0:
		velocity.y = 0.0
	move_and_slide()
	# O controlador também é instanciado isoladamente nos testes e em cenas de prévia.
	# A rede é opcional nesse contexto; quando presente, a API pública decide o estado.
	var rede := get_node_or_null("/root/RedeMultiplayer")
	if is_instance_valid(rede) and rede.has_method("esta_conectado") and rede.esta_conectado():
		_tempo_snapshot += delta
		if _tempo_snapshot >= INTERVALO_SNAPSHOT_ESPACIAL:
			_tempo_snapshot = 0.0
			snapshot_espacial_produzido.emit(criar_snapshot_espacial_3d())
