extends CharacterBody3D
class_name JogadorMundo3D

const AVATAR_PERSONAGEM_3D = preload("res://scripts/3d/avatar_personagem_3d.gd")

## Controlador físico do personagem no mundo 3D.
## O jogador transmite apenas snapshots espaciais; a projeção Vector2 é feita no servidor para consumidores legados.
@export var velocidade_coordenadas_antigas: float = 165.0
@export var aceleracao: float = 22.0
@export var desaceleracao: float = 28.0
@export var gravidade: float = 24.0
@export var velocidade_rotacao: float = 12.0
@export var intervalo_sincronizacao: float = 0.1
@export var regiao_atual: String = "clareira_inicial"

var direcao_virtual: Vector2 = Vector2.ZERO
var _tempo_sincronizacao: float = 0.0

@onready var camera_rig: CameraTerceiraPessoa3D = $CameraRig
@onready var visual_root: Node3D = $VisualRoot


func _ready() -> void:
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(50.0)
	floor_stop_on_slope = true


func definir_direcao_virtual(direcao: Vector2) -> void:
	direcao_virtual = direcao.limit_length(1.0)


func aplicar_modelo_visual(cena_modelo: PackedScene) -> Node3D:
	if cena_modelo == null:
		return null
	for filho in visual_root.get_children():
		filho.queue_free()
	var modelo := cena_modelo.instantiate() as Node3D
	if modelo == null:
		push_error("O modelo do personagem precisa ter raiz Node3D.")
		return null
	visual_root.add_child(modelo)
	return modelo


func configurar_perfil_visual(perfil: Dictionary) -> Node3D:
	for filho in visual_root.get_children():
		filho.queue_free()
	var avatar := AVATAR_PERSONAGEM_3D.new() as Node3D
	if avatar == null:
		push_error("Não foi possível instanciar o avatar espacial.")
		return null
	avatar.name = "AvatarPersonagem3D"
	visual_root.add_child(avatar)
	avatar.call("configurar", perfil)
	_ajustar_colisao_para_avatar(avatar)
	return avatar


func _ajustar_colisao_para_avatar(avatar: Node3D) -> void:
	var colisao := get_node_or_null("Colisao") as CollisionShape3D
	if colisao == null or not colisao.shape is CapsuleShape3D:
		return
	# Cada jogador recebe uma cópia própria para não alterar a cápsula de outras instâncias.
	var forma := colisao.shape.duplicate() as CapsuleShape3D
	colisao.shape = forma
	forma.height = 1.8 * avatar.scale.y
	forma.radius = 0.32 * avatar.scale.x
	colisao.position.y = forma.height * 0.5


func obter_direcao_movimento(entrada: Vector2) -> Vector3:
	if entrada.length_squared() <= 0.0001:
		return Vector3.ZERO
	var frente := camera_rig.obter_direcao_horizontal()
	var direita := camera_rig.camera.global_basis.x
	direita.y = 0.0
	direita = direita.normalized()
	return (direita * entrada.x + frente * -entrada.y).normalized()


func _physics_process(delta: float) -> void:
	var entrada := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if entrada.length_squared() <= 0.0001:
		entrada = direcao_virtual

	var direcao := obter_direcao_movimento(entrada)
	var velocidade_metros := AdaptadorCoordenadas3D.velocidade_2d_para_3d(velocidade_coordenadas_antigas)
	var velocidade_horizontal := Vector2(velocity.x, velocity.z)
	var alvo_horizontal := Vector2(direcao.x, direcao.z) * velocidade_metros
	var taxa := aceleracao if not direcao.is_zero_approx() else desaceleracao
	velocidade_horizontal = velocidade_horizontal.move_toward(alvo_horizontal, taxa * delta)
	velocity.x = velocidade_horizontal.x
	velocity.z = velocidade_horizontal.y

	if not is_on_floor():
		velocity.y -= gravidade * delta
	else:
		velocity.y = 0.0

	if not direcao.is_zero_approx():
		var rotacao_alvo := atan2(-direcao.x, -direcao.z)
		rotation.y = lerp_angle(rotation.y, rotacao_alvo, 1.0 - exp(-velocidade_rotacao * delta))

	move_and_slide()
	_sincronizar_compatibilidade(delta)


func criar_snapshot_espacial() -> Dictionary:
	return ContratoEspacial3D.criar_snapshot(
		regiao_atual,
		global_position,
		rotation.y,
		velocity,
		is_on_floor()
	)


func _sincronizar_compatibilidade(delta: float) -> void:
	# O snapshot espacial é o único pacote de movimento deste controlador 3D.
	# A resolução pelo caminho mantém testes isolados sem autoloads compiláveis.
	var rede := get_node_or_null("/root/RedeMultiplayer")
	if rede == null or int(rede.get("estado")) != 2:
		return
	_tempo_sincronizacao += delta
	if _tempo_sincronizacao < intervalo_sincronizacao:
		return
	_tempo_sincronizacao = 0.0
	var snapshot := criar_snapshot_espacial()
	rede.call("enviar_snapshot_espacial", snapshot)
